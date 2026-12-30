class_name StadiumMotion
extends RefCounted
## v2 (owner, 21 Dec: "the menu backgrounds are great, make them a little animated in areas"): what moves on the menu pictures
## (StadiumPage), drawn over them in their own pixels, at one moment (t): stars twinkling and now and then one shooting, clouds drifting, rain and
## lightning, snow, fireworks going up, the aurora shimmering, birds, camera flashes in the crowd at the big grounds, the sea
## glittering, the lighthouse's lamp, smoke from the chimneys, the city's windows and masts. Where things are comes from the
## pictures themselves (stars, masts, windows) or from tests/make_menu_art.gd, which drew them. Only with Options > Moving
## backgrounds on (StadiumPage.moving); off, the picture stands still at one moment. Speeds, numbers and colours are v2's.
## Since 30 Dec (the owner: "this one does nothing, the boat isn't even moving or sea") nothing that ought to move is in the pictures: a
## match goes on in all but those from the grass, the sea has waves and boats, the lighthouse's beam goes round, and balloons, smoke, petals and leaves drift.

const W := 480
const H := 270
const DARK := ["dusk", "night", "aurora", "fireworks", "seaside", "town", "lights", "stars", "city", "storm"]
const BIG := ["dusk", "day", "night", "aurora", "storm", "fireworks", "sunset", "noon"]
const LOW := ["night", "sunset", "noon", "fireworks"]   # the view from the grass (the bowl's rim lower)
## Scenes with clouds in their sky, and the clouds' colours (as make_menu_art.gd's SCENES).
const CLOUDS := {"dusk": [0x3c3470, 0x50428a, 0xd0648c], "day": [0xc4dcf0, 0xf0f8ff, 0xffffff], "night": [0x7a4aa4, 0x8e54ac, 0xb468b4],
	"storm": [0x20242f, 0x2c323f, 0x566072], "sunset": [0xa84468, 0xe0605c, 0xffc070], "village": [0xc4dcf0, 0xf0f8ff, 0xffffff],
	"town": [0x383c64, 0x4c4c74, 0xb87878], "rainbow": [0x788c9c, 0xa8bcc8, 0xe8f0f4], "blossom": [0xc4dcf0, 0xf0f8ff, 0xffffff],
	"autumn": [0xa8a8b0, 0xd4ccc8, 0xf8ecd8], "noon": [0xd4e8f8, 0xf4faff, 0xffffff]}
const BIRDS := ["blossom", "autumn", "harbour", "village", "rainbow", "sunrise", "mountains"]
const SUNS := {"sunset": [240, 92, 24], "seaside": [330, 140, 19], "sunrise": [96, 122, 17], "harbour": [330, 60, 14]}
const FLAKES := {"blossom": [0xf8b8d0, 0xfcd8e4], "autumn": [0xe08030, 0xc84828, 0xe8b038]}   # petals and leaves in the wind
## Where smoke comes out: x, y, how thick (make_menu_art.gd's houses and factories).
const SMOKE := {"town": [[62, 102, 1.0], [88, 114, 1.0], [376, 98, 1.0], [434, 116, 1.0]], "mountains": [[77, 143, 0.6], [435, 143, 0.6]], "stars": [[77, 143, 0.6], [435, 143, 0.6]],
	"snow": [[93, 147, 0.6]], "lights": [[93, 147, 0.6]], "autumn": [[93, 147, 0.6]]}
const SEAS := {"seaside": [0x7c5480, 0xffd890], "harbour": [0x58a8dc, 0xc8ecfc]}   # the waves, and the sun on them
const STRIPS := {"seaside": [0x84407c, 0xd05c78, 0xffac70], "sunrise": [0xe8b4b4, 0xf8d0b0, 0xfff0d0]}   # long thin clouds
const BALLOONS := [[96, 48, 13, 0xe04840, 0xf8e8d0], [392, 34, 10, 0x3c78d8, 0xf8d850], [150, 78, 7, 0xf09030, 0xd84890]]
const SKIN := 0xc89070

static var _found := {}   # picture -> what was found in it
static var counted = null   # tests: an array here is given everything drawn

var ci: CanvasItem
var name: String
var t: float
var origin: Vector2     # where the picture's top-left pixel is on the screen
var pixel: float        # the size of one
var fade: float
var toned: float


func _init(on: CanvasItem, picture: String, alpha: float, tone: float, at: float, from: Vector2, size: float) -> void:
	ci = on
	name = picture
	fade = alpha
	toned = tone
	t = at
	origin = from
	pixel = size


## Light, or something seen through: laid over the picture.
func px(x: float, y: float, c: Color, w := 1.0, h := 1.0) -> void:
	_rect(x, y, w, h, Color(c, c.a * fade * toned))


## A solid thing in the scene: toned down just as the picture is (StadiumPage._sharp).
func solid(x: float, y: float, c: Color, w := 1.0, h := 1.0) -> void:
	var keep := toned * (1.0 - maxf(1.0 - y / (H * 0.2), 0.0) * (0.5 if name in StadiumPage.PALE else 0.35))
	_rect(x, y, w, h, Color(c.r * keep, c.g * keep, c.b * keep, c.a * fade))


func _rect(x: float, y: float, w: float, h: float, c: Color) -> void:
	var r := Rect2(floorf(x), floorf(y), w, h)
	if counted != null:
		counted.append([r, c])
		return
	ci.draw_rect(Rect2(origin + r.position * pixel, r.size * pixel), c)


## What is in the sky and on the sea: behind the picture's front, where it has one.
func behind() -> void:
	var d := _find(name)
	_sun()
	_twinkle(d)
	if name in DARK and name != "storm":
		_shooting()
	if CLOUDS.has(name):
		_clouds()
	if STRIPS.has(name):
		_strips()
	match name:
		"aurora", "lights": _aurora()
		"fireworks": _fireworks()
		"village": _balloons()
		"city", "day", "noon": _plane()
	if SEAS.has(name):
		_sea()
		_boats()
	if name in BIRDS:
		_birds()


## The rest, before everything.
func before() -> void:
	var d := _find(name)
	if SMOKE.has(name):
		_smoke()
	_crowd(d.fans)
	if name == "city":
		_city(d)
	if name == "seaside":
		_beam()
	if not name in LOW:   # (from the grass there was a pair running about: "they look silly", the owner, 30 Dec)
		_match(d.front)
	if name in BIG:
		_flashes()
	match name:
		"storm": _storm()
		"snow": _snow()
	if FLAKES.has(name):
		_flakes()


static func _h(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 15)


static func _c(v: int, a := 1.0) -> Color:
	return Color(Color.hex(v << 8 | 0xff), a)


## Stars (a point brighter than the sky round it), the city's masts' red lights and its lit windows, found once per picture.
static func _find(name: String) -> Dictionary:
	if not _found.has(name):
		_found[name] = look(name, (load("res://art/menu/%s.png" % name) as Texture2D).get_image())
	return _found[name]


## What look() found, on another thread (StadiumPage._prepare).
static func found(name: String, what: Dictionary) -> void:
	_found[name] = what


static func look(name: String, img: Image) -> Dictionary:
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
	return {"stars": stars, "masts": masts, "windows": windows, "fans": _fans(name, img), "front": img.get_pixel(0, H - 1)}


## Some of the crowd: where, and the colours of a head and what is under it. In the bowl, or in the small ground's stand and along its rail.
static func _fans(name: String, img: Image) -> Array:
	var out := []
	if name in BIG:
		for i in 1400:
			var x := _h(i, 211) % W
			var side := absf(x - 240.0) / 240.0
			var rim := (112.0 - 40.0 * side * side) if name in LOW else (124.0 - 46.0 * side * side)
			var y := int(rim) + 10 + _h(i, 212) % int((192.0 if name in LOW else 186.0) - rim - 14)
			if img.get_pixel(x, y).get_luminance() > 0.4 and out.size() < 260:
				out.append([x, y, img.get_pixel(x, y), img.get_pixel(x, y + 1)])
	else:
		for y in [163, 168, 173, 178]:
			for x in range(150, 330, 3):
				var c := img.get_pixel(x, y)
				if c.get_luminance() > 0.28 and _h(x, y) % 2:
					out.append([x, y, c, img.get_pixel(x, y + 1)])
	return out


## They bob up and down, more of them at some moments than others.
func _crowd(fans: Array) -> void:
	var keen := 0.45 + 0.35 * sin(t * 0.5)
	for i in fans.size():
		var f: Array = fans[i]
		if (_h(i, 213) % 100) / 100.0 < keen and sin(t * (4.0 + _h(i, 214) % 40 / 10.0) + i) > 0.0:
			solid(f[0], f[1] - 1, f[2])
			solid(f[0], f[1], f[3])


## An aeroplane high up, its lights blinking.
func _plane() -> void:
	var x := floorf(fposmod(200.0 + t * 9.0, W + 160.0) - 80.0)
	var y := 26.0
	var dark := name in DARK
	var body := _c(0x8088a8 if dark else 0xf4f8fc)
	solid(x, y, body, 9)
	solid(x, y - 1, body)
	solid(x + 3, y + 1, body.darkened(0.2), 3)
	if fposmod(t, 1.2) < 0.25:
		px(x + 8, y, Color(1, 1, 1))
		px(x, y - 1, Color(1, 0.3, 0.3))
	if not dark:   # its trail
		px(x - 46, y, Color(1, 1, 1, 0.22), 46)
		px(x - 26, y, Color(1, 1, 1, 0.25), 26)


## A third of the stars dim and come back, each at its own pace; a few flash a little cross now and then.
func _twinkle(d: Dictionary) -> void:
	var stars: Array = d.stars
	for i in stars.size():
		if i % 3 != 0:
			continue
		var s: Array = stars[i]
		var rate := 0.6 + (_h(i, 5) % 100) / 60.0
		var dim := 0.5 + 0.5 * sin(t * rate + _h(i, 6) % 628 / 100.0)
		px(s[0], s[1], Color(s[2], dim * 0.85))
		if i % 15 == 0 and dim < 0.04:
			for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
				px(s[0] + o.x, s[1] + o.y, Color(1, 1, 1, 0.5))


## Every 11 seconds or so a shooting star crosses part of the sky in under a second.
func _shooting() -> void:
	var every := 11.0
	var n := int(t / every)
	var f := (t - n * every) / 0.7
	if f > 1.0:
		return
	var from := Vector2(60 + _h(n, 1) % 300, 8 + _h(n, 2) % 40)
	var way := Vector2(1.0 if _h(n, 3) % 2 else -1.0, 0.35)
	for k in 14:
		var p := from + way * (f * 90.0 - k * 1.5)
		px(p.x, p.y, Color(1, 1, 1, (1.0 - k / 14.0) * (1.0 - f * 0.6)))


## Three flat clouds (the low view's kind) going slowly across the top of the sky and round again.
func _clouds() -> void:
	var cl: Array = CLOUDS[name]
	for i in 3:
		var wide := 14 + _h(i, 41) % 16
		var speed := 1.2 + (_h(i, 42) % 10) * 0.25
		var x := fposmod(_h(i, 43) % (W + 120) + t * speed, W + 120.0) - 60.0
		var y := 10 + i * 13 + _h(i, 44) % 8
		for row in 4:
			var half := wide - (3 - row) * (3 + _h(i, row) % 5)
			px(x - half, y + row, _c(cl[2] if row == 0 else (cl[1] if row < 3 else cl[0]), 0.9), half * 2 + 1, 1)


func _sun() -> void:
	if not SUNS.has(name):
		return
	var s: Array = SUNS[name]
	var glow := 0.06 + 0.04 * sin(t * 0.8)
	for r in range(int(s[2]) + 2, int(s[2]) + 14, 3):
		for a in 24:
			var p := Vector2(s[0], s[1]) + Vector2.from_angle(a * TAU / 24.0 + t * 0.05) * r
			px(p.x, p.y, Color(1, 0.97, 0.85, glow * (1.0 - (r - s[2]) / 14.0)), 2, 2)


## Light moving along the curtains.
func _aurora() -> void:
	for x in range(0, W, 3):
		var a := pow(0.5 + 0.5 * sin(x * 0.035 - t * 0.6), 3.0) * 0.16
		if a < 0.01:
			continue
		var foot := 112.0 - 27.0 + sin(x * 0.021 + 2.1) * 13.0
		px(x, foot - 50, Color(0.4, 1.0, 0.7, a), 3, 50)


## A rocket goes up every couple of seconds and bursts: a ring of sparks spreading, falling a little and fading.
func _fireworks() -> void:
	var cols := [0xf85870, 0xf8d860, 0x58d0f8, 0xa878f8, 0x68f088, 0xf8a050]
	for back in 5:
		var n := int(t / 0.9) - back
		var f := t / 0.9 - int(t / 0.9) + back
		var at := Vector2(50 + _h(n, 21) % 380, 22 + _h(n, 22) % 60)
		var c := _c(cols[_h(n, 23) % cols.size()])
		if f < 0.45:   # going up
			var p := at + Vector2(0, (1.0 - f / 0.45) * 70.0)
			px(p.x, p.y, Color(1, 0.9, 0.7, 0.9))
			continue
		var g := (f - 0.45) / 3.6
		if g > 1.0:
			continue
		var r := 4.0 + 26.0 * sqrt(g)
		if g < 0.5:   # the sky lit round it
			for ring in [12, 20, 28]:
				for dy in range(-ring, ring + 1, 2):
					var half := floorf(sqrt(float(ring * ring - dy * dy)))
					px(at.x - half, at.y + dy, Color(c, 0.07 * (1.0 - g * 2.0)), half * 2 + 1, 2)
		for a in 22:
			var out := Vector2.from_angle(a * TAU / 22.0)
			for k in 4:   # a spark and its tail
				var far := r * (1.0 - k * 0.13) * (1.0 if a % 2 else 0.62)
				var p := at + out * far + Vector2(0, g * g * 14.0)
				px(p.x, p.y, Color(c.lerp(Color.WHITE, 0.6 * (1.0 - g) if k == 0 else 0.0), (1.0 - g) * (1.0 - k * 0.24)), 2 if k == 0 and g < 0.6 else 1)


func _storm() -> void:
	for i in 220:
		var x := _h(i, 61) % (W + 40)
		var y := fposmod(_h(i, 62) % H + t * (150.0 + _h(i, 63) % 60), H + 10.0)
		for k in 4:
			px(x - (y + k) / 3.0 + 40, y + k, _c(0xc8d4e8, 0.35))
	# Lightning: a flash, again a moment later, every 8 to 13 seconds.
	var n := int(t / 10.0)
	var at := 10.0 * n + (_h(n, 64) % 300) / 100.0
	var since := t - at
	var flash := 0.0
	if since >= 0.0 and since < 0.5:
		flash = maxf(0.22 * (1.0 - since / 0.12), 0.0) + (0.16 * (1.0 - (since - 0.25) / 0.15) if since > 0.25 and since < 0.4 else 0.0)
	if flash > 0.0:
		px(0, 0, Color(0.85, 0.9, 1.0, flash), W, H)
		_bolt(110.0 + _h(n, 65) % 260, n)


func _snow() -> void:
	for i in 280:
		var speed := 9.0 + _h(i, 71) % 14
		var y := fposmod(_h(i, 72) % H + t * speed, H + 4.0) - 2.0
		var x := fposmod(_h(i, 73) % W + sin(t * 0.7 + i) * 3.0 + t * 2.0, float(W))
		px(x, y, Color(1, 1, 1, 0.85), 2 if i % 9 == 0 else 1, 2 if i % 9 == 0 else 1)


## The sea, all of it moving: rows of short waves, each at its own pace, the nearer the quicker; bright under the sun, and glinting.
func _sea() -> void:
	var wave := _c(SEAS[name][0])
	var bright := _c(SEAS[name][1])
	var sun := float(SUNS[name][0])
	for row in 21:
		var y := 151 + row
		var way := 1.0 if row % 3 else -1.0
		var slip := t * way * (1.5 + row * 0.22 + _h(row, 201) % 10 * 0.12)
		var first := int(floorf(-slip / 7.0))
		for k in range(first, first + W / 7 + 2):
			var x := k * 7 + slip
			if x > 140 and x < 333:   # behind the stand
				continue
			var under := absf(x + 3 - sun) < 7.0 + row * 1.7
			if under and _h(k, y) % 3:
				solid(x, y, bright.lerp(wave, 0.25 + 0.25 * sin(t * 2.0 + _h(k, row) % 7)), 4 + _h(k, row) % 3)
			elif _h(k, y) % 3 == 0:
				solid(x, y, wave, 7)
	for i in 40:
		var n := int(t * 2.0 + i * 0.37)
		var x := _h(n, i) % 280
		x = x if x < 140 else x + 200
		px(x, 153 + _h(i, n + 1) % 16, Color(1, 0.95, 0.8, 0.8 * sin(fposmod(t * 2.0 + i * 0.37, 1.0) * PI)), 2, 1)


## Sailing boats going both ways, rocking, the nearer the bigger and quicker, and a steamer along the horizon.
func _boats() -> void:
	var evening := name == "seaside"
	var sail := _c(0xf8e0d0 if evening else 0xffffff)
	var hull := _c(0x30203c if evening else 0x7c3830)
	var foam := _c(SEAS[name][1])
	var sx := fposmod(t * 2.6 + 380.0, W + 80.0) - 40.0
	for part in [[0, 151, 26, 3, hull], [6, 147, 12, 4, sail], [10, 142, 3, 5, _c(0xb03848)]]:
		solid(sx + part[0], part[1], part[4], part[2], part[3])
	for k in 5:
		var f := fposmod(t * 0.2 + k / 5.0, 1.0)
		px(sx + 11 - f * 16.0, 140 - f * 7.0, Color(0.5, 0.45, 0.5, 0.4 * (1.0 - f)), 2 + int(f * 3), 1 + int(f * 2))
	for b in [[60.0, 157, 9, 2.6], [150.0, 160, 11, -3.4], [105.0, 158, 10, -2.1], [20.0, 166, 15, 4.4]]:
		var way := signf(b[3])
		var x := floorf(318.0 + fposmod(b[0] + t * b[3], 182.0))   # from behind the stand to the edge
		var y := float(b[1]) + (1.0 if sin(t * 1.7 + b[0]) > 0.0 else 0.0)
		var tall: int = b[2]
		var lean := int(roundf(sin(t * 1.1 + b[0])))
		for k in tall:   # the big sail behind the mast, the small one before it
			var slope := lean if k < tall / 2 else 0
			var wide := k / 2 + 1
			solid(x + slope - (wide if way > 0 else 0), y - tall + k, sail, wide)
			if k > tall / 3:
				var jib := (k - tall / 3) / 2 + 1
				solid(x + slope + (1 if way > 0 else -jib), y - tall + k, sail.darkened(0.15), jib)
		solid(x - tall / 2.0 - 1, y, hull, tall + 2)
		solid(x - tall / 2.0, y + 1, hull, tall)
		for k in 4:   # its wake
			if (int(t * 4.0) + k) % 2:
				solid(x - way * (tall / 2.0 + 3 + k * 3), y + 1, foam, 2)


## The lighthouse's lamp goes round: its beam sweeps out one way, shortens, flashes at us and goes the other way.
func _beam() -> void:
	var turn := cos(t * 0.8)
	var far := 190.0 * absf(turn)
	var way := signf(turn)
	for k in range(0, int(far), 3):
		var half := k / 9.0
		px(53 + way * (5 + k), 96 - k / 14.0 - half, Color(1, 0.94, 0.7, 0.32 * (1.0 - k / 190.0)), 3, half * 2 + 1)
	var at_us := pow(1.0 - absf(turn), 6.0) if sin(t * 0.8) > 0.0 else 0.0
	px(49, 93, Color(1, 0.98, 0.85, 0.35 + 0.65 * at_us), 8, 7)
	if at_us > 0.05:
		for r in [4, 8, 13]:
			px(53 - r - 4, 96 - r, Color(1, 0.95, 0.75, 0.22 * at_us), r * 2 + 8, r * 2 + 1)


## Long thin clouds drifting across.
func _strips() -> void:
	var cl: Array = STRIPS[name]
	for i in 9:
		var half := 40.0 + _h(i, 82) % 80
		var x := fposmod(_h(i, 81) % W + t * (1.6 + _h(i, 83) % 10 * 0.25), W + 260.0) - 130.0
		for k in 4:
			var w := floorf(half * sqrt(1.0 - k / 3.5)) if k < 4 else 0.0
			solid(x - w, 52 + i * 9 - k, _c(cl[2] if k == 0 else cl[1 if k < 2 else 0]), w * 2)


## Hot-air balloons, rising and sinking as they drift over.
func _balloons() -> void:
	for i in BALLOONS.size():
		var b: Array = BALLOONS[i]
		var r: int = b[2]
		var x := floorf(fposmod(b[0] + t * (1.4 + r * 0.12), W + 60.0) - 30.0)
		var y := floorf(b[1] + sin(t * 0.25 + i * 2.0) * 7.0)
		for dy in range(-r, int(r * 1.5)):
			var half: float = sqrt(maxf(r * r - dy * dy, 0.0)) if dy < r * 0.4 else r * lerpf(0.92, 0.2, (dy - r * 0.4) / (r * 1.1))
			for band in 5:   # its stripes, curving in with it
				var from := roundf(half * (band * 0.4 - 1.0))
				var to := roundf(half * (band * 0.4 - 0.6))
				var c := _c(b[3 + band % 2])
				if to > from:
					solid(x + from, y + dy, c.darkened(0.2) if band == 4 else c, to - from)
		var foot := y + int(r * 1.5)
		solid(x - 2, foot + 2, _c(0x7c5030), 4, 3)
		if sin(t * 0.9 + i * 2.1) > 0.75:   # the burner
			solid(x - 1, foot, _c(0xffd860), 2, 2)


## Smoke rising from the chimneys and drifting off with the wind.
func _smoke() -> void:
	for c in SMOKE[name]:
		var thick: float = c[2]
		for k in 10:
			var f := fposmod(t * 0.12 + k / 10.0, 1.0)
			var r := 1 + int(f * 8.0 * thick)
			var grey := Color(0.61, 0.55, 0.63, 0.34 * (1.0 - f)) if name == "town" else Color(0.85, 0.86, 0.9, 0.4 * (1.0 - f))
			px(c[0] + f * 52.0 * thick - r, c[1] - f * 36.0 * thick + sin(f * 6.0 + c[0]) * 3.0 * thick - r / 2.0, grey, r * 2, r)


## Petals or leaves blown across.
func _flakes() -> void:
	var cols: Array = FLAKES[name]
	for i in 70:
		var y := fposmod(_h(i, 72) % H + t * (10.0 + _h(i, 71) % 12), H + 6.0) - 3.0
		var x := fposmod(_h(i, 73) % W + sin(t * 1.1 + i) * 8.0 + t * 9.0, float(W))
		solid(x, y, _c(cols[i % cols.size()]), 2 if sin(t * 3.0 + i) > 0.0 else 1, 1)


## A fork of lightning, down to the stand's roof.
func _bolt(from: float, n: int) -> void:
	var x := from
	for y in range(14, 118, 2):
		x += _h(y / 4, n) % 5 - 2
		px(x, y, Color(1, 1, 1, 1), 2, 2)
		if y == 58 or y == 86:
			var fx := x
			for k in 24:
				fx += (1 if n % 2 else -1) * (_h(k, y) % 3)
				px(fx, y + k, Color(0.85, 0.9, 1.0, 0.8))


## Where a point of the pitch (-1 to 1, along and across) is in the picture: make_menu_art.gd's _high_pitch.
func _on_pitch(u: float, v: float) -> Vector2:
	var small := not name in BIG
	var share := (v + 1.0) / 2.0
	var d := share / (1.6 - 0.6 * share)
	return Vector2(240.0 + u * (lerpf(128.0, 208.0, d) if small else lerpf(112.0, 206.0, d)), lerpf(188.0, 236.0, d) if small else lerpf(194.0, 232.0, d))


## Where player i is: his place, the whole team going up and down with the play, and a wander of his own.
func _place(i: int, at: float) -> Vector2:
	var u := (_h(i, 31) % 150 - 75) / 100.0 + 0.16 * sin(at * 0.23) + 0.10 * sin(at * (0.35 + _h(i, 33) % 30 / 100.0) + i)
	var v := (_h(i, 32) % 150 - 75) / 100.0 + 0.14 * sin(at * (0.4 + _h(i, 34) % 30 / 100.0) + i * 2.0)
	return Vector2(clampf(u, -0.96, 0.96), clampf(v, -0.94, 0.94))


## A match going on: sixteen players, and the ball passed from one to another.
func _match(front: Color) -> void:
	var dim := name in DARK
	var skin := _c(SKIN).lerp(front, 0.4 if dim else 0.0)
	for i in 16:
		var q := _place(i, t)
		var p := _on_pitch(q.x, q.y).floor()
		var shirt := _c([0xd83030, 0xf4f4f4][i % 2]).lerp(front, 0.35 if dim else 0.0)
		solid(p.x, p.y - 4, skin)
		solid(p.x, p.y - 3, shirt, 1, 2)
		solid(p.x + 1, p.y - 3, shirt.darkened(0.2), 1, 2)
		var step := int(t * 5.0 + i) % 2
		solid(p.x + step, p.y - 1, front)
	var every := 1.7
	var n := int(t / every)
	var f := smoothstep(0.35, 1.0, t / every - n)   # at his feet a moment, then away
	var from := _h(n, 35) % 16
	var to := _h(n + 1, 35) % 16
	var b := _place(from, t).lerp(_place(to, t), f)
	var at := _on_pitch(b.x, b.y)
	solid(at.x + 2, at.y - 1 - sin(f * PI) * 5.0, Color.WHITE)


## Masts' lights blink; windows go dark and light again here and there.
func _city(d: Dictionary) -> void:
	var on := fposmod(t, 1.6) < 0.8
	for m in d.masts:
		if not on:
			px(m.x, m.y, Color(0.25, 0.1, 0.15, 0.9))
	var windows: Array = d.windows
	for i in windows.size():
		var w: Array = windows[i]
		var n := int(t / 6.0 + (_h(i, 81) % 100) / 100.0)
		if _h(i, n) % 7 == 0:
			px(w[0], w[1], w[2])
			px(w[0], w[1] + 1, w[3])


## A few birds crossing, their wings going.
func _birds() -> void:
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
			px(x - k, y - dy, dark)
			px(x + k, y - dy, dark)


## Cameras flashing in the crowd round the big grounds, more at night.
func _flashes() -> void:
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
		px(x, y, Color(1, 1, 1, 0.9))
		px(x - 1, y, Color(1, 1, 1, 0.3))
		px(x + 1, y, Color(1, 1, 1, 0.3))
