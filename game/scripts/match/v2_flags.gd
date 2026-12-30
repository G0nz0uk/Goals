extends RefCounted
## v2 corner flags (owner, 7 Dec: "corner flags"). Not in the original, whose pitch pictures have
## none. Presentation only: the simulation never sees them (the ball goes through). Off with the
## original look, as the v2 goals.
##
## A thin white post at each corner of the pitch with a small flag at its top that flutters,
## blown the way the match's wind blows (none: a light breeze to the right), its shadow on the
## grass the way the players' and the goals' fall (V2Goal.SUN). Sorted in with the players by
## how far down the field the post stands (MatchView), so a player in front of it covers it.
##
## The original's pitch pictures have tiny corner flags painted in, just outside each corner (a
## dark post and a pennant, some 8 px; at the bottom right over the touchline). erase() paints
## grass over them (and the line back), as V2Goal does for the goals.
##
## Geometry (world pixels): the lines' corners as the vertical picture has them, the lines two
## pixels wide at x 0-1 and 912-913, y 0-1 and 1390-1391 (measured on the picture, 7 Dec). The
## post stands POST px high on the screen (about two-thirds of the goal's 26 px crossbar). Sizes,
## colours and the flutter are v2's choices.

const CORNERS := [Vector2(0.5, 0.5), Vector2(912.5, 0.5), Vector2(0.5, 1390.5), Vector2(912.5, 1390.5)]
const ERASE := 12           # px round each corner looked at by erase()
const POST := 17.0
const FLAG := Vector2(6.0, 4.0)
const POLE := Color(0.96, 0.96, 0.98)
const CLOTH := Color(0.98, 0.84, 0.1)
const CLOTH_DARK := Color(0.85, 0.32, 0.08)
const SHADOW := Color(0.0, 0.12, 0.0, 0.18)
const SUN := Vector2(0.25, -0.5)

var _time := 0.0


## Grass over the original's painted corner flags. img: the pitch picture; offset: its top left
## in drawn pixels; world: MatchView._world. Near each corner, off the pitch everything becomes
## the grass ERASE+4 px further out; on the pitch, a dark pixel on a line's path (the painted
## post) gets the line's colour back.
func erase(img: Image, offset: Vector2, world: Callable) -> void:
	var size := img.get_size()
	var centre: Vector2 = world.call(Vector2(456, 696))
	for c in CORNERS:
		var d: Vector2 = world.call(c)
		var inward := Vector2(signf(centre.x - d.x), signf(centre.y - d.y))
		# The line's colour: a little way along each line from the corner.
		var line_at := Vector2i((d + inward * Vector2(40, 0) - offset).floor())
		var line_colour := img.get_pixelv(line_at) if Rect2i(Vector2i.ZERO, size).has_point(line_at) else Color(0.85, 0.85, 0.95)
		for y in range(-ERASE, ERASE + 1):
			for x in range(-ERASE, ERASE + 1):
				var q := d + Vector2(x, y)
				var px := Vector2i((q - offset).floor())
				if not Rect2i(Vector2i.ZERO, size).has_point(px):
					continue
				var col := img.get_pixelv(px)
				var ax := (q.x - d.x) * inward.x      # how far onto the pitch, each way
				var ay := (q.y - d.y) * inward.y
				var on_pitch := ax >= -1.0 and ay >= -1.0
				if on_pitch:
					var on_line := (absf(ax) <= 1.0 and ay >= -1.0) or (absf(ay) <= 1.0 and ax >= -1.0)
					if on_line and not _light(col) and not _grass(col):
						img.set_pixelv(px, line_colour)
					continue
				# Off the pitch: all of it (the post, pennant and their dark green shadow) from
				# the grass beyond, past where the painted flag reaches.
				var from := Vector2i((q - inward * (ERASE + 4) - offset).floor())
				if Rect2i(Vector2i.ZERO, size).has_point(from):
					img.set_pixelv(px, img.get_pixelv(from))


static func _grass(c: Color) -> bool:
	return c.g > c.r + 0.05 and c.g > c.b + 0.05 and c.g > 0.45   # not the painted flag's dark shadow


static func _light(c: Color) -> bool:
	return c.r + c.g + c.b > 2.1


func tick(dt: float) -> void:
	_time += dt


## The four flags as pieces for MatchView's depth sort: {key (drawn y of the post's foot), at
## (its drawn foot)}. world: MatchView._world (the view's turn and change of ends).
func pieces(world: Callable) -> Array:
	var out := []
	for i in CORNERS.size():
		var at: Vector2 = world.call(CORNERS[i])
		out.append({"flag": i, "key": at.y, "at": at})
	return out


## The post's shadow on the grass (drawn before the players).
func draw_shadows(ci: CanvasItem, world: Callable) -> void:
	for c in CORNERS:
		var at: Vector2 = world.call(c)
		ci.draw_line(at, at + SUN * POST, SHADOW, 1.0)
		ci.draw_colored_polygon(_cloth(at + SUN * POST, 1.0, true), SHADOW)


## wind: the match's wind in pixels per update (MatchFlow.wind / 65536), as drawn on the screen.
func draw_piece(ci: CanvasItem, piece: Dictionary, wind: Vector2) -> void:
	var at: Vector2 = piece.at
	var top := at + Vector2(0, -POST)
	ci.draw_line(at, top, POLE, 1.0)
	var blow := 1.0 if wind.x >= 0.0 else -1.0
	ci.draw_colored_polygon(_cloth(top, blow, false, int(piece.flag)), CLOTH)
	# A darker half, so it reads as a flag and not a blob.
	var lower := _cloth(top, blow, false, int(piece.flag))
	ci.draw_colored_polygon(PackedVector2Array([lower[0], lower[3], lower[2]]), CLOTH_DARK)


## The cloth: a quad from the top of the post, out in the wind's direction, rippling.
func _cloth(top: Vector2, blow: float, still: bool, phase := 0) -> PackedVector2Array:
	var ripple := 0.0 if still else sin(_time * 9.0 + phase * 1.7) * 0.8
	var w := FLAG.x * blow
	return PackedVector2Array([top, top + Vector2(w, ripple), top + Vector2(w, FLAG.y + ripple), top + Vector2(0, FLAG.y)])
