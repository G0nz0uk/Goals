extends RefCounted
## The trophy scene (the owner, 27 Dec): the players of a team as match sprites in their own looks, v2's own trophies, and the paper and
## fireworks. Everything is worked out from the time t alone, so a scene can be started, skipped and photographed anywhere.

const AWAY := 0          # cells of the player sheets; 140 and up are the second sheet's
const STAND := 4
const RUN := 8           # + 8 a direction (0 up, 2 right, 4 down, 6 left) + phase
const ARMS_UP := 84
const HEAD_DOWN := 86
const ARMS_UP_AWAY := 174
const HOLD := 240        # hands together in front
const ONE_ARM := 241
const JUMP := 265
const LIFT := 266
const GOLD := Color8(0xf2, 0xc4, 0x3c)
const SILVER := Color8(0xd4, 0xde, 0xe8)

var name := ""
var manager := ""            # what his look is picked from (PlayerFaces.manager_key)
var main := Color.WHITE
var second := Color.BLUE
var accent := Color.BLUE     # for the stage, boards and bus: the shirt, or for a pale kit the strongest colour of the nation's flag
var men: Array = []      # the captain (Captains), the rest of the eleven, then the bench: {name, player, a, b, boxes}


func setup(spec: String, how_many := 11) -> bool:
	return setup_team(Teams.find(spec), how_many)


func setup_team(t: TeamFile.Team, how_many := 11) -> bool:
	if t == null:
		return false
	manager = PlayerFaces.manager_key(t)
	name = AlteredClubs.team_name(t).to_upper()
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if pal.size() != Kits.COLOURS:
		return false
	var kit := t.kit_of(0)
	main = pal[int(kit.main) & 15].colour
	second = pal[int(kit.second) & 15].colour
	accent = main if main.s > 0.5 else second
	if accent.s <= 0.5:
		var flag := NationFlags.texture(t.name, [main, second]).get_image()
		for y in range(0, flag.get_height(), 2):
			for x in range(0, flag.get_width(), 2):
				var c := flag.get_pixel(x, y)
				if c.a > 0.5 and c.s * c.v > accent.s * accent.v:
					accent = c
	var xi: Array = t.lineup()
	var order := range(1, xi.size())
	order.sort_custom(func(a, b): return PlayerRating.of(xi[a]) > PlayerRating.of(xi[b]))
	order.append(0)
	var leader := xi.find(Captains.of(t))
	if leader >= 0:
		order.erase(leader)
		order.push_front(leader)
	var plans := {}
	for own in [false, true]:       # the keeper last, in green
		for h in ["a", "b"]:
			var file := OriginalBinary.file("s%d%s.iff" % [mini(int(kit.style), 5) + 1, h])
			var plain := Kits.player_sheet(file, Color8(0x20, 0x40, 0xf0), Color8(0xf0, 0x20, 0xf0))
			var eyes := Looks.eye_mask(plain)
			plans[[own, h]] = Looks.plan(Kits.player_sheet(file, PlayerFaces.KEEPER if own else main, PlayerFaces.KEEPER.darkened(0.5) if own else second, Color(0, 0, 0, 0)), Looks.hair_mask(plain, eyes), eyes)
	var bench := t.players.filter(func(p): return not xi.has(p))
	bench.sort_custom(func(a, b): return PlayerRating.of(a) > PlayerRating.of(b))
	for p: TeamFile.Player in (order.map(func(i): return xi[i]) + bench).slice(0, how_many):
		var gloves: bool = p.position == 0
		var look := Looks.with_set(Looks.look_for(PlayerFaces.look_key(t.name, p.name)), p.look)
		var man := {"name": p.name.to_upper(), "player": p, "boxes": {}, "shirt": PlayerFaces.KEEPER if gloves else main, "team": t.name}
		for h in ["a", "b"]:
			man[h] = ImageTexture.create_from_image(Looks.planned(plans[[gloves, h]], Looks.SKINS[look.x], Looks.hair_colour(look), Looks.EYES[look.z]))
			man[h + "i"] = man[h].get_image()
		men.append(man)
	return true


## [texture, the part of it the figure fills] for man i's cell.
func frame(i: int, cell: int) -> Array:
	var man: Dictionary = men[i]
	var h := "a" if cell < 140 else "b"
	if not man.boxes.has(cell):
		var c := cell % 140
		var at := Vector2i((c % 20) * 16, (c / 20) * 24)
		var used: Rect2i = (man[h + "i"] as Image).get_region(Rect2i(at, Vector2i(16, 24))).get_used_rect()
		man.boxes[cell] = Rect2(at + used.position, used.size)
	return [man[h], man.boxes[cell]]


## Draws man i standing at `feet`; returns the top of the figure (the hands, in the poses with the arms up).
func draw(ci: CanvasItem, i: int, cell: int, feet: Vector2, s := 1.0, tint := Color.WHITE, share := 1.0) -> Vector2:
	var f := frame(i, cell)
	var box: Rect2 = f[1]
	var size := box.size * s
	var top := feet - Vector2(0, size.y)
	ci.draw_texture_rect_region(f[0], Rect2(top.x - size.x / 2, top.y, size.x, size.y * share), Rect2(box.position, box.size * Vector2(1, share)), tint)
	return top


static func h(n: int) -> float:
	var x := (n * 374761393 + 668265263) & 0xffffffff
	x = ((x ^ (x >> 13)) * 1274126177) & 0xffffffff
	return float((x ^ (x >> 16)) & 0xffff) / 65536.0


## How far through a to b the time is, eased.
static func ease_in(t: float, a: float, b: float) -> float:
	return smoothstep(a, b, t)


## ---- The trophies: v2's own shapes, not either cup's real one. Half the width at height y (0 foot, 1 top).

static func profile(kind: String, y: float) -> float:
	if kind == "world":
		if y < 0.13:
			return 0.2
		var r := lerpf(0.17, 0.08, smoothstep(0.13, 0.34, y)) if y < 0.34 else lerpf(0.08, 0.17, smoothstep(0.34, 0.66, y))
		if y > 0.58:
			r = maxf(r * (1.0 - smoothstep(0.66, 0.72, y)), sqrt(maxf(0.0441 - (y - 0.79) * (y - 0.79), 0.0)))
		return r
	if kind == "league":          # taller and straighter, with a lid
		if y < 0.16:
			return 0.2
		if y < 0.3:
			return 0.07
		if y < 0.78:
			return lerpf(0.13, 0.19, smoothstep(0.3, 0.5, y))
		return 0.21 if y < 0.82 else (lerpf(0.18, 0.04, smoothstep(0.82, 0.93, y)) if y < 0.94 else 0.05)
	if y < 0.14:
		return 0.21
	if y < 0.34:
		return lerpf(0.14, 0.05, smoothstep(0.14, 0.24, y))
	return lerpf(0.05, 0.25, sqrt(clampf((y - 0.34) / 0.5, 0.0, 1.0))) + (0.03 if y > 0.95 else 0.0)


static func colour(kind: String, y: float) -> Color:
	if kind == "world":
		return Color8(0x1d, 0x7a, 0x3e) if (y > 0.02 and y < 0.05) or (y > 0.08 and y < 0.11) else GOLD
	if kind == "league" and (y > 0.78 or (y > 0.26 and y < 0.34)):
		return GOLD
	return Color8(0x2a, 0x2a, 0x38) if y < 0.14 else SILVER


static var _pics := {}
static func trophy(kind: String, px: int) -> Texture2D:
	var key := kind + str(px)
	if _pics.has(key):
		return _pics[key]
	var w := int(px * 0.9)
	var img := Image.create(w, px, false, Image.FORMAT_RGBA8)
	for py in px:
		var y := 1.0 - (py + 0.5) / px
		var r := maxf(profile(kind, y) * px, 0.6)
		for x in w:
			var d := (x + 0.5 - w / 2.0) / r
			var c := colour(kind, y)
			if absf(d) > 1.0:
				if kind != "world":       # the handles
					var from := Vector2(absf(x + 0.5 - w / 2.0) / px - 0.25, y - 0.72).length()
					if absf(from - 0.13) < maxf(0.03, 0.6 / px):
						img.set_pixel(x, py, c.darkened(0.25))
				continue
			var light := 1.0 - 0.55 * absf(d + 0.35)
			c = c.darkened(clampf(0.75 - light, 0.0, 0.6) * 1.1) if light < 0.75 else c.lightened(clampf((light - 0.75) * 1.6, 0.0, 0.7))
			img.set_pixel(x, py, c)
	_pics[key] = ImageTexture.create_from_image(img)
	return _pics[key]


static func draw_trophy(ci: CanvasItem, kind: String, foot: Vector2, height: float, t := 0.0) -> void:
	var tex := trophy(kind, 20 if height < 60 else 40)
	var size := Vector2(tex.get_size()) * height / tex.get_height()
	ci.draw_texture_rect(tex, Rect2(foot - Vector2(size.x / 2, size.y), size), false)
	var g := pow(maxf(sin(t * 2.6), 0.0), 12.0) * height * 0.28    # a glint
	if g > 0.5:
		var at := foot + Vector2(-size.x * 0.14, -size.y * 0.8)
		ci.draw_line(at - Vector2(g, 0), at + Vector2(g, 0), Color(1, 1, 1, 0.9), maxf(height / 40, 1))
		ci.draw_line(at - Vector2(0, g), at + Vector2(0, g), Color(1, 1, 1, 0.9), maxf(height / 40, 1))


## The same trophy as a solid, one unit high.
static func mesh(kind: String) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 72
	var parts := 40
	for j in rings + 1:
		var y := float(j) / rings
		var r := profile(kind, y) if j < rings else 0.0
		var slope := (profile(kind, minf(y + 0.01, 0.99)) - profile(kind, maxf(y - 0.01, 0.0))) / 0.02
		for i in parts + 1:
			var a := TAU * i / parts
			st.set_color(colour(kind, y))
			st.set_normal(Vector3(cos(a), -clampf(slope, -3, 3), sin(a)).normalized())
			st.add_vertex(Vector3(cos(a) * r, y, sin(a) * r))
	for j in rings:
		for i in parts:
			var k := j * (parts + 1) + i
			for v in [k, k + 1, k + parts + 1, k + 1, k + parts + 2, k + parts + 1]:
				st.add_index(v)
	var out := st.commit()
	if kind != "world":
		for side in [-1.0, 1.0]:
			var torus := TorusMesh.new()
			torus.inner_radius = 0.11
			torus.outer_radius = 0.15
			var hs := SurfaceTool.new()
			hs.begin(Mesh.PRIMITIVE_TRIANGLES)
			var arrays := torus.get_mesh_arrays()
			var colours := PackedColorArray()
			colours.resize(arrays[Mesh.ARRAY_VERTEX].size())
			colours.fill(SILVER)
			arrays[Mesh.ARRAY_COLOR] = colours
			var turn := Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(side * 0.24, 0.72, 0))
			for v in arrays[Mesh.ARRAY_VERTEX].size():
				arrays[Mesh.ARRAY_VERTEX][v] = turn * arrays[Mesh.ARRAY_VERTEX][v]
				arrays[Mesh.ARRAY_NORMAL][v] = turn.basis * arrays[Mesh.ARRAY_NORMAL][v]
			out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


static func metal() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.metallic = 0.75
	m.roughness = 0.24
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## ---- Paper: piece n of a cannon at `from` firing towards `go` (px a second), `s` seconds after.

static func paper_at(n: int, from: Vector2, go: Vector2, s: float) -> Vector2:
	var k := 1.6 + h(n) * 0.8
	var v := go * (0.45 + 0.75 * h(n + 7)) + go.orthogonal() * (h(n + 13) - 0.5) * 0.8
	var a := (1.0 - exp(-k * s)) / k
	return from + v * a + Vector2(sin(s * (2.0 + h(n + 3) * 3.0) + n) * 6.0 * minf(s, 1.0), (22.0 + 22.0 * h(n + 5)) * s)


func paper_colour(n: int) -> Color:
	return [main, accent, GOLD, Color.WHITE][n % 4]


func paper(ci: CanvasItem, s: float, from: Vector2, go: Vector2, count: int, key := 0, size := 3.0, floor_y := 1e9) -> void:
	if s <= 0.0:
		return
	for i in count:
		var n := key * 1000 + i
		var age := s - h(n + 21) * 1.2
		if age <= 0.0:
			continue
		var p := paper_at(n, from, go, age)
		p.y = minf(p.y, floor_y + h(n + 9) * 10.0)
		var turn := absf(sin(age * (4.0 + 5.0 * h(n + 2)) + n)) if p.y < floor_y else 0.6
		ci.draw_rect(Rect2(p, Vector2(size, maxf(size * turn, 0.7))), paper_colour(n).darkened(0.35 * (1.0 - turn)))


## Fireworks over a box: one every `every` seconds.
func fireworks(ci: CanvasItem, t: float, r: Rect2, every := 0.7, size := 2.0) -> void:
	if t <= 0.0:
		return
	for b in range(maxi(int(t / every) - 3, 0), int(t / every) + 1):
		var s := t - b * every
		var at := r.position + r.size * Vector2(h(b * 5 + 1), h(b * 5 + 2))
		var c: Color = [GOLD, accent.lightened(0.35), Color8(0xff, 0x70, 0x60), Color8(0x80, 0xe0, 0xff)][b % 4]
		for i in 36:
			var a := TAU * i / 36.0
			var d := (30.0 + 14.0 * h(b * 100 + i)) * (1.0 - exp(-2.6 * s))
			c.a = clampf(1.6 - s, 0.0, 1.0)
			if c.a > 0.0:
				ci.draw_rect(Rect2(at + Vector2(cos(a), sin(a)) * d * size * 0.6 + Vector2(0, 9 * s * s), Vector2(size, size)), c)


## ---- Supporters, for the scenes seen from the side: rows of them, two pictures a row that bob apart.

var _rows := []
func crowd(ci: CanvasItem, t: float, r: Rect2, rows: int, joy: float, scroll := 0.0) -> void:
	if _rows.is_empty():
		for row in 12:
			var two := []
			for k in 2:
				var img := Image.create(480, 14, false, Image.FORMAT_RGBA8)
				for i in 60:
					if (i + row) % 2 != k:
						continue
					var n := row * 997 + i * 31
					var x := i * 8 + int(h(n) * 3)
					var shirt: Color = [main, main, accent, accent.darkened(0.2), second, Color8(0x30, 0x34, 0x48)][int(h(n + 1) * 6)]
					var skin: Color = Looks.SKINS[[0, 0, 0, 1, 2, 3][int(h(n + 2) * 6)] % Looks.SKINS.size()]
					var hair: Color = [Color8(0x20, 0x18, 0x14), Color8(0x5a, 0x38, 0x20), Color8(0xc8, 0xa0, 0x50)][int(h(n + 3) * 3)]
					img.fill_rect(Rect2i(x, 7, 6, 7), shirt)
					img.fill_rect(Rect2i(x + 1, 2, 4, 5), skin)
					img.fill_rect(Rect2i(x + 1, 1, 4, 2), hair)
					if h(n + 4) < 0.45:
						img.fill_rect(Rect2i(x - 1 if x > 0 else 0, 2, 1, 7), skin)
						img.fill_rect(Rect2i(x + 6, 2, 1, 7), skin)
				two.append(ImageTexture.create_from_image(img))
			_rows.append(two)
	var step := r.size.y / rows
	for row in rows:
		var shade := Color.WHITE.darkened(0.55 - 0.4 * row / rows)
		for k in 2:
			var up := absf(sin(t * (4.6 + k * 0.7) + row * 1.9 + k * 1.5)) * 4.0 * joy
			var x := r.position.x - fposmod(scroll + row * 37.0, 480.0)
			while x < r.end.x:
				ci.draw_texture_rect(_rows[row % 12][k], Rect2(x, r.position.y + row * step - up, 480, 14), false, shade)
				x += 480.0
	for i in 5:              # phones and cameras
		var n := int(t * 7.0) * 11 + i
		ci.draw_rect(Rect2(r.position + r.size * Vector2(h(n), h(n + 1)), Vector2(2, 2)), Color(1, 1, 1, 0.9 * joy))
