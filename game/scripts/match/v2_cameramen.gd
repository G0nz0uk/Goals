extends RefCounted
## v2 cameramen behind the goals (andre, 13 Dec: "cameramen behind the goals"). Not in the
## original. Presentation only. Option match/cameramen.
##
## Behind each goal line, between the goal and the end boards (the boards are about 64-78 px
## behind the line, measured 14 Dec): photographers kneeling either side of the goal with a long
## lens, and a TV camera on a tripod with its operator, all turned to the pitch. After a goal,
## the photographers at that end fire their flashes for a few seconds. Each is drawn as a small
## figure in screen pixels (upright on the screen, the lens pointing at the pitch's middle), so
## it suits both views and the change of ends. Places, sizes and colours are v2's choices.

const BEHIND := 46.0          # px behind the goal line
## Along the goal line (simulation x): photographers, and the TV camera (the last).
const SPOTS := [318.0, 356.0, 556.0, 594.0, 640.0]
const TV := 4
const JACKET := Color(0.13, 0.14, 0.18)
const BIB := Color(0.78, 0.95, 0.18)
const TROUSERS := Color(0.08, 0.08, 0.1)
const CAMERA := Color(0.05, 0.05, 0.06)
const LENS := Color(0.55, 0.56, 0.6)
const TRIPOD := Color(0.55, 0.56, 0.6)
const SHADOW := Color(0.0, 0.12, 0.0, 0.22)
const SKIN := [Color8(0xee, 0xaa, 0x88), Color8(0xdd, 0x99, 0x66), Color8(0xbb, 0x77, 0x44), Color8(0x88, 0x55, 0x33)]
const HAIR := [Color8(0x22, 0x1a, 0x14), Color8(0x55, 0x33, 0x18), Color8(0x99, 0x88, 0x77), Color8(0xcc, 0xaa, 0x55)]
const FLASH_FOR := 4.0

var _time := 0.0
var _flash_end := [-100.0, -100.0]   # per end (0 top, 1 bottom, in simulation y): until when


func tick(dt: float) -> void:
	_time += dt


## A goal at that end (0: the top, y 0; 1: the bottom, in simulation pixels).
func goal(end: int) -> void:
	_flash_end[end] = _time + FLASH_FOR


## Everyone, in simulation pixels: [[spot, end, index]].
func spots() -> Array:
	var out := []
	for end in 2:
		for i in SPOTS.size():
			var x: float = SPOTS[i] if end == 0 else 912.0 - SPOTS[i]
			out.append([Vector2(x, -BEHIND if end == 0 else 1392.0 + BEHIND), end, i])
	return out


## Draws them (before the players). world: simulation pixels to drawn (MatchView._world).
func draw(ci: CanvasItem, world: Callable, seen: Rect2) -> void:
	var middle: Vector2 = world.call(Vector2(456, 696))
	for s in spots():
		var p: Vector2 = (world.call(s[0]) as Vector2).floor()
		if not seen.grow(24.0).has_point(p):
			continue
		var to: Vector2 = (middle - p).normalized()
		var look := hash(s[2] * 31 + s[1] * 7)
		var skin: Color = SKIN[posmod(look, SKIN.size())]
		var hair: Color = HAIR[posmod(look >> 3, HAIR.size())]
		if int(s[2]) == TV:
			_tv(ci, p, to, skin, hair)
		else:
			var flash := _time < float(_flash_end[s[1]]) and posmod(int(_time * 9.0) + look, 7) == 0
			_photographer(ci, p, to, skin, hair, flash)


## Kneeling, the camera up to his face, the lens towards the pitch.
func _photographer(ci: CanvasItem, p: Vector2, to: Vector2, skin: Color, hair: Color, flash: bool) -> void:
	ci.draw_rect(Rect2(p + Vector2(-4, -1), Vector2(8, 2)), SHADOW)
	ci.draw_rect(Rect2(p + Vector2(-3, -3), Vector2(6, 3)), TROUSERS)          # knees and boots
	ci.draw_rect(Rect2(p + Vector2(-3, -8), Vector2(6, 5)), JACKET)
	ci.draw_rect(Rect2(p + Vector2(-3, -8), Vector2(6, 2)), BIB)               # a bright bib over the shoulders
	ci.draw_rect(Rect2(p + Vector2(-2, -11), Vector2(4, 3)), skin)
	ci.draw_rect(Rect2(p + Vector2(-2, -11), Vector2(4, 1)), hair)
	var cam := (p + Vector2(0, -8) + to * 2.0).floor()
	ci.draw_line(cam, (cam + to * 5.0).floor(), LENS, 2.0)
	ci.draw_rect(Rect2(cam - Vector2(1.5, 1.5), Vector2(3, 3)), CAMERA)
	if flash:
		ci.draw_circle(cam + to * 5.0, 3.5, Color(1, 1, 1, 0.9))
		ci.draw_circle(cam + to * 5.0, 7.0, Color(1, 1, 1, 0.25))


## A TV camera on a tripod, its operator standing behind it.
func _tv(ci: CanvasItem, p: Vector2, to: Vector2, skin: Color, hair: Color) -> void:
	var cam := (p + Vector2(0, -10)).floor()
	ci.draw_rect(Rect2(p + Vector2(-6, -1), Vector2(12, 2)), SHADOW)
	for leg in [-4.0, 0.0, 4.0]:
		ci.draw_line(cam + Vector2(0, 2), p + Vector2(leg, 0), TRIPOD, 1.0)
	ci.draw_rect(Rect2(cam - Vector2(3, 2), Vector2(6, 4)), CAMERA)
	ci.draw_line(cam, (cam + to * 6.0).floor(), LENS, 2.0)
	# The operator behind it, away from the pitch.
	var o := (p - to * 6.0).floor()
	ci.draw_rect(Rect2(o + Vector2(-2, -3), Vector2(4, 3)), TROUSERS)
	ci.draw_rect(Rect2(o + Vector2(-3, -9), Vector2(6, 6)), JACKET)
	ci.draw_rect(Rect2(o + Vector2(-2, -12), Vector2(4, 3)), skin)
	ci.draw_rect(Rect2(o + Vector2(-2, -12), Vector2(4, 1)), hair)
