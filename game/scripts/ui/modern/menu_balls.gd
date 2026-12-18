class_name MenuBalls
extends RefCounted
## v2 (andre, 18 Dec: "make the menu bouncing ball come from all directions and different styles
## footballs"): every PERIOD seconds a ball crosses the main menu, each time another way (along the
## bottom from either side, dropping in from a corner, thrown across from a side, up from below) and
## another ball. The first style is the one on the player's disk (adiball.iff); the rest are drawn
## here from plain shapes (v2's own, no maker's design). Presentation only.

const PERIOD := 12.0
const CROSSING := 5.0
## [name, leather, panels, pattern]: "classic" black pentagons, "laced" an old leather ball,
## "stars", "swirl".
const STYLES := [["disk"], ["classic", Color8(0xf2, 0xf2, 0xee), Color8(0x18, 0x18, 0x1c)],
	["laced", Color8(0xa0, 0x5f, 0x2c), Color8(0x5c, 0x32, 0x14)], ["classic", Color8(0xff, 0x8a, 0x1e), Color8(0x20, 0x18, 0x18)],
	["swirl", Color8(0xf4, 0xf4, 0xf4), Color8(0x1e, 0x6a, 0xd8)], ["stars", Color8(0xf4, 0xf4, 0xf8), Color8(0x24, 0x2c, 0x7a)],
	["swirl", Color8(0xf6, 0xe0, 0x34), Color8(0xc8, 0x22, 0x3a)], ["classic", Color8(0xf6, 0xc8, 0xdc), Color8(0xb0, 0x1e, 0x6a)]]
const PATHS := ["right", "left", "drop_left", "throw_right", "drop_right", "throw_left", "up"]


## Where the ball is at p (0-1 of its crossing) on path `way` over a page of `size`: [position,
## turn (radians), height over the ground line or -1 when it isn't on it].
static func at(way: String, p: float, size: Vector2, d: float, ground: float) -> Array:
	var w := size.x + 2.0 * d
	var bounce := func(q: float, high: float) -> float: return absf(sin(q * PI * 3.5)) * high * pow(1.0 - q, 1.4)
	match way:
		"right", "left":
			var x := -d + w * p
			if way == "left":
				x = size.x - x
			var h: float = bounce.call(p, 24.0 * d / 34.0)
			return [Vector2(x, ground - h), (x if way == "right" else x) / (d / 2.0), h]
		"drop_left", "drop_right":   # falls in from a top corner, then bounces along the bottom
			var x := -d + w * p
			if way == "drop_right":
				x = size.x - x
			var fall := 0.28
			var h := (ground + d) * (1.0 - pow(p / fall, 2.0)) if p < fall else float(bounce.call((p - fall) / (1.0 - fall), size.y * 0.3))
			return [Vector2(x, ground - h), x / (d / 2.0), h]
		"throw_right", "throw_left":   # one long arc across the page, over the buttons' tops
			var x := -d + w * p
			if way == "throw_left":
				x = size.x - x
			return [Vector2(x, size.y * 0.75 - sin(p * PI) * size.y * 0.7), x / (d / 1.2), -1.0]
		_:   # "up": from under the page, up beside the menu and down again
			var x := size.x * (0.10 + 0.06 * p)
			return [Vector2(x, size.y + d - sin(p * PI) * size.y * 0.8), p * 18.0, -1.0]


static func draw(ci: CanvasItem, size: Vector2, u: float, clock: float, disk_ball: Texture2D) -> void:
	var n := int(floor(clock / PERIOD))
	var t := fmod(clock, PERIOD)
	if t >= CROSSING:
		return
	var way: String = PATHS[(n * 3 + 1) % PATHS.size()]
	var style: Array = STYLES[n % STYLES.size()]
	var d := 34.0 * u
	var ground := size.y - 70.0 * u
	var a := at(way, t / CROSSING, size, d, ground)
	if float(a[2]) >= 0.0:
		var near := clampf(1.0 - float(a[2]) / (120.0 * u), 0.15, 1.0)
		ci.draw_circle(Vector2((a[0] as Vector2).x, ground + d / 2.0), d * 0.35 * near, Color(0, 0, 0, 0.25 * near))
	ball(ci, style, a[0], d, a[1], disk_ball)


static func ball(ci: CanvasItem, style: Array, c: Vector2, d: float, turn: float, disk_ball: Texture2D) -> void:
	if style[0] == "disk" and disk_ball:
		ci.draw_set_transform(c, turn, Vector2.ONE * (d / disk_ball.get_width()))
		ci.draw_texture(disk_ball, -disk_ball.get_size() / 2.0)
		ci.draw_set_transform(Vector2.ZERO)
		return
	if style[0] == "disk":
		style = STYLES[1]
	var r := d / 2.0
	var leather: Color = style[1]
	var ink: Color = style[2]
	ci.draw_set_transform(c, turn)
	ci.draw_circle(Vector2.ZERO, r, leather)
	match style[0]:
		"classic":
			_shape(ci, Vector2.ZERO, r * 0.36, 5, 0.0, ink)
			for i in 5:
				var v := Vector2.UP.rotated(i * TAU / 5.0 + PI / 5.0)
				_shape(ci, v * r * 0.86, r * 0.27, 5, i * TAU / 5.0, ink)
				ci.draw_line(Vector2.UP.rotated(i * TAU / 5.0) * r * 0.36, Vector2.UP.rotated(i * TAU / 5.0) * r * 0.66, ink, maxf(r * 0.07, 1.0))
		"laced":
			for x in [-0.45, 0.45]:
				ci.draw_line(Vector2(x * r, -r * 0.85), Vector2(x * r, r * 0.85), ink, maxf(r * 0.09, 1.0))
			ci.draw_line(Vector2(0, -r * 0.4), Vector2(0, r * 0.4), leather.lightened(0.6), maxf(r * 0.08, 1.0))
			for k in 4:
				var y := (-0.3 + k * 0.2) * r
				ci.draw_line(Vector2(-r * 0.16, y), Vector2(r * 0.16, y), leather.lightened(0.6), maxf(r * 0.08, 1.0))
		"swirl":
			for i in 3:
				ci.draw_arc(Vector2.RIGHT.rotated(i * TAU / 3.0) * r * 0.62, r * 0.6, i * TAU / 3.0 + PI * 0.62, i * TAU / 3.0 + PI * 1.3, 10, ink, maxf(r * 0.26, 1.0))
		"stars":
			_star(ci, Vector2.ZERO, r * 0.42, ink)
			for i in 5:
				_star(ci, Vector2.UP.rotated(i * TAU / 5.0 + PI / 5.0) * r * 0.74, r * 0.24, ink)
	ci.draw_set_transform(c)
	# Lit from the top left, the same whichever way it turns.
	ci.draw_circle(Vector2(-r * 0.32, -r * 0.36), r * 0.2, Color(1, 1, 1, 0.4))
	ci.draw_arc(Vector2.ZERO, r * 0.88, -PI * 0.1, PI * 0.6, 14, Color(0, 0, 0, 0.22), maxf(r * 0.2, 1.0))
	ci.draw_arc(Vector2.ZERO, r, 0, TAU, 24, Color(0.05, 0.05, 0.08), maxf(r * 0.09, 1.0))
	ci.draw_set_transform(Vector2.ZERO)


static func _shape(ci: CanvasItem, c: Vector2, r: float, sides: int, turn: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in sides:
		pts.append(c + Vector2.UP.rotated(turn + i * TAU / sides) * r)
	ci.draw_colored_polygon(pts, colour)


static func _star(ci: CanvasItem, c: Vector2, r: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(c + Vector2.UP.rotated(i * TAU / 10.0) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, colour)
