class_name Looks
extends RefCounted
## v2 presentation options (owner, 25 Nov; not in the original), applied to the player's own
## decoded sprite sheets:
##  - varied skin and hair: the original draws every player with the same skin ($EA8) and black
##    hair. v2 picks a skin tone and hair colour per player from his name, so a player always
##    looks the same. The colours are v2's own picks (OCS-style 4-bit values), suggested by the
##    variety in the Mega Drive version, which was looked at for reference only.
##  - eyes: the faces that look towards the camera have one-pixel black eyes (and a mouth).
##    v2 gives each player an eye colour and lets him blink (eyes drawn in skin for a few
##    updates). Eyes are black pixels with skin left and right, in the highest such row of a
##    frame (the mouth is lower). One eye touches the hair in some frames, so eyes are taken
##    out of the hair first (before, blonde hair also coloured that eye).
##  - white keeper gloves: skin-coloured hands become white.
## Sheet colours (Kits: index 1 black for hair and boots, 3 skin): hair is taken as the largest
## black patch in each 16x24 frame (8 pixels or more); boots are smaller. A few unusual frames
## (some dives and falls) get it slightly wrong. Hands are skin patches that touch no black
## (the face touches the hair, knees the shorts and boots).

const SKIN := Color8(0xee, 0xaa, 0x88)
const BLACK := Color8(0, 0, 0)
## v2 picks. Index 0 is the original look.
const SKINS := [Color8(0xee, 0xaa, 0x88), Color8(0xdd, 0x99, 0x66), Color8(0xbb, 0x77, 0x44),
	Color8(0x88, 0x55, 0x33), Color8(0x66, 0x44, 0x22)]
const HAIRS := [Color8(0, 0, 0), Color8(0x44, 0x22, 0x11), Color8(0x77, 0x44, 0x22),
	Color8(0xdd, 0xbb, 0x55), Color8(0xbb, 0x55, 0x22)]
## v2 picks: black (the original), brown, blue, green.
const EYES := [Color8(0, 0, 0), Color8(0x66, 0x33, 0x11), Color8(0x33, 0x66, 0xcc), Color8(0x44, 0x88, 0x44)]
const GLOVE := Color8(0xee, 0xee, 0xee)
const CELL := Vector2i(16, 24)


## A player's look from his name: (skin, hair, eyes, blink offset). Lighter skins and darker
## hair are the most common; darker skins get dark eyes. The mix is v2's choice.
static func look_for(player_name: String) -> Vector4i:
	var h := player_name.hash() & 0x7fffffff
	var h2 := ("eyes:" + player_name).hash() & 0x7fffffff
	var skin := _pick(h & 0xffff, [5, 3, 2, 2, 1])
	var eye_weights := [4, 4, 3, 2] if skin < 2 else [3, 5, 0, 0]
	return Vector4i(skin, _pick(h >> 16, [5, 4, 3, 2, 1]), _pick(h2 & 0xffff, eye_weights), h2 >> 16)


## Blinking: eyes shut for BLINK updates every 150-249 updates, each player at his own time.
const BLINK := 4
static func blinking(look: Vector4i, frame: int) -> bool:
	var period := 150 + look.w % 100
	return (frame + look.w) % period < BLINK


## 1 for each eye pixel (see the header).
static func eye_mask(img: Image) -> PackedByteArray:
	var d := _rgba(img)
	var w := img.get_width()
	var black := _colour_mask(d, BLACK)
	var skins := _colour_mask(d, SKIN)
	var mask := PackedByteArray()
	mask.resize(w * img.get_height())
	for cy in img.get_height() / CELL.y:
		for cx in w / CELL.x:
			for y in range(cy * CELL.y, cy * CELL.y + 12):
				var found := false
				for x in range(cx * CELL.x + 1, cx * CELL.x + CELL.x - 1):
					var i := y * w + x
					if black[i] and skins[i - 1] and skins[i + 1]:
						mask[i] = 1
						found = true
				if found:
					break
	return mask


static func _pick(r: int, weights: Array) -> int:
	var total := 0
	for w in weights:
		total += w
	var x := r % total
	for i in weights.size():
		x -= weights[i]
		if x < 0:
			return i
	return 0


## 1 for each hair pixel (the largest black patch of 8+ pixels in each frame).
static func hair_mask(img: Image, eyes := PackedByteArray()) -> PackedByteArray:
	var d := _rgba(img)
	var w := img.get_width()
	var h := img.get_height()
	var black := _colour_mask(d, BLACK)
	for i in eyes.size():
		if eyes[i]:
			black[i] = 0
	var mask := PackedByteArray()
	mask.resize(w * h)
	for cy in h / CELL.y:
		for cx in w / CELL.x:
			var cell := Rect2i(cx * CELL.x, cy * CELL.y, CELL.x, CELL.y)
			var best := PackedInt32Array()
			var seen := {}
			for y in range(cell.position.y, cell.end.y):
				for x in range(cell.position.x, cell.end.x):
					var i := y * w + x
					if black[i] and not seen.has(i):
						var comp := _patch(black, w, i, cell, seen)
						if comp.size() > best.size():
							best = comp
			if best.size() >= 8:
				for i in best:
					mask[i] = 1
	return mask


## The sheet with another skin tone, hair colour and eye colour (eyes shut: drawn in skin).
static func recolour(img: Image, mask: PackedByteArray, skin: Color, hair: Color,
		eyes := PackedByteArray(), eye := BLACK, shut := false) -> Image:
	var d := _rgba(img)
	var skins := _colour_mask(d, SKIN)
	for i in mask.size():
		if i < eyes.size() and eyes[i]:
			_put(d, i, skin if shut else eye)
		elif mask[i]:
			_put(d, i, hair)
		elif skins[i]:
			_put(d, i, skin)
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, d)


## Keeper sheet with white gloves: small skin patches (6 pixels or fewer) that touch no black.
static func gloves(img: Image) -> Image:
	var d := _rgba(img)
	var w := img.get_width()
	var skins := _colour_mask(d, SKIN)
	var black := _colour_mask(d, BLACK)
	for cy in img.get_height() / CELL.y:
		for cx in w / CELL.x:
			var cell := Rect2i(cx * CELL.x, cy * CELL.y, CELL.x, CELL.y)
			var seen := {}
			for y in range(cell.position.y, cell.end.y):
				for x in range(cell.position.x, cell.end.x):
					var start := y * w + x
					if not skins[start] or seen.has(start):
						continue
					var comp := _patch(skins, w, start, cell, seen)
					if comp.size() > 6:
						continue
					var touches_black := false
					for i in comp:
						for q in _neighbours(i, w, cell):
							if black[q]:
								touches_black = true
					if not touches_black:
						for i in comp:
							_put(d, i, GLOVE)
	return Image.create_from_data(w, img.get_height(), false, Image.FORMAT_RGBA8, d)


static func _rgba(img: Image) -> PackedByteArray:
	var copy := img.duplicate() as Image
	if copy.get_format() != Image.FORMAT_RGBA8:
		copy.convert(Image.FORMAT_RGBA8)
	return copy.get_data()


static func _colour_mask(d: PackedByteArray, c: Color) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(d.size() / 4)
	var r := c.r8
	var g := c.g8
	var b := c.b8
	for i in out.size():
		var o := i * 4
		if d[o + 3] > 127 and d[o] == r and d[o + 1] == g and d[o + 2] == b:
			out[i] = 1
	return out


static func _put(d: PackedByteArray, i: int, c: Color) -> void:
	d[i * 4] = c.r8
	d[i * 4 + 1] = c.g8
	d[i * 4 + 2] = c.b8


static func _neighbours(i: int, w: int, cell: Rect2i) -> Array:
	var x := i % w
	var y := i / w
	var out := []
	for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		if cell.has_point(Vector2i(x, y) + d):
			out.append((y + d.y) * w + x + d.x)
	return out


static func _patch(m: PackedByteArray, w: int, start: int, cell: Rect2i, seen: Dictionary) -> PackedInt32Array:
	var out := PackedInt32Array()
	var stack := [start]
	seen[start] = true
	while not stack.is_empty():
		var i: int = stack.pop_back()
		out.append(i)
		for q in _neighbours(i, w, cell):
			if m[q] and not seen.has(q):
				seen[q] = true
				stack.append(q)
	return out
