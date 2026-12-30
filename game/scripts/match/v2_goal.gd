extends RefCounted
## v2 goals (owner, 28 Nov: "we need to make the goal nets better too", with a 3D goal from
## another game as the look wanted, nothing of it copied; then "make the nets move when the ball
## hits it like a real net would" and "the players and ball appear on top of the goal"). The
## original's goals are pixel art in the pitch picture. v2 paints grass over them (erase()) and
## draws its own: a white frame with shading, a fine net of thin lines over the roof, sides and
## sloping back, and the goal's shadow on the grass.
##
## The net is cloth: a grid of points on the back, the roof and each side, each pulled towards
## its neighbours and its place, damped (a wave on a sheet tied at its edges). The ball pushes
## the points it touches, and on arriving it gives them its speed, so a hard shot billows the
## net out and it wobbles back, and a ball dropping into the roof sags it.
##
## Depth: each goal is drawn in two parts sorted in with the players by how far down the field
## they stand (MatchView): the parts behind (the far goal's back net; the near goal's frame;
## in the horizontal view the far post and side) and the parts in front. A player in front of a
## goal is drawn over it, one behind its frame under it; the ball, which the original always
## draws over the players, goes under the part in front when it's in the net.
## Presentation only: the simulation never sees it. Off with the original look.
##
## Geometry (world pixels), measured from the original's pictures (session 28 Nov): the goal
## lines are at y 0 and 1391 (vertical view) or x 0 and 1391 (horizontal), the posts' middles
## 97 apart about x 456 (vertical) or y 456 (horizontal). Height: the crossbar is drawn 26 px up
## in the vertical view, 22 up and 7 outwards in the horizontal. The net is 38 deep at the
## ground (drawn 0.6 as deep down the screen in the vertical view, as the original has it).
## The roof's depth (28) and the back sloping down to the ground are v2's. The ball's place in
## the net: the simulation's (original_ball_boundaries.gd) back of the net is 32 behind the top
## goal line and 24 behind the bottom one (vertical), 40 both ends (horizontal); its crossbar is
## at height 28. Those map to the drawn net's back and crossbar.

const W := 97.0
const DEPTH := 38.0              # the net's foot behind the line
const ROOF := 28.0               # the roof's back edge behind the line
const NU := 31                   # net points across (every 3.2 px)
const NH := 9                    # up the back and sides
const NR := 9                    # back along the roof
const ND := 12                   # back along each side
const NET := Color(0.93, 0.94, 0.98, 0.55)
const ROPE := Color(0.8, 0.82, 0.86, 0.7)
const FRAME := Color(0.98, 0.98, 1.0)
const FRAME_SHADE := Color(0.62, 0.64, 0.74)
## Shadows: the net lets most of the sunlight through, so its shadow is faint; the posts and
## bar are solid (owner, 29 Nov: "the shadow on the top goal is a bit harsh, it's only a net ...
## it's more the posts causing shadows"). Was one shade of 0.28 over the whole goal. v2 choices.
const SHADOW := Color(0.0, 0.12, 0.0, 0.07)
const FRAME_SHADOW := Color(0.0, 0.1, 0.0, 0.3)
## v2 (owner, 6 Dec: "the goals net needs to have a little shade showing too"): the netting's
## panels get a faint fill so the net reads as cloth, the roof lightest (it faces the sky), the
## back and sides a little greyer; and the grass inside the goal, under the roof, a little darker.
const NET_FILL_ROOF := Color(0.95, 0.96, 1.0, 0.10)
const NET_FILL_BACK := Color(0.78, 0.8, 0.86, 0.10)
const NET_FILL_SIDE := Color(0.82, 0.84, 0.9, 0.08)
const INSIDE_SHADE := Color(0.0, 0.08, 0.0, 0.12)
## The sun: where the shadow of a point lands, per pixel of its height. The original's own, from
## its ball shadow (original_camera.gd shadow_height_offset, $9ce6: height/4 right, height/2 up
## the screen), the same way the players' shadows fall (up and to the right). Owner, 29 Nov:
## "they should also be the same angle as the players shadows". Was (0.24, 0.08), down-right.
const SUN := Vector2(0.25, -0.5)
const BALL := 3.0                # the ball's radius (world pixels)
## Cloth: pull towards the neighbours, pull back to its place, damping (per second), and the
## share of the ball's speed the net takes when the ball arrives. v2 choices.
const TENSION := 900.0
const RETURN := 40.0
const DAMP := 5.0
const CATCH := 0.9
const STEP := 1.0 / 120.0

var goals: Array = []            # per goal: geometry and its net's state (_init)
## MatchView's second half: the world's top goal is then the field's bottom one.
var ends_swapped := false:
	set(v):
		if v != ends_swapped:
			ends_swapped = v
			_apply_depths()
var horizontal := false
var _time := 0.0


func _init(is_horizontal: bool) -> void:
	horizontal = is_horizontal
	if horizontal:
		goals = [
			{"line": Vector2(0, 456), "along": Vector2(0, 1), "out": Vector2(-1, 0), "up": Vector2(-7, -22), "front_first": false},
			{"line": Vector2(1391, 456), "along": Vector2(0, 1), "out": Vector2(1, 0), "up": Vector2(7, -22), "front_first": false},
		]
	else:
		goals = [
			{"line": Vector2(456, 0), "along": Vector2(1, 0), "out": Vector2(0, -0.6), "up": Vector2(0, -26), "front_first": false},
			# The near goal: its back is nearer the camera, so its frame is behind its net.
			{"line": Vector2(456, 1391), "along": Vector2(1, 0), "out": Vector2(0, 0.6), "up": Vector2(0, -26), "front_first": true},
		]
	for g in goals:
		g.art_out = g.out
		g.back = _sheet(NU, NH)          # pushed back (local depth)
		g.roof = _sheet(NU, NR)          # pushed up (pixels of height)
		g.sides = [_sheet(ND, NH), _sheet(ND, NH)]   # pushed outwards (across)
		g.inside = false
		g.last = Vector3.INF               # the ball's last place in the goal (u, d, h)
		g.speed = Vector3.ZERO
		g.quiet = true
	_apply_depths()


## The simulation's depth of goal gi's net (owner, 28 Nov: "sometimes the ball goes through the
## net": the original's pictures draw the top goal 23 deep on screen, but its ball goes 32
## behind the line there, so it showed beyond the net). The drawn net is as deep as the
## simulation's, so the ball stops at it.
func _sim_depth(gi: int) -> float:
	if horizontal:
		return 40.0
	return 32.0 if (gi == 0) != ends_swapped else 24.0


func _apply_depths() -> void:
	for gi in goals.size():
		var g: Dictionary = goals[gi]
		var art: Vector2 = g.art_out
		g.out = art.normalized() * _sim_depth(gi) / DEPTH
		g.meshes = {}


func _sheet(cols: int, rows: int) -> Dictionary:
	var z := PackedFloat32Array()
	z.resize(cols * rows)
	var v := PackedFloat32Array()
	v.resize(cols * rows)
	return {"z": z, "v": v, "cols": cols, "rows": rows}


## A point of goal g: u across (0 at one post, W at the other), d behind the line, h height 0-1.
func point(g: Dictionary, u: float, d: float, h: float) -> Vector2:
	return g.line + g.along * (u - W / 2.0) + g.out * d + g.up * h


func _shadow_of(g: Dictionary, u: float, d: float, h: float) -> Vector2:
	return g.line + g.along * (u - W / 2.0) + g.out * d + SUN * (-(g.up as Vector2).y) * h


## Grass over the original's goals in the pitch picture (offset: where the picture's top left is
## in world pixels): each goal's area is copied over from the nearest stretch along the goal
## line with no pitch markings, so the goal line itself carries on.
func erase(img: Image, offset: Vector2) -> void:
	for g in goals:
		var drawn: Vector2 = g.out
		g.out = g.art_out                  # the original's goal, as its picture has it
		erase_goal(img, offset, g)
		g.out = drawn


func erase_goal(img: Image, offset: Vector2, g: Dictionary) -> void:
	var box := Rect2(point(g, 0, 0, 0), Vector2.ZERO)
	# The original's goal and its shadow, which falls up to 18 px out on to the pitch.
	for p in [point(g, -4, -18, 0), point(g, W + 12, -18, 0), point(g, -4, 0, 0), point(g, W + 12, 0, 0), point(g, -4, DEPTH + 1, 0), point(g, W + 4, DEPTH + 1, 0),
			point(g, -4, 0, 1.15), point(g, W + 4, 0, 1.15), point(g, -4, DEPTH + 1, 1.15), point(g, W + 4, DEPTH + 1, 1.15),
			_shadow_of(g, W + 4, DEPTH + 1, 1.15), _shadow_of(g, W + 4, 0, 1.15)]:
		box = box.expand(p)
	var r := Rect2i((box.position - offset).floor(), box.size.ceil() + Vector2(1, 1))
	r = r.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var step := Vector2i(g.along)
	var line_px := Vector2i((g.line as Vector2) - offset)
	for k in range(int(W) + 12, 520, 3):
		var src := Rect2i(r.position + step * k, r.size)
		if not Rect2i(Vector2i.ZERO, img.get_size()).encloses(src):
			break
		if _plain(img, src, line_px, step, k):
			img.blit_rect(img.get_region(src), Rect2i(Vector2i.ZERO, r.size), r.position)
			break


## True when src has no light pixels (pitch markings) but those running along the goal line,
## the line itself and the advertising boards, which the copy carries on: a light pixel is
## allowed where the same place past the goal's far end (as far along again) matches it.
func _plain(img: Image, src: Rect2i, line_px: Vector2i, along: Vector2i, shift: int) -> bool:
	var size := img.get_size()
	for y in range(src.position.y, src.end.y):
		for x in range(src.position.x, src.end.x):
			var across := (y - line_px.y) if along.x != 0 else (x - line_px.x)
			if absi(across) <= 2:
				continue
			var c := img.get_pixel(x, y)
			if c.r + c.g + c.b <= 2.1:
				continue
			var twin := Vector2i(x, y) + along * shift
			if twin.x >= size.x or twin.y >= size.y or not img.get_pixel(twin.x, twin.y).is_equal_approx(c):
				return false
	return true



## The ball in goal gi's own terms: (across, depth behind the line, height 0-1 at the bar).
func _local(gi: int, g: Dictionary, ball: Vector2, height: float) -> Vector3:
	var rel := ball - (g.line as Vector2)
	var out := (g.out as Vector2).normalized()
	return Vector3(rel.dot(g.along) + W / 2.0, rel.dot(out) * DEPTH / _sim_depth(gi), height / 28.0)


## Once per drawn frame. ball: the ball in world pixels; height: its height; dt: seconds.
func update(ball: Vector2, height: float, dt: float) -> void:
	dt = minf(dt, 0.05)
	_time += dt
	for gi in goals.size():
		var g: Dictionary = goals[gi]
		var b := _local(gi, g, ball, height)
		# Owner, 1 Dec: "when the ball goes behind the goal and hits the net the net moves
		# unrealistically": a ball round the back was taken for one in the goal and billowed the net
		# out. The net now remembers whether the ball came in through the mouth (across the line
		# between the posts, under the bar); one that didn't presses the net in where it touches.
		if b.y <= 0.0:
			g.entered = false
		elif g.last != Vector3.INF and (g.last as Vector3).y <= 0.0 and b.x > -BALL and b.x < W + BALL and b.z < 1.0:
			g.entered = true
		var near := b.y > -BALL and b.y < DEPTH + BALL * 2.0 and b.x > -BALL * 2.0 and b.x < W + BALL * 2.0 and b.z < 1.4
		var inside := bool(g.get("entered", false)) and b.y > 0.0 and b.x > -BALL and b.x < W + BALL and b.z < 1.2
		var outside := near and not bool(g.get("entered", false))
		var vel := Vector3.ZERO
		if g.last != Vector3.INF and dt > 0.0:
			vel = (b - (g.last as Vector3)) / dt
		g.last = b
		var pressed := outside and _press(g, b)
		if not inside and not pressed and g.quiet:
			g.inside = false
			continue
		g.quiet = false
		var n := clampi(ceili(dt / STEP), 1, 6)
		for k in n:
			_cloth(g.back, dt / n)
			_cloth(g.roof, dt / n)
			_cloth(g.sides[0], dt / n)
			_cloth(g.sides[1], dt / n)
		if inside:
			_touch(g, b, vel)
		elif pressed:
			_press(g, b)  # again after the cloth step, so the net stays against the ball
		g.inside = inside
		if not inside and not pressed:
			g.quiet = _still(g.back) and _still(g.roof) and _still(g.sides[0]) and _still(g.sides[1])


## One step of the cloth: each point pulled towards its neighbours and its place, damped; the
## edges are tied (posts, bar, ground ropes).
func _cloth(s: Dictionary, h: float) -> void:
	var z: PackedFloat32Array = s.z
	var v: PackedFloat32Array = s.v
	var cols: int = s.cols
	var rows: int = s.rows
	for r in range(1, rows - 1):
		for c in range(1, cols - 1):
			var i := r * cols + c
			var lap := z[i - 1] + z[i + 1] + z[i - cols] + z[i + cols] - 4.0 * z[i]
			v[i] += (TENSION * lap - RETURN * z[i] - DAMP * v[i]) * h
	for i in z.size():
		z[i] = clampf(z[i] + v[i] * h, -4.0, 16.0)
	s.z = z
	s.v = v


func _still(s: Dictionary) -> bool:
	for i in (s.z as PackedFloat32Array).size():
		if absf(s.z[i]) > 0.02 or absf(s.v[i]) > 0.05:
			return false
	return true


## The ball against the net: the points it touches are pushed out to its edge; arriving, they
## take some of its speed (it billows out). vel: the ball's speed (local units a second).
func _touch(g: Dictionary, b: Vector3, vel: Vector3) -> void:
	var rh := BALL / 26.0
	# Back: its depth at height h runs from DEPTH at the ground up to ROOF at the bar.
	var base := lerpf(DEPTH, ROOF, clampf(b.z, 0.0, 1.0))
	if b.y + BALL > base - 0.5:
		var arriving: float = maxf((g.speed as Vector3).y, vel.y) if not g.get("on_back", false) else 0.0
		g.on_back = true
		var s: Dictionary = g.back
		for r in range(1, NH - 1):
			var hh := float(r) / (NH - 1)
			for c in range(1, NU - 1):
				var f := _falloff((c * W / (NU - 1) - b.x) / 10.0, (hh - b.z) / 0.35)
				if f <= 0.0:
					continue
				var i := r * NU + c
				var push := (b.y + BALL - lerpf(DEPTH, ROOF, hh)) * f
				if s.z[i] < push:
					s.z[i] = push
					s.v[i] = maxf(s.v[i], 0.0)
				s.v[i] += arriving * CATCH * f
	else:
		g.on_back = false
		g.speed = vel
	# Roof: the ball up against it from below.
	if b.y < ROOF + 1.0 and b.z + rh > 1.0:
		var arriving_up: float = maxf(vel.z * 26.0, 0.0) if not g.get("on_roof", false) else 0.0
		g.on_roof = true
		var s: Dictionary = g.roof
		for r in range(1, NR - 1):
			for c in range(1, NU - 1):
				var f := _falloff((c * W / (NU - 1) - b.x) / 9.0, (r * ROOF / (NR - 1) - b.y) / 9.0)
				if f <= 0.0:
					continue
				var i := r * NU + c
				var push := (b.z + rh - 1.0) * 26.0 * f
				if s.z[i] < push:
					s.z[i] = push
				s.v[i] += arriving_up * CATCH * f
	else:
		g.on_roof = false
	# Sides.
	for side in 2:
		var into := BALL - b.x if side == 0 else b.x + BALL - W
		if into <= 0.0:
			continue
		var s: Dictionary = g.sides[side]
		for r in range(1, NH - 1):
			for c in range(1, ND - 1):
				var f := _falloff((c * DEPTH / (ND - 1) - b.y) / 9.0, (float(r) / (NH - 1) - b.z) / 0.35)
				if f > 0.0:
					var i := r * ND + c
					s.z[i] = maxf(s.z[i], into * f)


## The ball against the outside of the net (it didn't come in through the mouth): the points it
## touches are pressed in to its edge, with none of its speed. True if it touches.
func _press(g: Dictionary, b: Vector3) -> bool:
	var rh := BALL / 26.0
	var touched := false
	# Back, from behind: its depth at the ball's height, as _touch has it.
	var base := lerpf(DEPTH, ROOF, clampf(b.z, 0.0, 1.0))
	if b.y > base - BALL and b.y - BALL < base and b.x > -BALL and b.x < W + BALL and b.z < 1.0 + rh:
		touched = true
		var s: Dictionary = g.back
		for r in range(1, NH - 1):
			var hh := float(r) / (NH - 1)
			for c in range(1, NU - 1):
				var f := _falloff((c * W / (NU - 1) - b.x) / 10.0, (hh - b.z) / 0.35)
				if f <= 0.0:
					continue
				var i := r * NU + c
				var push := minf((b.y - BALL) - lerpf(DEPTH, ROOF, hh), 0.0) * f
				if s.z[i] > push:
					s.z[i] = push
					s.v[i] = minf(s.v[i], 0.0)
	# Sides, from outside the posts.
	for side in 2:
		var into := b.x + BALL if side == 0 else W - (b.x - BALL)
		if b.y <= 0.0 or b.y > DEPTH or b.z > 1.0 + rh or into <= 0.0 or into > BALL * 2.0 or (b.x > 0.0 and b.x < W):
			continue
		touched = true
		var s: Dictionary = g.sides[side]
		for r in range(1, NH - 1):
			for c in range(1, ND - 1):
				var f := _falloff((c * DEPTH / (ND - 1) - b.y) / 9.0, (float(r) / (NH - 1) - b.z) / 0.35)
				if f > 0.0:
					var i := r * ND + c
					s.z[i] = minf(s.z[i], -into * f)
	# Roof, from above.
	if b.y > 0.0 and b.y < ROOF and b.x > 0.0 and b.x < W and b.z > 1.0 and b.z - rh < 1.0:
		touched = true
		var s: Dictionary = g.roof
		for r in range(1, NR - 1):
			for c in range(1, NU - 1):
				var f := _falloff((c * W / (NU - 1) - b.x) / 9.0, (r * ROOF / (NR - 1) - b.y) / 9.0)
				if f > 0.0:
					var i := r * NU + c
					s.z[i] = minf(s.z[i], (b.z - rh - 1.0) * 26.0 * f)
	return touched


static func _falloff(x: float, y: float) -> float:
	return maxf(0.0, 1.0 - (x * x + y * y))


## Drawing. The shadows go under everything (MatchView draws them with the pitch); the rest in
## the parts pieces() gives, sorted in with the players.
func draw_shadows(ci: CanvasItem) -> void:
	for g in goals:
		# The net's faint shadow: the outline of the whole goal's (frame, roof, back) on the grass.
		var hull := Geometry2D.convex_hull(PackedVector2Array([_shadow_of(g, 0, 0, 0), _shadow_of(g, W, 0, 0),
			_shadow_of(g, 0, 0, 1), _shadow_of(g, W, 0, 1), _shadow_of(g, 0, ROOF, 1), _shadow_of(g, W, ROOF, 1),
			_shadow_of(g, 0, DEPTH, 0), _shadow_of(g, W, DEPTH, 0)]))
		ci.draw_colored_polygon(hull, SHADOW)
		# The grass inside the goal, shaded by the roof and the back.
		ci.draw_colored_polygon(PackedVector2Array([point(g, 0, 0, 0), point(g, W, 0, 0), point(g, W, DEPTH, 0), point(g, 0, DEPTH, 0)]), INSIDE_SHADE)
		# The posts' and the bar's, from the foot of each post.
		var path := PackedVector2Array([_shadow_of(g, 0, 0, 0), _shadow_of(g, 0, 0, 1), _shadow_of(g, W, 0, 1), _shadow_of(g, W, 0, 0)])
		ci.draw_polyline(path, FRAME_SHADOW, 2.0)


## Each goal's two parts: {goal, parts, key (how far down the world they stand, as the players'
## feet), rect (where they are drawn)}.
func pieces() -> Array:
	_ready_one()
	var out := []
	for gi in goals.size():
		var g: Dictionary = goals[gi]
		var rect := Rect2(point(g, 0, 0, 0), Vector2.ZERO)
		for p in [point(g, -2, DEPTH + 16, 1.4), point(g, W + 2, DEPTH + 16, 1.4), point(g, -2, -1, 1.4), point(g, W + 2, -1, 1.4),
				point(g, -2, DEPTH + 16, 0), point(g, W + 2, DEPTH + 16, 0), point(g, -2, -1, 0), point(g, W + 2, -1, 0)]:
			rect = rect.expand(p)
		var line_y: float = (g.line as Vector2).y
		var back_y: float = line_y + (g.out as Vector2).y * DEPTH
		if horizontal:
			out.append({"goal": gi, "parts": ["back", "side0", "post0"], "key": line_y - W / 2.0, "rect": rect})
			out.append({"goal": gi, "parts": ["roof", "side1", "post1", "bar"], "key": line_y + W / 2.0, "rect": rect})
		elif g.front_first:
			out.append({"goal": gi, "parts": ["post0", "post1", "bar"], "key": line_y, "rect": rect})
			out.append({"goal": gi, "parts": ["side0", "side1", "roof", "back"], "key": back_y, "rect": rect})
		else:
			out.append({"goal": gi, "parts": ["back"], "key": back_y, "rect": rect})
			out.append({"goal": gi, "parts": ["side0", "side1", "roof", "post0", "post1", "bar"], "key": line_y, "rect": rect})
	return out


func draw_piece(ci: CanvasItem, piece: Dictionary) -> void:
	var g: Dictionary = goals[piece.goal]
	for part in piece.parts:
		match part:
			"back", "roof", "side0", "side1":
				if g.quiet:
					ci.draw_mesh(_still_mesh(g, part), null)
				elif part == "back": _draw_back(ci, g)
				elif part == "roof": _draw_roof(ci, g)
				else: _draw_side(ci, g, int(part.right(1)))
			"post0": _draw_bar(ci, point(g, 0, 0, 0), point(g, 0, 0, 1))
			"post1": _draw_bar(ci, point(g, W, 0, 0), point(g, W, 0, 1))
			"bar":
				_draw_bar(ci, point(g, 0, 0, 1), point(g, W, 0, 1))
				for p in [point(g, 0, 0, 1), point(g, W, 0, 1)]:
					ci.draw_circle(p, 0.8, FRAME, true, -1.0, true)


func _back_point(g: Dictionary, c: int, r: int) -> Vector2:
	var h := float(r) / (NH - 1)
	return point(g, c * W / (NU - 1), lerpf(DEPTH, ROOF, h) + g.back.z[r * NU + c], h)


func _roof_point(g: Dictionary, c: int, r: int) -> Vector2:
	return point(g, c * W / (NU - 1), r * ROOF / (NR - 1), 1.0 + g.roof.z[r * NU + c] / 26.0)


func _side_point(g: Dictionary, side: int, c: int, r: int) -> Vector2:
	var d := c * DEPTH / (ND - 1)
	var top := 1.0 if d <= ROOF else 1.0 - (d - ROOF) / (DEPTH - ROOF)
	var push: float = g.sides[side].z[r * ND + c]
	return point(g, -push if side == 0 else W + push, d, float(r) / (NH - 1) * top)


static func cols4(colour: Color) -> PackedColorArray:
	return PackedColorArray([colour, colour, colour, colour])


## A panel's points, row by row (cols x rows), each worked out once a frame. (8 Dec, the owner: "the
## match must run very smoothly": the nets were 7.9 ms of each frame's 9 ms of drawing, each
## point worked out up to six times through lambdas, and each cell of fill its own draw call.)
func _back_grid(g: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(NU * NH)
	for r in NH:
		for c in NU:
			pts[r * NU + c] = _back_point(g, c, r)
	return pts


func _roof_grid(g: Dictionary) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(NU * NR)
	for r in NR:
		for c in NU:
			pts[r * NU + c] = _roof_point(g, c, r)
	return pts


func _side_grid(g: Dictionary, side: int) -> PackedVector2Array:
	var pts := PackedVector2Array()
	pts.resize(ND * NH)
	for r in NH:
		for c in ND:
			pts[r * ND + c] = _side_point(g, side, c, r)
	return pts


var _tri_cache := {}

## A panel of netting's faint fill: two triangles a cell (it follows the cloth), in one call.
func _fill(ci: CanvasItem, pts: PackedVector2Array, cols: int, rows: int, colour: Color) -> void:
	var key := "%d_%d_%s" % [cols, rows, colour]
	if not _tri_cache.has(key):
		var idx := PackedInt32Array()
		for r in rows - 1:
			for c in cols - 1:
				var i := r * cols + c
				idx.append_array([i, i + 1, i + cols + 1, i, i + cols + 1, i + cols])
		var colours := PackedColorArray()
		colours.resize(cols * rows)
		colours.fill(colour)
		_tri_cache[key] = [idx, colours]
	var cached: Array = _tri_cache[key]
	RenderingServer.canvas_item_add_triangle_array(ci.get_canvas_item(), cached[0], pts, cached[1])


## The netting's lines: each row (from first_row) and each column (from first_col) of a panel.
func _lines(ci: CanvasItem, pts: PackedVector2Array, cols: int, rows: int, first_row: int, first_col: int, rope_row: bool) -> void:
	for r in range(first_row, rows):
		ci.draw_polyline(pts.slice(r * cols, r * cols + cols), ROPE if rope_row and r == 0 else NET, 0.6 if rope_row and r == 0 else 0.35, true)
	var line := PackedVector2Array()
	line.resize(rows)
	for c in range(first_col, cols):
		for r in rows:
			line[r] = pts[r * cols + c]
		ci.draw_polyline(line, NET, 0.35, true)


## v2 (the owner, 20 Dec: the Steam Deck fell from 60 to 40 frames a second at corners and crosses, when a goal is in
## view): a net hanging still is one picture made once, not some 90 fine lines worked out and drawn again every frame
## (a goal in view took the frame from 1.2 ms to 4.0 ms of a fast desktop's processor). The same fill and lines.
func _still_mesh(g: Dictionary, part: String) -> ArrayMesh:
	if g.meshes.has(part):
		return g.meshes[part]
	var keep := [PackedVector2Array(), PackedColorArray(), PackedInt32Array()]
	match part:
		"back": _mesh_panel(keep, _flat(g, part), NU, NH, NET_FILL_BACK, 0, 0, true)
		"roof": _mesh_panel(keep, _flat(g, part), NU, NR, NET_FILL_ROOF, 1, 0, false)
		_: _mesh_panel(keep, _flat(g, part), ND, NH, NET_FILL_SIDE, 0, 1, true)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = keep[0]
	arrays[Mesh.ARRAY_COLOR] = keep[1]
	arrays[Mesh.ARRAY_INDEX] = keep[2]
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	g.meshes[part] = mesh
	return mesh


## A panel's points in their places.
func _flat(g: Dictionary, part: String) -> PackedVector2Array:
	return _back_grid(g) if part == "back" else (_roof_grid(g) if part == "roof" else _side_grid(g, int(part.right(1))))


## One still net's picture a frame until all are made, so the first goal to come into view doesn't hold a frame up.
func _ready_one() -> void:
	for g in goals:
		for part in ["back", "roof", "side0", "side1"] if g.quiet else []:
			if not g.meshes.has(part):
				_still_mesh(g, part)
				return


static func _mesh_panel(keep: Array, pts: PackedVector2Array, cols: int, rows: int, fill: Color, first_row: int, first_col: int, rope_row: bool) -> void:
	keep[0].append_array(pts)
	for i in pts.size():
		keep[1].append(fill)
	for r in rows - 1:
		for c in cols - 1:
			var i := r * cols + c
			keep[2].append_array([i, i + 1, i + cols + 1, i, i + cols + 1, i + cols])
	for r in range(first_row, rows):
		_mesh_line(keep, pts.slice(r * cols, r * cols + cols), ROPE if rope_row and r == 0 else NET, 0.6 if rope_row and r == 0 else 0.35)
	for c in range(first_col, cols):
		var line := PackedVector2Array()
		for r in rows:
			line.append(pts[r * cols + c])
		_mesh_line(keep, line, NET, 0.35)


## A line as Godot's draw_polyline draws a smooth one under a pixel wide: its width, and a little each side
## fading to nothing (0.3 of the width, matched by measuring against the old drawing at three zooms).
static func _mesh_line(keep: Array, line: PackedVector2Array, colour: Color, width: float) -> void:
	var clear := Color(colour, 0.0)
	var from: int = keep[0].size()
	for i in line.size():
		var way := (line[mini(i + 1, line.size() - 1)] - line[maxi(i - 1, 0)]).normalized()
		var across := Vector2(-way.y, way.x)
		for e in [[0.5 + 0.3, clear], [0.5, colour], [-0.5, colour], [-0.5 - 0.3, clear]]:
			keep[0].append(line[i] + across * width * float(e[0]))
			keep[1].append(e[1])
		if i > 0:
			for k in 3:
				var a := from + (i - 1) * 4 + k
				keep[2].append_array([a, a + 1, a + 5, a, a + 5, a + 4])


func _draw_back(ci: CanvasItem, g: Dictionary) -> void:
	var pts := _back_grid(g)
	_fill(ci, pts, NU, NH, NET_FILL_BACK)
	_lines(ci, pts, NU, NH, 0, 0, true)


func _draw_roof(ci: CanvasItem, g: Dictionary) -> void:
	var pts := _roof_grid(g)
	_fill(ci, pts, NU, NR, NET_FILL_ROOF)
	_lines(ci, pts, NU, NR, 1, 0, false)


func _draw_side(ci: CanvasItem, g: Dictionary, side: int) -> void:
	var pts := _side_grid(g, side)
	_fill(ci, pts, ND, NH, NET_FILL_SIDE)
	_lines(ci, pts, ND, NH, 0, 1, true)


## A post or the crossbar: white, shaded on the side away from the light (bottom right).
func _draw_bar(ci: CanvasItem, a: Vector2, b: Vector2) -> void:
	ci.draw_line(a + Vector2(0.55, 0.55), b + Vector2(0.55, 0.55), FRAME_SHADE, 2.0, true)
	ci.draw_line(a, b, FRAME, 1.6, true)
