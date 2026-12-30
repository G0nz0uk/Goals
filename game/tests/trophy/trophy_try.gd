extends Control
## Tries the trophy scenes (the owner, 27 Dec: "come up with some prototypes"). Not in the game yet, nor in its builds (tests/ is left out).
## tools/trophy_try.ps1 opens it. Keys: 1 to 6 a scene, SPACE again, C World Finals or European Finals, G the fly-by's ground, F full screen, H the help, ESC quits.
##   after --: --scene=6 --cup=euros --team=<file:team> --against=<file:team> --ground=0..2 --shots=<folder>:<seconds>,<seconds>...

const Cast = preload("res://scripts/ui/trophy/cast.gd")
const NAMES := ["", "THE PODIUM", "ON THE PITCH", "THE CUP AND THE ELEVEN", "LAP OF HONOUR", "OPEN-TOP BUS", "3D FLY-BY"]
const FILES := ["", "flat", "", "spin", "flat", "flat", "flyby"]
var _which := 1
var _kind := "world"
var _ground := 0
var _spec := ""
var _cast = Cast.new()
var _losers = Cast.new()
var _scene: Node
var _help := true
var _over: Control
var _sound: AudioStreamPlayer
var _noise: AudioStreamPlayer
var _roared := false
var _shots: Array = []
var _folder := ""
var _wait := 0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var team := ""
	var against := ""
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--scene="):
			_which = clampi(int(v), 1, 6)
		elif a.begins_with("--cup="):
			_kind = "world" if v == "world" else "euros"
		elif a.begins_with("--ground="):
			_ground = clampi(int(v), 0, 2)
		elif a.begins_with("--team="):
			team = v
		elif a.begins_with("--against="):
			against = v
		elif a.begins_with("--shots="):
			_folder = v.substr(0, v.rfind(":"))
			_shots = Array(v.substr(v.rfind(":") + 1).split(",")).map(func(s): return float(s))
	for pair in [[_cast, [team, "c26_w_european_nations_1of2.tms:England", "national.tms:England"]], [_losers, [against, "c26_w_european_nations_1of2.tms:Germany", "national.tms:Germany"]]]:
		for spec in pair[1]:
			if spec != "" and Teams.find(spec) != null and pair[0].setup(spec):
				if pair[0] == _cast:
					_spec = spec
				break
	if _cast.men.is_empty() or _losers.men.is_empty():
		var l := Label.new()
		l.text = "The teams weren't found: run the game once and give it your disks first."
		add_child(l)
		set_process(false)
		return
	_noise = AudioStreamPlayer.new()
	_noise.stream = load("res://audio/crowd_new/bed_big_long_1.ogg")
	_noise.volume_db = -10
	add_child(_noise)
	_sound = AudioStreamPlayer.new()
	_sound.stream = load("res://audio/crowd_new/goal_big_1.ogg")
	add_child(_sound)
	var layer := CanvasLayer.new()
	layer.layer = 5
	add_child(layer)
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_over.mouse_filter = MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_help)
	layer.add_child(_over)
	_help = _shots.is_empty()
	_begin()


func _begin() -> void:
	if _scene:
		_scene.free()
	_scene = load("res://scripts/ui/trophy/pitch.gd" if _which == 2 else "res://tests/trophy/%s.gd" % FILES[_which]).new()
	_scene.cast = _cast
	_scene.losers = _losers
	_scene.kind = _kind
	_scene.cup = "WORLD CHAMPIONS" if _kind == "world" else "CHAMPIONS OF EUROPE"
	if _which == 6:
		_scene.ground = _ground
	elif _which in [1, 4, 5]:
		_scene.which = _which
	if _which == 2:
		_with_stats()
	add_child(_scene)
	_roared = false
	_sound.stop()
	if _shots.is_empty():
		_noise.play()
	_over.queue_redraw()


## A tournament to show: the player's own if it's finished and won, else one played out now in quick results which `mine` wins (each of
## its matches is drawn again until it does; nothing is saved). [tournament, whether it is the player's own].
static func finished(kind: String, nation: String) -> Array:
	var own := Tournament.load_from()
	if own != null and own.kind == kind and own.champion() >= 0 and bool(own.teams[own.champion()].human):
		return [own, true]
	var mine := ""
	for n in Tournament.default_field(kind):
		if String(n.name).to_lower() == nation.to_lower():
			mine = n.spec
	if mine == "":
		return [null, false]
	var t := Tournament.create(kind, mine, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	while t.next_index() >= 0:
		var i := t.next_index()
		var r := t.quick(i, rng)
		if t.human_in(i):
			for again in 200:
				var f: Dictionary = t.fixtures[i].duplicate()
				f.merge({"hg": int(r.hg), "ag": int(r.ag), "pens": r.pens, "played": true}, true)
				if Tournament.winner_of(f) >= 0 and bool(t.teams[Tournament.winner_of(f)].human):
					break
				r = t.quick(i, rng)
		t.record(i, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
	return [t, false]


## The squad, the beaten finalists and the figures of a finished tournament (made once a cup).
var _done := {}
func _with_stats() -> void:
	if not _done.has(_kind):
		var played := finished("world" if _kind == "world" else "euro", _cast.name)
		var t: Tournament = played[0]
		if t == null:
			t = finished("world" if _kind == "world" else "euro", "England")[0]
		_done[_kind] = TrophyScreen.made(t)
	_scene.cast = _done[_kind][0]
	_scene.losers = _done[_kind][1]
	_scene.cards = _done[_kind][2]
	_scene.road = _done[_kind][3]


func _process(delta: float) -> void:
	if not _shots.is_empty():
		_scene.t = _shots[0]
		if _scene is CanvasItem:
			_scene.queue_redraw()
		_wait += 1
		if _wait > 4:
			_wait = 0
			get_viewport().get_texture().get_image().save_png(_folder.path_join("trophy_%d_%s_%d_%05.1f.png" % [_which, _kind, _ground, _shots[0]]))
			_shots.pop_front()
			if _shots.is_empty():
				get_tree().quit()
		return
	_scene.t += delta
	if not _roared and _scene.t >= _scene.lift_at():
		_roared = true
		_sound.play()
	if _scene.t > _scene.length():
		_begin()
	if _scene is CanvasItem:
		_scene.queue_redraw()


func _unhandled_key_input(e: InputEvent) -> void:
	if not e.pressed or e.echo:
		return
	match e.keycode:
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6:
			_which = e.keycode - KEY_0
		KEY_SPACE:
			pass
		KEY_C:
			_kind = "euros" if _kind == "world" else "world"
		KEY_G:
			_ground = (_ground + 1) % 3
			_which = 6
		KEY_F:
			get_window().mode = Window.MODE_WINDOWED if get_window().mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN
			return
		KEY_H:
			_help = not _help
			_over.queue_redraw()
			return
		KEY_ESCAPE:
			get_tree().quit()
			return
		_:
			return
	_begin()


func _draw_help() -> void:
	if _help and _over.size.y > 50:
		var s := _over.size
		_over.draw_rect(Rect2(0, s.y - 26, s.x, 26), Color(0, 0, 0, 0.6))
		ModernStyle.text(_over, Rect2(10, s.y - 26, s.x - 20, 26), "%d %s     1-6 SCENE   SPACE AGAIN   C CUP   G GROUND (FLY-BY)   F FULL SCREEN   H HIDE THIS   ESC QUIT" % [_which, NAMES[_which]], 15, Color.WHITE, 0)
