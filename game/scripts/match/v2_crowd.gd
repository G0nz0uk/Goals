extends RefCounted
## v2 crowd: rows of seats with people in them (owner, 27 Nov: "the crowds are bad", "close to
## the sensible soccer ones"; later: "there needs to be seats and people"). In the style of
## Sensible World of Soccer's stands (reference/sensible2 frame 496: small separate fans in
## rows, empty seats showing as seats); v2 draws its own, nothing of Sensible Soccer's is copied.
##
## build() takes a stand band of the pitch picture and the crowd pixels found in it (MatchView:
## the original's speckle) and returns calm and excited animation frames. The band is laid out
## as a terrace: rows of seats parallel to the touchline on concrete steps, a person in most
## seats. Everyone is drawn upright on screen (the game's view: the camera is south of the
## pitch, players stand upright) facing the pitch, so each stand has its own view of them:
##  - FRONT: the horizontal view's top stand, faces towards the camera;
##  - BACK: its bottom stand, backs of heads, the seat backs in front of the people;
##  - RIGHT, LEFT: the vertical view's left and right stands, side on.
## Seats and fans are drawn top to bottom, so a fan's legs go behind the head below. Only whole
## seats are drawn, clipped to the crowd pixels, so gangways, walls and the tunnel stay as they
## are. Presentation only; the look is fixed by a hash of each seat's place, so it is the same
## every match at the same ground.

enum View { FRONT, BACK, RIGHT, LEFT }
enum Shape { STILL, ARMS_UP, CLAP }
const FRAMES := 4

## Seat spacing (across, down) by view: front and back, shoulder to shoulder 8 apart in rows
## 8 deep, each fan 11 tall so heads come up over the legs of the row behind (packed as Sensible
## World of Soccer's crowd, reference/sensible3 frame 1076); side on, rows 9 across, a seat
## every 7 down.
const STEP := {View.FRONT: Vector2i(8, 8), View.BACK: Vector2i(8, 8), View.RIGHT: Vector2i(9, 7), View.LEFT: Vector2i(9, 7)}

const TERRACE := Color8(0x2a, 0x2a, 0x30)    # concrete steps
const NOSING := Color8(0x4a, 0x4a, 0x55)     # each step's front edge
const SKINS := [Color8(0xee, 0xaa, 0x77), Color8(0xdd, 0x88, 0x55), Color8(0xaa, 0x66, 0x33), Color8(0x66, 0x33, 0x11)]
const HAIRS := [Color8(0x22, 0x11, 0x00), Color8(0x55, 0x33, 0x11), Color8(0xcc, 0x99, 0x33), Color8(0xbb, 0x44, 0x11), Color8(0x88, 0x88, 0x88)]
const TROUSERS := [Color8(0x22, 0x22, 0x33), Color8(0x33, 0x44, 0x66), Color8(0x44, 0x44, 0x44), Color8(0x55, 0x44, 0x33)]
## Plain tops for the fans who don't wear their team's colours.
const NEUTRAL := [Color8(0xee, 0xee, 0xee), Color8(0xaa, 0xaa, 0xaa), Color8(0x55, 0x55, 0x55),
	Color8(0x22, 0x22, 0x33), Color8(0x33, 0x44, 0x88), Color8(0x55, 0x77, 0xaa), Color8(0xbb, 0xaa, 0x88), Color8(0x66, 0x44, 0x22)]
## Owner, 27 Nov: home and away supporters in sections, some in plain tops, and flags.
const HOME_COLOURS := 85     # % of the home sections in the home team's colours
const AWAY_COLOURS := 90     # % of the away section in the away team's
const FLAGS := [3, 8]        # % of team-coloured fans with a flag, calm / after a goal
const POLE := Color8(0x66, 0x66, 0x66)

## Sprites, lit from the top left. Seat: B back, b back's shade, P pan, p shade and legs.
## People: H hair, h its highlight, F skin, f its shade, C shirt, c its highlight, D its shade,
## L trousers. The seat is drawn behind the person, except the back view's seat backs
## ("front"), which are drawn over them.
const SEAT := {
	View.FRONT: ["........", "........", "........", "........", ".BBBBBB.", ".BBBBBB.", ".bbbbbb.", ".PPPPPP.", ".p....p.", "........", "........"],
	View.BACK: ["........", "........", "........", "........", "........", ".PPPPPP.", "........", "........", "........", "........", "........"],
	View.RIGHT: [".........", ".........", ".........", ".........", ".B.......", ".B.......", ".B.......", ".BPPPPP..", ".b.p...p.", ".........", "........."],
}
const SEAT_FRONT := {
	View.BACK: ["........", "........", "........", "........", "........", "........", ".BBBBBB.", ".BBBBBB.", ".BBBBBB.", ".bbbbbb.", "........"],
}
const PEOPLE := {
	View.FRONT: {
		Shape.STILL: ["..hhHH..", ".hHHHHH.", ".HFFFfH.", "..FFFf..", ".cCCCCD.", "cCCCCCDD", "FcCCCCDf", ".cCCCCD.", ".LLLLLL.", ".LL..LL.", "........"],
		Shape.ARMS_UP: ["F.hhHH.f", "ChHHHHHD", "cHFFFfHD", "c.FFFf.D", "cCCCCCDD", ".cCCCCD.", ".cCCCCD.", ".cCCCCD.", ".LLLLLL.", ".LL..LL.", "........"],
		Shape.CLAP: ["..hhHH..", ".hHHHHH.", ".HFFFfH.", "..FFFf..", ".cCCCCD.", "cCCFfCDD", ".cCFfCD.", ".cCCCCD.", ".LLLLLL.", ".LL..LL.", "........"],
	},
	View.BACK: {
		Shape.STILL: ["..hhHH..", ".hHHHHH.", ".HHHHHH.", "..fFFf..", ".cCCCCD.", "cCCCCCDD", ".cCCCCD.", ".cCCCCD.", "........", "........", "........"],
		Shape.ARMS_UP: ["F.hhHH.f", "ChHHHHHD", "cHHHHHHD", "c.fFFf.D", "cCCCCCDD", ".cCCCCD.", ".cCCCCD.", ".cCCCCD.", "........", "........", "........"],
		Shape.CLAP: ["..hhHH..", ".hHHHHH.", ".HHHHHH.", "..fFFf..", "CcCCCCDD", ".cCCCCD.", ".cCCCCD.", ".cCCCCD.", "........", "........", "........"],
	},
	View.RIGHT: {
		Shape.STILL: ["..hHH....", ".hHHHF...", ".HHFFFF..", "..HFFFf..", "...fF....", "..cCCCC..", "..cCCCDF.", "..cCLLLLL", "......LL.", "......LL.", "........."],
		Shape.ARMS_UP: ["..hHH.F..", ".hHHHFC..", ".HHFFFC..", "..HFFFC..", "...fFC...", "..cCCCC..", "..cCCCD..", "..cCLLLLL", "......LL.", "......LL.", "........."],
		Shape.CLAP: ["..hHH....", ".hHHHF...", ".HHFFFF..", "..HFFFf..", "...fF....", "..cCCCCF.", "..cCCCDF.", "..cCLLLLL", "......LL.", "......LL.", "........."],
	},
}


## band: the stand area of the pitch picture (RGBA8). crowd: indices (y * width + x) of its
## crowd pixels. view: which way the fans face (View). home, away: each team's [main, second]
## colours. seats: the seats' colour. attendance: 0-1, the share of seats taken. away_end: the
## stretch of this stand, as fractions of its length (Vector2(from, to)), given to the away
## fans (Vector2.ZERO: none), with empty seats either side to keep the two sets of supporters
## apart. shadow: the strip of the band in the roof's shadow (empty: no roof).
## Returns [calm frames, excited frames], FRAMES Images each, the size of band, clear outside
## the crowd pixels.
static func build(band: Image, crowd: PackedInt32Array, view: int, home: Array, away: Array, seats: Color, attendance: float, seed: int, away_end := Vector2.ZERO, shadow := Rect2i()) -> Array:
	var w := band.get_width()
	var h := band.get_height()
	var md := _solid(band, crowd)
	var mask := Image.create_from_data(w, h, false, Image.FORMAT_LA8, md)
	# The left-facing stand is the right-facing one mirrored.
	var mirror := view == View.LEFT
	if mirror:
		view = View.RIGHT
		mask.flip_x()
		md = mask.get_data()
		if shadow.has_area():
			shadow.position.x = w - shadow.end.x
	var step: Vector2i = STEP[view]
	var along_x := view != View.RIGHT
	var length := float(w if along_x else h)
	var seat_colours := {"B": seats, "b": seats.darkened(0.35), "P": seats.lightened(0.15), "p": seats.darkened(0.6)}
	var seat_back: Image = _image(SEAT[view], seat_colours)
	var seat_front: Image = _image(SEAT_FRONT[view], seat_colours) if SEAT_FRONT.has(view) else null
	var size := seat_back.get_size()
	var head_x := 3
	var terrace := _terrace(w, h, view, step)
	# The stand's extent across its depth (where the crowd is), back row to front row.
	var across_x := view == View.RIGHT
	var lo := 1 << 30
	var hi := -1
	for y in range(0, h, 2):
		for x in range(0, w, 2):
			if md[(y * w + x) * 2] != 0:
				var p := x if across_x else y
				lo = mini(lo, p)
				hi = maxi(hi, p)
	var span := float(maxi(hi - lo, 1))
	var cache := {}
	var out := [[], []]
	for mood in 2:
		for f in FRAMES:
			var canvas := terrace.duplicate()
			for y in range(0, h - step.y + 1, step.y):
				for x in range(0, w - step.x + 1, step.x):
					if not _whole(md, w, Rect2i(x, y, step.x, step.y)):
						continue
					var hs := _hash(x, y, seed)
					var t := float(x + step.x / 2 if along_x else y + step.y / 2) / length
					var section := 0                      # 0 home, 1 away, -1 the empty seats between
					if away_end != Vector2.ZERO:
						var gap := 10.0 / length
						if t >= away_end.x and t <= away_end.y:
							section = 1
						elif t >= away_end.x - gap and t <= away_end.y + gap:
							section = -1
					var at := Vector2i(x, y)
					canvas.blend_rect(seat_back, Rect2i(Vector2i.ZERO, size), at)
					# Where the crowd is thin, the front rows (in the camera's view) fill first.
					var p := float((x + step.x / 2) if across_x else (y + step.y / 2))
					var depth := clampf((lo + span - p) / span if view == View.BACK else (p - lo) / span, 0.0, 1.0)
					var fill := 1.0 if attendance >= 1.0 else clampf(attendance * (0.5 + depth), 0.0, 1.0)
					if section < 0 or float(hs % 1000) / 1000.0 >= fill:
						if seat_front:
							canvas.blend_rect(seat_front, Rect2i(Vector2i.ZERO, size), at)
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
					var legs: int = (hs >> 13) % TROUSERS.size()
					var pose := _pose(hs, mood, f)
					var key := "%s|%d|%d|%d|%d" % [shirt.to_html(false), skin, hair, legs, pose[0]]
					if not cache.has(key):
						cache[key] = _image(PEOPLE[view][pose[0]], {"H": HAIRS[hair], "h": (HAIRS[hair] as Color).lightened(0.3),
							"F": SKINS[skin], "f": (SKINS[skin] as Color).darkened(0.2), "C": shirt, "c": shirt.lightened(0.25),
							"D": shirt.darkened(0.3), "L": TROUSERS[legs]})
					canvas.blend_rect(cache[key], Rect2i(Vector2i.ZERO, size), at - Vector2i(0, pose[1]))
					if seat_front:
						canvas.blend_rect(seat_front, Rect2i(Vector2i.ZERO, size), at)
					if colours and (hs >> 4) % 100 < FLAGS[mood]:
						# Held up beside the head; the next seats down are drawn over its foot.
						var fkey := "flag|%s|%s|%d" % [(team[0] as Color).to_html(false), (team[1] as Color).to_html(false), f % 2]
						if not cache.has(fkey):
							cache[fkey] = _flag(team[0], team[1], f % 2)
						canvas.blend_rect(cache[fkey], Rect2i(0, 0, FLAG_W, FLAG_H), at + Vector2i(head_x + 1, 3 - FLAG_H - pose[1]))
			if shadow.has_area():
				for y in range(shadow.position.y, mini(shadow.end.y, h)):
					for x in range(maxi(shadow.position.x, 0), mini(shadow.end.x, w)):
						canvas.set_pixel(x, y, canvas.get_pixel(x, y).darkened(0.5))
			var frame := Image.create(w, h, false, Image.FORMAT_RGBA8)
			frame.blit_rect_mask(canvas, mask, Rect2i(0, 0, w, h), Vector2i.ZERO)
			if mirror:
				frame.flip_x()
			out[mood].append(frame)
	return out


## The bare terrace: concrete with a lighter front edge to each row of seats (the bottom of a
## row front and back on; side on, the edge towards the pitch).
static func _terrace(w: int, h: int, view: int, step: Vector2i) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(TERRACE)
	if view == View.RIGHT:
		for x in range(step.x - 1, w, step.x):
			img.fill_rect(Rect2i(x, 0, 1, h), NOSING)
	else:
		for y in range(step.y - 1, h, step.y):
			img.fill_rect(Rect2i(0, y, w, 1), NOSING)
	return img


## True when the whole cell (corners, middle) is crowd.
static func _whole(md: PackedByteArray, w: int, r: Rect2i) -> bool:
	for p in [r.position + Vector2i(1, 1), Vector2i(r.end.x - 2, r.position.y + 1), Vector2i(r.position.x + 1, r.end.y - 2),
			r.end - Vector2i(2, 2), r.get_center()]:
		if md[(p.y * w + p.x) * 2] == 0:
			return false
	return true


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


## Each fan's pose in a frame, [shape, pixels raised]: calm, most sit still and a few bob or
## clap; after a goal most are up with their arms in the air, jumping, out of step.
static func _pose(hs: int, mood: int, f: int) -> Array:
	var phase := (hs >> 22) % FRAMES
	var beat := (f + phase) % FRAMES
	var kind := (hs >> 25) % 100
	if mood == 0:
		if kind < 12:
			return [Shape.STILL, 1 if beat < 2 else 0]
		if kind < 18:
			return [Shape.CLAP if beat % 2 == 0 else Shape.STILL, 0]
		if kind < 21:
			return [Shape.ARMS_UP, 0]
		return [Shape.STILL, 0]
	if kind < 65:
		return [Shape.ARMS_UP, 2 if beat % 2 == 0 else 1]
	if kind < 85:
		return [Shape.CLAP if beat % 2 == 0 else Shape.ARMS_UP, 1]
	return [Shape.STILL, 1 if beat < 2 else 0]


## A sprite from rows of letters, each letter's colour from colours ("." and others: clear).
static func _image(rows: Array, colours: Dictionary) -> Image:
	var img := Image.create((rows[0] as String).length(), rows.size(), false, Image.FORMAT_RGBA8)
	for y in rows.size():
		var line: String = rows[y]
		for x in line.length():
			if colours.has(line[x]):
				img.set_pixel(x, y, colours[line[x]])
	return img


static func _hash(x: int, y: int, seed: int) -> int:
	var v := (x * 73856093) ^ (y * 19349663) ^ (seed * 83492791)
	v = (v ^ (v >> 13)) * 1274126177
	return (v ^ (v >> 16)) & 0x7fffffff
