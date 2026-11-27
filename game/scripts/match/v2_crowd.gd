extends RefCounted
## v2 crowd of little people (owner, 27 Nov: "the crowds are bad", "they need to be close to
## the sensible soccer ones"). Sensible World of Soccer's stands (reference/sensible2 frame
## 496) are rows of small separate fans: a skin-coloured head with hair, shoulders in a shirt
## colour (mostly the teams'), many with arms up, packed tight on black, each row half hidden
## by the row in front; empty seats show as coloured stripes. v2 draws its own fans in that
## style; nothing of Sensible Soccer's is copied.
##
## build() takes a stand band of the pitch picture and the crowd pixels found in it (MatchView:
## the original's speckle) and returns calm and excited animation frames. Fans sit on a grid
## (STEP_X by STEP_Y, alternate rows staggered), drawn back to front so each row overlaps the
## one behind, clipped to the crowd pixels so gangways, walls and the tunnel stay as they are.
## Presentation only; the look is fixed by a hash of each fan's place, so it is the same every
## match at the same ground.

const W := 7                 # fan sprite size
const H := 9
const STEP_X := 6
const STEP_Y := 6
const FRAMES := 4
enum Pose { STILL, BOB, ARMS_UP, CLAP }

const BACK := Color8(0x11, 0x11, 0x11)
const SKINS := [Color8(0xee, 0xaa, 0x77), Color8(0xdd, 0x88, 0x55), Color8(0xaa, 0x66, 0x33), Color8(0x66, 0x33, 0x11)]
const HAIRS := [Color8(0x22, 0x11, 0x00), Color8(0x55, 0x33, 0x11), Color8(0xcc, 0x99, 0x33), Color8(0xbb, 0x44, 0x11), Color8(0x88, 0x88, 0x88)]
## Plain tops for the fans who don't wear their team's colours.
const NEUTRAL := [Color8(0xee, 0xee, 0xee), Color8(0xaa, 0xaa, 0xaa), Color8(0x55, 0x55, 0x55),
	Color8(0x22, 0x22, 0x33), Color8(0x33, 0x44, 0x88), Color8(0x55, 0x77, 0xaa), Color8(0xbb, 0xaa, 0x88), Color8(0x66, 0x44, 0x22)]
## Owner, 27 Nov: home and away supporters in sections, some in plain tops, and flags.
const HOME_COLOURS := 60     # % of the home sections in the home team's colours
const AWAY_COLOURS := 70     # % of the away section in the away team's
const FLAGS := [3, 8]        # % of team-coloured fans with a flag, calm / after a goal
const POLE := Color8(0x66, 0x66, 0x66)

## Sprite rows: H hair, S skin, C shirt, D shirt shade, . clear.
const SPRITES := {
	Pose.STILL: ["..HHH..", ".HSSSH.", "..SSS..", "..SSS..", ".CCCCD.", "CCCCCDD", "SCCCCDS", ".CCCCD.", ".CCCCD."],
	Pose.BOB: [".......", "..HHH..", ".HSSSH.", "..SSS..", "..SSS..", ".CCCCD.", "CCCCCDD", "SCCCCDS", ".CCCCD."],
	Pose.ARMS_UP: ["S.HHH.S", "C.SSS.D", "C.SSS.D", "CCSSSDD", ".CCCCD.", ".CCCCD.", ".CCCCD.", ".CCCCD.", ".CCCCD."],
	Pose.CLAP: ["..HHH..", ".HSSSH.", "..SSS..", "..SSS..", ".CSSCD.", "CCCCCDD", ".CCCCD.", ".CCCCD.", ".CCCCD."],
}


## band: the stand area of the pitch picture (RGBA8). crowd: indices (y * width + x) of its
## crowd pixels. home, away: each team's [main, second] colours. seats: the colour of empty
## seats. attendance: 0-1, the share of seats taken. away_end: the stretch of this stand, as
## fractions of its length (Vector2(from, to)), given to the away fans (Vector2.ZERO: none),
## with a row of empty seats either side to keep the two sets of supporters apart.
## Returns [calm frames, excited frames], FRAMES Images each, the size of band, clear outside
## the crowd pixels.
static func build(band: Image, crowd: PackedInt32Array, home: Array, away: Array, seats: Color, attendance: float, seed: int, away_end := Vector2.ZERO) -> Array:
	var w := band.get_width()
	var h := band.get_height()
	var md := _solid(band, crowd)
	var mask := Image.create_from_data(w, h, false, Image.FORMAT_LA8, md)
	var along_x := w > h
	var length := float(w if along_x else h)
	var cache := {}
	var out := [[], []]
	var seat := _seat_sprite(seats)
	for mood in 2:
		for f in FRAMES:
			var canvas := Image.create(w, h, false, Image.FORMAT_RGBA8)
			canvas.fill(BACK)
			var row := 0
			for y in range(-2, h, STEP_Y):
				var stagger := (STEP_X / 2) if row % 2 == 1 else 0
				var flags := []
				for x in range(-stagger, w, STEP_X):
					# Only where the fan's middle is crowd.
					var cx := clampi(x + 3, 0, w - 1)
					var cy := clampi(y + 4, 0, h - 1)
					if md[(cy * w + cx) * 2] == 0:
						continue
					var hs := _hash(x, y, seed)
					var t := float(cx if along_x else cy) / length
					var section := 0                      # 0 home, 1 away, -1 the empty seats between
					if away_end != Vector2.ZERO:
						var gap := 8.0 / length
						if t >= away_end.x and t <= away_end.y:
							section = 1
						elif t >= away_end.x - gap and t <= away_end.y + gap:
							section = -1
					if section < 0 or float(hs % 1000) / 1000.0 >= attendance:
						canvas.blend_rect(seat, Rect2i(0, 0, W, H), Vector2i(x, y))
						continue
					var team: Array = away if section == 1 else home
					var colours := (hs >> 10) % 100 < (AWAY_COLOURS if section == 1 else HOME_COLOURS) and team.size() == 2
					var shirt: Color
					if colours:
						shirt = team[0] if (hs >> 7) % 3 != 0 else team[1]
					else:
						shirt = NEUTRAL[(hs >> 10) % NEUTRAL.size()]
					var skin: int = (hs >> 16) % SKINS.size()
					var hair: int = (hs >> 19) % HAIRS.size()
					var pose := _pose(hs, mood, f)
					var key := "%s|%d|%d|%d" % [shirt.to_html(false), skin, hair, pose]
					if not cache.has(key):
						cache[key] = _sprite(pose, shirt, SKINS[skin], HAIRS[hair])
					canvas.blend_rect(cache[key], Rect2i(0, 0, W, H), Vector2i(x, y))
					if colours and (hs >> 4) % 100 < FLAGS[mood]:
						flags.append([x, team])
				# Flags over this row's heads, under the next row's.
				for fl in flags:
					var fkey := "flag|%s|%s|%d" % [(fl[1][0] as Color).to_html(false), (fl[1][1] as Color).to_html(false), f % 2]
					if not cache.has(fkey):
						cache[fkey] = _flag(fl[1][0], fl[1][1], f % 2)
					canvas.blend_rect(cache[fkey], Rect2i(0, 0, FLAG_W, FLAG_H), Vector2i(fl[0] + 1, y - FLAG_H + 3))
				row += 1
			var frame := Image.create(w, h, false, Image.FORMAT_RGBA8)
			frame.blit_rect_mask(canvas, mask, Rect2i(0, 0, w, h), Vector2i.ZERO)
			out[mood].append(frame)
	return out


## A flag on a pole in the team's two colours (main above, second below), waving: each frame
## of a pair moves alternate pairs of columns up or down a pixel.
const FLAG_W := 9
const FLAG_H := 11
static func _flag(main: Color, second: Color, wave: int) -> Image:
	var img := Image.create(FLAG_W, FLAG_H, false, Image.FORMAT_RGBA8)
	for y in FLAG_H:
		img.set_pixel(0, y, POLE)
	for x in range(1, FLAG_W):
		var dy := 1 if ((x / 2) + wave) % 2 == 0 else 0
		for y in 5:
			img.set_pixel(x, y + dy, main if y < 3 else second)
	return img


## Where fans may stand (LA8 bytes): the crowd pixels are a scattered speckle, so the area is
## every pixel with enough crowd pixels within RADIUS, less the light lines of the gangways and
## posts (runs of LINE or more light pixels across or down), which stay drawn over the fans.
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


## Each fan's pose in a frame: calm, most stand still and a few bob or clap; after a goal most
## have their arms up and jump, out of step with each other.
static func _pose(hs: int, mood: int, f: int) -> int:
	var phase := (hs >> 22) % FRAMES
	var beat := (f + phase) % FRAMES
	var kind := (hs >> 25) % 100
	if mood == 0:
		if kind < 12:
			return Pose.BOB if beat < 2 else Pose.STILL
		if kind < 18:
			return Pose.CLAP if beat % 2 == 0 else Pose.STILL
		if kind < 21:
			return Pose.ARMS_UP
		return Pose.STILL
	if kind < 65:
		return Pose.ARMS_UP if beat % 2 == 0 else Pose.BOB
	if kind < 85:
		return Pose.CLAP if beat % 2 == 0 else Pose.ARMS_UP
	return Pose.BOB if beat < 2 else Pose.STILL


static func _sprite(pose: int, shirt: Color, skin: Color, hair: Color) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var shade := shirt.darkened(0.3)
	var rows: Array = SPRITES[pose]
	for y in H:
		var line: String = rows[y]
		for x in W:
			match line[x]:
				"H": img.set_pixel(x, y, hair)
				"S": img.set_pixel(x, y, skin)
				"C": img.set_pixel(x, y, shirt)
				"D": img.set_pixel(x, y, shade)
	return img


## An empty seat: two stripes of the seat colour with dark between, like a row of plastic seats.
static func _seat_sprite(colour: Color) -> Image:
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in range(2, H):
		var c := colour if y % 3 != 1 else colour.darkened(0.5)
		if y % 3 == 0:
			c = colour.darkened(0.75)
		for x in W - 1:
			img.set_pixel(x, y, c)
	return img


static func _hash(x: int, y: int, seed: int) -> int:
	var v := (x * 73856093) ^ (y * 19349663) ^ (seed * 83492791)
	v = (v ^ (v >> 13)) * 1274126177
	return (v ^ (v >> 16)) & 0x7fffffff
