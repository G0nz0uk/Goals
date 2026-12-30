class_name StadiumPage
extends RefCounted
## v2 (owner, 18 Dec: "maybe look into some pixel style stadium backgrounds", "i want the stadium menu
## backgrounds look like this ... and day time versions", "make smaller grounds too and amazing skies",
## "make about 20 so there are differnt ones for the clock setting"): optional backgrounds for the modern menus
## (Options > Menu background). The pictures are v2's own drawings
## (tests/make_menu_art.gd draws them into res://art/menu). "stadium" (CLOCK) shows those of the time of day,
## "mix" (ALL) every one; both change to another every CHANGE seconds with a slow fade, in a new order each
## time the game starts. Toned down as they are drawn, more at the top where the titles are, so the text
## stays easy to read. "mix" is the default (owner, 30 Dec). "random" (the default before; owner, 19 Dec: "a different one everytime you play it"): one picture for as
## long as the game is open, not the one it had the time before (LAST).

const TIMES := {
	"morning": ["sunrise", "mountains", "blossom", "noon", "harbour"],
	"afternoon": ["day", "village", "rainbow", "autumn", "storm"],
	"evening": ["dusk", "sunset", "seaside", "town", "snow"],
	"night": ["night", "aurora", "stars", "city", "lights", "fireworks"]}
const PALE := ["sunrise", "mountains", "blossom", "noon", "harbour", "day", "village", "rainbow", "autumn", "snow"]   # toned down more
const CHANGE := 45.0
const FADE := 2.5
const FRONTS := ["seaside", "harbour", "sunrise"]   # those with a front_*.png: the sky's and the sea's moving parts go behind it
const STILL := 23.0             # the moment shown with Moving backgrounds off
const SCALE := 4                # drawn four times the size, so the pixels are sharp whatever the menu's filter
static var _big := {}           # the pictures in use, newest last
static var _seed := randi()
const LAST := "user://menu_picture.txt"
static var _today := ""


static func all() -> Array:
	return TIMES.values().reduce(func(a, b): return a + b, [])


## The time of day for an hour (0-23).
static func time_of_day(hour: int) -> String:
	return "morning" if hour in range(5, 12) else ("afternoon" if hour in range(12, 17) else ("evening" if hour in range(17, 21) else "night"))


## Any picture but the one given.
static func another(last: String) -> String:
	var others := all().filter(func(n): return n != last)
	return others[randi() % others.size()]


## This game's random picture: picked when first wanted, and noted for the next start.
static func today() -> String:
	if _today == "":
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--menu-picture=") and a.get_slice("=", 1) in all():   # screenshots
				_today = a.get_slice("=", 1)
				return _today
		_today = another(FileAccess.get_file_as_string(LAST).strip_edges() if FileAccess.file_exists(LAST) else "")
		var f := FileAccess.open(LAST, FileAccess.WRITE)
		if f:
			f.store_string(_today)
	return _today


## The picture on show for a choice at a moment (seconds), the turn it is and how long it has been up.
static func which(choice: String, now: float, hour: int) -> String:
	if choice == "random":
		return today()
	if choice not in ["stadium", "mix"]:
		return choice if choice in all() else "day"
	var set_: Array = (all() if choice == "mix" else TIMES[time_of_day(hour)]).duplicate()
	var turn := int(now / CHANGE)
	var rng := RandomNumberGenerator.new()
	rng.seed = _seed
	for i in range(set_.size() - 1, 0, -1):
		var k := rng.randi_range(0, i)
		var keep = set_[i]
		set_[i] = set_[k]
		set_[k] = keep
	return set_[turn % set_.size()]


## The pages drawing a picture with things moving on it (StadiumMotion), to be drawn again (tick).
static var _drawn := {}
const TICK := 1.0 / 30.0   # 30 times a second is enough for the pixels


## Called TICK apart while the menus are up (main.gd): the pages that drew a picture draw it again.
static func tick() -> void:
	var ids := _drawn.keys()
	_drawn.clear()
	for id in ids:
		var ci := instance_from_id(id) as CanvasItem
		if ci != null and ci.is_inside_tree():
			ci.queue_redraw()


## Their own option (30 Dec: the owner's Deck had Moving menus off, so every background stood still there), apart from the menus'.
static func moving() -> bool:
	return ModernStyle.can_move() and bool(Settings.get_value("display", "moving_backgrounds"))


static func draw(ci: CanvasItem, size: Vector2, choice: String) -> void:
	if moving():
		_drawn[ci.get_instance_id()] = true
	var now := ModernStyle.clock()
	var hour := int(Time.get_datetime_dict_from_system().hour)
	var name := which(choice, now, hour)
	var since := fmod(now, CHANGE)
	if choice in ["stadium", "mix"] and since < FADE and now > CHANGE and moving():
		_picture(ci, size, which(choice, now - CHANGE, hour), 1.0)
		_picture(ci, size, name, smoothstep(0.0, 1.0, since / FADE))
	else:
		_picture(ci, size, name, 1.0)
		if choice in ["stadium", "mix"] and since > CHANGE - EARLY and moving():
			_prepare(which(choice, now + CHANGE, hour))


## at: the moment to show its moving parts at (tests); else now, or always the same one with Moving backgrounds off.
static func _picture(ci: CanvasItem, size: Vector2, name: String, alpha: float, at := -1.0) -> void:
	var tex := _sharp(name)
	# Fills the window whatever its shape, the sides or the top cut, never stretched.
	var t := tex.get_size()
	var part := size / maxf(size.x / t.x, size.y / t.y)
	var shown := Rect2((t - part) / 2.0, part)
	if at < 0.0:
		at = ModernStyle.clock() if moving() else STILL
	var k := size.x / part.x
	var motion := StadiumMotion.new(ci, name, alpha, _toned(name), at, -(t - part) / 2.0 * k, SCALE * k)
	ci.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), shown, Color(1, 1, 1, alpha))
	motion.behind()
	if name in FRONTS:
		ci.draw_texture_rect_region(_sharp("front_" + name), Rect2(Vector2.ZERO, size), shown, Color(1, 1, 1, alpha))
	motion.before()


## How much a picture was toned down (_sharp), for what moves on it.
static func _toned(name: String) -> float:
	return 1.0 - (0.34 if name in PALE else 0.18)


## The picture toned down and enlarged; the last four used are kept (each is about 6 MB; a slow fade may need two and their fronts).
static func _sharp(name: String) -> Texture2D:
	if _making.has(name):   # wanted before it was done: wait for it
		_finish(name)
	elif not _big.has(name):
		_keep(name, _tone(name, _raw(name)))
	return _big[name]


static func _raw(name: String) -> Image:
	return (load("res://art/menu/%s.png" % name) as Texture2D).get_image()


static func _keep(name: String, img: Image) -> void:
	if _big.size() >= 4:
		_big.erase(_big.keys()[0])
	_big[name] = ImageTexture.create_from_image(img)


static func _tone(name: String, img: Image) -> Image:
	var format := Image.FORMAT_RGBA8 if name.begins_with("front_") else Image.FORMAT_RGB8
	var each := 4 if format == Image.FORMAT_RGBA8 else 3
	img.convert(format)
	var pale := name.trim_prefix("front_") in PALE
	var d := img.get_data()
	var w := img.get_width()
	var h := img.get_height()
	var i := 0
	for y in h:
		var top := maxf(1.0 - y / (h * 0.2), 0.0) * (0.5 if pale else 0.35)
		var keep := (1.0 - (0.34 if pale else 0.18)) * (1.0 - top)
		for x in w:
			for c in 3:
				d[i + c] = int(d[i + c] * keep)
			i += each
	img = Image.create_from_data(w, h, false, format, d)
	img.resize(w * SCALE, h * SCALE, Image.INTERPOLATE_NEAREST)
	return img


## The next picture is made ready on another thread before its turn (30 Dec): made as the fade began, it held the menu up for a moment.
const EARLY := 8.0
static var _making := {}   # name -> {task, img, found}

## One small step each time it's called: start one, or take in one that is done.
static func _prepare(name: String) -> void:
	for n in _making:
		if WorkerThreadPool.is_task_completed(_making[n].task):
			_finish(n)
			return
	for n in [name] + (["front_" + name] if name in FRONTS else []):
		if not _big.has(n) and not _making.has(n):
			var job := {"img": _raw(n), "found": {}}
			job.task = WorkerThreadPool.add_task(func():
				if not String(n).begins_with("front_"):
					job.found = StadiumMotion.look(n, job.img.duplicate())
				job.img = _tone(n, job.img))
			_making[n] = job
			return


static func _finish(name: String) -> void:
	var job: Dictionary = _making[name]
	WorkerThreadPool.wait_for_task_completion(job.task)
	_making.erase(name)
	if not job.found.is_empty():
		StadiumMotion.found(name, job.found)
	_keep(name, job.img)
