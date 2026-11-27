extends RefCounted
## v2 grounds (owner, 26 Nov: "stadiums without the running track"; smaller clubs get smaller
## grounds and smaller crowds). Picture only: the simulation, the camera limits and the pitch
## size are untouched. Not in the original, where every pitch picture has the same stadium:
## stands down the long sides behind a six-lane running track.
##
## For each long side (vertical view: left and right; horizontal view: top and bottom) the
## picture is turned so that the stand is on the left, then measured, not assumed, since the
## four surfaces use different track and grass colours:
##  - the track is the longest run of columns that are mostly the band's commonest colour;
##  - the stand is the run of outer columns that are mostly crowd speckle (4+ colours in a
##    pixel's 3x3);
##  - the gangways' slope comes from matching the light pixels of two crowd columns.
## Then the stand, its wall and its grass verge are moved in over the track, and the space left
## behind them is filled (STADIUM) with more of the stand, its gangways carried on along their
## slope, or (SMALL) with banks and trees outside a ground that only has the original's shallow
## stand. A side with hardly any stand in view (the horizontal view's bottom edge) borrows the
## other side's crowd. Empty terraces show where the crowd is thin (attendance below 1).
##
## Kinds: ORIGINAL (unchanged), STADIUM (no track, full), and by club (by_club()): the home club's
## level (v2_pitch.gd level()) picks STADIUM full, STADIUM about 70% full, or SMALL about half full.
## Option match/ground: "by_club" (default), "no_track", "original".

enum Kind { ORIGINAL, STADIUM, SMALL }
const BAND := 260               # columns measured and changed on each side
const CORNER := 16              # columns past the track where its rounded corners are grassed
const TREES := [Color8(0x00, 0x66, 0x22), Color8(0x00, 0x11, 0x11), Color8(0x33, 0x99, 0x22)]
const TERRACE := Color8(0x44, 0x44, 0x77)
const STEP := Color8(0x00, 0x11, 0x11)

var kind := Kind.ORIGINAL
var attendance := 1.0
var depth := 0                  # widest stand area after the change (for the animated crowd)
static var _cache := {}


## The ground for a home club of level 0 (big), 1 or 2 (small).
func by_club(level: int) -> void:
	kind = Kind.SMALL if level >= 2 else Kind.STADIUM
	attendance = [1.0, 0.7, 0.5][clampi(level, 0, 2)]


## The pitch picture with this ground. horizontal: the picture is the horizontal view's.
func apply(img: Image, horizontal: bool) -> Image:
	if kind == Kind.ORIGINAL:
		return img
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	# A quarter to half a second to build: kept for the session (switching views, the next match here).
	var key := "%s|%d|%s|%d" % [horizontal, kind, attendance, hash(img.get_data())]
	if _cache.has(key):
		depth = _cache[key][1]
		return _cache[key][0]
	# Each side's strip, turned so its stand is on the left: [strip, turn, undo].
	var w := img.get_width()
	var h := img.get_height()
	var sides: Array = []
	if horizontal:
		sides = [[Rect2i(0, 0, w, BAND), _turn.bind(COUNTERCLOCKWISE), _turn.bind(CLOCKWISE)],
			[Rect2i(0, h - BAND, w, BAND), _turn.bind(CLOCKWISE), _turn.bind(COUNTERCLOCKWISE)]]
	else:
		sides = [[Rect2i(0, 0, BAND, h), _same, _same], [Rect2i(w - BAND, 0, BAND, h), _flip, _flip]]
	var bands: Array = []
	var infos: Array = []
	for s in sides:
		var band: Image = s[1].call(img.get_region(s[0]))
		bands.append(band)
		infos.append(_measure(band))
	for i in 2:
		var info: Dictionary = infos[i]
		if info.is_empty():
			continue
		var donor := i
		if not infos[1 - i].is_empty() and info.stand < 32 and infos[1 - i].stand >= 32:
			donor = 1 - i
		var out: Image = sides[i][2].call(_rebuild(bands[i], info, bands[donor], infos[donor]))
		img.blit_rect(out, Rect2i(Vector2i.ZERO, out.get_size()), sides[i][0].position)
		depth = maxi(depth, info.b + 1)
	_cache[key] = [img, depth]
	return img


static func _same(img: Image) -> Image:
	return img


static func _flip(img: Image) -> Image:
	var c := img.duplicate()
	c.flip_x()
	return c


static func _turn(img: Image, direction: int) -> Image:
	var c := img.duplicate()
	c.rotate_90(direction)
	return c


static func _rgb(d: PackedByteArray, w: int, x: int, y: int) -> int:
	var o := (y * w + x) * 4
	return d[o] << 16 | d[o + 1] << 8 | d[o + 2]


static func _put(d: PackedByteArray, w: int, x: int, y: int, c: int) -> void:
	var o := (y * w + x) * 4
	d[o] = (c >> 16) & 255
	d[o + 1] = (c >> 8) & 255
	d[o + 2] = c & 255
	d[o + 3] = 255


static func _light(c: int) -> bool:
	return ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255) > 470


static func _lit_column(d: PackedByteArray, w: int, h: int, x: int) -> PackedByteArray:
	var lit := PackedByteArray()
	lit.resize(h)
	for y in h:
		lit[y] = 1 if _light(_rgb(d, w, x, y)) else 0
	return lit


static func _lit_rows(d: PackedByteArray, w: int, h: int, x: int) -> PackedInt32Array:
	var rows := PackedInt32Array()
	for y in h:
		if _light(_rgb(d, w, x, y)):
			rows.append(y)
	return rows


static func _share(d: PackedByteArray, w: int, x: int, y0: int, y1: int, test: Callable) -> float:
	var n := 0
	var m := 0
	for y in range(y0, y1, 4):
		m += 1
		if test.call(_rgb(d, w, x, y)):
			n += 1
	return float(n) / m


static func _crowdy(d: PackedByteArray, w: int, h: int, x: int, y: int) -> bool:
	if x < 1 or y < 1 or x >= w - 1 or y >= h - 1:
		return false
	var seen: Array[int] = []
	for dy in 3:
		var o := ((y + dy - 1) * w + x - 1) * 4
		for dx in 3:
			var c := d[o] << 16 | d[o + 1] << 8 | d[o + 2]
			o += 4
			if not seen.has(c):
				seen.append(c)
				if seen.size() >= 4:
					return true
	return false


## {track colour, a, b (the track's first and last columns), stand (crowd columns from the
## outside edge), slope (gangway rows per stand width), grass [colour, colour, share of the
## first]}; empty when there is no track.
static func _measure(band: Image) -> Dictionary:
	var w := band.get_width()
	var h := band.get_height()
	var d := band.get_data()
	var y0 := h / 5
	var y1 := h * 4 / 5
	var counts := {}
	for y in range(y0, y1, 2):
		for x in range(0, mini(w, 170)):
			var c := _rgb(d, w, x, y)
			counts[c] = counts.get(c, 0) + 1
	var track := -1
	for c in counts:
		if track < 0 or counts[c] > counts[track]:
			track = c
	# Lane lines break the run every 16 columns: gaps of up to 3 columns are kept.
	var best := Vector2i(-1, -2)
	var run := -1
	var last := -10
	for x in w:
		var n := 0
		var m := 0
		for y in range(y0, y1, 4):
			m += 1
			if _rgb(d, w, x, y) == track:
				n += 1
		if n * 2 > m:
			if run < 0 or x - last > 4:
				run = x
			last = x
			if x - run > best.y - best.x:
				best = Vector2i(run, x)
	if best.y - best.x < 40 or best.x < 4:
		return {}
	# The track's edge columns, part track and part verge or grass.
	while best.x > 1 and _share(d, w, best.x - 1, y0, y1, func(c): return c == track) >= 0.2:
		best.x -= 1
	while best.y < w - 2 and _share(d, w, best.y + 1, y0, y1, func(c): return c == track) >= 0.2:
		best.y += 1
	# The stand: outer columns whose 3x3s are often crowd speckle (20-60% of them; the
	# verge and wall behind the track a few per cent), averaged over 5 columns.
	var crowd := []
	for x in best.x:
		var n := 0
		var m := 0
		for y in range(y0, y1, 3):
			m += 1
			if _crowdy(d, w, h, x, y):
				n += 1
		crowd.append(float(n) / m)
	var stand := 0
	for x in range(1, best.x):
		var sum := 0.0
		for i in range(x, mini(x + 5, best.x)):
			sum += crowd[i]
		if sum / 5.0 < 0.15:
			break
		stand = x + 1
	# Gangway slope: light pixels of column 2 against column stand-3, rows offset by D.
	var slope := 0.0
	if stand >= 16:
		var c0 := 2
		var c1 := stand - 3
		var top := -1
		var top_d := 0
		var span := c1 - c0
		var lit0 := _lit_rows(d, w, h, c0)
		var lit1 := _lit_column(d, w, h, c1)
		for dd in range(-span, span + 1):
			var n := 0
			for y in lit0:
				var y2 := y + dd
				if y >= y0 and y < y1 and y2 >= 0 and y2 < h and lit1[y2]:
					n += 1
			if n > top or (n == top and absi(dd) < absi(top_d)):
				top = n
				top_d = dd
		slope = float(top_d) / span
	# Grass: the two commonest colours a little inside the track's far edge.
	var g := {}
	for y in range(y0, y1, 2):
		for x in range(best.y + 4, mini(w, best.y + 14)):
			var c := _rgb(d, w, x, y)
			g[c] = g.get(c, 0) + 1
	var gk: Array = g.keys()
	gk.sort_custom(func(p, q): return g[p] > g[q])
	var g0: int = gk[0] if gk.size() > 0 else track
	var g1: int = gk[1] if gk.size() > 1 else g0
	var share: float = float(g.get(g0, 1)) / (int(g.get(g0, 1)) + int(g.get(g1, 0)))
	# The stand's repeat along its length (gangways, posts): light pixels of column 2 against
	# themselves further along. Rows that are not crowd (the players' tunnel) are marked, so
	# copies of the stand take crowd from one repeat along instead.
	var repeat := 0
	var odd := PackedByteArray()
	odd.resize(h)
	if stand >= 32:  # only deep stands are copied (see apply())
		var top := 0
		var rows2 := _lit_rows(d, w, h, 2)
		var col2 := _lit_column(d, w, h, 2)
		for lag in range(40, mini(400, h / 2)):
			var n := 0
			for y in rows2:
				if y + lag < h and col2[y + lag]:
					n += 1
			if n > top:
				top = n
				repeat = lag
		if top < 8:
			# No light gangways or posts (Wembley's posts carry green flags): the same colour
			# at both rows of columns 2-6, crowd speckle matching by chance about equally often.
			repeat = 0
			var best_n := 0
			for lag in range(40, mini(400, h / 2)):
				var n := 0
				for y in range(0, h - lag, 2):
					for x in range(2, 7):
						if _rgb(d, w, x, y) == _rgb(d, w, x, y + lag):
							n += 1
				if n > best_n:
					best_n = n
					repeat = lag
		var rows := PackedFloat32Array()
		rows.resize(h)
		for y in h:
			var n := 0
			for x in range(1, stand - 4, 2):
				if _crowdy(d, w, h, x, y):
					n += 1
			rows[y] = float(n) / maxi(1, (stand - 4) / 2)
		var smooth := PackedFloat32Array()
		smooth.resize(h)
		for y in h:
			var sum := 0.0
			for yy in range(maxi(0, y - 6), mini(h, y + 7)):
				sum += rows[yy]
			smooth[y] = sum / (mini(h, y + 7) - maxi(0, y - 6))
		var sorted := smooth.duplicate()
		sorted.sort()
		var median := sorted[h / 2]
		for y in h:
			if smooth[y] < median * 0.6:
				for yy in range(maxi(0, y - 16), mini(h, y + 17)):
					odd[yy] = 1
	return {"track": track, "a": best.x, "b": best.y, "stand": stand, "slope": slope, "grass": [g0, g1, share], "repeat": repeat, "odd": odd}


func _rebuild(band: Image, info: Dictionary, donor: Image, dinfo: Dictionary) -> Image:
	var w := band.get_width()
	var h := band.get_height()
	var dh := donor.get_height()
	var out: Image = band.duplicate()
	var a: int = info.a
	var b: int = info.b
	var shift := b - a + 1
	var period: int = dinfo.stand
	var rise := int(round(dinfo.slope * period))
	# The stand, wall and verge move in over the track.
	out.blit_rect(band, Rect2i(0, 0, a, h), Vector2i(shift, 0))
	# Behind them: more stand, a row at a time from one stand width further out along the
	# gangways' slope (rows of the tunnel taken from one repeat along), or the world outside
	# a small ground.
	if kind == Kind.SMALL or period < 8:
		out.blit_rect(_trees(shift, h), Rect2i(0, 0, shift, h), Vector2i.ZERO)
	else:
		var odd: PackedByteArray = dinfo.odd
		var tiles := (shift + period - 1) / period
		for y in h:
			for k in range(1, tiles + 1):
				var x := shift - k * period
				var sx := 0
				if x < 0:
					sx = -x
					x = 0
				var sy := posmod(y + k * rise, dh)
				var tries := 0
				while odd[sy] and dinfo.repeat > 0 and tries < 8:
					sy = posmod(sy + dinfo.repeat, dh)
					tries += 1
				out.blit_rect(donor, Rect2i(sx, sy, period - sx, 1), Vector2i(x, y))
	var d := out.get_data()
	# Track left in the rounded corners past the old track: grass.
	var grass: Array = info.grass
	var track: int = info.track
	for y in h:
		for x in range(b + 1, mini(w, b + 1 + CORNER)):
			if _rgb(d, w, x, y) == track:
				_put(d, w, x, y, grass[0] if float(_hash(x, y) % 1000) / 1000.0 < grass[2] else grass[1])
	# Empty terraces where the crowd is thin: patches (smooth noise, a lattice every 9 x 6
	# pixels enlarged), not single specks; gangways and the tunnel kept.
	if attendance < 1.0:
		var x0 := 0 if kind == Kind.STADIUM and period >= 8 else shift
		var x1: int = shift + mini(info.stand, a)
		var tunnel: PackedByteArray = info.odd
		var lattice := PackedByteArray()
		var lw := w / 9 + 2
		var lh := h / 6 + 2
		for i in lw * lh:
			lattice.append(_hash(i, 7) % 256)
		var noise := Image.create_from_data(lw, lh, false, Image.FORMAT_L8, lattice)
		noise.resize(lw * 9, lh * 6, Image.INTERPOLATE_CUBIC)
		var nd := noise.get_data()
		var nw := lw * 9
		var limit := int((attendance + 0.1) * 255)
		var terrace := TERRACE.to_rgba32() >> 8
		var step := STEP.to_rgba32() >> 8
		for y in h:
			if tunnel[y]:
				continue
			for x in range(x0, x1):
				var o := (y * w + x) * 4
				if d[o] + d[o + 1] + d[o + 2] > 470:
					continue
				var n: int = nd[y * nw + x] * 4 / 5 + ((x * 73856093) ^ (y * 19349663)) % 51
				if n > limit:
					_put(d, w, x, y, step if x % 4 == 0 else terrace)
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)


## Banks and trees outside a small ground (cached by size).
static var _tree_cache := {}
static func _trees(w: int, h: int) -> Image:
	var key := Vector2i(w, h)
	if not _tree_cache.has(key):
		var d := PackedByteArray()
		d.resize(w * h * 4)
		var cs: Array = TREES.map(func(c): return c.to_rgba32() >> 8)
		for y in h:
			for x in w:
				var hsh := _hash(x / 5, y / 5) ^ _hash(x, y)
				_put(d, w, x, y, cs[1] if hsh % 7 == 0 else (cs[2] if hsh % 5 == 0 else cs[0]))
		_tree_cache[key] = Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	return _tree_cache[key]


static func _hash(x: int, y: int) -> int:
	return ((x * 73856093) ^ (y * 19349663) ^ 0x5bd1e995) & 0x7fffffff
