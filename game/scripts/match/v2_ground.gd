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
## slope, or (SMALL) with the roof of a ground that only has the original's shallow stand. Every
## stand gets a roof along its back, casting a shadow (owner, 27 Nov: "tops of the stands are
## green? they should be the roofs of the stadiums"), and the grass-coloured specks inside the
## stands are concrete. A side with hardly any stand in view (the horizontal view's bottom edge) borrows the
## other side's crowd. Empty terraces show where the crowd is thin (attendance below 1).
##
## Kinds: ORIGINAL (unchanged), STADIUM (no track, full), and by club (by_club()): the home club's
## level (v2_pitch.gd level()) picks STADIUM full, STADIUM about 70% full, or SMALL about half full.
## Option match/ground: "by_club" (default), "no_track", "original".

enum Kind { ORIGINAL, STADIUM, SMALL, TRAINING }
## v2 (andre, 13 Dec: "have no stadium on training games"): TRAINING, for the Practice menu: an
## empty ground with two rows of seats and no roof (_training; 14 Dec). v2's look.
const BAND := 260               # columns measured and changed on each side
const CORNER := 16              # columns past the track where its rounded corners are grassed
## Roofs (our own look, unverified: the original has none): corrugated sheet, its lines
## running from the back to the front edge, a frame every ROOF_BAY rows, a light fascia along
## the front and a shadow on the stand in front of it.
const ROOF := 52                # a big ground's roof depth (over the deep back rows, owner 28 Nov); a small ground's covers all behind its stand
const ROOF_BAY := 96
const SHADOW := 6
const SHEET := [0x8a909a, 0x767c86, 0x767c86, 0x5a5f68]   # by row, every 4: light, shade, shade, groove
const FRAME := 0x484c55
const FASCIA := 0xd0d4dc
const ROOF_EDGE := 0x303038
const CONCRETE := 0x333340      # in place of grass colours inside a stand
const TERRACE := Color8(0x44, 0x44, 0x77)
const STEP := Color8(0x00, 0x11, 0x11)

## v2 (owner, 6 Dec: "the tops of the stadiums different too and some stadiums should have more
## levels and amount of fans"): each club's ground has its own roof and number of levels,
## fixed by its name (choose()). Roofs: "sheet" (grey corrugated, as before), "colour" (sheeting
## in the club's colour), "glass" (panes in frames, a lighter shadow), "white" (a membrane over
## ribs). Levels: a big club's stand has 2 or 3, a middling club's 1 or 2, each upper level's
## front a balcony wall; more levels come with a shallower roof, so more of the stand (and more
## fans) shows. Choices and colours are v2's.
const ROOFS := ["sheet", "colour", "glass", "white"]
const ROOF_BY_TIERS := [52, 52, 38, 26]   # roof depth for 1, 2 or 3 levels (index = levels)
const BALCONY := 6                         # px of each upper level's front wall
var roof_style := "sheet"
var tiers := 1
## v2 (andre, 13 Dec: "on some of the older smaller grounds, make the metal roofs have rusty areas
## and small patches of water. Some can have glass windows. Make some of the shadows of the
## stadiums varied"): set by choose() from the club's name. weathered: rust patches and puddles
## (sheet and colour roofs of middling and small grounds, about two in three); skylights: a strip
## of glass panes in each bay of a metal roof; shadow_px: the roof's shadow on the stand.
var weathered := false
var rust_from := 72.0   # the patch noise (0-100) above which a weathered roof rusts: lower, more rust
var skylights := false
var shadow_px := SHADOW
const RUST := [0x8a4a22, 0x6e3a1c, 0xa0602e]
const PUDDLE := 0x56697a
const PUDDLE_LIGHT := 0x9fb2c2
## v2 (andre, 18 Dec: "make some of the stadiums even smaller and run down if they are in the 40s or
## 50s but not all"): a really small ground: its rusty roof covers only the middle of each stand
## (TINY_ROOF of its length), with sheets missing; the rest is open concrete steps. v2's look.
var tiny := false
const TINY_ROOF := 0.36
const HOLE := 0x24262c
var club_colour := Color8(0x8a, 0x90, 0x9a)

var kind := Kind.ORIGINAL
var attendance := 1.0
var depth := 0                  # widest stand area after the change (for the animated crowd)
var roofs := [0, 0]             # each side's roof depth from the picture's edge (as apply()'s sides)
static var _cache := {}


## The ground for a home club of level 0 (big), 1 or 2 (small).
func by_club(level: int) -> void:
	kind = Kind.SMALL if level >= 2 else Kind.STADIUM
	attendance = [1.0, 0.7, 0.5][clampi(level, 0, 2)]


## This club's roof and levels (fixed by its name; level 0 big ... 2 small; colour: its kit's).
func choose(club: String, level: int, colour: Color) -> void:
	var h := absi(hash(club))
	roof_style = ROOFS[h % ROOFS.size()]
	match clampi(level, 0, 2):
		0: tiers = 2 + (h >> 4) % 2
		1: tiers = 1 + (h >> 4) % 2
		_: tiers = 1
	club_colour = colour
	weathered = level >= 1 and roof_style in ["sheet", "colour"] and (h >> 6) % 3 != 0
	rust_from = 72.0
	if level >= 2:
		# v2 (andre, 17 Dec: "on the small grounds put some rust on the stadium roofs to show
		# they are poor or run down"): a small ground's roof is always old metal, and rustier.
		roof_style = "sheet" if h % 3 != 0 else "colour"
		weathered = true
		rust_from = 60.0
	tiny = level >= 3
	if tiny:
		roof_style = "sheet"
		rust_from = 46.0
	skylights = not tiny and roof_style in ["sheet", "colour"] and (h >> 8) % 3 == 0
	shadow_px = [4, 6, 6, 9, 12][(h >> 10) % 5]


## The pitch picture with this ground. horizontal: the picture is the horizontal view's.
func apply(img: Image, horizontal: bool) -> Image:
	if kind == Kind.ORIGINAL:
		return img
	img = img.duplicate()
	img.convert(Image.FORMAT_RGBA8)
	# A quarter to half a second to build: kept for the session (switching views, the next match here).
	var key := "%s|%s|%d|%s|%s|%d|%s|%d|%s|%s|%d|%d" % [tiny, horizontal, kind, attendance, roof_style, tiers, club_colour.to_html(), hash(img.get_data()), weathered, skylights, shadow_px, int(rust_from)]
	if _cache.has(key):
		depth = _cache[key][1]
		roofs = _cache[key][2].duplicate()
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
		roofs[i] = _roof
	_cache[key] = [img, depth, roofs.duplicate()]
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


var _roof := 0                  # the roof depth of the side _rebuild() last built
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
	# gangways' slope (rows of the tunnel taken from one repeat along), or a small ground's
	# roof (drawn below).
	var small := kind in [Kind.SMALL, Kind.TRAINING] or period < 8
	_roof = shift if small else mini(ROOF_BY_TIERS[clampi(tiers, 1, 3)], shift)
	if not small:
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
	# Grass-coloured specks inside the stand (the back rows of each tier, the gangways' edges):
	# concrete.
	for y in h:
		for x in range(_roof, mini(w, shift + mini(info.stand, a))):
			var c := _rgb(d, w, x, y)
			var r := (c >> 16) & 255
			var g := (c >> 8) & 255
			if g > r + 24 and g > (c & 255) + 24:
				_put(d, w, x, y, CONCRETE)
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
		var x0 := _roof if kind == Kind.STADIUM and period >= 8 else shift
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
	# Upper levels: the stand between the roof and its front split evenly into tiers levels, a
	# balcony wall at each split (dark edge, a band in the club's colour, a light lip towards the
	# pitch).
	if not small and tiers > 1:
		var band_colour := club_colour.to_rgba32() >> 8
		var front: int = shift + mini(info.stand, a)
		for k in range(1, tiers):
			var x0 := _roof + (front - _roof) * k / tiers
			if x0 - BALCONY <= _roof + 2 or x0 >= w:
				continue
			for y in h:
				# Solid in the middle, so the animated crowd (which seats fans only on speckled
				# crowd pixels) leaves the wall showing.
				_put(d, w, x0 - 6, y, ROOF_EDGE)
				for x in range(x0 - 5, x0 - 1):
					_put(d, w, x, y, band_colour)
				_put(d, w, x0 - 1, y, FASCIA)
	if kind == Kind.TRAINING:
		_training(d, w, h, shift + mini(info.stand, a), info.grass)
		_roof = 0
		return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)
	# The roof along the back, and its shadow on the stand in front.
	var tint := club_colour.to_rgba32() >> 8
	for y in h:
		if tiny and absf(float(y) / h - 0.5) > TINY_ROOF / 2.0:
			# Open to the sky: bare steps, weeds in the joints, a low wall at the back.
			for x in _roof:
				var k := (_roof - 1 - x) % TERRACE_STEP
				var c: int = STEP_FACE if k == TERRACE_STEP - 1 else (STEP_TREAD if k > 0 else STEP_LIP)
				if k == TERRACE_STEP - 1 and _hash(x, y / 2) % 9 == 0:
					c = 0x4e6a3a
				elif _hash(x / 3, y / 5) % 11 == 0:
					c = _mix(c, 0x50525a, 0.35)
				_put(d, w, x, y, BACK_WALL[x] if x < BACK_WALL.size() else c)
			continue
		var bay := y % ROOF_BAY < 2
		for x in _roof:
			var c: int
			match roof_style:
				"colour":
					c = _mix(tint, SHEET[y % 4], 0.35)
				"glass":
					c = 0xa8bccb if (y / 4) % 2 == 0 else 0x98adbd
					if y % 24 < 2 or x % 14 == 0:
						c = 0xe6ecf0
				"white":
					c = 0xb4b8c0 if y % 18 < 2 else (0xeceef2 if (y % 18) < 9 else 0xdcdfe5)
				_:
					c = SHEET[y % 4]
					if bay:
						c = FRAME
			if skylights and roof_style in ["sheet", "colour"] and y % ROOF_BAY >= 20 and y % ROOF_BAY < 44 and x > _roof / 4 and x < _roof * 3 / 4:
				c = 0xa8bccb if (y / 4) % 2 == 0 else 0x98adbd   # glass panes in the bay
				if x % 8 == 0 or y % 8 == 0:
					c = 0xd8e0e6
			elif weathered and x < _roof - 3:
				c = _weather_roof(c, x, y)
				if tiny and x > 6 and x < _roof - 8 and _hash(x / 18, y / 12) % 13 == 0 and y % 12 < 10:
					c = HOLE if x % 18 < 15 else FRAME   # a sheet gone, the frame under it
			if x == _roof - 1:
				c = ROOF_EDGE
			elif x >= _roof - 3:
				c = FASCIA if roof_style != "white" else 0x40444c
			_put(d, w, x, y, c)
		var glass := roof_style == "glass"   # glass lets some light through: a quarter darker, not half
		for x in range(_roof, mini(w, _roof + shadow_px)):
			var o := (y * w + x) * 4
			for k in 3:
				d[o + k] = d[o + k] - (d[o + k] >> 2) if glass else d[o + k] >> 1
	return Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, d)


## TRAINING (andre, 14 Dec: "the grass is bad where the stadium was, it looks like a grass roof.
## just put the stadium back but empty and only have 1 or 2 rows of seats and no roof"): the
## stand's front wall stays; behind it SEAT_ROWS rows of empty seats (a riser, then the seats,
## a gap every 3 px and a concrete gangway every GANGWAY rows), a low back wall, and behind that
## the stand's terrace, empty bare concrete steps, open to the sky (no roof). The advertising boards are
## taken off. v2's look.
## v2 (andre, 14 Dec: "against keeper and penalty practise - goal and crowd cheers. Stadium to
## have no roof just 3-4 rows of seats"): the penalty practices get seat_rows 4 and crowded:
## the seats speckled (as the original's stands are) so MatchView's animated crowd seats fans
## there; the gangways stay clear.
var seat_rows := 2
var crowded := false
const SEAT_ROW_PX := 4
const CROWD_SPECKLE := [0x34466e, 0x1e2840, 0x5c5e66, 0x2a3656]
const SEAT := 0x34466e
const SEAT_GAP := 0x1e2840
const RISER := 0x5c5e66
const GANGWAY := 96
const BACK_WALL := [0x2c2c34, 0x8c8e94, 0x6e7078]   # outer edge, top, face (outermost first)
const TERRACE_STEP := 5
const STEP_LIP := 0x9a9ca0
const STEP_TREAD := 0x8a8c92
const STEP_FACE := 0x55575e
func _training(d: PackedByteArray, w: int, h: int, front: int, grass: Array) -> void:
	var seats_from := maxi(front - seat_rows * SEAT_ROW_PX, 0)
	for y in h:
		var gangway := y % GANGWAY < 4
		for x in range(seats_from, mini(front, w)):
			var k := (front - 1 - x) % SEAT_ROW_PX   # 0 = the row's front
			var c := SEAT if y % 3 != 2 else SEAT_GAP
			if k == SEAT_ROW_PX - 1:
				c = RISER
			if crowded:
				c = CROWD_SPECKLE[_hash(x, y) % CROWD_SPECKLE.size()]
			if gangway:
				c = RISER if k == SEAT_ROW_PX - 1 else 0x7a7c80
			_put(d, w, x, y, c)
		for i in BACK_WALL.size():
			var x := seats_from - BACK_WALL.size() + i
			if x >= 0:
				_put(d, w, x, y, BACK_WALL[i])
		for x in maxi(seats_from - BACK_WALL.size(), 0):
			# Behind the seats the stand's empty concrete terrace: a step every TERRACE_STEP px.
			var k := (seats_from - BACK_WALL.size() - 1 - x) % TERRACE_STEP
			var c: int = STEP_FACE if k == TERRACE_STEP - 1 else (STEP_TREAD if k > 0 else STEP_LIP)
			if crowded:
				pass   # plain steps: stains and gangways would read as crowd (MatchView's speckle test)
			elif gangway:
				c = 0x7a7c80 if k != TERRACE_STEP - 1 else RISER
			elif _hash(x, y) % 100 < 5:
				c = _mix(c, 0x50525a, 0.35)   # stains
			_put(d, w, x, y, c)
	# In front of the seats: a low wall, then the picture's verge with the empty terraces'
	# specks taken out (where the stand's front was measured a little short, they spill onto it).
	var terrace := TERRACE.to_rgba32() >> 8
	var step := STEP.to_rgba32() >> 8
	for y in h:
		for x in range(front, mini(front + 2, w)):
			_put(d, w, x, y, BACK_WALL[1] if x == front else BACK_WALL[2])
		for x in range(front + 2, mini(front + 24, w)):
			var c := _rgb(d, w, x, y)
			if c == terrace or c == step:
				_put(d, w, x, y, _rgb(d, w, x + 1, y) if x + 1 < w and not _rgb(d, w, x + 1, y) in [terrace, step] else _rgb(d, w, x - 1, y))
	# No advertising boards at a training pitch: a run of 6+ columns that are a third or more
	# light (the boards' faces; dark letters and a dark seam break some columns up, so gaps of 2
	# are allowed; the touchline is 1-2 px) becomes the pitch's own grass, 3 px either side too
	# (the boards' posts and shadow).
	var edge := mini(front + 6, w)
	var start := -1
	var last := -10
	for x in range(edge, w + 3):
		var light := 0
		if x < w:
			for y in range(0, h, 4):
				var c := _rgb(d, w, x, y)
				if ((c >> 16) & 255) + ((c >> 8) & 255) + (c & 255) > 540:
					light += 1
		if light * 12 > h:
			if x - last > 3:
				start = x
			last = x
		elif x - last > 2 and start >= 0:
			if last - start + 1 >= 6:
				for xx in range(maxi(edge, start - 3), mini(w, last + 4)):
					for yy in h:
						_put(d, w, xx, yy, int(grass[0]) if _hash(xx, yy) % 1000 < int(float(grass[2]) * 1000.0) else int(grass[1]))
			start = -1
	# (13 Dec: rough grass where the stand was, and a post-and-wire fence, trees and birds: taken
	# out, andre: "birds and trees look terrible", then the grass "looks like a grass roof".)


## An old metal roof (weathered): rust in soft patches (a smooth noise from _hash on a 12 px
## lattice, so patches, not specks), darker along the sheet grooves, and now and then a puddle
## in a dip, a small oval with a light glint. v2's look.
func _weather_roof(c: int, x: int, y: int) -> int:
	var gx := x / 12
	var gy := y / 12
	var fx := float(x % 12) / 12.0
	var fy := float(y % 12) / 12.0
	var n := lerpf(lerpf(_hash(gx, gy) % 100, _hash(gx + 1, gy) % 100, fx), lerpf(_hash(gx, gy + 1) % 100, _hash(gx + 1, gy + 1) % 100, fx), fy)
	if n > rust_from:
		c = _mix(c, RUST[_hash(x, y) % RUST.size()], clampf((n - rust_from) / 20.0, 0.25, 0.8))
	# Puddles: one cell in about 40 of a 30 x 22 lattice holds an oval of water.
	var px := x / 30
	var py := y / 22
	if _hash(px + 311, py + 97) % 40 == 0:
		var cx := px * 30 + 15
		var cy := py * 22 + 11
		var e := pow((x - cx) / 7.0, 2) + pow((y - cy) / 4.5, 2)
		if e < 1.0:
			return PUDDLE_LIGHT if e < 0.12 and x < cx else PUDDLE
	return c


## a and b mixed (0xRRGGBB), share of b.
static func _mix(a: int, b: int, share: float) -> int:
	var out := 0
	for s in [16, 8, 0]:
		var ca: int = (a >> s) & 255
		var cb: int = (b >> s) & 255
		out |= clampi(int(ca + (cb - ca) * share), 0, 255) << s
	return out


static func _hash(x: int, y: int) -> int:
	return ((x * 73856093) ^ (y * 19349663) ^ 0x5bd1e995) & 0x7fffffff
