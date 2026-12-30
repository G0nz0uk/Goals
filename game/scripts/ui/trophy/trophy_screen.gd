class_name TrophyScreen
extends Control
## v2 (the owner, 27 Dec: "when i won the world cup and euros it would be fun see the team lift the trophy"): the scene (pitch.gd) after a
## tournament's final that the player's nation won, with the crowd. Fire, ENTER, ESC, SPACE or a click ends it. Option match/trophy_scene.

signal done

const Cast = preload("res://scripts/ui/trophy/cast.gd")
const Stats = preload("res://scripts/ui/trophy/stats.gd")
const SQUAD := 26
const TITLES := {"world": "WORLD CHAMPIONS", "euro": "CHAMPIONS OF EUROPE", "africa": "CHAMPIONS OF AFRICA", "nations": "NATIONS SERIES WINNERS"}
const NO_SKIP := 0.6          # seconds: the press that left the match screen isn't one to end this

var tournament: Tournament    # or:
var show := {}                # {squad, beaten (Casts), cards, road, kind (the cup's shape), title} (C26Trophies.scene)
var _scene: Node2D
var _roar: AudioStreamPlayer
var _roared := false
var _over := false


static func won(t: Tournament) -> bool:
	return t != null and TITLES.has(t.kind) and t.completed() and t.champion() >= 0 and bool(t.teams[t.champion()].human)


## What the scene shows for a finished tournament: [the squad, the beaten finalists, the figures, the way to the final].
static func made(t: Tournament) -> Array:
	var squad = Cast.new()
	var beaten = Cast.new()
	squad.setup(String(t.teams[t.champion()].spec), SQUAD)
	beaten.setup(Stats.beaten(t))
	return [squad, beaten, Stats.cards(t).map(func(c): return c + [Stats.face(t, c[1], c[3]) if c[3] != "" else null]), "      ".join(Stats.road(t))]


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	if show.is_empty():
		var m := made(tournament)
		show = {"squad": m[0], "beaten": m[1], "cards": m[2], "road": m[3], "kind": "world" if tournament.kind == "world" else "euros", "title": TITLES[tournament.kind]}
	if show.squad.men.is_empty():
		_end.call_deferred()
		return
	_scene = load("res://scripts/ui/trophy/pitch.gd").new()
	_scene.cast = show.squad
	_scene.losers = show.beaten
	_scene.cards = show.cards
	_scene.road = show.road
	_scene.kind = show.kind
	_scene.cup = show.title
	add_child(_scene)
	var noise := _player("res://audio/crowd_new/bed_big_long_1.ogg", -10.0)
	noise.play()
	_roar = _player("res://audio/crowd_new/goal_big_1.ogg", 0.0)


func _player(path: String, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = load(path)
	p.volume_db = db
	add_child(p)
	return p


func _process(delta: float) -> void:
	if _scene == null or _over:
		return
	_scene.t += minf(delta, 0.1)      # not a jump after the page was made
	_scene.queue_redraw()
	if not _roared and _scene.t >= _scene.lift_at():
		_roared = true
		_roar.play()
	if _scene.t > _scene.length():
		_end()


func _input(e: InputEvent) -> void:
	if _scene == null or _scene.t < NO_SKIP or not e.is_pressed() or e.is_echo():
		return
	if e is InputEventJoypadButton or e is InputEventMouseButton or (e is InputEventKey and e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]) or e.is_action("ui_accept"):
		get_viewport().set_input_as_handled()
		_end()


func _end() -> void:
	if not _over:
		_over = true
		done.emit()
