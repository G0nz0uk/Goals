class_name StadiumPicture
extends RefCounted
## v2 (owner, 18 Dec: "when looking at teams stadiums and in career mode they should look like this sort of
## art and match the layout of the on the pitch and show upgraded areas"): a club's ground drawn from above and
## to one side, in pixels: v2's own drawing, made here, no picture from the disks or anywhere else.
##
## The two long sides are the stands the match shows (v2_ground.gd choose() from the same name, size and
## colour): the same roof, levels, rust, and the tunnel and dugouts half way along the far side (the match's
## left). The ends and corners are the match's too (v2_stands.gd, 19 Dec): a stand behind each goal, joined by
## the corners the ground has (Stadiums.parts); a non-league ground's one or two open stands.
## The career's building work (C26Stadium): jobs done show as new seats edged in orange, the one
## under way as bare steps with a crane.
##
## The ground is a map of heights, x across the pitch (the far side first) and y along it; a cell lands on
## the picture at (x - y, (x + y) / 2 - height).

const Ground := preload("res://scripts/match/v2_ground.gd")
const Forest := preload("res://scripts/match/v2_forest.gd")
const Led := preload("res://scripts/match/v2_led_boards.gd")
const PX := 104                 # the pitch, in cells
const PY := 156
const RUN := 8                  # grass round it, up to the front wall
const STEP := 3                 # cells a row of seats
const APRON := 12
const ORANGE := Color8(0xf2, 0xa5, 0x31)
enum { W, E, N, S, NW, NE, SE, SW }   # Stadiums.Part. W the far long side, E the near one; N the far end, S the near end
static var _cache := {}

var level := 0
var tiers := 1
var share := 0.8
var colour := Color.RED
var ground: RefCounted
var title := ""
var deep := {}                  # part -> cells deep (0: none)
var levels := {}                # part -> levels
var roofed := {}
var fresh := {}                 # parts built by the player
var work := {}                  # parts being built now


## The picture of a ground: name, its seats, the club's colour, the look (Stadiums.ground_level), the career's
## jobs done (ids, C26Stadium.PLANS) and the one under way ("").
static func texture(club: String, seats: int, look: int, kit: Color, jobs := [], job := "", base := 0, village := "", overall := 0) -> Texture2D:
	var key := "%s|%d|%d|%s|%s|%s|%d|%s|%d" % [club, seats, look, kit.to_html(), jobs, job, base, village, overall]
	if not _cache.has(key):
		if _cache.size() > 12:
			_cache.clear()
		var p := StadiumPicture.new()
		p.setup(club, seats, look, kit, jobs, job, base, village, overall)
		_cache[key] = ImageTexture.create_from_image(p.draw())
	return _cache[key]


## A team's ground (TeamFile.Team), as a match there would have it; extra: seats built in a career.
static func for_team(team: TeamFile.Team, jobs := [], job := "", extra := 0, base := 0) -> Texture2D:
	if Stadiums.is_village(team):
		return texture(team.name, Stadiums.seats_of(team), 3, ModernStyle.kit_colour(team), [], "", 0, String(Stadiums.village(team.name).ground))
	var seats := (base if base > 0 else Stadiums.seats_of(team)) + extra
	return texture(team.name, seats, Stadiums.ground_level(team, seats), ModernStyle.kit_colour(team), jobs, job, seats - extra, "", PlayerRating.team_overall(team))


func setup(club: String, seats: int, look: int, kit: Color, jobs: Array, job: String, base := 0, village := "", overall := 0) -> void:
	title = Led.clean((AlteredClubs.shown(StadiumNames.of(club)) if StadiumNames.of(club) != "" else club).to_upper()).left(24)
	level = mini(look, 2) if Stadiums.rebuilt(jobs) else look
	colour = kit
	share = Stadiums.usual_share(seats, overall)
	ground = Ground.new()
	ground.choose(club, look, kit, seats)
	if Stadiums.rebuilt(jobs):
		ground.renew()
	tiers = ground.tiers
	var main := 0
	match level:
		0: main = 40 if tiers == 2 else 51
		1: main = 24 if tiers == 1 else 33
		2: main = 18
		_: main = 12
	# base: the seats as the career began, which say which corners were there.
	var parts := Stadiums.parts(club, base if base > 0 else seats, jobs, job)
	fresh = parts.fresh
	work = parts.work
	for part in [W, E, N, S] + Stadiums.CORNERS:
		var there: bool = part <= S or parts.corners.has(part) or work.has(part)
		deep[part] = 0 if not there else main + (4 if part in [N, S] and fresh.has(part) else 0)
		levels[part] = tiers
		roofed[part] = true
	corner_wood = Stadiums.corner_wood(club) if village == "" and ground.kind == ground.Kind.SMALL else ""
	if village != "":
		wood = Stadiums.wood(club)
		for part in deep:
			deep[part] = 0
			levels[part] = 1
			roofed[part] = false
		for part in [W, E, N, S]:
			deep[part] = 9 if village == "best" else 4
		if village == "club":      # a roofed stand each side, the club house's the bigger (V2Stands._club_house)
			deep[W] = 12
			deep[E] = 6
			roofed[W] = true
			roofed[E] = true


static func _h(a: int, b: int) -> int:
	var h := (a * 73856093) ^ (b * 19349663) ^ 0x2f6b1e
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return h ^ (h >> 15)


var _edge := 0                  # cells from the pitch to the map's edge
var _w := 0
var _d := 0
var _z := PackedInt32Array()
var _c := PackedInt32Array()    # 0xRRGGBB; -1 nothing there
var _part := PackedInt32Array() # the part whose outside wall this is, -1 for none
var _rz := PackedInt32Array()   # the roof over the cell: its height, 0 none
var _rc := PackedInt32Array()


func draw() -> Image:
	var most := 0
	for p in deep:
		most = maxi(most, deep[p])
	_edge = RUN + most + 3 + APRON
	_w = PX + _edge * 2
	_d = PY + _edge * 2
	for a in [_z, _c, _part, _rz, _rc]:
		a.resize(_w * _d)
	_z.fill(0)
	_c.fill(-1)
	_part.fill(-1)
	_rz.fill(0)
	_rc.fill(0)
	for y in _d:
		for x in _w:
			_cell(x, y, x - _edge, y - _edge)
	_furniture()
	return _render()


static func _mul(c: int, f: float) -> int:
	return mini(int((c >> 16 & 255) * f), 255) << 16 | mini(int((c >> 8 & 255) * f), 255) << 8 | mini(int((c & 255) * f), 255)


static func _int(c: Color) -> int:
	return c.to_rgba32() >> 8


## How far back from the front wall a point is, and which part it is in.
func _cell(x: int, y: int, px: int, py: int) -> void:
	var i := y * _w + x
	var dx := maxi(maxi(-RUN - px, px - (PX + RUN - 1)), 0)
	var dy := maxi(maxi(-RUN - py, py - (PY + RUN - 1)), 0)
	if dx == 0 and dy == 0:
		_c[i] = _grass(px, py)
		return
	var part := 0
	var d := 0
	var along := 0
	if dy == 0:
		part = W if px < 0 else E
		d = dx
		along = py
	elif dx == 0:
		part = N if py < 0 else S
		d = dy
		along = px
	else:
		part = (NW if px < 0 else NE) if py < 0 else (SW if px < 0 else SE)
		d = maxi(maxi(dx, dy), int(((dx + dy) | 1) * 0.74))      # cut corners; odd and even the same, or they'd show stripes
		along = (dx - dy) >> 1
	var full: int = deep[part]
	if d > full + 2:
		_outside(i, px, py, maxi(dx, dy) if part >= NW else d, part)
		return
	if full == 0:
		_outside(i, px, py, d, part)
		return
	var n: int = levels[part]
	var each := maxi(full / n, 1)
	var t := mini((d - 1) / each, n - 1)
	var row := (d - 1) / STEP
	# The near stands are shallower, so their crowd shows over the back wall.
	var far := 1.0 if part in [W, N, NW] else 0.0
	if part in [NE, SW]:
		far = float(dy if part == NE else dx) / (dx + dy)
	var z := 4 + int((row * 2 + t * 7) * lerpf(0.5, 1.0, far))
	var top := _top(part, far)
	var building: bool = work.has(part)
	if d > full:                                  # the back wall
		_z[i] = top + (4 if not building else 1)
		_c[i] = 0x8c8e98 if not building else 0x9a8a70
		if fresh.has(part):
			_c[i] = _int(ORANGE)
		_part[i] = part
	else:
		_z[i] = z
		_c[i] = _seats(d, row, along, part, (d - 1) % each if t > 0 else 99, building)
		if d == 1:
			_c[i] = _int(ORANGE) if fresh.has(part) else [0xe8e8ec, 0xe04040, 0x3c74d8, 0xf0c838, 0x38a860][posmod(along + 400, 130) / 26]
			_z[i] = 4
		if building and d % 9 == 0 and posmod(along, 13) == 0:
			_z[i] = z + 13                        # the new steel's posts
			_c[i] = 0xd8a030
	# The roof: from part way back to the wall.
	if roofed[part] and not building:
		var cover: int = [0, 14, 13, 12][n] if level < 2 else full * 2 / 3
		cover = int(lerpf(minf(cover, 8.0), cover, far))
		var back := full + 2 - d
		if back < cover:
			_rz[i] = top + 13 - (back * 3 / maxi(cover, 1) if part in [W, N, NW] else 0)
			_rc[i] = _sheet(back, along, px, py, part, back >= cover - 2)


## The height of a part's back row.
func _top(part: int, far: float) -> int:
	return 4 + int((((int(deep[part]) - 1) / STEP) * 2 + (int(levels[part]) - 1) * 7) * lerpf(0.5, 1.0, far))


func _seats(d: int, row: int, along: int, part: int, from_front: int, building: bool) -> int:
	if building:
		return [0xb0aca4, 0x98948c, 0x86827a][(d - 1) % STEP]
	if from_front < 2:
		return 0xd8dce4 if from_front == 0 else 0x383c48          # an upper level's front
	var step := (d - 1) % STEP
	if posmod(along, 26) < 2:
		return 0xb4b4ba if step != 2 else 0x8c8c94             # the gangways
	if step == 2:
		return 0x55575f
	var open: bool = part == S and deep[S] == 6               # a non-league ground's steps
	var r := _h(along / 2 + 900, row + part * 50)
	if r % 1000 < int(share * 1000.0) and posmod(along, 2) + step < 3:
		if step == 0:
			var shirts := [_int(colour), _int(colour), 0xf0f0f0, 0xd83838, 0x3560c8, 0xf0c030, 0x2c2c34, 0x9aa0a8]
			return _mul(shirts[(r >> 12) % shirts.size()], 1.0 if along % 2 == 0 else 0.86)
		return [0xf0c8a0, 0xd8a078, 0x8a5a3c, 0x4a3020, 0xe8b890][(r >> 16) % 5]
	if open:
		return 0x9a9ca0 if step == 0 else 0x84868c              # bare steps
	var seat := _int(colour.lerp(Color8(0x30, 0x34, 0x44), 0.3 if not fresh.has(part) else 0.0))
	if colour.get_luminance() > 0.8:
		seat = 0xc0c4d0
	return seat if step == 0 else _mul(seat, 0.72)


## A roof as the match draws it (v2_ground.gd): sheet, the club's colour or white, rusty where that one is.
func _sheet(back: int, along: int, px: int, py: int, part: int, front: bool) -> int:
	if front or back == 0:
		return (_int(ORANGE) if fresh.has(part) else 0xe4e8ee) if front else 0x484c55
	var c: int = Ground.SHEET[posmod(along, 4)]
	match String(ground.roof_style):
		"colour": c = _mul(_int(colour.lerp(Color8(0x80, 0x84, 0x8c), 0.2)), [1.1, 0.95, 0.95, 0.75][posmod(along, 4)])
		"white": c = [0xf2f4f8, 0xe6e9f0, 0xe6e9f0, 0xd2d7e2][posmod(along, 4)]
	if posmod(along, 26) == 0:
		c = Ground.FRAME
	elif ground.weathered and not fresh.has(part):
		c = ground._weather_roof(c, (px + 200) * 4, (py + 200) * 4)
	if part in [E, S, SE]:
		c = _mul(c, 0.92)
	return c


var wood := ""                  # the wood round a village ground (v2_forest.gd)
var corner_wood := ""           # and in a small league ground's open corners
func _outside(i: int, px: int, py: int, d: int, part: int) -> void:
	var out := maxi(maxi(-px, px - PX + 1), maxi(-py, py - PY + 1))
	var line: int = RUN + maxi(deep[W], deep[N]) + 2 + APRON
	if part >= NW:     # the plinth's corners are cut
		var a := maxi(-px, px - PX + 1)
		var b := maxi(-py, py - PY + 1)
		out = maxi(out, int((a + b) * 0.66))
	if out > line:
		return
	if out > line - 2:
		_c[i] = 0x4c4e56
		return
	var near: bool = d < 6 and int(deep[part]) == 0
	if near and d == 1:
		_c[i] = 0xe0e4ea                          # a rail round the grass
		_z[i] = 3
		return
	if level >= 2 and _h(px / 5, py / 5) % 3 != 0:
		_c[i] = 0x4a7a38 if _h(px, py) % 5 else 0x3e6c30       # rough grass
	else:
		_c[i] = 0x7c7a7c if _h(px / 2, py / 2) % 9 else 0x726f74
	var trees := wood if wood != "" else (corner_wood if part >= NW and int(deep[part]) == 0 and d > 9 else "")
	if trees != "" and out > RUN + 6 and not (px < 0 and absi(py - PY / 2) < 9):      # trees, but for the way in
		_c[i] = 0x3c4424
		for gx in range(floori(px / 6.0) - 1, floori(px / 6.0) + 2):      # one to every 6 by 6 cells or so
			for gy in range(floori(py / 6.0) - 1, floori(py / 6.0) + 2):
				var luck := _h(gx * 5 + title.length(), gy * 7)
				var q := Vector2(px - gx * 6 - luck % 6, py - gy * 6 - (luck >> 4) % 6)
				var r := 2.2 + ((luck >> 8) % 24) / 10.0
				if q.length() >= r:
					continue
				var up := int(4.0 + r * 1.5 + sqrt(r * r - q.length_squared()))
				if up > _z[i]:
					_z[i] = up
					_c[i] = Forest.tones(trees, luck >> 12)[clampi(int(1.6 - (q.x + q.y) / r + (_h(px, py) % 10) / 10.0), 0, 3)]
		return
	if level < 3 and _h(px, py * 3) % 331 == 0 and out > line - 9:      # people arriving
		_c[i] = _int(colour)
		_z[i] = 3


func _grass(px: int, py: int) -> int:
	var c := 0x62c03a if posmod(py + RUN, 26) < 13 else 0x55b030
	if level >= 2:
		c = 0x5aa83a if posmod(py + RUN, 26) < 13 else 0x509c34
		if _h(px / 3, py / 3) % 17 == 0:
			c = 0x7a9a3c
	if _h(px, py) % 9 == 0:
		c = _mul(c, 0.95)
	if px < 0 or py < 0 or px >= PX or py >= PY:
		return _mul(c, 0.94)
	var line := px == 0 or py == 0 or px == PX - 1 or py == PY - 1 or py == PY / 2
	var ey := mini(py, PY - 1 - py)                 # from the nearer goal line
	var ax := absi(px - PX / 2)
	line = line or (ey == 24 and ax <= 30) or (ax == 30 and ey <= 24) or (ey == 8 and ax <= 14) or (ax == 14 and ey <= 8)
	line = line or absf(Vector2(px - PX / 2, py - PY / 2).length() - 14.0) < 0.6
	line = line or (ey > 24 and absf(Vector2(ax, ey - 16).length() - 14.0) < 0.6) or (ax == 0 and ey == 16)
	return 0xf4faf0 if line else c


func _block(px: int, py: int, z: int, c: int) -> void:
	var i := (py + _edge) * _w + px + _edge
	_z[i] = z
	_c[i] = c


## The tunnel and dugouts on the far side, the goals, the players, floodlights and the big screen's place.
var _poles: Array = []          # [px, py, height, lamps]
func _furniture() -> void:
	for py in range(PY / 2 - 5, PY / 2 + 5):      # the tunnel
		for px in range(-RUN - 7, -RUN):
			_block(px, py, 8 if px < -RUN - 1 else 0, (0xd0d4dc if py in [PY / 2 - 5, PY / 2 + 4] or px == -RUN - 2 else 0x1c1c24) if px < -RUN - 1 else 0xb09468)
	for at in [PY / 2 - 24, PY / 2 + 12]:
		for py in range(at, at + 12):
			for px in range(-RUN + 1, -RUN + 4):
				_block(px, py, 5 if px < -RUN + 3 else 2, (_int(colour) if level < 2 else 0x70747c) if px < -RUN + 3 else [0x20242c, 0xe8e8e8][py % 2])
	for side in 2:
		var gy := -1 if side == 0 else PY
		for px in range(PX / 2 - 7, PX / 2 + 8):
			_goal(px, gy)
	for i in 14:
		var px := 8 + _h(i, 71) % (PX - 16)
		var py := 10 + _h(i, 72) % (PY - 20)
		_players.append([px, py, _int(colour) if i % 2 else 0xf4f4f4 if colour.get_luminance() < 0.75 else 0x2850b0])
	if level > 0:
		for c in [[-1, -1], [-1, 1], [1, -1], [1, 1]]:
			_poles.append([PX / 2 + c[0] * (PX / 2 + RUN + 5 + deep[W]), PY / 2 + c[1] * (PY / 2 + RUN + 3), 74 if level == 1 else (56 if level == 2 else 44)])


var _players: Array = []
var _goals: Array = []
func _goal(px: int, py: int) -> void:
	_goals.append([px, py])


## The colour of an outside wall: u along it, left to right, v up it, top its height.
func _wall(part: int, u: int, v: int, top: int, right: bool) -> int:
	var shade := 1.0 if right else 0.8
	if work.has(part):
		return _mul(0xd8a030 if u % 10 == 0 or v % 9 == 0 else 0x6a6660, shade)
	var old := level >= 2 and not fresh.has(part)
	var base := 0x6c707c if not old else 0x8a5a48
	if v >= top - 2:
		return _mul(_int(ORANGE) if fresh.has(part) else 0x9ca0aa, shade)
	if v >= top - 5 and not old:
		return _mul(_int(colour), shade)
	if u % 24 < 2:
		return _mul(0x50545e if not old else 0x6e4638, shade)
	if old:
		if v < 9 and u % 24 in range(9, 15):
			return _mul(0x2c4c3c, shade)
		return _mul(base if (v % 3 != 0 and (u + v / 3 * 2) % 5 != 0) else 0x7c4e3e, shade)
	if v < 2:
		return _mul(0x484c56, shade)
	if v < 7:
		return _mul(0xf8e0a8 if u % 3 else 0x8a7a60, shade)     # the lit concourse
	if v % 9 in [2, 3, 4, 5] and u % 8 in [2, 3, 4, 5] and v < top - 6:
		return _mul(0xfce8c0 if _h(u / 8, v / 9 + part * 7) % 4 else 0x3c4454, shade)
	return _mul(base, shade)


var _out := PackedByteArray()
var _ow := 0
var _oh := 0
func _dot(x: int, y: int, c: int) -> void:
	if x >= 0 and y >= 0 and x < _ow and y < _oh:
		var o := (y * _ow + x) * 4
		_out[o] = c >> 16 & 255
		_out[o + 1] = c >> 8 & 255
		_out[o + 2] = c & 255
		_out[o + 3] = 255


const HEAD := 96                # room above for the far stand and its lights
func _at(px: int, py: int, z: int) -> Vector2i:
	var x := px + _edge
	var y := py + _edge
	return Vector2i(x - y + _d - 1, ((x + y) >> 1) - z + HEAD)


func _render() -> Image:
	_ow = _w + _d
	_oh = ((_w + _d) >> 1) + HEAD + 4
	_out.resize(_ow * _oh * 4)
	_out.fill(0)
	_lights(false)
	var sign := _sign_dots()
	# Far to near, a diagonal at a time, so the nearer cells cover the farther.
	var later := {}
	for p in _players:
		later[(p[1] + _edge) * _w + p[0] + _edge] = p[2]
	var nets := {}
	for g in _goals:
		nets[(g[1] + _edge) * _w + g[0] + _edge] = g
	for sum in _w + _d - 1:
		var sy := (sum >> 1) + HEAD
		for x in range(maxi(0, sum - _d + 1), mini(sum + 1, _w)):
			var y := sum - x
			var i := y * _w + x
			var c := _c[i]
			if c < 0:
				continue
			var sx := x - y + _d - 1
			var z := _z[i]
			_dot(sx, sy - z, c)
			if z > 0:
				var zx := _z[i + 1] if x + 1 < _w else 0
				var zy := _z[i + _w] if y + 1 < _d else 0
				var low := mini(mini(zx, zy), _z[i + _w + 1] if x + 1 < _w and y + 1 < _d else 0)
				if low < z:
					var right := zx <= zy and (zx < zy or x - _edge - PX > y - _edge - PY)
					var part := _part[i]
					for v in range(low, z):
						var f := _mul(c, 0.8 if right else 0.66)
						if part < 0 and z - low > 12:      # the end of a stand, side on
							f = _mul((_c[i] if z < 24 and (wood != "" or corner_wood != "") and _z[i] > 0 else 0x8a5a48) if level >= 2 and z < 30 else 0x7c808c, 1.0 if right else 0.8)
						if part >= 0:
							f = _wall(part, (_d - y if right else x) if part < NW else sx >> 1, v, z, right or part >= NW)
							if right and sign.has((_d - y) * 1000 + v):
								f = sign[(_d - y) * 1000 + v]
						_dot(sx, sy - v, f)
			if _rz[i] > 0:
				var rz := _rz[i]
				var edge_x := x + 1 >= _w or _rz[i + 1] == 0
				var edge_y := y + 1 >= _d or _rz[i + _w] == 0
				if edge_x or edge_y:
					for k in 3:
						_dot(sx, sy - rz + k + 1, 0x3a3e48 if edge_y else 0x50545e)
				_dot(sx, sy - rz, _rc[i])
				_dot(sx, sy - rz + 1, _rc[i])      # a sloping roof has no gaps between its rows
			if later.has(i):      # a player: boots, shorts, shirt, head
				for k in 8:
					for w in 2:
						_dot(sx + w, sy - k, [0x202020, 0xd8a078, 0xffffff, later[i], later[i], later[i], 0xd8a078, 0x3a2418][k])
			if nets.has(i):
				_net(nets[i], sx, sy)
	_lights(true)
	var img := Image.create_from_data(_ow, _oh, false, Image.FORMAT_RGBA8, _out)
	return img.get_region(img.get_used_rect().grow(2).intersection(Rect2i(0, 0, _ow, _oh)))


func _net(g: Array, sx: int, sy: int) -> void:
	var post: bool = g[0] in [PX / 2 - 7, PX / 2 + 7]
	for k in 10:
		if post or k == 9 or (k + g[0]) % 2 == 0:
			_dot(sx, sy - k, 0xffffff if post or k == 9 else 0xc8d8c8)


## Floodlights on poles (the far pair first, behind the stands), the big ground's screen, the crane.
func _lights(near: bool) -> void:
	for p in _poles:
		if (p[0] + p[1] > (PX + PY) / 2) != near:
			continue
		var foot := _at(p[0], p[1], 0)
		for k in int(p[2]):
			_dot(foot.x, foot.y - k, 0x9aa0ac)
			_dot(foot.x + 1, foot.y - k, 0x5c606c)
		for a in 11:
			for b in 7:
				_dot(foot.x - 5 + a, foot.y - int(p[2]) - b, 0x40444e if a % 3 == 2 or b % 3 == 2 else 0xfff8d8)
	if near and level == 0:
		var at := _at(-RUN - deep[W] + 6, -RUN - deep[N] + 6, deep[N] * 2 / 3 + (tiers - 1) * 7)
		for a in 46:
			for b in 24:
				var edge := a < 2 or a > 43 or b < 2 or b > 21
				_dot(at.x - 23 + a, at.y - 30 + b, 0x3c404a if edge else (_int(colour) if b < 7 else (0xf4f4f4 if b in [12, 16] and a % 9 in range(2, 7) else 0x1c4c8c)))
		for k in 6:
			for a in [-14, 14]:
				_dot(at.x + a, at.y - 6 + k, 0x3c404a)
	if near and not work.is_empty():
		var part: int = work.keys()[0]
		var spot := {W: [-RUN - deep[W] - 8, 30], E: [PX + RUN + deep[E] + 8, 40], N: [PX / 2, -RUN - deep[N] - 8], S: [PX / 2, PY + RUN + deep[S] + 8],
			NW: [-RUN - deep[NW] + 10, -RUN - deep[NW] + 10], NE: [PX + RUN + 14, -RUN - 14], SE: [PX + RUN + 18, PY + RUN + 18], SW: [-RUN - 14, PY + RUN + 14]}
		var foot := _at(spot[part][0], spot[part][1], 0)
		var tall := mini(98, foot.y - 14)
		for k in tall:
			for a in 4:
				if a in [0, 3] or (k + a) % 4 == 0:
					_dot(foot.x + a, foot.y - k, 0xf0b428)
		var way := -1 if foot.x > _ow * 2 / 3 else 1
		for a in range(-18, 56):
			for b in 4:
				if b in [0, 3] or (a + b) % 4 == 0:
					_dot(foot.x + a * way, foot.y - tall - b, 0xf0b428)
		for k in 34:
			_dot(foot.x + 46 * way, foot.y - tall + k, 0x30343c)
		for a in 8:
			for b in 3:
				_dot(foot.x + 46 * way - 4 + a, foot.y - tall + 34 + b, 0xa8acb4)
		for a in 8:
			for b in 6:
				_dot(foot.x - 18 * way + a, foot.y - tall + 3 + b, 0x5c606c)


## The ground's name (StadiumNames; the club's if it has none) in lights on the near side's wall, over the way in: {u * 1000 + v: colour}.
func _sign_dots() -> Dictionary:
	var out := {}
	if work.has(E):
		return out
	var top := _top(E, 0.0) + 4
	var wide := 0
	for ch in title:
		wide += _glyph(ch)[0].length() + 1
	var u0 := _edge + PY / 2 - wide / 2
	var v0 := maxi(top - 15, 3)
	for u in range(u0 - 4, u0 + wide + 4):
		for v in range(v0 - 2, v0 + 9):
			out[u * 1000 + v] = 0x20242e
	var u := u0
	for ch in title:
		var g := _glyph(ch)
		for r in g.size():
			for k in String(g[r]).length():
				if g[r][k] != ".":
					out[(u + k) * 1000 + v0 + 6 - r] = 0xffe890
		u += g[0].length() + 1
	return out


## A letter as rows of "#" and ".", from the advert boards' 5 x 7 font.
func _glyph(ch: String) -> Array:
	return Led.FONT5.get(ch, Led.FONT5[" "])
