class_name StadiumPage
extends RefCounted
## v2 (owner, 18 Dec: "maybe look into some pixel style stadium backgrounds", "i want the stadium menu
## backgrounds look like this ... and day time versions", "make smaller grounds too and amazing skies",
## "make about 20 so there are differnt ones for the clock setting"): optional backgrounds for the modern menus
## (Options > Menu background). The pictures are v2's own drawings
## (tests/make_menu_art.gd draws them into res://art/menu). "stadium" (CLOCK) shows those of the time of day,
## "mix" (ALL) every one; both change to another every CHANGE seconds with a slow fade, in a new order each
## time the game starts. Toned down as they are drawn, more at the top where the titles are, so the text
## stays easy to read. "random" (the default; owner, 19 Dec: "a different one everytime you play it"): one picture for as
## long as the game is open, not the one it had the time before (LAST).

const TIMES := {
	"morning": ["sunrise", "mountains", "blossom", "noon", "harbour"],
	"afternoon": ["day", "village", "rainbow", "autumn", "storm"],
	"evening": ["dusk", "sunset", "seaside", "town", "snow"],
	"night": ["night", "aurora", "stars", "city", "lights", "fireworks"]}
const PALE := ["sunrise", "mountains", "blossom", "noon", "harbour", "day", "village", "rainbow", "autumn", "snow"]   # toned down more
const CHANGE := 45.0
const FADE := 2.5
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


static func draw(ci: CanvasItem, size: Vector2, choice: String) -> void:
	if ModernStyle.animated():
		_drawn[ci.get_instance_id()] = true
	var now := ModernStyle.clock()
	var hour := int(Time.get_datetime_dict_from_system().hour)
	var name := which(choice, now, hour)
	var since := fmod(now, CHANGE)
	if choice in ["stadium", "mix"] and since < FADE and now > CHANGE and ModernStyle.animated():
		_picture(ci, size, which(choice, now - CHANGE, hour), 1.0)
		_picture(ci, size, name, smoothstep(0.0, 1.0, since / FADE))
	else:
		_picture(ci, size, name, 1.0)


static func _picture(ci: CanvasItem, size: Vector2, name: String, alpha: float) -> void:
	var tex := _sharp(name)
	# Fills the window whatever its shape, the sides or the top cut, never stretched.
	var t := tex.get_size()
	var part := size / maxf(size.x / t.x, size.y / t.y)
	ci.draw_texture_rect_region(tex, Rect2(Vector2.ZERO, size), Rect2((t - part) / 2.0, part), Color(1, 1, 1, alpha))
	if ModernStyle.animated():
		var k := size.x / part.x
		StadiumMotion.draw(ci, name, alpha * _toned(name), -(t - part) / 2.0 * k, SCALE * k)


## How much a picture was toned down (_sharp), for what moves on it.
static func _toned(name: String) -> float:
	return 1.0 - (0.34 if name in PALE else 0.18)


## The picture toned down and enlarged; the last three used are kept (each is about 6 MB).
static func _sharp(name: String) -> Texture2D:
	if not _big.has(name):
		if _big.size() >= 3:
			_big.erase(_big.keys()[0])
		var img: Image = (load("res://art/menu/%s.png" % name) as Texture2D).get_image()
		img.convert(Image.FORMAT_RGB8)
		var pale := name in PALE
		var d := img.get_data()
		var w := img.get_width()
		var h := img.get_height()
		var i := 0
		for y in h:
			var top := maxf(1.0 - y / (h * 0.2), 0.0) * (0.5 if pale else 0.35)
			var keep := (1.0 - (0.34 if pale else 0.18)) * (1.0 - top)
			for x in w * 3:
				d[i] = int(d[i] * keep)
				i += 1
		img = Image.create_from_data(w, h, false, Image.FORMAT_RGB8, d)
		img.resize(w * SCALE, h * SCALE, Image.INTERPOLATE_NEAREST)
		_big[name] = ImageTexture.create_from_image(img)
	return _big[name]
