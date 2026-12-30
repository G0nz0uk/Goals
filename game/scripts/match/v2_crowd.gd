extends RefCounted
## v2 crowd (owner, 27 Nov: "the crowds are bad", "there needs to be seats and people"; 28 Nov:
## "the stadiums need to be full up with more supporters, and animated better and less
## pixelated", with a packed pixel-art crowd from another game as the style wanted; nothing of
## it is copied). The fans are drawn by shaders/crowd.gdshader at SCALE times the game's
## resolution, each its own outlined, shaded pixel-art figure, animated all the time from the
## match: they stand as the ball nears a goal, clap, jump with their arms up after a goal (the
## other side's fans sit with their hands on their heads), hold up scarves while the home end
## sings, and wave flags.
##
## band() takes a stand band of the pitch picture and the crowd pixels found in it (MatchView:
## the original's speckle) and lays out the seats: staggered rows, packed so each head comes up
## between the shoulders of the row behind, a fan in nearly every seat. Each stand faces the
## pitch (View): the horizontal view's top stand faces the camera (FRONT), its bottom stand shows
## the fans' backs (BACK); the vertical view's stands are side on (RIGHT, and LEFT mirrored).
## Only seats wholly on crowd pixels are used, and the picture is clipped to them, so gangways,
## walls and the tunnel stay as they are. Presentation only; each fan's look is fixed by a hash
## of its seat, so it is the same every match at the same ground.

enum View { FRONT, BACK, RIGHT, LEFT }
## Picture pixels per pitch pixel. 3 until 17 Dec (owner: "the crowds need to be a little more
## pixelated like the players"); --crowd-px=N for screenshots.
static var SCALE := 2
## Seat spacing (across, down) in pitch pixels. Front and back: 7 across, rows 5 apart, each
## fan about 10 tall. Side on: rows 6 apart across the stand, a fan every 5 down it.
const CELL := {View.FRONT: Vector2i(7, 5), View.BACK: Vector2i(7, 5), View.RIGHT: Vector2i(6, 5)}
## The fans' size against the players (owner, 28 Nov: "might need to experiment with the crowd
## size in proportion to the players"; option match/crowd_size). 1.0: a fan about 10 px tall
## to a player's 16. Seats and fans grow together, so a bigger crowd has fewer, larger fans.
static var fan_scale := 1.0
## Plain tops for the fans who don't wear their team's colours.
const NEUTRAL := [Color8(0xee, 0xee, 0xee), Color8(0xaa, 0xaa, 0xaa), Color8(0x55, 0x55, 0x55),
	Color8(0x22, 0x22, 0x33), Color8(0x33, 0x44, 0x88), Color8(0x55, 0x77, 0xaa), Color8(0xbb, 0xaa, 0x88), Color8(0x66, 0x44, 0x22)]
## Owner, 27 Nov: home and away supporters in sections, some in plain tops, and flags.
const HOME_COLOURS := 80     # % of the home sections in the home team's colours
const AWAY_COLOURS := 90     # % of the away section in the away team's
const Led := preload("res://scripts/match/v2_led_boards.gd")   # its letters
const FLAG := 3              # % of team-coloured fans with a flag
const FLAG_TOURNAMENT := 18  # (12 before 18 Dec) at the World Finals and the Euros (v2, 11 Dec)
static var flags := FLAG
## v2 (owner, 18 Dec: "the crowds should have more flags and different sizes depending on the team and
## country. The international crowds' flags should be the national flags"): flag_share() for a
## club's ground by its country and size; flag_big: above 1 more big ones, below 1 more small;
## nations: the two countries at an international, whose flags most of the flags are. v2's figures.
static var flag_big := 1.0
static var nations := ["", ""]
## Each end's faces, home and away (v2_crowd_faces.gd, by the side's country).
const Faces := preload("res://scripts/match/v2_crowd_faces.gd")
static var faces := ["west", "west"]
## A snowy pitch (owner, 18 Dec: "crowds in snowy games some should have hats and scarfs and all wearing
## coats"): everyone in a coat, CLUB_COAT % of those in colours in a club one, WINTER_HAT % in bobble hats;
## crowd.gdshader (winter) lengthens the coats and puts scarves round necks.
static var winter := false
const COATS := [Color8(0x24, 0x28, 0x38), Color8(0x30, 0x30, 0x34), Color8(0x1c, 0x34, 0x5c), Color8(0x4c, 0x34, 0x22), Color8(0x2c, 0x44, 0x2c),
	Color8(0x5c, 0x5c, 0x64), Color8(0x8c, 0x6c, 0x44), Color8(0x6c, 0x1c, 0x2c), Color8(0xa8, 0x50, 0x1c), Color8(0x3c, 0x6c, 0x7c)]
const CLUB_COAT := 35
const WINTER_HAT := 45
const FLAG_COUNTRY := {"es": [7, 1.1], "it": [10, 1.6], "pt": [9, 1.3], "tr": [12, 1.6], "pl": [9, 1.4], "de": [9, 1.5], "fr": [7, 1.2],
	"nl": [6, 1.0], "sv": [6, 1.0], "da": [6, 1.0], "en": [4, 0.8]}


## [share in %, flag_big] for a home ground: its language (v2_adverts.gd), its size (0 big ... 3 tiny) and name.
static func flag_share(language: String, level: int, club: String) -> Array:
	var f: Array = FLAG_COUNTRY.get(language, [6, 1.0])
	var own := 0.75 + 0.5 * float(absi(hash(club)) % 100) / 100.0
	var size: float = [1.15, 1.0, 0.7, 0.45][clampi(level, 0, 3)]
	return [maxi(1, roundi(float(f[0]) * own * size)), float(f[1]) * (0.8 + 0.4 * own) * size]
## v2 (owner, 22 Dec: "can you add some fans holding up scarfs too with their teams name on them"): the two teams' names, for scarves
## with the name on, held up overhead by about half of those with a scarf, now and then and whenever the end sings or cheers.
static var scarves := ["", ""]
const SCARF_NAME := 9         # letters at most: a scarf as wide as the shader has room for
const SCARF_COMMON := ["UNITED", "CITY", "TOWN", "ROVERS", "ATHLETIC", "WANDERERS", "COUNTY", "HOTSPUR", "ALBION", "FC", "AFC", "CF", "SC", "CLUB", "COMM", "CALCIO",
	"NORTH", "SOUTH", "EAST", "WEST", "RED", "BLUE", "WHITE", "BLACK", "YELLOW", "GREEN", "GOLD", "SKY", "CLARET", "ORANGE", "AMBER"]   # the clubs' own names (30 Dec): the place is on the scarf
static func scarf_name(team: String) -> String:
	var all: String = " ".join(Led.clean(team).split(" ", false))
	all = all.replace("MANCHESTER", "MAN").replace("MERSEYSIDE", "MERSEY").replace("BIRMINGHAM", "BIRM")
	if all.length() <= SCARF_NAME:
		return all
	var words := Array(all.split(" ", false)).filter(func(w): return w.length() > 1)
	if words.size() > 1 and not words[-1] in SCARF_COMMON and words[-1].length() >= 5 and words[-1].length() <= SCARF_NAME:
		return words[-1]
	for w in words:
		if not w in SCARF_COMMON and w.length() >= 4 and w.length() <= SCARF_NAME:
			return w
	return "".join(words.map(func(w): return w[0])) + "FC"


## The scarf: the club's first colour, the name and the edges in the second (black or white where the two are alike), a bar at each end.
static func scarf_picture(team: String, pair: Array) -> ImageTexture:
	var name := scarf_name(team)
	var a: Color = pair[0]
	var b: Color = pair[1]
	if absf(a.get_luminance() - b.get_luminance()) < 0.25:
		b = Color(0.08, 0.08, 0.1) if a.get_luminance() > 0.5 else Color(0.96, 0.96, 0.96)
	var w := maxi(name.length() * 4 + 7, 23)
	var img := Image.create(w, 7, false, Image.FORMAT_RGBA8)
	img.fill(a)
	for x in w:
		img.set_pixel(x, 0, b)
		img.set_pixel(x, 6, b)
	for y in 7:
		for x in [1, w - 2]:
			img.set_pixel(x, y, b)
	var at := (w - name.length() * 4 + 1) / 2
	for ch in name:
		var rows: Array = Led.FONT3.get(ch, Led.FONT3[" "])
		for y in 5:
			for x in 3:
				if String(rows[y])[x] == "#":
					img.set_pixel(at + x, y + 1, b)
		at += 4
	return ImageTexture.create_from_image(img)


const SCARF := 14            # % with a scarf (held up while the home end sings, and after goals)
const HAT := 8               # % in a bobble hat
const CAP := 14              # % in a peaked cap (owner, 28 Nov: "some of the crowd with hats or caps")
## Who they are (owner, 28 Nov: "show there are males, females, kids, families"): per seat a
## man, woman or child; FAMILY % of each four seats together are a family (man, woman, two
## children); otherwise WOMEN % women and CHILDREN % children.
static var packed := false    # a stadium of 60,000 or more, nearly sold out (owner, 19 Dec: "so it looks really full of fans")
const EMPTY_PACKED := 1.0
const EMPTY := 6.0           # % of seats empty at a full ground (owner, 13 Dec: "have the odd empty seat"; was 3)
const FAMILY := 10
const WOMEN := 32
const CHILDREN := 5
enum Who { MAN, WOMAN, CHILD }
## Stairs (owner, 28 Nov): a gangway every AISLE pixels along each stand, AISLE_WIDTH wide, with
## no seats on it; sellers with trays walk some of them (the shader). Was 6 wide, with the fans
## either side drawn over it; 29 Nov, the owner couldn't see them: now 9 wide and kept clear.
## 30 Nov (owner: v2's stairs ran straight across while the original's walkways slant): the
## stairs now follow the stand's own walkways, measured from the band's light pixels
## (_walkways()): their slope, their spacing and where they are. Each flight runs beside a
## walkway (on its far side along the stand: below it in the vertical view, right of the post in
## the horizontal), so the original's light strip reads as the stairs' side wall. Which side is
## v2's choice. Measured on the original's pitch pictures: vertical view, a walkway every 160
## px, 1 row down the screen per 2 px towards the pitch, about 7 rows thick; horizontal view, a
## straight post every 128 px. AISLE is only used when a band has no walkways to follow.
const AISLE := 112.0
const AISLE_WIDTH := 9.0
const SHADER := preload("res://shaders/crowd.gdshader")


## band: the stand area of the pitch picture (RGBA8). crowd: indices (y * width + x) of its
## crowd pixels. view: which way the fans face (View). home, away: each team's [main, second]
## colours. seats: the seats' colour. attendance: 0-1, the share of seats taken (front rows fill
## first). away_end: the stretch of this stand, as fractions of its length (Vector2(from, to)),
## given to the away fans (Vector2.ZERO: none), with empty seats either side. shadow: the strip
## in the roof's shadow (empty: no roof). bare: pixels with no seats whatever is round them.
## Returns {viewport: SubViewport (add it to the tree), material: ShaderMaterial (its time,
## level, joy and chant are set each frame), texture: the band's picture, to draw at the band's
## place and size}; empty if the band has no seats.
## Round a corner (19 Dec, the owner: "it's a shame the fans dont curve around the corners properly"): the rows bend
## where the place along the stand is below curve.x or above curve.y, about a centre curve.z across its depth (as the
## shader's). bend(): where a row is at `along`; flat(): the other way about.
const STRAIGHT := Vector3(-1e6, 1e6, 0)
static func past(curve: Vector3, along: float) -> float:
	return maxf(maxf(curve.x - along, along - curve.y), 0.0)
static func bend(curve: Vector3, angled: bool, row: float, along: float) -> float:
	var d := past(curve, along)
	if d <= 0.0: return row
	var r := absf(row - curve.z)
	return curve.z + signf(row - curve.z) * (minf(r, r * 1.41421 - d) if angled else sqrt(maxf(r * r - d * d, 0.0)))
static func flat(curve: Vector3, angled: bool, across: float, along: float) -> float:
	var d := past(curve, along)
	if d <= 0.0: return across
	var q := absf(across - curve.z)
	return curve.z + signf(across - curve.z) * (maxf(q, (q + d) / 1.41421) if angled else Vector2(q, d).length())


static func band(band_img: Image, crowd: PackedInt32Array, view: int, home: Array, away: Array, seats: Color, attendance: float, seed: int, away_end := Vector2.ZERO, shadow := Rect2i(), bare := PackedInt32Array(), curve := STRAIGHT, angled := false) -> Dictionary:
	var w := band_img.get_width()
	var h := band_img.get_height()
	var lines := _lines(band_img)
	var md := _solid(band_img, crowd, lines)
	for i in bare:
		md[i * 2] = 0
		md[i * 2 + 1] = 0
	var mask := Image.create_from_data(w, h, false, Image.FORMAT_LA8, md)
	# The left-facing stand is the right-facing one mirrored.
	var mirror := view == View.LEFT
	if mirror:
		view = View.RIGHT
		mask.flip_x()
		md = mask.get_data()
		if shadow.has_area():
			shadow.position.x = w - shadow.end.x
	var side := view == View.RIGHT
	var cell := Vector2(CELL[view]) * fan_scale
	var cols := int(w / cell.x) + 2
	var rows := int(h / cell.y) + 2
	# The stand's extent across its depth (where the crowd is), back row to front row.
	var lo := 1 << 30
	var hi := -1
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			if md[(y * w + x) * 2] != 0:
				var p := int(flat(curve, angled, x, y) if side else flat(curve, angled, y, x))
				lo = mini(lo, p)
				hi = maxi(hi, p)
	if hi < 0:
		return {}
	var span := float(maxi(hi - lo, 1))
	var length := float(h if side else w)
	var stairs := _walkways(lines, w, h, side, mirror, lo, hi)
	var a := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
	var b := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
	var any := false
	for r in rows:
		for c in cols:
			var o := _origin(view, cell, c, r)
			var row := o.x if side else o.y      # across the depth, as on the straight
			var turned := past(curve, o.y if side else o.x) > 0.0
			if turned:
				if side: o.x = bend(curve, angled, o.x, o.y)
				else: o.y = bend(curve, angled, o.y, o.x)
			if not _seat(md, w, h, o):
				continue
			if not turned and absf(stair_offset(stairs, o.y if side else o.x, o.x if side else o.y).x) < AISLE_WIDTH * 0.5 + 2.5:
				continue
			any = true
			var hs := _hash(c, r, seed)
			var t := (o.y if side else o.x) / length
			var section := 0                      # 0 home, 1 away, -1 the empty seats between
			if away_end != Vector2.ZERO:
				var gap := 10.0 / length
				if t >= away_end.x and t <= away_end.y:
					section = 1
				elif t >= away_end.x - gap and t <= away_end.y + gap:
					section = -1
			# Where the crowd is thin, the front rows (nearest the pitch) fill first (but see thin).
			var p := row if side else row + 5.0
			var depth := clampf((lo + span - p) / span if view == View.BACK else (p - lo) / span, 0.0, 1.0)
			# The odd empty seat even when full (owner, 28 Nov): EMPTY %.
			var fill := clampf(1.0 - (1.0 - attendance) * 2.0 * (1.0 - depth), 0.0, 1.0 - (EMPTY_PACKED if packed else EMPTY) / 100.0)
			# v2 (owner, 17 Dec: lower divisions "show empty seats"): a small crowd (under 60% of
			# the seats) is spread through the stand in groups, with only a lean to the front rows,
			# not packed in at the front: fully so at 20% and under. v2's look.
			var thin := clampf((0.6 - attendance) / 0.4, 0.0, 1.0)
			if thin > 0.0:
				var patch := 0.5 + 0.5 * sin(t * TAU * 7.0 + float(seed % 97)) * cos(t * TAU * 3.0 + float(seed % 31))
				var spread := clampf(attendance * (0.6 + 0.8 * depth) * (0.4 + 1.2 * patch), 0.0, 1.0 - EMPTY / 100.0)
				fill = lerpf(fill, spread, thin)
			if section < 0 or float(hs % 1000) / 1000.0 >= fill:
				a.set_pixel(c, r, Color8(0, 0, 0, 1))
				continue
			var team: Array = away if section == 1 else home
			var colours := (hs >> 10) % 100 < (AWAY_COLOURS if section == 1 else HOME_COLOURS) and team.size() == 2
			var shirt: Color
			if colours:
				shirt = team[0] if (hs >> 7) % 4 != 0 else team[1]
			else:
				shirt = NEUTRAL[(hs >> 10) % NEUTRAL.size()]
			var bits := 2 | (4 if section == 1 else 0)
			if colours:
				if (hs >> 4) % 100 < flags:
					bits |= 8
				elif (hs >> 3) % 100 < SCARF:
					bits |= 16
				if (hs >> 5) % 100 < HAT:
					bits |= 32
				if (hs >> 6) % 100 < 30:
					bits |= 64
			if bits & 32 == 0 and (hs >> 9) % 100 < CAP:
				bits |= 128
			if winter:
				var cold := _hash(c + 311, r + 577, seed) & 0x7fffffff
				if not colours or cold % 100 >= CLUB_COAT:
					shirt = COATS[(cold / 100) % COATS.size()]
				bits &= ~(32 | 64 | 128)   # no caps, and sleeves as the coat
				if (cold / 1000) % 100 < WINTER_HAT:
					bits |= 32
			a.set_pixel(c, r, Color8(shirt.r8, shirt.g8, shirt.b8, bits))
			var face: Vector2i = Faces.pick(faces[1 if section == 1 else 0], _hash(c + 977, r + 131, seed) & 0x7fffffff)
			var looks: int = (face.x & 3) | (face.y << 2) | (((hs >> 13) % 4) << 5) | ((face.x >> 2) << 7)
			# Standing threshold: a few always up, the rest as the swell passes their own level.
			var thr := 0.1 if (hs >> 21) % 100 < 7 else 0.4 + float((hs >> 8) % 60) / 100.0
			var who := _who(side, c, r, seed, hs)
			b.set_pixel(c, r, Color8((hs >> 22) % 64 | who << 6, looks, int(thr * 255), (hs >> 1) % 256))
	if not any:
		return {}
	var mat := ShaderMaterial.new()
	mat.shader = SHADER
	mat.set_shader_parameter("mask", ImageTexture.create_from_image(mask))
	mat.set_shader_parameter("fans_a", ImageTexture.create_from_image(a))
	mat.set_shader_parameter("fans_b", ImageTexture.create_from_image(b))
	mat.set_shader_parameter("band", Vector2(w, h))
	mat.set_shader_parameter("cell", cell)
	mat.set_shader_parameter("fan_scale", fan_scale)
	mat.set_shader_parameter("grid", Vector2i(cols, rows))
	mat.set_shader_parameter("view", 2 if side else (0 if view == View.FRONT else 1))
	mat.set_shader_parameter("mirror", mirror)
	mat.set_shader_parameter("curve", curve)
	mat.set_shader_parameter("curve_angled", angled)
	mat.set_shader_parameter("flag_big", flag_big)
	mat.set_shader_parameter("winter", winter)
	if scarves[0] != "" and scarves[1] != "" and home.size() == 2 and away.size() == 2:
		mat.set_shader_parameter("scarf_names", true)
		mat.set_shader_parameter("home_scarf", scarf_picture(scarves[0], home))
		mat.set_shader_parameter("away_scarf", scarf_picture(scarves[1], away))
	for k in 2:
		var has: bool = nations[k] != "" and NationFlags.has_design(nations[k])
		mat.set_shader_parameter("home_national" if k == 0 else "away_national", has)
		if has:
			var fi: Image = NationFlags.texture(nations[k]).get_image().duplicate()
			fi.clear_mipmaps()
			fi.resize(30, 20, Image.INTERPOLATE_LANCZOS)
			mat.set_shader_parameter("home_flag" if k == 0 else "away_flag", ImageTexture.create_from_image(fi))
	mat.set_shader_parameter("px", 1.0 / SCALE)
	mat.set_shader_parameter("shadow", Vector4(shadow.position.x, shadow.position.y, shadow.size.x, shadow.size.y))
	# Depth shade: 0 at the back row, 1 at the front.
	var line := Vector3(0, 1.0 / span, -lo / span)
	if view == View.BACK:
		line = Vector3(0, -1.0 / span, (lo + span) / span)
	elif side:
		line = Vector3(1.0 / span, 0, -lo / span)
	mat.set_shader_parameter("depth_line", line)
	mat.set_shader_parameter("aisle_slope", stairs.slope)
	mat.set_shader_parameter("aisle_centres", stairs.centres)
	mat.set_shader_parameter("aisle_count", stairs.centres.size())
	mat.set_shader_parameter("aisle_width", AISLE_WIDTH)
	mat.set_shader_parameter("depth_range", Vector2(lo, hi))
	mat.set_shader_parameter("seat_colour", _rgb(seats))
	for k in 2:
		var team: Array = home if k == 0 else away
		var pair: Array = team if team.size() == 2 else [Color.WHITE, Color(0.2, 0.2, 0.2)]
		var prefix := "home_" if k == 0 else "away_"
		mat.set_shader_parameter(prefix + "a", _rgb(pair[0]))
		mat.set_shader_parameter(prefix + "b", _rgb(pair[1]))
	var vp := SubViewport.new()
	vp.size = Vector2i(w, h) * SCALE
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var rect := ColorRect.new()
	rect.size = Vector2(vp.size)
	rect.material = mat
	var part := Control.new()   # the part on screen (show_part): the rest isn't drawn
	part.size = rect.size
	part.clip_contents = true
	part.add_child(rect)
	vp.add_child(part)
	var tex := CanvasTexture.new()
	tex.diffuse_texture = vp.get_texture()
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST   # sharp pixels, as the players (17 Dec; was LINEAR)
	return {"viewport": vp, "material": mat, "texture": tex, "part": part}


## Somebody to spot (v2_hidden.gd) takes the seat of a fan, the n-th of them as it were. Where he sits (the band's px), or
## (-1, -1) if there's nobody to swap with.
static func hide(band: Dictionary, who: int, n: int) -> Vector2:
	var mat: ShaderMaterial = band.material
	var a: Image = (mat.get_shader_parameter("fans_a") as ImageTexture).get_image()
	var cell: Vector2 = mat.get_shader_parameter("cell")
	var size := a.get_size()
	var start := n % (size.x * size.y)
	for i in size.x * size.y:
		var k := (start + i * 7919) % (size.x * size.y)
		var at := Vector2i(k % size.x, k / size.x)
		var c := a.get_pixelv(at)
		if c.a8 & 3 != 2 or c.a8 & 8 != 0:      # nobody there, or a flag
			continue
		a.set_pixelv(at, Color8(who, 0, 0, 3 | (c.a8 & 4) | 32))
		mat.set_shader_parameter("fans_a", ImageTexture.create_from_image(a))
		var looks: Image = (mat.get_shader_parameter("fans_b") as ImageTexture).get_image()
		var b := looks.get_pixelv(at)
		b.r8 = (b.r8 & 63) | (64 if who == 1 else 0)      # nobody's child
		looks.set_pixelv(at, b)
		mat.set_shader_parameter("fans_b", ImageTexture.create_from_image(looks))
		var view: int = mat.get_shader_parameter("view")
		var o := _origin(View.RIGHT if view == 2 else View.FRONT, cell, at.x, at.y)
		var curve: Vector3 = mat.get_shader_parameter("curve")
		var angled: bool = mat.get_shader_parameter("curve_angled")
		if past(curve, o.y if view == 2 else o.x) > 0.0:
			if view == 2: o.x = bend(curve, angled, o.x, o.y)
			else: o.y = bend(curve, angled, o.y, o.x)
		if mat.get_shader_parameter("mirror"):
			o.x = (mat.get_shader_parameter("band") as Vector2).x - o.x
		return o
	return Vector2(-1, -1)


## Only the part of the band's picture in `seen` (its own pitch pixels), and a little round it, is drawn (the owner,
## 20 Dec: the Steam Deck fell from 60 to 40 frames a second at corners and crosses; a stand is up to 1,860 px
## long, the screen shows 256 to 512 of them, and every fan costs the graphics card the same seen or not).
const PART_MARGIN := 12.0    # the camera's way between redraws
static func part_drawn(band: Dictionary, seen: Rect2) -> bool:
	var part: Control = band.part
	return Rect2(part.position, part.size).grow(1.0).encloses(Rect2(seen.position * SCALE, seen.size * SCALE).intersection(Rect2(Vector2.ZERO, Vector2((band.viewport as SubViewport).size))))


static func show_part(band: Dictionary, seen: Rect2) -> void:
	var part: Control = band.part
	var whole := Rect2(Vector2.ZERO, Vector2((band.viewport as SubViewport).size))
	var r := Rect2(((seen.position - Vector2.ONE * PART_MARGIN) * SCALE).floor(), ((seen.size + Vector2.ONE * PART_MARGIN * 2.0) * SCALE).ceil()).intersection(whole)
	if part.position == r.position and part.size == r.size:
		return
	part.position = r.position
	part.size = r.size
	(part.get_child(0) as Control).position = -r.position


## How far a point (along the stand, across its depth) is from the middle of the nearest flight
## of stairs, along the stand, and that flight's number: Vector2(offset, k). stairs: _walkways().
static func stair_offset(stairs: Dictionary, along: float, across: float) -> Vector2:
	var s: float = along - stairs.slope * across
	var best := Vector2(INF, -1)
	var centres: PackedFloat32Array = stairs.centres
	for k in centres.size():
		if absf(s - centres[k]) < absf(best.x):
			best = Vector2(s - centres[k], k)
	return best


## The stand's walkways, from the light lines (_lines(); mirrored like the mask) between its back
## and front rows (lo, hi, across the depth): {slope, centres}, a flight of stairs centred where
## along - slope * across = each centre. The slope (-1 to 1 in 1/16ths) is the one that lines the
## light pixels up best (the largest sum of squares of their counts along the stand); a walkway
## is a run of counts of WALK_FILL or more of the stand's depth, and its flight goes just past its
## far edge. Each walkway is found on its own: the original's stands aren't regular (the vertical
## view's left stand has one every 192 px, then every 176 past the tunnel; the right stand every
## 160). Fewer than two walkways: straight stairs every AISLE.
const WALK_FILL := 0.3
const MAX_STAIRS := 48       # crowd.gdshader aisle_centres
static func _walkways(line: PackedByteArray, w: int, h: int, side: bool, mirror: bool, lo: int, hi: int) -> Dictionary:
	var length := h if side else w
	var straight := PackedFloat32Array()
	for k in mini(int(length / AISLE) + 1, MAX_STAIRS):
		straight.append((k + 0.5) * AISLE)
	var plain := {"slope": 0.0, "centres": straight}
	var depth := hi - lo
	var pts := PackedInt32Array()       # (along, across from lo) pairs
	for y in h:
		for x in w:
			if line[y * w + x] == 0:
				continue
			var bx := w - 1 - x if mirror else x
			var d := bx if side else y
			if d >= lo and d <= hi:
				pts.append(y if side else bx)
				pts.append(d - lo)
	if pts.size() < 80 or depth < 8:
		return plain
	var size := length + 2 * depth + 2
	var best := PackedFloat32Array()
	var best_m := 0.0
	var best_score := -1.0
	for s in [0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6, 7, -7, 8, -8, 9, -9, 10, -10, 11, -11, 12, -12, 13, -13, 14, -14, 15, -15, 16, -16]:
		var m := float(s) / 16.0
		var hist := PackedFloat32Array()
		hist.resize(size)
		for j in range(0, pts.size(), 2):
			hist[int(roundf(pts[j] - m * pts[j + 1])) + depth + 1] += 1.0
		var score := 0.0
		for v in hist:
			score += v * v
		if score > best_score:
			best_score = score
			best_m = m
			best = hist
	# Bin i is along - m * (across - lo) = i - depth - 1; in band terms, add m * lo.
	var centres := PackedFloat32Array()
	var need := WALK_FILL * depth
	var i := 0
	while i < size and centres.size() < MAX_STAIRS:
		if best[i] < need:
			i += 1
			continue
		var e := i
		while e + 1 < size and best[e + 1] >= need:
			e += 1
		var c := float(e - depth - 1) + best_m * lo + 0.5 + AISLE_WIDTH * 0.5
		# A walkway's two edges (a post and its shadow line) are one walkway.
		if not centres.is_empty() and c - centres[centres.size() - 1] < AISLE_WIDTH * 2:
			centres[centres.size() - 1] = c
		else:
			centres.append(c)
		i = e + 1
	if centres.size() < 2:
		return plain
	return {"slope": best_m, "centres": centres}


## A man, woman or child (Who) in seat (c, r): families sit four together along a row.
static func _who(side: bool, c: int, r: int, seed: int, hs: int) -> int:
	var n := r if side else c
	var other := c if side else r
	if _hash(n / 4, other, seed + 7) % 100 < FAMILY:
		return [Who.MAN, Who.WOMAN, Who.CHILD, Who.CHILD][n % 4]
	var k := (hs >> 11) % 100
	if k < CHILDREN:
		return Who.CHILD
	return Who.WOMAN if k < CHILDREN + WOMEN else Who.MAN


static func _rgb(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)


## A seat's place (the fan's middle across, the top of the head down), as the shader has it.
static func _origin(view: int, cell: Vector2, c: int, r: int) -> Vector2:
	if view == View.RIGHT:
		return Vector2(c * cell.x + cell.x * 0.5, (2 * r + (c & 1)) * cell.y * 0.5)
	var off := cell.x * 0.5 if r & 1 else 0.0
	return Vector2(c * cell.x + off + cell.x * 0.5, r * cell.y)


## True when the fan's head and body fall on crowd pixels.
static func _seat(md: PackedByteArray, w: int, h: int, o: Vector2) -> bool:
	for d in [Vector2(0, 2), Vector2(-2, 5), Vector2(2, 5), Vector2(0, 7.5)]:
		var p := Vector2i((o + d).floor())
		if p.x < 0 or p.y < 0 or p.x >= w or p.y >= h or md[(p.y * w + p.x) * 2] == 0:
			return false
	return true


## Where seats may go (LA8 bytes): the crowd pixels are a scattered speckle, so the area is
## every pixel with enough crowd pixels within RADIUS, less the light lines of the gangways and
## posts (line, from _lines()), which stay drawn over the seats.
const RADIUS := 3
const NEED := 10             # of the (2 * RADIUS + 1)^2 pixels around
const LINE := 6
const GAP := 24              # widest gap filled across the depth
static func _solid(band: Image, crowd: PackedInt32Array, line: PackedByteArray) -> PackedByteArray:
	var w := band.get_width()
	var h := band.get_height()
	var sw := w + 1
	var sat := PackedInt32Array()   # summed-area table of crowd pixels
	sat.resize(sw * (h + 1))
	var hit := PackedByteArray()
	hit.resize(w * h)
	for i in crowd:
		hit[i] = 1
	for y in h:
		var run := 0
		for x in w:
			run += hit[y * w + x]
			sat[(y + 1) * sw + x + 1] = sat[y * sw + x + 1] + run
	var md := PackedByteArray()
	md.resize(w * h * 2)
	for y in h:
		var y0 := maxi(y - RADIUS, 0)
		var y1 := mini(y + RADIUS + 1, h)
		for x in w:
			if line[y * w + x] == 1:
				continue
			var x0 := maxi(x - RADIUS, 0)
			var x1 := mini(x + RADIUS + 1, w)
			var n := sat[y1 * sw + x1] - sat[y0 * sw + x1] - sat[y1 * sw + x0] + sat[y0 * sw + x0]
			if n >= NEED:
				md[(y * w + x) * 2] = 255
				md[(y * w + x) * 2 + 1] = 255
	# Fill short gaps (GAP or less) that no light line crosses, across the stand's depth and then
	# along it: the back rows of each tier and patches of the stand art have grass-coloured
	# specks, which the crowd finder leaves out.
	for across in [w > h, w <= h]:
		var lanes := w if across else h
		var depth := h if across else w
		for lane in lanes:
			var last := -1
			var crossed := false
			for d in depth:
				var i := (d * w + lane) if across else (lane * w + d)
				if line[i] == 1:
					crossed = true
				elif md[i * 2] == 255:
					if last >= 0 and not crossed and d - last > 1 and d - last <= GAP:
						for g in range(last + 1, d):
							var j := (g * w + lane) if across else (lane * w + g)
							md[j * 2] = 255
							md[j * 2 + 1] = 255
					last = d
					crossed = false
	return md


## The light lines of the gangways and posts (runs of LINE or more light pixels across or down),
## one byte a pixel (1: on a line).
static func _lines(band: Image) -> PackedByteArray:
	var w := band.get_width()
	var h := band.get_height()
	var px := band.get_data()
	var light := PackedByteArray()
	light.resize(w * h)
	for i in w * h:
		if int(px[i * 4]) + px[i * 4 + 1] + px[i * 4 + 2] >= 470:
			light[i] = 1
	var line := PackedByteArray()
	line.resize(w * h)
	for y in h:                      # runs across
		var x := 0
		while x < w:
			if light[y * w + x] == 0:
				x += 1
				continue
			var e := x
			while e < w and light[y * w + e] == 1:
				e += 1
			if e - x >= LINE:
				for k in range(x, e):
					line[y * w + k] = 1
			x = e
	for x in w:                      # runs down
		var y := 0
		while y < h:
			if light[y * w + x] == 0:
				y += 1
				continue
			var e := y
			while e < h and light[e * w + x] == 1:
				e += 1
			if e - y >= LINE:
				for k in range(y, e):
					line[k * w + x] = 1
			y = e
	return line


static func _hash(x: int, y: int, seed: int) -> int:
	var v := (x * 73856093) ^ (y * 19349663) ^ (seed * 83492791)
	v = (v ^ (v >> 13)) * 1274126177
	return (v ^ (v >> 16)) & 0x7fffffff
