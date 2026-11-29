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
const SCALE := 3                 # picture pixels per pitch pixel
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
const FLAG := 3              # % of team-coloured fans with a flag
const SCARF := 14            # % with a scarf (held up while the home end sings, and after goals)
const HAT := 8               # % in a bobble hat
const CAP := 14              # % in a peaked cap (owner, 28 Nov: "some of the crowd with hats or caps")
## Who they are (owner, 28 Nov: "show there are males, females, kids, families"): per seat a
## man, woman or child; FAMILY % of each four seats together are a family (man, woman, two
## children); otherwise WOMEN % women and CHILDREN % children.
const EMPTY := 3.0           # % of seats empty at a full ground
const FAMILY := 10
const WOMEN := 32
const CHILDREN := 5
enum Who { MAN, WOMAN, CHILD }
## Stairs (owner, 28 Nov): a gangway every AISLE pixels along each stand, AISLE_WIDTH wide, with
## no seats on it; sellers with trays walk some of them (the shader). Was 6 wide, with the fans
## either side drawn over it; 29 Nov, the owner couldn't see them: now 9 wide and kept clear.
const AISLE := 112.0
const AISLE_WIDTH := 9.0
const SHADER := preload("res://shaders/crowd.gdshader")


## band: the stand area of the pitch picture (RGBA8). crowd: indices (y * width + x) of its
## crowd pixels. view: which way the fans face (View). home, away: each team's [main, second]
## colours. seats: the seats' colour. attendance: 0-1, the share of seats taken (front rows fill
## first). away_end: the stretch of this stand, as fractions of its length (Vector2(from, to)),
## given to the away fans (Vector2.ZERO: none), with empty seats either side. shadow: the strip
## in the roof's shadow (empty: no roof).
## Returns {viewport: SubViewport (add it to the tree), material: ShaderMaterial (its time,
## level, joy and chant are set each frame), texture: the band's picture, to draw at the band's
## place and size}; empty if the band has no seats.
static func band(band_img: Image, crowd: PackedInt32Array, view: int, home: Array, away: Array, seats: Color, attendance: float, seed: int, away_end := Vector2.ZERO, shadow := Rect2i()) -> Dictionary:
	var w := band_img.get_width()
	var h := band_img.get_height()
	var md := _solid(band_img, crowd)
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
				var p := x if side else y
				lo = mini(lo, p)
				hi = maxi(hi, p)
	if hi < 0:
		return {}
	var span := float(maxi(hi - lo, 1))
	var length := float(h if side else w)
	var a := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
	var b := Image.create(cols, rows, false, Image.FORMAT_RGBA8)
	var any := false
	for r in rows:
		for c in cols:
			var o := _origin(view, cell, c, r)
			if not _seat(md, w, h, o):
				continue
			var along := o.y if side else o.x
			if absf(along - (floorf(along / AISLE) + 0.5) * AISLE) < AISLE_WIDTH * 0.5 + 2.5:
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
			# Where the crowd is thin, the front rows (nearest the pitch) fill first.
			var p := o.x if side else o.y + 5.0
			var depth := clampf((lo + span - p) / span if view == View.BACK else (p - lo) / span, 0.0, 1.0)
			# The odd empty seat even when full (owner, 28 Nov): EMPTY %.
			var fill := clampf(1.0 - (1.0 - attendance) * 2.0 * (1.0 - depth), 0.0, 1.0 - EMPTY / 100.0)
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
				if (hs >> 4) % 100 < FLAG:
					bits |= 8
				elif (hs >> 3) % 100 < SCARF:
					bits |= 16
				if (hs >> 5) % 100 < HAT:
					bits |= 32
				if (hs >> 6) % 100 < 30:
					bits |= 64
			if bits & 32 == 0 and (hs >> 9) % 100 < CAP:
				bits |= 128
			a.set_pixel(c, r, Color8(shirt.r8, shirt.g8, shirt.b8, bits))
			var looks: int = ((hs >> 16) % 4) | (((hs >> 19) % 5) << 2) | (((hs >> 13) % 4) << 5)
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
	mat.set_shader_parameter("px", 1.0 / SCALE)
	mat.set_shader_parameter("shadow", Vector4(shadow.position.x, shadow.position.y, shadow.size.x, shadow.size.y))
	# Depth shade: 0 at the back row, 1 at the front.
	var line := Vector3(0, 1.0 / span, -lo / span)
	if view == View.BACK:
		line = Vector3(0, -1.0 / span, (lo + span) / span)
	elif side:
		line = Vector3(1.0 / span, 0, -lo / span)
	mat.set_shader_parameter("depth_line", line)
	mat.set_shader_parameter("aisle_period", AISLE)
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
	vp.add_child(rect)
	var tex := CanvasTexture.new()
	tex.diffuse_texture = vp.get_texture()
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	return {"viewport": vp, "material": mat, "texture": tex}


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
## posts (runs of LINE or more light pixels across or down), which stay drawn over the seats.
const RADIUS := 3
const NEED := 10             # of the (2 * RADIUS + 1)^2 pixels around
const LINE := 6
const GAP := 24              # widest gap filled across the depth
static func _solid(band: Image, crowd: PackedInt32Array) -> PackedByteArray:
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


static func _hash(x: int, y: int, seed: int) -> int:
	var v := (x * 73856093) ^ (y * 19349663) ^ (seed * 83492791)
	v = (v ^ (v >> 13)) * 1274126177
	return (v ^ (v >> 16)) & 0x7fffffff
