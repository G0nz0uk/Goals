class_name StadiumMotion
extends RefCounted
## v2 (owner, 21 Dec: "the menu backgrounds are great, make them a little animated in areas"): what moves on the menu pictures
## (StadiumPage), drawn over them in their own pixels: stars twinkling and now and then one shooting, clouds drifting, rain and
## lightning, snow, fireworks going up, the aurora shimmering, birds, camera flashes in the crowd at the big grounds, the sea
## glittering, the lighthouse's lamp, smoke from the chimneys, the city's windows and masts. Where things are comes from the
## pictures themselves (stars, masts, windows) or from tests/make_menu_art.gd, which drew them. Only with Options > Menu
## animation on (ModernStyle.animated). Speeds, numbers and colours are v2's.

const W := 480
const H := 270
const DARK := ["dusk", "night", "aurora", "fireworks", "seaside", "town", "lights", "stars", "city", "storm"]
const BIG := ["dusk", "day", "night", "aurora", "storm", "fireworks", "sunset", "noon"]
const LOW := ["night", "sunset", "noon"]   # the view from the grass (the bowl's rim lower)
## Scenes with clouds in their sky, and the clouds' colours (as make_menu_art.gd's SCENES).
const CLOUDS := {"dusk": [0x3c3470, 0x50428a, 0xd0648c], "day": [0xc4dcf0, 0xf0f8ff, 0xffffff], "night": [0x7a4aa4, 0x8e54ac, 0xb468b4],
	"storm": [0x20242f, 0x2c323f, 0x566072], "sunset": [0xa84468, 0xe0605c, 0xffc070], "village": [0xc4dcf0, 0xf0f8ff, 0xffffff],
	"town": [0x383c64, 0x4c4c74, 0xb87878], "rainbow": [0x788c9c, 0xa8bcc8, 0xe8f0f4], "blossom": [0xc4dcf0, 0xf0f8ff, 0xffffff],
	"autumn": [0xa8a8b0, 0xd4ccc8, 0xf8ecd8], "noon": [0xd4e8f8, 0xf4faff, 0xffffff]}
const BIRDS := ["blossom", "autumn", "harbour", "village", "rainbow", "sunrise", "mountains"]
const SUNS := {"sunset": [240, 92, 24], "seaside": [330, 140, 19], "sunrise": [96, 122, 17], "harbour": [330, 60, 14]}
const CHIMNEYS := [[58, 58], [84, 46], [372, 62], [430, 44]]   # town: x, height (make_menu_art.gd)

static var _found := {}   # picture -> what was found in it


## Draws the moving parts of picture `name` on ci: origin, where its top-left pixel is on the screen; pixel, the size of one.
static func draw(ci: CanvasItem, name: String, alpha: float, origin: Vector2, pixel: float) -> void:
	var t := ModernStyle.clock()
	var d := _find(name)
	var px := func(x: float, y: float, c: Color, w := 1.0, h := 1.0) -> void:
		ci.draw_rect(Rect2(origin + Vector2(floorf(x), floorf(y)) * pixel, Vector2(w, h) * pixel), Color(c, c.a * alpha))
	_sun(name, t, px)
	_twinkle(d, t, px)
	if name in DARK and name != "storm":
		_shooting(t, px)
	if CLOUDS.has(name):
		_clouds(name, t, px)
	match name:
		"aurora", "lights": _aurora(t, px)
		"fireworks": _fireworks(t, px)
		"storm": _storm(ci, t, px, origin, pixel, alpha)
		"snow": _snow(t, px)
		"seaside", "harbour": _sea(name, t, px)
		"town": _smoke(t, px)
		"city": _city(d, t, px)
	if name in BIRDS:
		_birds(name, t, px)
	if name in BIG:
		_flashes(name, t, px)


static func _h(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 15)


static func _c(v: int, a := 1.0) -> Color:
	return Color(Color.hex(v << 8 | 0xff), a)


## Stars (a point brighter than the sky round it), the city's masts' red lights and its lit windows, found once per picture.
static func _find(name: String) -> Dictionary:
	if _found.has(name):
		return _found[name]
	var img: Image = (load("res://art/menu/%s.png" % name) as Texture2D).get_image()
	img.convert(Image.FORMAT_RGB8)
	var stars := []
	var masts := []
	var windows := []
	if name in DARK:
		for y in range(1, 104):
			for x in range(1, W - 1):
				var c := img.get_pixel(x, y)
				var round := (img.get_pixel(x - 1, y).get_luminance() + img.get_pixel(x + 1, y).get_luminance() + img.get_pixel(x, y - 1).get_luminance() + img.get_pixel(x, y + 1).get_luminance()) / 4.0
				if c.get_luminance() > round + 0.22 and c.get_luminance() > 0.5:
					stars.append([x, y, img.get_pixel(x, y + 1)])
	if name == "city":
		for y in range(60, 172):
			for x in W:
				var c := img.get_pixel(x, y).to_rgba32() >> 8
				if c == 0xff5050:
					masts.append(Vector2(x, y))
				elif c in [0xffe090, 0xfff4d0, 0x90c8f8] and _h(x, y) % 6 == 0:
					windows.append([x, y, img.get_pixel(x - 1, y), img.get_pixel(x - 1, y + 1)])
	_found[name] = {"stars": stars, "masts": masts, "windows": windows}
	return _found[name]


## A third of the stars dim and come back, each at its own pace; a few flash a little cross now and then.
static func _twinkle(d: Dictionary, t: float, px: Callable) -> void:
	var stars: Array = d.stars
	for i in stars.size():
		if i % 3 != 0:
			continue
		var s: Array = stars[i]
		var rate := 0.6 + (_h(i, 5) % 100) / 60.0
		var dim := 0.5 + 0.5 * sin(t * rate + _h(i, 6) % 628 / 100.0)
		px.call(s[0], s[1], Color(s[2], dim * 0.85))
		if i % 15 == 0 and dim < 0.04:
			for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				px.call(s[0] + o.x, s[1] + o.y, Color(1, 1, 1, 0.5))


## Every 11 seconds or so a shooting star crosses part of the sky in under a second.
static func _shooting(t: float, px: Callable) -> void:
	var every := 11.0
	var n := int(t / every)
	var f := (t - n * every) / 0.7
	if f > 1.0:
		return
	var from := Vector2(60 + _h(n, 1) % 300, 8 + _h(n, 2) % 40)
	var way := Vector2(1.0 if _h(n, 3) % 2 else -1.0, 0.35)
	for k in 14:
		var p := from + way * (f * 90.0 - k * 1.5)
		px.call(p.x, p.y, Color(1, 1, 1, (1.0 - k / 14.0) * (1.0 - f * 0.6)))


## Three flat clouds (the low view's kind) going slowly across the top of the sky and round again.
static func _clouds(name: String, t: float, px: Callable) -> void:
	var cl: Array = CLOUDS[name]
	for i in 3:
		var wide := 14 + _h(i, 41) % 16
		var speed := 1.2 + (_h(i, 42) % 10) * 0.25
		var x := fposmod(_h(i, 43) % (W + 120) + t * speed, W + 120.0) - 60.0
		var y := 10 + i * 13 + _h(i, 44) % 8
		for row in 4:
			var half := wide - (3 - row) * (3 + _h(i, row) % 5)
			px.call(x - half, y + row, _c(cl[2] if row == 0 else (cl[1] if row < 3 else cl[0]), 0.9), half * 2 + 1, 1)


static func _sun(name: String, t: float, px: Callable) -> void:
	if not SUNS.has(name):
		return
	var s: Array = SUNS[name]
	var glow := 0.06 + 0.04 * sin(t * 0.8)
	for r in range(int(s[2]) + 2, int(s[2]) + 14, 3):
		for a in 24:
			var p := Vector2(s[0], s[1]) + Vector2.from_angle(a * TAU / 24.0 + t * 0.05) * r
			px.call(p.x, p.y, Color(1, 0.97, 0.85, glow * (1.0 - (r - s[2]) / 14.0)), 2, 2)


## Light moving along the curtains.
static func _aurora(t: float, px: Callable) -> void:
	for x in range(0, W, 3):
		var a := pow(0.5 + 0.5 * sin(x * 0.035 - t * 0.6), 3.0) * 0.16
		if a < 0.01:
			continue
		var foot := 112.0 - 27.0 + sin(x * 0.021 + 2.1) * 13.0
		px.call(x, foot - 50, Color(0.4, 1.0, 0.7, a), 3, 50)


## A rocket goes up every couple of seconds and bursts: a ring of sparks spreading, falling a little and fading.
static func _fireworks(t: float, px: Callable) -> void:
	var cols := [0xf85870, 0xf8d860, 0x58d0f8, 0xa878f8, 0x68f088, 0xf8a050]
	for back in 3:
		var n := int(t / 1.7) - back
		var f := t / 1.7 - int(t / 1.7) + back
		var at := Vector2(50 + _h(n, 21) % 380, 22 + _h(n, 22) % 60)
		var c := _c(cols[_h(n, 23) % cols.size()])
		if f < 0.45:   # going up
			var p := at + Vector2(0, (1.0 - f / 0.45) * 70.0)
			px.call(p.x, p.y, Color(1, 0.9, 0.7, 0.9))
			continue
		var g := (f - 0.45) / 2.2
		if g > 1.0:
			continue
		var r := 4.0 + 26.0 * sqrt(g)
		for a in 18:
			var p := at + Vector2.from_angle(a * TAU / 18.0) * r + Vector2(0, g * g * 14.0)
			px.call(p.x, p.y, Color(c.lerp(Color.WHITE, 0.4 * (1.0 - g)), 1.0 - g))


static func _storm(ci: CanvasItem, t: float, px: Callable, origin: Vector2, pixel: float, alpha: float) -> void:
	for i in 140:
		var x := _h(i, 61) % (W + 40)
		var y := fposmod(_h(i, 62) % H + t * (150.0 + _h(i, 63) % 60), H + 10.0)
		for k in 4:
			px.call(x - (y + k) / 3.0 + 40, y + k, _c(0xc8d4e8, 0.35))
	# Lightning: a flash, again a moment later, every 8 to 13 seconds.
	var n := int(t / 10.0)
	var at := 10.0 * n + (_h(n, 64) % 300) / 100.0
	var since := t - at
	var flash := 0.0
	if since >= 0.0 and since < 0.5:
		flash = maxf(0.22 * (1.0 - since / 0.12), 0.0) + (0.16 * (1.0 - (since - 0.25) / 0.15) if since > 0.25 and since < 0.4 else 0.0)
	if flash > 0.0:
		ci.draw_rect(Rect2(origin, Vector2(W, H) * pixel), Color(0.85, 0.9, 1.0, flash * alpha))


static func _snow(t: float, px: Callable) -> void:
	for i in 180:
		var speed := 9.0 + _h(i, 71) % 14
		var y := fposmod(_h(i, 72) % H + t * speed, H + 4.0) - 2.0
		var x := fposmod(_h(i, 73) % W + sin(t * 0.7 + i) * 3.0 + t * 2.0, float(W))
		px.call(x, y, Color(1, 1, 1, 0.85), 2 if i % 9 == 0 else 1, 2 if i % 9 == 0 else 1)


## Glints on the water either side of the stand (seaside, harbour), and the lighthouse's lamp (seaside).
static func _sea(name: String, t: float, px: Callable) -> void:
	for i in 40:
		var n := int(t * 2.0 + i * 0.37)
		var x := _h(n, i) % 280
		x = x if x < 140 else x + 200
		var y := 153 + _h(i, n + 1) % 16
		var f := fposmod(t * 2.0 + i * 0.37, 1.0)
		px.call(x, y, Color(1, 0.95, 0.8, 0.7 * sin(f * PI)), 2, 1)
	if name == "seaside":
		px.call(49, 93, Color(1, 0.95, 0.7, 0.35 + 0.35 * sin(t * 2.2)), 8, 7)


## Puffs of smoke rising from the factory chimneys and drifting off with the wind.
static func _smoke(t: float, px: Callable) -> void:
	for c in CHIMNEYS:
		for k in 8:
			var f := fposmod(t * 0.12 + k / 8.0, 1.0)
			var at := Vector2(c[0] + 4 + f * 52.0, 160 - c[1] - f * 34.0 + sin(f * 6.0 + c[0]) * 3.0)
			var r := 2 + int(f * 7)
			px.call(at.x - r, at.y - r / 2.0, Color(0.36, 0.3, 0.38, 0.28 * (1.0 - f)), r * 2, r)


## Masts' lights blink; windows go dark and light again here and there.
static func _city(d: Dictionary, t: float, px: Callable) -> void:
	var on := fposmod(t, 1.6) < 0.8
	for m in d.masts:
		if not on:
			px.call(m.x, m.y, Color(0.25, 0.1, 0.15, 0.9))
	var windows: Array = d.windows
	for i in windows.size():
		var w: Array = windows[i]
		var n := int(t / 6.0 + (_h(i, 81) % 100) / 100.0)
		if _h(i, n) % 7 == 0:
			px.call(w[0], w[1], w[2])
			px.call(w[0], w[1] + 1, w[3])


## A few birds crossing, their wings going.
static func _birds(name: String, t: float, px: Callable) -> void:
	var dark := _c(0x30384c, 0.9)
	var lap := 46.0
	var n := int(t / lap)
	var f := t / lap - n
	var high := 30 + _h(n, hash(name) & 0xff) % 40
	var way := 1.0 if _h(n, 92) % 2 else -1.0
	for i in 5:
		var x := (-30.0 + f * (W + 60.0)) if way > 0 else (W + 30.0 - f * (W + 60.0))
		x -= way * (i * 9 + _h(i, 93) % 5)
		var y := high + absf(i - 2) * 4 + sin(t * 1.3 + i) * 1.5
		var up := int(t * 6.0 + i) % 2 == 0
		for k in 4:
			var dy: int = [0, 1, 1, 0][k] if up else 0
			px.call(x - k, y - dy, dark)
			px.call(x + k, y - dy, dark)


## Cameras flashing in the crowd round the big grounds, more at night.
static func _flashes(name: String, t: float, px: Callable) -> void:
	var low := name in LOW
	var many := 8 if name in DARK else 3
	var n := int(t * 10.0)
	for k in many:
		if _h(n, k + 100) % 4 != 0:
			continue
		var x := _h(n, k + 200) % W
		var side := absf(x - 240.0) / 240.0
		var rim := (112.0 - 40.0 * side * side) if low else (124.0 - 46.0 * side * side)
		var y := rim + 8 + _h(n, k + 300) % int((200.0 if low else 186.0) - rim - 14)
		px.call(x, y, Color(1, 1, 1, 0.9))
		px.call(x - 1, y, Color(1, 1, 1, 0.3))
		px.call(x + 1, y, Color(1, 1, 1, 0.3))
