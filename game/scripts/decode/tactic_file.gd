class_name TacticFile
extends RefCounted
## Goal! .tac formations: ten outfield role blocks of 0x260 bytes, each 152
## big-endian (x, y) target pairs. Coordinates span about 912 x 1392 pitch units;
## the original mirrors them as (912 - x, 1392 - y) for side 0 ($165ac).
## (Layout from v1 research: loader $16590, sector choice $142c0.)

const ROLES := 10
const POINTS := 152
const PITCH := Vector2i(912, 1392)


static func decode(data: PackedByteArray) -> Array[PackedVector2Array]:
	var roles: Array[PackedVector2Array] = []
	if data.size() != ROLES * 0x260:
		return roles
	for r in ROLES:
		var pts := PackedVector2Array()
		for i in POINTS:
			var o := r * 0x260 + i * 4
			pts.append(Vector2(ByteUtil.be16(data, o), ByteUtil.be16(data, o + 2)))
		roles.append(pts)
	return roles


## Plots every role's targets on a pitch outline (one colour per role).
static func plot(roles: Array[PackedVector2Array], scale := 0.4) -> Image:
	var size := Vector2i(int(PITCH.x * scale) + 8, int(PITCH.y * scale) + 8)
	var img := Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.12, 0.32, 0.14))
	var line := Color(0.85, 0.9, 0.85)
	img.fill_rect(Rect2i(4, 4, size.x - 8, 1), line)
	img.fill_rect(Rect2i(4, size.y - 5, size.x - 8, 1), line)
	img.fill_rect(Rect2i(4, 4, 1, size.y - 8), line)
	img.fill_rect(Rect2i(size.x - 5, 4, 1, size.y - 8), line)
	img.fill_rect(Rect2i(4, size.y / 2, size.x - 8, 1), line)
	for r in roles.size():
		var c := Color.from_hsv(float(r) / roles.size(), 0.75, 1.0)
		for p in roles[r]:
			var q := Vector2i(4 + int(p.x * scale), 4 + int(p.y * scale))
			img.fill_rect(Rect2i(q.x - 1, q.y - 1, 3, 3).intersection(Rect2i(Vector2i.ZERO, size)), c)
	return img
