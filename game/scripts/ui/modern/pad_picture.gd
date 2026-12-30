class_name PadPicture
extends RefCounted
## v2 (owner, 18 Dec: "the xbox contoller diagram showing the controles for each button"): a pad with what each
## button does in a match, drawn by v2. Used by the CONTROLS page (ModernControls) and, saved as a picture
## by tests/make_pad_picture.gd, by the README: one drawing, so the two always agree. The buttons are
## MatchView's (_input(), _pad_zoom()) and PlayerInput's. Drawn in a space of SPACE units.

const SPACE := Vector2(1000, 450)
const BODY := Color8(0x2c, 0x34, 0x3c)
const EDGE := Color8(0x6c, 0x7a, 0x84)
const PART := Color8(0x14, 0x1a, 0x1e)
const FACE := {"A": Color8(0x4c, 0xb0, 0x4c), "B": Color8(0xd8, 0x48, 0x40), "X": Color8(0x3c, 0x7c, 0xd8), "Y": Color8(0xe4, 0xb0, 0x2c)}
const SPOTS := {"Y": Vector2(665, 152), "X": Vector2(622, 195), "B": Vector2(708, 195), "A": Vector2(665, 238)}
## [name, what it does, a second line, where its line starts, its row's y, left side]
const LEFT := [["LT", "Zoom out", "in a replay too", Vector2(292, 48), 48], ["LB", "Zoom out", "replay: quarter speed", Vector2(272, 88), 102],
	["LEFT STICK", "Run and steer", "press: substitutions, tactics", Vector2(300, 195), 195], ["D-PAD", "Run and steer", "", Vector2(392, 305), 305]]
const RIGHT := [["RT", "Zoom in", "in a replay too", Vector2(708, 48), 30], ["RB", "Zoom in", "replay: full speed", Vector2(728, 88), 82],
	["Y", "Action replay", "in play: bicycle kick (option)", Vector2(690, 152), 136], ["B", "Chip or lob", "hold: higher; highlights: other view", Vector2(733, 195), 190],
	["A", "Fire: shoot, pass, tackle", "hold to trap the ball", Vector2(690, 238), 244], ["X", "Save the replay", "in play: through ball (option)", Vector2(622, 220), 298],
	["RIGHT STICK", "Press: radar size", "replay, if Y is the bicycle kick", Vector2(620, 318), 352]]


## fire: the pad's fire button if it isn't A (JOY_BUTTON_ index), else A.
static func draw(ci: CanvasItem, r: Rect2, fire := JOY_BUTTON_A) -> void:
	var k := minf(r.size.x / SPACE.x, r.size.y / SPACE.y)
	var o := r.get_center() - SPACE * k / 2.0
	var at := func(p: Vector2) -> Vector2: return o + p * k
	var box := func(x: float, y: float, w: float, h: float, c: Color, round: float) -> void:
		ModernStyle.box(ci, Rect2(at.call(Vector2(x, y)), Vector2(w, h) * k), c, round * k)
	# The triggers and bumpers, then the body over them (its edge is the same shape, a little bigger).
	for side in 2:
		box.call(292.0 if side == 0 else 598.0, 26.0, 110.0, 60.0, EDGE, 20.0)
		box.call(295.0 if side == 0 else 601.0, 29.0, 104.0, 54.0, PART, 18.0)
		box.call(272.0 if side == 0 else 578.0, 74.0, 150.0, 50.0, EDGE, 18.0)
		box.call(275.0 if side == 0 else 581.0, 77.0, 144.0, 44.0, BODY.lightened(0.12), 16.0)
	for grow in [4.0, 0.0]:
		var c := EDGE if grow > 0.0 else BODY
		for side in 2:
			var a := Vector2(325, 210) if side == 0 else Vector2(675, 210)
			var b := Vector2(284, 366) if side == 0 else Vector2(716, 366)
			ci.draw_line(at.call(a), at.call(b), c, (120 + grow * 2) * k, true)
			ci.draw_circle(at.call(b), (60 + grow) * k, c, true, -1.0, true)
			ci.draw_circle(at.call(Vector2(335 if side == 0 else 665, 200)), (98 + grow) * k, c, true, -1.0, true)
		box.call(330.0 - grow, 102.0 - grow, 340.0 + grow * 2, 245.0 + grow * 2, c, 40.0)
	# The sticks, d-pad and middle buttons.
	for p in [Vector2(345, 195), Vector2(580, 305)]:
		ci.draw_circle(at.call(p), 45 * k, PART, true, -1.0, true)
		ci.draw_circle(at.call(p), 33 * k, EDGE, true, -1.0, true)
		ci.draw_circle(at.call(p), 29 * k, BODY.lightened(0.1), true, -1.0, true)
	ci.draw_circle(at.call(Vector2(425, 305)), 46 * k, PART, true, -1.0, true)
	box.call(411.0, 267.0, 28.0, 76.0, EDGE, 5.0)
	box.call(387.0, 291.0, 76.0, 28.0, EDGE, 5.0)
	for p in [Vector2(462, 195), Vector2(538, 195)]:
		ci.draw_circle(at.call(p), 14 * k, EDGE, true, -1.0, true)
	for i in 3:
		box.call(531.0, 189.0 + i * 5, 14.0, 2.0, PART, 0.0)
	ci.draw_rect(Rect2(at.call(Vector2(455, 189)), Vector2(9, 8) * k), PART, false, 1.6 * k)
	ci.draw_rect(Rect2(at.call(Vector2(459, 193)), Vector2(9, 8) * k), PART, false, 1.6 * k)
	for b in SPOTS:
		ci.draw_circle(at.call(SPOTS[b]), 25 * k, PART, true, -1.0, true)
		ci.draw_circle(at.call(SPOTS[b]), 21 * k, FACE[b], true, -1.0, true)
		ModernStyle.text(ci, Rect2(at.call(SPOTS[b] - Vector2(20, 20)), Vector2(40, 40) * k), b, 24 * k, Color.WHITE, 1)
	# What they do.
	for side in 2:
		for row in (LEFT if side == 0 else RIGHT):
			var line_x := 262.0 if side == 0 else 748.0
			var end := Vector2(212.0 if side == 0 else 792.0, row[4])
			var from: Vector2 = row[3]
			var points := PackedVector2Array([at.call(from)])
			if row[0] == "X":      # round the A button
				points.append(at.call(Vector2(622, 270)))
				from.y = 270.0
			points.append(at.call(Vector2(line_x, from.y)))
			points.append(at.call(end))
			_lead(ci, points, at.call(row[3]), k)
			var name := String(row[0])
			var what := [String(row[1]), String(row[2])]
			if fire != JOY_BUTTON_A and name == "A":
				what = ["(fire is another button)", ""]
			var box_r := Rect2(at.call(Vector2(0 if side == 0 else 800, row[4] - 26)), Vector2(204 if side == 0 else 200, 52) * k)
			_label(ci, box_r, name, what, k, 2 if side == 0 else 0)
	for x in [462, 538]:
		_lead(ci, PackedVector2Array([at.call(Vector2(x, 181)), at.call(Vector2(x, 24))]), at.call(Vector2(x, 181)), k)
	ModernStyle.text(ci, Rect2(at.call(Vector2(300, -2)), Vector2(194, 22) * k), "VIEW: leave the match", 16 * k, ModernStyle.TEXT, 2)
	ModernStyle.text(ci, Rect2(at.call(Vector2(506, -2)), Vector2(240, 22) * k), "MENU: substitutions, tactics", 16 * k, ModernStyle.TEXT, 0)


static func _lead(ci: CanvasItem, points: PackedVector2Array, dot: Vector2, k: float) -> void:
	ci.draw_polyline(points, Color(ModernStyle.ACCENT, 0.9), 1.8 * k, true)
	ci.draw_circle(dot, 3.5 * k, ModernStyle.ACCENT, true, -1.0, true)


static func _label(ci: CanvasItem, r: Rect2, name: String, what: Array, k: float, align: int) -> void:
	var two: bool = what[1] != ""
	var h := r.size.y / 3.0
	var y := r.position.y + (0.0 if two else h / 2.0)
	ModernStyle.text(ci, Rect2(r.position.x, y, r.size.x, h), name, 14 * k, ModernStyle.ACCENT, align)
	ModernStyle.text(ci, Rect2(r.position.x, y + h, r.size.x, h), what[0], 17 * k, ModernStyle.TEXT, align)
	if two:
		ModernStyle.text(ci, Rect2(r.position.x, y + h * 2, r.size.x, h), what[1], 14 * k, ModernStyle.DIM, align)
