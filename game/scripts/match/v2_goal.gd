extends RefCounted
## v2 goals (owner, 28 Nov: "we need to make the goal nets better too", with a 3D goal from
## another game as the look wanted; nothing of it is copied). The original's goals are pixel
## art in the pitch picture. v2 paints grass over them (erase()) and draws its own each frame
## (draw()): a white frame with rounded shading, a fine net of thin lines over the roof, sides
## and back, and the goal's shadow on the grass. When the ball goes in, the net bulges where it
## hit and ripples back. Drawn under the players and ball, where the original's were.
## Presentation only. Off with the original look (match/original_look).
##
## Geometry (world pixels), measured from the original's pictures (session 28 Nov): the goal
## lines are at y 0 and 1391 (vertical view) or x 0 and 1391 (horizontal), the posts' middles
## 97 apart about x 456 (vertical) or y 456 (horizontal). Height: the crossbar is drawn 26 px up
## in the vertical view, 22 up and 7 outwards in the horizontal. The net is 38 deep at the
## ground (drawn 0.6 as deep down the screen in the vertical view, as the original has it).
## The roof's depth (28) and the back sloping down to the ground are v2's.

const W := 97.0
const DEPTH := 38.0              # the net's foot behind the line
const ROOF := 28.0               # the roof's back edge behind the line
const MESH := 3.2                # net spacing (world pixels)
const NET := Color(0.93, 0.94, 0.98, 0.55)
const FRAME := Color(0.98, 0.98, 1.0)
const FRAME_SHADE := Color(0.62, 0.64, 0.74)
const SHADOW := Color(0.0, 0.12, 0.0, 0.28)
const SUN := Vector2(0.24, 0.08)  # shadow per pixel of height (to the right, as the original's)

var goals: Array = []            # {line, along, out, up, front_first}
var _ripple := [0.0, 0.0]        # per goal: strength, set when the ball goes in
var _ripple_t := [0.0, 0.0]
var _ripple_at := [Vector2.ZERO, Vector2.ZERO]   # where it hit (across 0-W, height 0-1)
var _inside := [false, false]


func _init(horizontal: bool) -> void:
	if horizontal:
		goals = [
			{"line": Vector2(0, 456), "along": Vector2(0, 1), "out": Vector2(-1, 0), "up": Vector2(-7, -22), "front_first": false},
			{"line": Vector2(1391, 456), "along": Vector2(0, 1), "out": Vector2(1, 0), "up": Vector2(7, -22), "front_first": false},
		]
	else:
		goals = [
			{"line": Vector2(456, 0), "along": Vector2(1, 0), "out": Vector2(0, -0.6), "up": Vector2(0, -26), "front_first": false},
			# The near goal: its back is nearer the camera, so its frame is drawn before its net.
			{"line": Vector2(456, 1391), "along": Vector2(1, 0), "out": Vector2(0, 0.6), "up": Vector2(0, -26), "front_first": true},
		]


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
		var box := Rect2(point(g, 0, 0, 0), Vector2.ZERO)
		# The original's goal and its shadow, which falls up to 18 px out on to the pitch.
		for p in [point(g, -4, -18, 0), point(g, W + 12, -18, 0), point(g, -4, 0, 0), point(g, W + 12, 0, 0), point(g, -4, DEPTH + 4, 0), point(g, W + 4, DEPTH + 4, 0),
				point(g, -4, 0, 1.15), point(g, W + 4, 0, 1.15), point(g, -4, DEPTH + 4, 1.15), point(g, W + 4, DEPTH + 4, 1.15),
				_shadow_of(g, W + 4, DEPTH + 4, 1.15), _shadow_of(g, W + 4, 0, 1.15)]:
			box = box.expand(p)
		var r := Rect2i((box.position - offset).floor(), box.size.ceil() + Vector2(2, 2))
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


## True when src has no light pixels (pitch markings) except along the goal line.
func _plain(img: Image, src: Rect2i, line_px: Vector2i, along: Vector2i, shift: int) -> bool:
	for y in range(src.position.y, src.end.y):
		for x in range(src.position.x, src.end.x):
			# The goal line's own pixels (across the line, within 2 of it) are wanted.
			var across := (y - line_px.y) if along.x != 0 else (x - line_px.x)
			if absi(across) <= 2:
				continue
			var c := img.get_pixel(x, y)
			if c.r + c.g + c.b > 2.1:
				return false
	return true


## Once per drawn frame. ball: the ball in world pixels; height: its height (pixels); dt: seconds.
func update(ball: Vector2, height: float, dt: float) -> void:
	for i in goals.size():
		var g: Dictionary = goals[i]
		var rel := ball - (g.line as Vector2)
		var out: Vector2 = g.out
		var d := rel.dot(out) / out.length_squared()
		var u := rel.dot(g.along) + W / 2.0
		var inside := d > 1.0 and d < DEPTH + 6.0 and u > 0.0 and u < W
		if inside and not _inside[i]:
			_ripple[i] = 1.0
			_ripple_t[i] = 0.0
			_ripple_at[i] = Vector2(u, clampf(height / 26.0, 0.1, 0.9))
		_inside[i] = inside
		_ripple_t[i] += dt
		_ripple[i] = maxf(0.0, _ripple[i] - dt * 0.6)


## The net's push back at (u, h) of goal i: a bulge where the ball hit, rippling out and dying away.
func _bulge(i: int, u: float, h: float) -> float:
	if _ripple[i] <= 0.0:
		return 0.0
	var at: Vector2 = _ripple_at[i]
	var dist := Vector2((u - at.x) / 18.0, (h - at.y) / 0.45).length()
	var t: float = _ripple_t[i]
	var wave := cos(dist * 3.0 - t * 16.0) * exp(-dist * 0.8)
	return 7.0 * _ripple[i] * _ripple[i] * maxf(0.0, wave) * exp(-t * 1.5)


func draw(ci: CanvasItem) -> void:
	for i in goals.size():
		var g: Dictionary = goals[i]
		_draw_shadow(ci, g)
		if g.front_first:
			_draw_frame(ci, g)
			_draw_net(ci, i, g)
		else:
			_draw_net(ci, i, g)
			_draw_frame(ci, g)


func _draw_shadow(ci: CanvasItem, g: Dictionary) -> void:
	# The roof and back as one shape on the grass, and the frame's lines.
	var poly := PackedVector2Array([_shadow_of(g, 0, 0, 1), _shadow_of(g, W, 0, 1), _shadow_of(g, W, ROOF, 1),
		_shadow_of(g, W, DEPTH, 0), _shadow_of(g, 0, DEPTH, 0), _shadow_of(g, 0, ROOF, 1)])
	ci.draw_colored_polygon(poly, SHADOW)
	ci.draw_line(_shadow_of(g, 0, 0, 0), _shadow_of(g, 0, 0, 1), SHADOW.darkened(0.3), 1.6, true)
	ci.draw_line(_shadow_of(g, W, 0, 0), _shadow_of(g, W, 0, 1), SHADOW.darkened(0.3), 1.6, true)
	ci.draw_line(_shadow_of(g, 0, 0, 1), _shadow_of(g, W, 0, 1), SHADOW.darkened(0.3), 1.6, true)


## A point of the net with the bulge: the back pushed further back, the roof up a little.
func _net(i: int, g: Dictionary, u: float, d: float, h: float) -> Vector2:
	var b := _bulge(i, u, h)
	return point(g, u, d + b, h + b * 0.01)


func _draw_net(ci: CanvasItem, i: int, g: Dictionary) -> void:
	var across := int(W / MESH)
	# Roof: lines across and back.
	for k in range(1, int(ROOF / MESH) + 1):
		var d := k * ROOF / ceilf(ROOF / MESH)
		ci.draw_polyline(_row(i, g, d, 1.0, d, 1.0), NET, 0.35, true)
	for k in across + 1:
		var u := k * W / across
		ci.draw_line(_net(i, g, u, 0, 1), _net(i, g, u, ROOF, 1), NET, 0.35, true)
	# Back: sloping from the roof's back edge down to the foot.
	var rows := 9
	for k in range(0, rows + 1):
		var h := 1.0 - float(k) / rows
		var d := lerpf(ROOF, DEPTH, float(k) / rows)
		ci.draw_polyline(_row(i, g, d, h, d, h), NET, 0.35, true)
	for k in across + 1:
		var u := k * W / across
		var pts := PackedVector2Array()
		for s in rows + 1:
			pts.append(_net(i, g, u, lerpf(ROOF, DEPTH, float(s) / rows), 1.0 - float(s) / rows))
		ci.draw_polyline(pts, NET, 0.35, true)
	# Sides: lines up and lines back, each side from the post to the back.
	for u in [0.0, W]:
		for k in range(1, int(DEPTH / MESH) + 1):
			var d := k * DEPTH / ceilf(DEPTH / MESH)
			var top := clampf(1.0 - (d - ROOF) / (DEPTH - ROOF), 0.0, 1.0) if d > ROOF else 1.0
			ci.draw_line(point(g, u, d, 0), point(g, u, d, top), NET, 0.35, true)
		for k in range(1, rows):
			var h := float(k) / rows
			var back := lerpf(DEPTH, ROOF, h)
			ci.draw_line(point(g, u, 0, h), point(g, u, back, h), NET, 0.35, true)
	# The ropes at the foot of the net.
	ci.draw_line(point(g, 0, DEPTH, 0), point(g, W, DEPTH, 0), NET.darkened(0.2), 0.6, true)
	ci.draw_line(point(g, 0, 0, 0), point(g, 0, DEPTH, 0), NET.darkened(0.2), 0.6, true)
	ci.draw_line(point(g, W, 0, 0), point(g, W, DEPTH, 0), NET.darkened(0.2), 0.6, true)


## A line of the net across the goal at depth d and height h (with the bulge), post to post.
func _row(i: int, g: Dictionary, d: float, h: float, _d2: float, _h2: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := 24
	for s in n + 1:
		pts.append(_net(i, g, s * W / n, d, h))
	return pts


func _draw_frame(ci: CanvasItem, g: Dictionary) -> void:
	# Posts and crossbar: white, shaded on the side away from the light (bottom right).
	var shade_off := Vector2(0.55, 0.55)
	for seg in [[point(g, 0, 0, 0), point(g, 0, 0, 1)], [point(g, W, 0, 0), point(g, W, 0, 1)], [point(g, 0, 0, 1), point(g, W, 0, 1)]]:
		ci.draw_line(seg[0] + shade_off, seg[1] + shade_off, FRAME_SHADE, 2.0, true)
	for seg in [[point(g, 0, 0, 0), point(g, 0, 0, 1)], [point(g, W, 0, 0), point(g, W, 0, 1)], [point(g, 0, 0, 1), point(g, W, 0, 1)]]:
		ci.draw_line(seg[0], seg[1], FRAME, 1.6, true)
	for p in [point(g, 0, 0, 1), point(g, W, 0, 1)]:
		ci.draw_circle(p, 0.8, FRAME, true, -1.0, true)
