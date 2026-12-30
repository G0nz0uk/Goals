class_name V2KeeperAcross
extends RefCounted
## The keeper's saves in the view across (the owner, 29 Dec: "the keeper on the ... left to right view doesn't have the right animation when
## diving up or down"). The original only ever drew dives to the left and right, so in that view he threw himself at the pitch or the net while
## going up or down the screen. Here:
##   standing catches, his crouch and take-off: the original's own picture for the direction turned a quarter, as PoseTurn does for running;
##   in the air and down on the grass: the original's picture turned a quarter clockwise (as the pitch is), made in memory from the sheet in
##   use (kit, gloves and skin with it), with a shadow under him instead of the one drawn beside a man lying the other way.
## Drawing only: the simulation knows nothing of it. How high he is drawn and the shadow's place are v2's.
const CELL := 48
const FEET := Vector2(24, 24)               # his place on the pitch in a cell
const FACING := [5, 3, 7, 1]                # of a dive table's four blocks of four frames (OriginalKeeperAnimation)
const LIFT := {"low_diving": [0, 2, 4, 0], "high_diving": [0, 9, 10, 0]}      # px up, by frame


## The save frame to draw: {} if raw isn't one, else {"raw", "anchor", "ball" (from his feet)}, and for a turned one "cell" (its place in
## sheet()) and "anchor" in that cell. swapped: the half with the ends changed.
static func frame(kind: String, raw: int, swapped: bool) -> Dictionary:
	if kind not in ["low_diving", "high_diving", "high_standing"]:
		return {}
	var found := PoseTurn.save_frame(kind, raw)
	if found.is_empty():
		return {}
	var i: int = PoseTurn._half_index(kind, int(found[0])) if swapped else int(found[0])
	var standing: Dictionary = PoseTurn._tables().high_standing
	if kind == "high_standing":
		return _still(standing, ((i / 3 + 2) % 8) * 3 + i % 3, int(found[1]), Vector2.ZERO)
	var step := i % 4
	var facing: int = (int(FACING[i / 4]) + 2) % 8
	var up := Vector2(0, -float(LIFT[kind][step]))
	if step < 2:
		var on := Vector2(0, (-3.0 if facing in [7, 1] else 3.0) * step)      # leaning into it
		return _still(standing, facing * 3 + (1 if step == 1 and kind == "high_diving" else 0), 0, on + up)
	var t: Dictionary = PoseTurn._tables()[kind]
	var hand := _v(t.ball_offsets[i]) + _v(t.anchors[i])      # in the picture
	var mid := _middle(t, i)
	return {"raw": int(t.poses[i]), "cell": Vector2i(i / 4 * 2 + step - 2, int(kind == "high_diving")), "anchor": FEET,
		"ball": Vector2(mid - hand.y, hand.x - float(t.anchors[i][0])) + up}


static func _still(t: Dictionary, i: int, add: int, by: Vector2) -> Dictionary:
	return {"raw": (int(t.poses[i]) + add) & 65535, "anchor": _v(t.anchors[i]) - by, "ball": _v(t.ball_offsets[i]) + by}


static func _v(p: Array) -> Vector2:
	return Vector2(float(p[0]), float(p[1]))


## The row through the middle of him in a flat picture: his hands' in the air, half way down him on the grass.
static func _middle(_t: Dictionary, i: int) -> float:
	return 8.0 if i % 4 == 2 else 9.0


## The turned pictures from a keeper sheet: eight across (left, right, and the same for the other goal; in the air, down), low dives above
## high ones. plain: the sheet before any kit colour, where kit and shadow are one green (V2KeeperKits tells them apart).
static func sheet(img: Image, plain: Image) -> Image:
	var src := img.duplicate() as Image
	src.convert(Image.FORMAT_RGBA8)
	var bare := plain.duplicate() as Image
	bare.convert(Image.FORMAT_RGBA8)
	var marked := bare.duplicate() as Image
	var out := Image.create_empty(CELL * 8, CELL * 2, false, Image.FORMAT_RGBA8)
	var tables := PoseTurn._tables()
	for block in 4:
		for step in [2, 3]:
			var i: int = block * 4 + step
			var cell := (int(tables.low_diving.poses[i]) & 32767) - 560
			var from := Vector2i(cell % 20 * 16, cell / 20 * 24)
			V2KeeperKits._recolour_pose(bare, marked, from.x, from.y, 32, Color.MAGENTA)
			for high in 2:
				var kind: String = ["low_diving", "high_diving"][high]
				var t: Dictionary = tables[kind]
				var mid := int(_middle(t, i))
				var lift: int = LIFT[kind][step]
				var corner := Vector2i(block * 2 + step - 2, high) * CELL
				var him := {}
				for y in 24:
					for x in 32:
						var m := marked.get_pixel(from.x + x, from.y + y)
						if m.a > 0.0 and not m.is_equal_approx(V2KeeperKits.ORIGINAL_GREEN):
							him[Vector2i(FEET) + Vector2i(mid - y, x - int(t.anchors[i][0]) - lift)] = src.get_pixel(from.x + x, from.y + y)
				var under := Vector2i(3 + lift / 2, 2 + lift)
				var room := Rect2i(0, 0, CELL, CELL)
				for p: Vector2i in him:
					if room.has_point(p + under):
						out.set_pixelv(corner + p + under, V2KeeperKits.ORIGINAL_GREEN)
				for p: Vector2i in him:
					if room.has_point(p):
						out.set_pixelv(corner + p, him[p])
	return out
