extends SceneTree
## Draws the modern menus' stadium backgrounds (owner, 18 Dec: "i want the stadium menu backgrounds look like
## this ... and day time versions", with two pixel pictures of a ground at dusk and at night for the style): v2's
## own pictures, made here from shapes and dots, nothing copied. Two views, each by day and by evening:
##   high: from high in the stand over a three-level bowl, heads in front (dusk, day);
##   low: from the grass, the bowl all round (night, noon).
## Then (owner, 18 Dec: "make smaller grounds too and amazing skies and backgrounds") more big ones under other
## skies, and the small view: a little ground with one stand, and a village, mountains, the sea ... behind it.
## Run: godot --headless --path game --script res://tests/make_menu_art.gd   writes res://art/menu/*.png, 480 x 270.

const W := 480
const H := 270
const MID := 240.0
var img: Image
var s := {}

const SCENES := {
	"dusk": {"low": false, "sky": [0x2e2a5c, 0x4a3a80, 0x7a4a8c, 0xc8587c, 0xf47a6a, 0xf8a070], "cloud": [0x3c3470, 0x50428a, 0xd0648c], "stars": 22,
		"stand": 0x2a2452, "edge": 0x8a7ab0, "band": 0x1c1840, "fans": [0xf8c070, 0xf0a050, 0xffe0a0, 0xd88850, 0xa86a60], "empty": 0x3a3064, "roof": 0xf8d890, "roof2": 0x6a5888,
		"grass": [0x4aa85a, 0x3f9a54], "far_grass": 0xb0dc60, "line": 0xe8f4c0, "front": 0x1a1638, "lamp": 0xfff0c0},
	"day": {"low": false, "sky": [0x2a78d0, 0x3c8ee0, 0x58a6ec, 0x7cbcf2, 0xa4d4f8, 0xc8e6fc], "cloud": [0xc4dcf0, 0xf0f8ff, 0xffffff], "stars": 0,
		"stand": 0x6a7488, "edge": 0xd8e0ec, "band": 0x46506a, "fans": [0xd83030, 0xf4f4f4, 0x2c58c8, 0xf4c430, 0xe8a888, 0x30343c, 0x38a050], "empty": 0x8892a6, "roof": 0xf4f8fc, "roof2": 0x9aa6b8,
		"grass": [0x46b03c, 0x3ba034], "far_grass": 0x66c44c, "line": 0xffffff, "front": 0x28324c, "lamp": 0xffffff},
	"night": {"low": true, "sky": [0x2c2868, 0x3a3280, 0x4a3c94, 0x6444a0, 0xa04ca0, 0xe070a8], "cloud": [0x7a4aa4, 0x8e54ac, 0xb468b4], "stars": 170,
		"stand": 0x221e50, "edge": 0x7a70b8, "band": 0x181440, "fans": [0xf8a878, 0xe88870, 0xffd8a0, 0xc06a88, 0x8a5a98], "empty": 0x2c2860, "roof": 0xd890c8, "roof2": 0x4c4088,
		"grass": [0x2a2a64, 0x242458], "far_grass": 0xf4e070, "line": 0x8a88c8, "front": 0x141232, "lamp": 0xfff4b0},
	# The big grounds' other skies. "like": the rest is as that one.
	"aurora": {"like": "night", "low": false, "sky": [0x060c24, 0x08142e, 0x0c2038, 0x103044, 0x164650, 0x1c5c58], "clouds": false, "stars": 190, "over": ["aurora"],
		"grass": [0x2c7a50, 0x266c48], "far_grass": 0x58b078, "line": 0xc8f0d8, "front": 0x081020, "edge": 0x68a8a0, "roof": 0xa8f0d0, "roof2": 0x2c5058},
	"storm": {"like": "dusk", "sky": [0x14161f, 0x1c202c, 0x282e3c, 0x363e4e, 0x4a5464, 0x667080], "cloud": [0x20242f, 0x2c323f, 0x566072], "stars": 0, "over": ["lightning"], "fall": "rain",
		"grass": [0x35783f, 0x2f6c39], "far_grass": 0x609858, "roof": 0xd0dcec, "roof2": 0x4c5466, "front": 0x0e1018, "stand": 0x20242e, "band": 0x141820, "edge": 0x7c879a},
	"fireworks": {"like": "night", "sky": [0x080a24, 0x0c1030, 0x14163e, 0x1e1c4c, 0x2c245a, 0x402e68], "clouds": false, "stars": 60, "over": ["fireworks"]},
	"sunset": {"like": "dusk", "low": true, "sky": [0x3a2a6c, 0x7a3a7c, 0xc84c6c, 0xf47848, 0xfca840, 0xffe078], "cloud": [0xa84468, 0xe0605c, 0xffc070], "stars": 0, "over": ["sun"], "sun": [240, 92, 24, 0xfff4c0],
		"grass": [0x5a9a3c, 0x4e8c36], "far_grass": 0xe8d860, "line": 0xfff0c0, "front": 0x2a1a30},
	# The small grounds.
	"village": {"like": "day", "small": "village", "stars": 0, "over": ["balloons"], "hills": [0x8cc0b0, 0x6cac70, 0x4c9448]},
	"mountains": {"like": "day", "small": "mountains", "clouds": false, "stars": 0, "sky": [0x4a60a8, 0x7c7cc0, 0xb890c4, 0xe8a4b4, 0xfcc4a4, 0xffe4b8], "hills": [0x7c78ac, 0x5c6c94, 0x3c6c58], "stand": 0x585c78, "front": 0x2c3048},
	"seaside": {"like": "dusk", "small": "seaside", "clouds": false, "stars": 8, "sky": [0x2c2c64, 0x5c3c84, 0xa84c84, 0xec6c68, 0xfca050, 0xffd87c], "over": ["sun", "strips"], "sun": [330, 140, 19, 0xfff0b0], "cloud": [0x84407c, 0xd05c78, 0xffac70], "hills": [0x584878, 0x443864, 0x30284c]},
	"town": {"like": "dusk", "small": "town", "stars": 14, "sky": [0x20244c, 0x343868, 0x58507c, 0x946478, 0xd88868, 0xf4b878], "cloud": [0x383c64, 0x4c4c74, 0xb87878], "hills": [0x3c3c60, 0x2c2c4c, 0x202038]},
	"snow": {"like": "dusk", "small": "forest", "clouds": false, "stars": 0, "sky": [0x3c4870, 0x50608c, 0x6c7ca4, 0x8c9cbc, 0xb0bcd4, 0xd0d8e8], "fall": "snow", "hills": [0x8894b4, 0x64749c, 0x3c5070],
		"grass": [0xe4ecf4, 0xd4e0ec], "far_grass": 0xf4f8fc, "line": 0xf08030, "front": 0x1c2438, "white": true},
	"lights": {"like": "aurora", "small": "forest", "clouds": false, "stars": 170, "over": ["aurora"], "hills": [0x143048, 0x0e2438, 0x081828]},
	"stars": {"like": "night", "small": "mountains", "clouds": false, "stars": 320, "sky": [0x070818, 0x0a0e26, 0x101638, 0x1a2048, 0x2a2c5c, 0x443c70], "over": ["milky", "moon"], "hills": [0x242a54, 0x1a2044, 0x101630],
		"grass": [0x2c6c48, 0x265e40], "far_grass": 0x4c9460, "line": 0xc8dce0},
	"rainbow": {"like": "day", "small": "village", "stars": 0, "sky": [0x4c6488, 0x64809c, 0x80a0b4, 0x9cbcc8, 0xbcd4d8, 0xe0e8dc], "cloud": [0x788c9c, 0xa8bcc8, 0xe8f0f4], "over": ["rainbow"], "hills": [0x88b0a8, 0x64a06c, 0x3c8444]},
	"sunrise": {"like": "day", "small": "village", "stars": 0, "sky": [0x5878b8, 0x88a0d0, 0xc0b8d4, 0xf0c4b4, 0xfcd89c, 0xfff0c0], "clouds": false, "cloud": [0xe8b4b4, 0xf8d0b0, 0xfff0d0], "over": ["sun", "strips"], "sun": [96, 122, 17, 0xfffce0],
		"hills": [0xb4b4c4, 0x8cac98, 0x648c5c], "mist": 0xf8e8d8},
	"blossom": {"like": "day", "small": "village", "stars": 0, "sky": [0x5c9ce0, 0x74b0ea, 0x90c4f0, 0xacd6f4, 0xcce8f8, 0xf4ecf4], "hills": [0xa0c8c0, 0x80bc78, 0x64a850], "trees": 0xf0a0c0, "over": ["birds"]},
	"autumn": {"like": "day", "small": "forest", "stars": 0, "sky": [0x4878a8, 0x6490b8, 0x88a8c0, 0xb0bcc0, 0xd8ccb0, 0xf4dca8], "cloud": [0xa8a8b0, 0xd4ccc8, 0xf8ecd8], "over": ["birds"], "hills": [0xb08860, 0xc87038, 0x98482c], "trees": 0xe08030},
	"harbour": {"like": "day", "small": "seaside", "stars": 0, "sun": [330, 60, 14, 0xfffce0], "over": ["sun", "birds"], "hills": [0x88b0c0, 0x5c9070, 0x4c8c50], "clouds": false, "sea": [0x2c78b8, 0x58a8dc, 0xc8ecfc]},
	"city": {"like": "night", "small": "city", "clouds": false, "stars": 60, "sky": [0x0c1030, 0x141a42, 0x202858, 0x34366c, 0x584880, 0x885c8c], "over": ["moon"], "hills": [0x242a58, 0x1a2048, 0x121638],
		"grass": [0x358a50, 0x2e7c48], "far_grass": 0x80c070, "line": 0xe0f0e0},
	"noon": {"low": true, "sky": [0x2070c8, 0x3084d8, 0x489ae4, 0x68b0ee, 0x94ccf6, 0xc4e4fc], "cloud": [0xd4e8f8, 0xf4faff, 0xffffff], "stars": 0,
		"stand": 0x667086, "edge": 0xd4dcea, "band": 0x424c66, "fans": [0x2c58c8, 0xf4f4f4, 0xd83030, 0xf4c430, 0xe8a888, 0x30343c, 0xf08030], "empty": 0x828ca2, "roof": 0xf0f4fa, "roof2": 0x98a4b6,
		"grass": [0x44aa3a, 0x389832], "far_grass": 0x74cc54, "line": 0xffffff, "front": 0x2a7a2c, "lamp": 0xffffff},
}


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art/menu"))
	for name in SCENES:
		s = {}
		var chain := [SCENES[name]]
		while chain[0].has("like"):
			chain.push_front(SCENES[chain[0].like])
		for part in chain:
			s.merge(part, true)
		img = Image.create(W, H, false, Image.FORMAT_RGB8)
		_sky(hash(name) & 0xff)
		for what in s.get("over", []):
			_over(what)
		if s.has("small"):
			_backdrop(s.small)
			if s.has("mist"):
				for y in range(128, 182):
					for x in W:
						_mix(x, y, _c(s.mist), 0.62 * (1.0 - absf(y - 158 - sin(x * 0.03) * 5.0) / 26.0) * (1.0 if _h(x / 9, y) % 4 else 0.6))
			_little_ground()
		elif s.low:
			_bowl(112.0, 40.0, 203.0, 6.0, [0.2, 0.42, 0.63, 0.83])
			_low_pitch()
		else:
			_bowl(124.0, 46.0, 192.0, 26.0, [0.34, 0.64])
			_high_pitch()
			_heads()
		if s.has("fall"):
			_fall(s.fall)
		img.save_png("res://art/menu/%s.png" % name)
		print("made ", name)
	quit()


static func _c(v: int) -> Color:
	return Color.hex(v << 8 | 0xff)


static func _h(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 15)


func _put(x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < W and y < H:
		img.set_pixel(x, y, c)


func _rim(x: float) -> float:
	var n := (x - MID) / MID
	return _rim_at - _rim_up * n * n
var _rim_at := 124.0
var _rim_up := 46.0


func _sky(seed: int) -> void:
	var bands: Array = s.sky
	var bottom := 150.0
	for y in int(bottom) + 1:
		var f := pow(y / bottom, 1.15) * (bands.size() - 1)
		for x in W:
			# Between two bands, broken lines of the next one: thicker the nearer it is.
			var k := int(f)
			var part := f - k
			var run := _h(y * 7 + seed, (x + _h(y, 3) % 40) / (5 + _h(y, 9) % 9)) % 100
			_put(x, y, _c(bands[mini(k + (1 if run < part * 100.0 else 0), bands.size() - 1)]))
	for i in int(s.stars):
		var x := _h(i, seed + 1) % W
		var y := _h(i, seed + 2) % 104
		var c := _c(0xffe8c0) if i % 3 else _c(0xf8b8d0)
		_put(x, y, c)
		if i % 9 == 0:
			_put(x + 1, y, c)
	var cl: Array = s.cloud
	if not s.get("clouds", true):
		return
	if s.low:
		for i in 15:   # small flat clouds
			var cx := _h(i, seed + 5) % W
			var cy := 8 + _h(i, seed + 6) % 78
			var wide := 9 + _h(i, seed + 7) % 24
			for row in 4:
				var half := wide - (3 - row) * (3 + _h(i, row) % 5)
				for x in range(-half, half + 1):
					_put(cx + x, cy + row, _c(cl[2] if row == 0 else (cl[1] if row < 3 else cl[0])))
	else:
		# Heaped clouds: rows of round puffs, lit along the top, a flat base lost behind the stand.
		for layer in 2:
			var tops := PackedFloat32Array()
			tops.resize(W)
			tops.fill(999.0)
			for i in (64 if s.has("small") else 30):
				var cx := float(_h(i + layer * 70, seed + 11) % (W + 40) - 20)
				var side := absf(cx - MID) / MID
				var r := 9.0 + _h(i, seed + 12 + layer) % 18
				var cy := 108.0 - 46.0 * side * side + layer * 15.0 - _h(i, seed + 14) % 18
				for x in range(maxi(int(cx - r), 0), mini(int(cx + r) + 1, W)):
					var dx := (x - cx) / r
					tops[x] = minf(tops[x], cy - sqrt(maxf(1.0 - dx * dx, 0.0)) * r * 0.75)
			for x in W:
				if tops[x] > 900.0:
					continue
				for y in range(int(tops[x]), 150):
					var deep := y - tops[x]
					var c := _c(cl[2]) if deep < 1.5 else (_c(cl[1]) if deep < 7.0 + _h(x / 5, y / 3) % 7 else _c(cl[0]))
					if layer == 0 and deep >= 1.5:
						c = c.lerp(_c(bands[3]), 0.3)
					_put(x, y, c)


## The level (its share in cuts) that a point t of the way down is in.
static func _level(t: float, cuts: Array) -> float:
	var at := 0.0
	for c in cuts:
		if t >= float(c):
			at = float(c)
	return at


## The bowl: rim and bottom curves, levels split at the shares in cuts, roof with its lit edge and struts.
func _bowl(rim: float, up: float, base: float, down: float, cuts: Array) -> void:
	_rim_at = rim
	_rim_up = up
	var fans: Array = s.fans
	for x in W:
		var n := (x - MID) / MID
		var y0 := _rim(x)
		var y1 := base + down * n * n
		for y in range(int(y0), H):
			var t := (y - y0) / (y1 - y0)
			if t > 1.0:
				_put(x, y, _c(s.band))
				continue
			var c := _c(s.stand)
			var near := 99.0
			for cut in cuts:
				near = minf(near, (t - float(cut)) * (y1 - y0)) if t >= float(cut) else near
			if near < 1.0:
				c = _c(s.edge)
			elif near < 4.0:
				c = _c(s.band)
				if near < 3.0 and _h(x / 14, cuts.find(_level(t, cuts)) + 60) % 6 == 0 and not s.low:
					c = _c([0xf8e070, 0xf06060, 0x70b0f0][_h(x / 14, 5 + cuts.find(_level(t, cuts))) % 3])      # the boards on the balconies
			else:
				# The aisles run down towards the middle of the pitch.
				var spoke := (x - MID) / (0.62 + 0.38 * t) if not s.low else (x - MID) / (1.06 - 0.06 * t)
				var aisle := posmod(int(spoke + 1000.0), 34) < 1
				var row := int(t * (y1 - y0))
				var r := _h(x, row * 3 + int(t * 50))
				if aisle:
					c = _c(s.band).lerp(_c(s.stand), 0.5)
				elif (x + row) % 2 == 0 and r % 100 < 78:
					c = _c(fans[(r >> 8) % fans.size()])
					if s.low and t < 0.25:
						c = c.lerp(_c(s.stand), 0.45)
				elif r % 100 < 36:
					c = _c(s.empty)
				c = c.lerp(_c(s.band), clampf(0.34 - t * 0.5, 0.0, 0.34))            # under the roof it is darker
			_put(x, y, c)
	# The roof: a ring with a bright edge, struts above it, lamps along it.
	for x in W:
		var y := int(_rim(x))
		var n := absf(x - MID) / MID
		var thick := 4 + int(5.0 * n)
		for k in thick:
			_put(x, y - k, _c(s.roof2))
		_put(x, y - thick, _c(s.roof))
		_put(x, y + 1, _c(s.band))
		_put(x, y, _c(s.roof))
		var high := thick + 5 + int(7.0 * n)
		if x % 12 == 0:
			for k in range(thick, high):
				_put(x, y - k, _c(s.roof).lerp(_c(s.roof2), 0.35))
		_put(x, y - high, _c(s.roof).lerp(_c(s.roof2), 0.2))
		if x % 12 == (thick % 12):
			_put(x, y - high + 2, _c(s.roof))
		var lamps := x % 44 < 14 and n > 0.16 if s.low else x % 12 < 7
		if lamps:
			for k in (5 if s.low else 2):
				if not s.low or (x + k) % 2 == 0:
					_put(x, y - 1 - k, _c(s.lamp))
	if int(s.stars) > 0 and s.low:   # the lamps' glow
		for x in W:
			var n := absf(x - MID) / MID
			var d := absf(x % 44 - 7)
			if n > 0.16 and d < 16:
				for k in range(-12, 14):
					var y := int(_rim(x)) - 3 + k
					if y >= 0:
						_put(x, y, img.get_pixel(x, y).lerp(_c(s.lamp), 0.34 * maxf(1.0 - Vector2(d, k).length() / 15.0, 0.0)))
	# The main stand's box, or the score over the far end.
	var bx := 58 if not s.low else 22
	var by := int(_rim_at) - 8
	img.fill_rect(Rect2i(240 - bx, by, bx * 2, 9), _c(s.roof2))
	img.fill_rect(Rect2i(240 - bx, by, bx * 2, 1), _c(s.roof))
	if s.low:
		img.fill_rect(Rect2i(240 - bx + 2, by + 2, bx * 2 - 4, 5), _c(s.band))
		img.fill_rect(Rect2i(232, by + 3, 4, 3), _c(s.lamp))
		img.fill_rect(Rect2i(244, by + 3, 4, 3), _c(s.lamp))
	else:
		for x in range(240 - bx, 240 + bx, 6):
			img.fill_rect(Rect2i(x, by + 9, 1, 4), _c(s.band))


## From high in the stand: the pitch lying along the far side to the near one.
func _high_pitch(y0 := 194.0, y1 := 232.0, far := 112.0, near := 206.0) -> void:
	var at := func(u: float, v: float) -> Vector2:   # u, v -1..1: along and across the pitch
		var t := (v + 1.0) / 2.0
		var d := t / (1.6 - 0.6 * t)
		return Vector2(MID + u * lerpf(far, near, d), lerpf(y0, y1, d))
	for y in range(int(y0) - 3, int(y1) + 9):
		var d := clampf((y - y0) / (y1 - y0), -0.08, 1.2)
		var half := lerpf(far + 10.0, near + 16.0, d)
		for x in range(int(MID - half), int(MID + half)):
			var lane := int(floorf((x - MID) / half * 9.0 + 20.0))
			var c: Color = _c(s.grass[posmod(lane, 2)])
			c = _c(s.far_grass).lerp(c, clampf(d * 1.5 + 0.25, 0.0, 1.0))
			if _h(x, y) % 6 == 0:
				c = c.darkened(0.05)
			_put(x, y, c)
	var line := _c(s.line)
	var draw := func(a: Vector2, b: Vector2) -> void:
		var p: Vector2 = at.call(a.x, a.y)
		var q: Vector2 = at.call(b.x, b.y)
		var n := int(maxf(absf(p.x - q.x), absf(p.y - q.y))) + 1
		for i in n + 1:
			var z := p.lerp(q, float(i) / n)
			_put(int(z.x), int(z.y), line)
	for e in [[-1, -1, 1, -1], [-1, 1, 1, 1], [-1, -1, -1, 1], [1, -1, 1, 1], [0, -1, 0, 1]]:
		draw.call(Vector2(e[0], e[1]), Vector2(e[2], e[3]))
	for side in [-1.0, 1.0]:
		for box in [[0.69, 0.6], [0.9, 0.28]]:
			draw.call(Vector2(side, -box[1]), Vector2(side * box[0], -box[1]))
			draw.call(Vector2(side * box[0], -box[1]), Vector2(side * box[0], box[1]))
			draw.call(Vector2(side, box[1]), Vector2(side * box[0], box[1]))
		var post: Vector2 = at.call(side, -0.12)
		var post2: Vector2 = at.call(side, 0.12)
		for k in 6:
			_put(int(post.x), int(post.y) - k, Color.WHITE)
			_put(int(post2.x), int(post2.y) - k, Color.WHITE)
		for k in int(post2.y - post.y) + 1:
			_put(int(lerpf(post.x, post2.x, k / maxf(post2.y - post.y, 1.0))), int(post.y) - 6 + k, Color.WHITE)
	for i in 220:
		var a := i * TAU / 220.0
		var p: Vector2 = at.call(cos(a) * 0.175, sin(a) * 0.27)
		_put(int(p.x), int(p.y), line)
	for i in 16:   # the players
		var p: Vector2 = at.call((_h(i, 31) % 170 - 85) / 100.0, (_h(i, 32) % 160 - 80) / 100.0)
		var shirt := _c([0xd83030, 0xf4f4f4][i % 2]).lerp(_c(s.front), 0.0 if int(s.stars) == 0 else 0.45)
		_put(int(p.x), int(p.y) - 4, _c(0xc89070).lerp(_c(s.front), 0.0 if int(s.stars) == 0 else 0.4))
		for k in 2:
			_put(int(p.x), int(p.y) - 3 + k, shirt)
			_put(int(p.x) + 1, int(p.y) - 3 + k, shirt.darkened(0.2))
		_put(int(p.x), int(p.y) - 1, _c(s.front))


## The heads and shoulders of the row in front of us.
func _heads() -> void:
	var dark := _c(s.front)
	img.fill_rect(Rect2i(0, 246, W, H - 246), dark)
	var x := -4
	var i := 0
	while x < W + 8:
		var r := 4 + _h(i, 41) % 3
		var side := absf(x - MID) / MID
		var y := 243 - int(13.0 * side * side) - _h(i, 42) % 7
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if dx * dx + dy * dy <= r * r:
					_put(x + dx, y + dy, dark)
		for k in range(0, H - y):
			var half := mini(r + 1 + k / 2, r + 5)
			if k > r - 1:
				for dx in range(-half, half + 1):
					_put(x + dx, y + k, dark)
		if _h(i, 43) % 9 == 0:      # an arm up, or a scarf held high
			for k in 13:
				_put(x + r + 2 + k / 4, y + 4 - k, dark)
				_put(x + r + 3 + k / 4, y + 4 - k, dark)
		# The light of the ground along the tops of their heads.
		for dx in range(-r + 1, r):
			var top := y - int(sqrt(float(r * r - dx * dx)))
			_put(x + dx, top, dark.lerp(_c(s.edge), 0.35))
		x += r * 2 + 1 + _h(i, 44) % 6
		i += 1


## From the grass: a bright far strip, the box's lines running to us, two players.
func _low_pitch() -> void:
	for y in range(200, H):
		var t := (y - 200) / 70.0
		for x in W:
			var lane := int(floorf((x - MID) / (16.0 + 78.0 * t) + 40.0))
			var c: Color = _c(s.grass[posmod(lane, 2)])
			if t < 0.2:
				c = _c(s.far_grass).lerp(c, clampf(t * 4.4 + absf(x - MID) / 560.0, 0.0, 1.0))
			else:
				c = c.darkened(0.16 * t)
			if _h(x, y) % 7 == 0:
				c = c.lightened(0.05)
			_put(x, y, c)
	for x in W:
		if (x / 12) % 3 != 2:      # the boards behind the goal
			img.fill_rect(Rect2i(x, 196, 1, 4), _c([0xf8d860, 0xe85060, 0x58a8f0, 0xf0f0f0][(x / 36) % 4]).lerp(_c(s.stand), 0.25))
	var line := _c(s.line)
	img.fill_rect(Rect2i(20, 204, W - 40, 1), line)
	for row in [[222, 92], [246, 190]]:
		img.fill_rect(Rect2i(240 - row[1], row[0], row[1] * 2, 1), line)
	for y in range(204, 247):
		var f := (y - 204) / 42.0
		_put(int(240 - lerpf(118, 190, f)), y, line)
		_put(int(240 + lerpf(118, 190, f)), y, line)
		if y <= 222:
			_put(int(240 - lerpf(62, 92, f * 2.33)), y, line)
			_put(int(240 + lerpf(62, 92, f * 2.33)), y, line)
	# The goal and its net.
	for y in range(176, 205):
		for x in range(212, 269):
			if (x + y) % 4 == 0 or (x - y + 400) % 4 == 0:
				_put(x, y, img.get_pixel(x, y).lerp(Color.WHITE, 0.22))
	var frame := _c(0xfff0d8) if int(s.stars) > 0 else Color.WHITE
	img.fill_rect(Rect2i(211, 175, 59, 2), frame)
	img.fill_rect(Rect2i(211, 175, 2, 30), frame)
	img.fill_rect(Rect2i(268, 175, 2, 30), frame)
	for p in [[172, 1, 0xd83030], [318, -1, 0x2c58c8]]:
		_runner(p[0], 236, p[1], _c(p[2]))


func _runner(x: int, y: int, way: int, shirt: Color) -> void:
	var night := int(s.stars) > 0
	var dark := _c(s.front)
	var skin := _c(0xd09878).lerp(dark, 0.75 if night else 0.0)
	shirt = shirt.lerp(dark, 0.75 if night else 0.0)
	var shorts := Color.WHITE.lerp(dark, 0.7 if night else 0.0)
	var art := ["...HH...", "...SS...", "..TTTT..", ".STTTTS.", "S.TTTT..", "..TTTT..", "..PPPP..", "..PP.PP.", "..S...SS", ".SS....O", ".O......", "OO......"]
	for yy in art.size():
		for xx in 8:
			var ch: String = art[yy][xx if way > 0 else 7 - xx]
			if ch != ".":
				var c: Color = {"H": _c(0x2a1a14) if not night else dark, "S": skin, "T": shirt, "P": shorts, "O": dark}[ch]
				img.fill_rect(Rect2i(x + xx * 2, y - 24 + yy * 2, 2, 2), c)
	for k in 20:      # his shadow
		_put(x + k - 2, y + 1, _c(s.grass[0]).darkened(0.35))


func _dark() -> bool:
	return int(s.stars) > 0


func _mix(x: int, y: int, c: Color, a: float) -> void:
	if x >= 0 and y >= 0 and x < W and y < H and a > 0.0:
		img.set_pixel(x, y, img.get_pixel(x, y).lerp(c, minf(a, 1.0)))


func _ball(x: float, y: float, r: float, c: Color) -> void:
	for dy in range(int(-r) - 1, int(r) + 2):
		for dx in range(int(-r) - 1, int(r) + 2):
			if dx * dx + dy * dy <= r * r:
				_put(int(x) + dx, int(y) + dy, c)


## What is in the sky besides clouds and stars.
func _over(what: String) -> void:
	match what:
		"sun":
			var at := Vector2(s.sun[0], s.sun[1])
			var c := _c(s.sun[3])
			for y in 170:
				for x in W:
					var d := Vector2(x, y).distance_to(at)
					var ray := 0.16 if posmod(int(rad_to_deg((Vector2(x, y) - at).angle()) + 720.0), 24) < 9 else 0.06
					_mix(x, y, c, (0.55 * maxf(1.0 - d / 90.0, 0.0) + ray * maxf(1.0 - d / 260.0, 0.0)) if (x + y) % 2 == 0 or d < 60 else ray * 0.5 * maxf(1.0 - d / 260.0, 0.0))
			_ball(at.x, at.y, s.sun[2], c)
		"moon":
			for y in 120:
				for x in W:
					_mix(x, y, _c(0xd8e0ff), 0.4 * maxf(1.0 - Vector2(x - 380, y - 44).length() / 60.0, 0.0))
			_ball(380, 44, 15, _c(0xf0f0e0))
			for m in [[375, 39, 4], [385, 49, 3], [383, 36, 2], [373, 51, 2]]:
				_ball(m[0], m[1], m[2], _c(0xd0d0c8))
		"strips":
			for i in 9:
				var y := 52 + i * 9
				var cx := _h(i, 81) % W
				var half := 40 + _h(i, 82) % 80
				for x in range(-half, half):
					var deep := int(3.5 * (1.0 - pow(absf(x) / half, 2.0)))
					for k in deep + 1:
						_put(cx + x, y - k, _c(s.cloud[2] if k == 0 else s.cloud[1 if k < 2 else 0]))
		"aurora":
			# Curtains of light: waving lower edges, rays rising and fading from them.
			for band in 3:
				for x in W:
					var foot := 112.0 - band * 27.0 + sin(x * 0.021 + band * 2.1) * 13.0 + sin(x * 0.055 + band) * 6.0
					var tall := 46.0 + _h(x / 3, band + 90) % 26
					for k in int(tall):
						var f := k / tall
						var c := _c(0x50f8a0).lerp(_c(0x48b8f0) if band != 1 else _c(0xc060f0), f)
						var a := (0.62 if k > 1 else 0.9) * (1.0 - f) * (0.65 + 0.35 * sin(x * 0.05 + band * 1.7)) * (1.0 if _h(x / 2, 7) % 3 else 0.7)
						_mix(x, int(foot) - k, c, a)
		"milky":
			for i in 5200:
				var along := (_h(i, 61) % 1000) / 1000.0
				var off := ((_h(i, 62) % 100) + (_h(i, 63) % 100) + (_h(i, 64) % 100) - 150) / 150.0
				var x := int(40 + along * 420 + off * 30)
				var y := int(150 - along * 170 + off * 34)
				if y < 150:
					_mix(x, y, _c([0x8890e0, 0xc090d8, 0xf0d0e0, 0x70a0e8][_h(i, 65) % 4]), 0.26 if i % 12 else 1.0)
			for k in 34:      # a shooting star
				_mix(110 + k, 30 + k / 3, Color.WHITE, k / 34.0)
		"rainbow":
			for x in W:
				for y in 165:
					var d := Vector2(x - 300, (y - 190) * 1.1).length()
					var k := int((172.0 - d) / 3.2)
					if d < 172.0 and k < 7:
						_mix(x, y, _c([0xf04848, 0xf89040, 0xf8e050, 0x58d060, 0x48a8f0, 0x5060d8, 0xa058d0][k]), 0.62)
					elif d < 150.0:
						_mix(x, y, Color.WHITE, 0.09)
		"lightning":
			for b in [[118, 0x1], [352, 0x2]]:
				var x: int = b[0]
				var glow: int = b[0]
				for y in 170:
					for dx in range(-60, 61):
						_mix(glow + dx, y, _c(0xb8c8ff), 0.25 * (1.0 - absf(dx) / 60.0))
				for y in range(14, 150):
					x += _h(y / 4, b[1]) % 5 - 2
					for k in 2:
						_put(x + k, y, _c(0xf8faff))
					if y in [58, 90]:
						var fx := x
						for k in 26:
							fx += (1 if b[1] == 1 else -1) * (_h(k, y) % 3)
							_put(fx, y + k, _c(0xd0dcff))
		"fireworks":
			for f in [[78, 44, 34, 0xf85870], [160, 28, 24, 0xf8d860], [242, 52, 40, 0x58d0f8], [330, 30, 28, 0xa878f8], [408, 50, 36, 0x68f088], [290, 86, 18, 0xf8a050]]:
				var c := _c(f[3])
				for y in range(-60, 61):
					for x in range(-60, 61):
						_mix(f[0] + x, f[1] + y, c, 0.16 * maxf(1.0 - Vector2(x, y).length() / 58.0, 0.0))
				for a in 26:
					var dir := Vector2.from_angle(a * TAU / 26.0)
					for k in range(4, int(f[2])):
						if (k + a) % 3 != 0 or k > f[2] - 4:
							var p := dir * k + Vector2(0, k * k * 0.006)
							_mix(f[0] + int(p.x), f[1] + int(p.y), c.lerp(Color.WHITE, 1.0 - float(k) / f[2]) if k < f[2] - 2 else Color.WHITE, 0.35 + 0.65 * k / f[2])
		"birds":
			for i in 11:
				var x := 250 + _h(i, 131) % 130
				var y := 34 + _h(i, 132) % 46
				for k in 4:
					_put(x - k, y - [0, 1, 1, 0][k], _c(0x30384c))
					_put(x + k, y - [0, 1, 1, 0][k], _c(0x30384c))
		"balloons":
			for b in [[96, 48, 13, 0xe04840, 0xf8e8d0], [392, 34, 10, 0x3c78d8, 0xf8d850], [150, 78, 7, 0xf09030, 0xd84890]]:
				for y in range(-int(b[2]), int(b[2] * 1.5)):
					var half: float = sqrt(maxf(b[2] * b[2] - y * y, 0.0)) if y < b[2] * 0.4 else b[2] * lerpf(0.92, 0.2, (y - b[2] * 0.4) / (b[2] * 1.1))
					for x in range(-int(half), int(half) + 1):
						var c := _c(b[3 + posmod(int(floorf(x / maxf(half, 1.0) * 2.5 + 0.5)), 2)])
						_put(b[0] + x, b[1] + y, c.darkened(0.2) if x > half * 0.5 else c)
				var foot: int = b[1] + int(b[2] * 1.5)
				img.fill_rect(Rect2i(b[0] - 2, foot + 2, 4, 3), _c(0x7c5030))


## Hills in three layers, then what stands on them. Night ones have their windows lit.
func _backdrop(kind: String) -> void:
	for layer in 3:
		for x in W:
			var top := 0.0
			if kind == "mountains" and layer < 2:
				# Peaks: the highest of a few slopes.
				top = 999.0
				for i in 9:
					var px := i * 62 + _h(i, 20 + layer) % 40 - 20
					top = minf(top, (66.0 if layer == 0 else 108.0) + _h(i, 24 + layer) % 26 + absf(x - px) * (0.95 + _h(i, 28) % 5 * 0.08) + _h(x / 3, layer) % 4)
				top = minf(top, 146.0)
			elif kind == "seaside":
				top = 152.0 if layer < 2 else 170.0 - 16.0 * maxf(1.0 - x / 130.0, 0.0)
			else:
				top = 138.0 + layer * 9.0 + sin(x * (0.016 + layer * 0.007) + layer * 2.0 + 1.0) * (11.0 - layer * 2.0)
			for y in range(int(top), 200):
				var c := _c(s.hills[layer])
				if kind == "mountains" and layer == 0 and y < 98 + _h(x / 4, 3) % 12 - 4:
					c = _c(0xf4f4fc if not _dark() else 0x8c98c8).lerp(_c(s.hills[0]), 0.0 if (_h(x / 5, 44) % 5) else 0.5)     # snow
				elif kind == "seaside" and layer == 1:
					var k: float = absf(x - s.sun[0]) / (6.0 + (y - 152) * 1.6)
					var sea: Array = s.get("sea", [0x4c4480, 0x7c5480, 0xffd890])
					c = _c(sea[1 if _h(x / 7, y) % 3 == 0 else 0])
					if k < 1.0 and _h(x / 4, y) % 3:
						c = _c(sea[2])
				elif y < top + 1.5:
					c = c.lightened(0.14)
				_put(x, y, c)
	var lit := _c(0xffd880)
	match kind:
		"village":
			for i in 9:
				_house(26 + i * 50 + _h(i, 51) % 20, 168 - _h(i, 52) % 8, [0xe8dcc8, 0xc88860, 0xf0f0e8][i % 3], 0xa85038 if i % 2 else 0x6c6870, lit)
			_church(402, 166)
			for i in 34:
				_tree(_h(i, 54) % W, 170 - _h(i, 55) % 12, 5 + _h(i, 56) % 5, s.get("trees", 0x3c8040) if i % 3 else 0x3c8040)
		"mountains":
			for i in 70:
				_pine(_h(i, 57) % W, 172 - _h(i, 58) % 10, 9 + _h(i, 59) % 9, _c(s.hills[2]).darkened(0.25))
			_house(60, 168, 0x8c6444, 0x5c4034, lit)
			_house(418, 168, 0x8c6444, 0x5c4034, lit)
		"forest":
			for i in 120:
				var x := _h(i, 57) % W
				if s.has("trees"):
					_tree(x, 160 + i / 10, 5 + _h(i, 59) % 5, [int(s.trees), 0xc84828, 0xe8b038, 0xa83c28, 0x7c7c38][_h(i, 60) % 5])
					continue
				_pine(x, 160 + i / 10, 12 + _h(i, 59) % 14, _c(s.hills[1]).lerp(_c(s.hills[2]), i / 120.0).darkened(0.15), s.get("white", false))
			_house(76, 172, 0x7c5840, 0x50382c if not s.get("white", false) else 0xe8f0f8, lit)
		"seaside":
			# A lighthouse on its rock, boats. Its beam only in the evening.
			var tone := 0.25 if _dark() else 0.0
			img.fill_rect(Rect2i(48, 104, 10, 52), _c(0xf4f0f0).darkened(tone))
			for k in 3:
				img.fill_rect(Rect2i(48, 112 + k * 14, 10, 6), _c(0xb03848))
			img.fill_rect(Rect2i(46, 100, 14, 4), _c(0x30284c))
			img.fill_rect(Rect2i(49, 93, 8, 7), lit)
			for x in 170 if _dark() else 0:
				for k in range(-x / 9, x / 9 + 1):
					_mix(58 + x, 96 - x / 12 + k, _c(0xfff0b0), 0.26 * (1.0 - x / 170.0))
			for b in [[200, 158, 8], [268, 164, 11], [420, 160, 9]]:
				for k in int(b[2]):
					for w in k / 2 + 1:
						_put(b[0] + w, b[1] - b[2] + k, _c(0xf8e0d0))
				img.fill_rect(Rect2i(b[0] - 5, b[1], 12, 2), _c(0x30203c))
		"city":
			for layer in 2:
				var x := -6
				var i := 0
				while x < W:
					var wide := 14 + _h(i, 120 + layer) % 18
					var mid := 1.0 - absf(x - 120.0 if layer == 0 else x - 380.0) / 400.0
					var tall := int((34 + _h(i, 122 + layer) % 58) * mid * (1.0 if layer == 0 else 0.72))
					var c := _c(s.hills[layer]).lightened(0.06 if layer == 0 else 0.0)
					img.fill_rect(Rect2i(x, 172 - tall - 18, wide, tall + 22), c)
					if _h(i, 125) % 4 == 0:      # a mast with its red light
						img.fill_rect(Rect2i(x + wide / 2, 172 - tall - 34, 1, 16), c)
						_put(x + wide / 2, 172 - tall - 35, _c(0xff5050))
					for wy in range(172 - tall - 14, 170, 4):
						for wx in range(x + 2, x + wide - 2, 3):
							if _h(wx, wy + layer) % 100 < 42:
								_put(wx, wy, _c([0xffe090, 0xfff4d0, 0x90c8f8][_h(wx, wy + 9) % 3]).lerp(c, 0.35 if layer == 0 else 0.0))
								_put(wx, wy + 1, _c(0xe8b868).lerp(c, 0.35 if layer == 0 else 0.0))
					x += wide + _h(i, 127) % 5
					i += 1
		"town":
			for i in 4:      # factory chimneys and their smoke
				var x: int = [58, 84, 372, 430][i]
				var tall: int = [58, 46, 62, 44][i]
				img.fill_rect(Rect2i(x, 166 - tall, 7, tall), _c(0x3c3048))
				img.fill_rect(Rect2i(x - 1, 166 - tall, 9, 3), _c(0x584458))
				for k in 26:
					_smoke(x + 4 + k * 2, 160 - tall - k * 1.3 + sin(k * 0.6) * 3.0, 2.5 + k * 0.28, 0.5 * (1.0 - k / 26.0))
			for i in 20:      # terraced houses, shoulder to shoulder
				_house(i * 25 + 4, 172, [0x6c4450, 0x7c5058, 0x5c3c4c][i % 3], 0x342c44, lit, 25)


func _smoke(x: float, y: float, r: float, a: float) -> void:
	for dy in range(-int(r), int(r) + 1):
		for dx in range(-int(r), int(r) + 1):
			if dx * dx + dy * dy <= r * r:
				_mix(int(x) + dx, int(y) + dy, _c(0x9c8ca0), a * 0.5)


func _house(x: int, foot: int, wall: int, roof: int, lit: Color, wide := 22) -> void:
	var shade := 0.45 if _dark() else 0.0
	var w := _c(wall).lerp(_c(s.hills[2]), shade)
	var top := _c(roof).lerp(_c(s.hills[2]), shade)
	img.fill_rect(Rect2i(x, foot - 13, wide, 16), w)
	for k in 9:
		img.fill_rect(Rect2i(x - 1 + k, foot - 13 - k, maxi(wide + 2 - k * 2, 0), 1), top)
	img.fill_rect(Rect2i(x + wide - 7, foot - 24, 3, 8), top.darkened(0.15))
	for k in 2:
		var on: bool = _dark() and _h(x, k) % 4 != 0
		img.fill_rect(Rect2i(x + 4 + k * (wide - 12), foot - 10, 4, 4), lit if on else _c(0x4c6078))


func _church(x: int, foot: int) -> void:
	var stone := _c(0xb8b0a4)
	img.fill_rect(Rect2i(x, foot - 18, 34, 21), stone)
	for k in 10:
		img.fill_rect(Rect2i(x - 1 + k, foot - 18 - k, 36 - k, 1), _c(0x6c6870))
	img.fill_rect(Rect2i(x + 24, foot - 36, 13, 39), stone.darkened(0.08))
	for k in 24:
		var half := int((24 - k) * 0.28)
		img.fill_rect(Rect2i(x + 30 - half, foot - 36 - k, half * 2 + 1, 1), _c(0x586070))
	img.fill_rect(Rect2i(x + 29, foot - 31, 4, 6), _c(0x404858))
	for k in 3:
		img.fill_rect(Rect2i(x + 4 + k * 7, foot - 13, 3, 8), _c(0x48586c))


func _tree(x: int, foot: int, r: int, c: int) -> void:
	img.fill_rect(Rect2i(x, foot - 2, 2, 5), _c(0x604830))
	_ball(x, foot - r, r, _c(c).darkened(0.12))
	_ball(x - 1, foot - r - 1, r - 2, _c(c).lightened(0.08))


func _pine(x: int, foot: int, tall: int, c: Color, white := false) -> void:
	for k in tall:
		var half := (k % 5 + k / 2) / 2
		for dx in range(-half, half + 1):
			_put(x + dx, foot - tall + k, _c(0xeaf2fa) if white and (k % 5 < 2 or k < 2) and dx <= 0 else c)


## One covered stand along the far side, a rail with people at it, floodlights on poles.
func _little_ground() -> void:
	var dim := 0.4 if _dark() else 0.0
	var dark := _c(s.front)
	var white: bool = s.get("white", false)
	# The fence round the ground, then the pitch up to it.
	img.fill_rect(Rect2i(0, 172, W, 12), _c(0x5c7050 if not white else 0x8c98ac).lerp(dark, dim))
	for x in range(0, W, 4):
		img.fill_rect(Rect2i(x, 172, 1, 12), _c(0x3c4c38 if not white else 0x6c7890).lerp(dark, dim))
	for y in range(183, 262):
		for x in W:
			var c := _c(s.grass[1]).darkened(0.18)
			_put(x, y, c.darkened(0.06) if _h(x, y) % 5 == 0 else c)
	# The stand.
	var x0 := 146
	var x1 := 334
	img.fill_rect(Rect2i(x0, 152, x1 - x0, 32), dark.lerp(_c(s.stand), 0.6))
	for row in 4:
		var y := 163 + row * 5
		img.fill_rect(Rect2i(x0 + 2, y + 3, x1 - x0 - 4, 1), _c(s.edge).lerp(dark, 0.5))
		for x in range(x0 + 4, x1 - 4, 3):
			var r := _h(x, row + 300)
			if r % 100 < 62:
				_put(x, y, _c([0xe8b890, 0xc08060, 0x704830][r / 100 % 3]).lerp(dark, dim * 0.5))
				for k in 2:
					_put(x, y + 1 + k, _c(s.fans[(r >> 9) % s.fans.size()]))
					_put(x + 1, y + 1 + k, _c(s.fans[(r >> 9) % s.fans.size()]).darkened(0.2))
	for k in 9:      # its roof
		var c := _c(0x9c4c38 if k % 3 else 0x84402f).lerp(dark, dim)
		img.fill_rect(Rect2i(x0 - 6 + (8 - k) / 2, 145 + k, x1 - x0 + 12 - (8 - k), 1), c if not white else _c(0xeef4fa if k < 7 else 0xb0bccc))
	img.fill_rect(Rect2i(x0 - 6, 154, x1 - x0 + 12, 2), _c(0xf0f0f0).lerp(dark, dim * 0.6))
	for x in range(x0, x1 + 1, 47):
		img.fill_rect(Rect2i(x - 1 if x > x0 else x, 156, 2, 28), _c(0xd8dce0).lerp(dark, dim))
	if _dark():      # its lamps
		for x in range(x0 + 10, x1, 24):
			img.fill_rect(Rect2i(x, 156, 6, 1), _c(0xfff4c8))
			for k in 12:
				for dx in range(-k / 2, 7 + k / 2):
					_mix(x + dx, 157 + k, _c(0xffe8a8), 0.2 * (1.0 - k / 12.0))
	_high_pitch(188.0, 236.0, 128.0, 208.0)
	# The rail and those standing at it.
	for side in 2:
		for i in 13:
			var x := (8 + i * 10 + _h(i, 91 + side) % 6) if side == 0 else (342 + i * 10 + _h(i, 91 + side) % 6)
			if _h(i, 95 + side) % 4 == 0:
				continue
			_put(x, 176, _c(0xe0a888).lerp(dark, dim))
			_put(x + 1, 176, _c(0xe0a888).lerp(dark, dim))
			img.fill_rect(Rect2i(x, 177, 2, 5), _c(s.fans[_h(i, 97 + side) % s.fans.size()]))
	for x in W:
		if x < x0 or x > x1:
			_put(x, 180, _c(0xf0f4f4).lerp(dark, dim))
			if x % 14 == 0:
				img.fill_rect(Rect2i(x, 180, 1, 6), _c(0xf0f4f4).lerp(dark, dim))
	for side in [-1, 1]:
		for p in [[132, 186, 62], [214, 222, 108]]:
			_flood(int(MID) + side * int(p[0]), p[1], p[2])
	# Our own rail, and a few of us leaning on it.
	for i in 9:
		var x := 18 + i * 54 + _h(i, 101) % 30
		if i == 4:
			continue
		var r := 8 + _h(i, 102) % 3
		_ball(x, 246 - _h(i, 103) % 5, r, dark)
		for k in 30:
			var half := mini(r + 2 + k / 2, r + 8)
			img.fill_rect(Rect2i(x - half, 250 + k, half * 2, 1).intersection(Rect2i(0, 0, W, H)), dark)
		if _h(i, 104) % 2:      # a woolly hat's bobble
			_ball(x, 246 - r - 3, 2, dark)
	img.fill_rect(Rect2i(0, 258, W, 3), dark.lerp(_c(s.edge), 0.45))
	img.fill_rect(Rect2i(0, 261, W, H - 261), dark)


func _flood(x: int, foot: int, tall: int) -> void:
	var pole := _c(0xc0c8d0).lerp(_c(s.front), 0.45 if _dark() else 0.1)
	for k in tall:
		_put(x, foot - k, pole)
		_put(x + 1, foot - k, pole.darkened(0.25))
	var big := 2 if tall > 80 else 1
	var lamp := _c(0xfffce0) if _dark() or s.has("fall") else _c(0xe8f0f8)
	for a in 5:
		for b in 3:
			img.fill_rect(Rect2i(x - 5 * big + a * 2 * big, foot - tall - 6 * big + b * 2 * big, big, big), lamp)
	if _dark() or s.has("fall"):
		for dy in range(-30, 31):
			for dx in range(-30, 31):
				_mix(x + dx, foot - tall - 3 * big + dy, _c(0xfff4c8), 0.42 * pow(maxf(1.0 - Vector2(dx, dy).length() / 30.0, 0.0), 1.6))


func _fall(kind: String) -> void:
	for i in 900 if kind == "snow" else 520:
		var x := _h(i, 111) % W
		var y := _h(i, 112) % H
		if kind == "snow":
			var big := i % 7 == 0
			_mix(x, y, Color.WHITE, 0.9)
			if big:
				for p in [[1, 0], [0, 1], [1, 1]]:
					_mix(x + p[0], y + p[1], Color.WHITE, 0.8)
		else:
			for k in 7:
				_mix(x - k / 3, y + k, _c(0xc8d4e8), 0.3)
