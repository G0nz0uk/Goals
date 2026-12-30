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
## Hair a referee can have besides HAIRS (owner, 7 Dec: "referees with different hair and skin,
## and some bald ones"): BALD draws the hair a little darker than his skin, so the head keeps
## its shape; GREY. Referees only: players and the team editor keep to HAIRS.
const BALD := 5
const GREY := 6
const GREY_HAIR := Color8(0x99, 0x99, 0x99)


## The colour a look's hair is drawn in (HAIRS, or BALD / GREY).
static func hair_colour(look: Vector4i) -> Color:
	if look.y == BALD:
		return SKINS[clampi(look.x, 0, SKINS.size() - 1)].darkened(0.12)
	if look.y == GREY:
		return GREY_HAIR
	return HAIRS[clampi(look.y, 0, HAIRS.size() - 1)]


## The referee's look from a seed (his number in the original's list, or the fixture): skin as a
## player's; about one in four bald and one in six grey, else a player's hair. v2's mix.
static func referee_look(seed: String) -> Vector4i:
	var look := look_for("referee:" + seed)
	var h := ("referee hair:" + seed).hash() & 0x7fffffff
	match _pick(h & 0xffff, [3, 2, 7]):
		0: look.y = BALD
		1: look.y = GREY if look.x < 3 else BALD
	return look


## v2 picks: black (the original), brown, blue, green.
const EYES := [Color8(0, 0, 0), Color8(0x66, 0x33, 0x11), Color8(0x33, 0x66, 0xcc), Color8(0x44, 0x88, 0x44)]
const GLOVE := Color8(0xee, 0xee, 0xee)
const CELL := Vector2i(16, 24)
## Largest hand patch: in forward dives both hands touch and make one patch of 11 pixels.
const HAND_MAX := 12
## Skin patches the rule would take for hands but aren't (sheet pixels, one inside each patch):
## keeper.iff cell 92's face (beside its eyes, not joined to the hair) and the bare knees of
## the sideways dives in cells 98 and 108, both knees of the front-on crouch (cells 128-131,
## the keeper's ready pose: owner saw white legs) and of cell 146. Checked by eye on the rendered
## sheets (26 Nov).
const KEEP_SKIN := {"keeper": [Vector2i(203, 103), Vector2i(294, 103), Vector2i(134, 127),
	Vector2i(130, 159), Vector2i(137, 159), Vector2i(148, 158), Vector2i(153, 158),
	Vector2i(162, 159), Vector2i(169, 159), Vector2i(179, 158), Vector2i(184, 158), Vector2i(103, 180)]}


## A player's look from his name: (skin, hair, eyes, blink offset). Lighter skins and darker
## hair are the most common; ginger hair (HAIRS[4]) is rare (owner, 26 Nov); the two darkest
## skins always have black hair and dark eyes. The mix is v2's choice.
static func look_for(player_name: String) -> Vector4i:
	var h := player_name.hash() & 0x7fffffff
	var h2 := ("eyes:" + player_name).hash() & 0x7fffffff
	var skin := _pick(h & 0xffff, [5, 3, 2, 2, 1])
	var hair := 0 if skin >= 3 else _pick(h >> 16, [12, 10, 6, 4, 1])
	var eye_weights := [4, 4, 3, 2] if skin < 2 else [3, 5, 0, 0]
	return Vector4i(skin, hair, _pick(h2 & 0xffff, eye_weights), h2 >> 16)



## A 2026/27 player's look from his OpenSWOS "face" (owner, 5 Dec: "make sure the players have
## the correct skin and hair colour"). SWOS has four faces, checked against well-known players
## in OpenSWOS-World-2627 (5 Dec): 0 fair skin, dark hair (Dwight Rone, Hamarth); 1 fair skin,
## blond hair (Odeliand, Guineres); 2 Black, black hair (Suki, Sanova); 3 Black, blond hair
## (Alichen, Berine). The shade within each (SKINS 0-1 or 3-4, HAIRS 0-2 for dark hair) is v2's
## pick from the name, as look_for: SWOS has no finer detail. Face 1 is always blond (owner,
## 8 Dec: "make sure Mouland's hair is blond not brown": v2 made one in six ginger, which looks
## brown, and Mouland's name picked it); ginger only from the team editor or a data pack.
## HAIR_OF: men the squads' faces have wrong, by the owner (22 Dec: "Bereni should have dark hair, bergvall and kinsky blond"; 23 Dec: Van Helle and
## Mickmard blond; J.HELLE is Van Helle for the Netherlands).
const HAIR_OF := {"MANUEL BERENI": 0, "LUCCA BERSTELL": 3, "ANGELOS KOVSKU": 3, "J.VAN HELLE": 3, "J.HELLE": 3, "JAYDEN MICKMARD": 3}
## FACE_OF: men with the wrong face in the squad file (the owner, 26 Dec: the Bellinskics; and three keepers of African clubs whose
## country isn't given). BLACK_NATIONS: countries the file has wrongly as fair (the owner, 26 Dec: "African team keepers should be
## black please check"): South Sudan and Seychelles, whole squads, and Tanzania, one club of Zanzibar's and another's defender.
const FACE_OF := {"JILI BELLINSKIC": 2, "JOSS BELLINSKIC": 2, "KITSON CECILE": 2, "GINO PLEUREUSE": 2, "DAVID NKURUNZIZA": 2}
const BLACK_NATIONS := [106, 186, 215]   # SWOS's numbers: Tanzania, South Sudan, Seychelles
static func from_face(face: int, player_name: String, nation := -1) -> Dictionary:
	var known := AlteredNames.of(player_name)
	if FACE_OF.has(known):
		face = FACE_OF[known]
	elif face < 2 and nation in BLACK_NATIONS:
		face = 2
	var out := _of_face(face, player_name)
	if HAIR_OF.has(known):
		out.hair = HAIR_OF[known]
	return out


static func _of_face(face: int, player_name: String) -> Dictionary:
	var h := ("face:" + player_name).hash() & 0x7fffffff
	match face:
		1:
			return {"skin": 0, "hair": 3}
		2:
			return {"skin": 3 + h % 2, "hair": 0, "eyes": h / 2 % 2}
		3:
			return {"skin": 3 + h % 2, "hair": 3, "eyes": h / 2 % 2}
	return {"skin": _pick(h & 0xffff, [6, 4]), "hair": _pick(h >> 16, [6, 6, 3])}


## A look set in the team editor or a data pack ({"skin", "hair", "eyes", "tail"}; see
## TeamFile.Player.look), checked and limited to the known colours; unknown keys are dropped.
static func clean(look: Dictionary) -> Dictionary:
	var out := {}
	for key in [["skin", SKINS.size()], ["hair", HAIRS.size()], ["eyes", EYES.size()]]:
		if look.has(key[0]) and (look[key[0]] is int or look[key[0]] is float):
			out[key[0]] = clampi(int(look[key[0]]), 0, key[1] - 1)
	if look.has("tail") and look.tail is bool:
		out.tail = look.tail
	return out


## The name's look with the set fields of `look` (clean()) in place of the picked ones.
static func with_set(picked: Vector4i, look: Dictionary) -> Vector4i:
	return Vector4i(int(look.get("skin", picked.x)), int(look.get("hair", picked.y)), int(look.get("eyes", picked.z)), picked.w)


## About one player in 25 has a ponytail, drawn in his hair colour behind his head
## (MatchView). Was one in eight (owner, 26 Nov); owner, 28 Nov: "too many players have
## ponytails", so now about one a match between the two sides.
static func ponytail(player_name: String) -> bool:
	return (("tail:" + player_name).hash() & 0x7fffffff) % 25 == 0


## Whether he has a ponytail: `look`'s "tail" if set; else no for a player whose looks were
## given (any of skin, hair, eyes: a data file or CSV, where an empty ponytail cell means none;
## the owner, 13 Dec: Bellinskic got one by his name); else ponytail(player_name).
static func has_tail(look: Dictionary, player_name: String) -> bool:
	if look.has("tail"):
		return bool(look.tail)
	if look.has("skin") or look.has("hair") or look.has("eyes"):
		return false
	return ponytail(player_name)


## Blinking: eyes shut for BLINK updates (about 0.15 s, a real blink; 4 was too quick to
## notice) every 150-249 updates, each player at his own time.
const BLINK := 8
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


## recolour() in two steps (8 Dec: about 60 ms a sheet in the match made a hitch when a player
## first came into view): plan() finds the sheet's eye, hair and skin pixels once; planned()
## then paints a look over a copy, the same result as recolour().
static func plan(img: Image, mask: PackedByteArray, eyes := PackedByteArray()) -> Dictionary:
	var d := _rgba(img)
	var skins := _colour_mask(d, SKIN)
	var eye_at := PackedInt32Array()
	var hair_at := PackedInt32Array()
	var skin_at := PackedInt32Array()
	for i in mask.size():
		if i < eyes.size() and eyes[i]:
			eye_at.append(i)
		elif mask[i]:
			hair_at.append(i)
		elif skins[i]:
			skin_at.append(i)
	return {"data": d, "w": img.get_width(), "h": img.get_height(), "eyes": eye_at, "hair": hair_at, "skin": skin_at}


static func planned(p: Dictionary, skin: Color, hair: Color, eye := BLACK, shut := false) -> Image:
	var d: PackedByteArray = (p.data as PackedByteArray).duplicate()
	for i in p.eyes:
		_put(d, i, skin if shut else eye)
	for i in p.hair:
		_put(d, i, hair)
	for i in p.skin:
		_put(d, i, skin)
	return Image.create_from_data(p.w, p.h, false, Image.FORMAT_RGBA8, d)


## Keeper sheet with white gloves. Keeper frames have black hair, outlines and shorts, and the
## hands touch the outline, so: the head is the black patch holding the frame's topmost black
## pixel, the shorts are the row (lower two thirds) with the most black; a hand is a skin patch
## of 8 pixels or fewer, ending above the shorts (knees are below), that isn't the face. The
## face touches the head within its width and below its top; in dives the hands reach over or
## past the head and touch it too, but outside its width or above it (owner saw pink hands).
static func gloves(img: Image, keep_skin: Array = []) -> Image:
	var d := _rgba(img)
	var w := img.get_width()
	var skins := _colour_mask(d, SKIN)
	var black := _colour_mask(d, BLACK)
	for cy in img.get_height() / CELL.y:
		for cx in w / CELL.x:
			var cell := Rect2i(cx * CELL.x, cy * CELL.y, CELL.x, CELL.y)
			var head := {}
			var top := -1
			for y in range(cell.position.y, cell.end.y):
				for x in range(cell.position.x, cell.end.x):
					if top < 0 and black[y * w + x]:
						top = y * w + x
			if top < 0:
				continue
			var head_box := Rect2i()
			for i in _patch(black, w, top, cell, {}):
				head[i] = true
				var hp := Vector2i(i % w, i / w)
				head_box = Rect2i(hp, Vector2i.ONE) if not head_box.has_area() else head_box.expand(hp).expand(hp + Vector2i.ONE)
			var shorts_row := -1
			var most := 0
			for y in range(cell.position.y + CELL.y / 3, cell.end.y):
				var n := 0
				for x in range(cell.position.x, cell.end.x):
					if black[y * w + x] and not head.has(y * w + x):
						n += 1
				if n > most:
					most = n
					shorts_row = y
			if shorts_row < 0:
				shorts_row = cell.end.y  # lying-flat dives: the hands' half has no shorts
			var seen := {}
			for y in range(cell.position.y, cell.end.y):
				for x in range(cell.position.x, cell.end.x):
					var start := y * w + x
					if not skins[start] or seen.has(start):
						continue
					var comp := _patch(skins, w, start, cell, seen)
					if comp.size() > HAND_MAX:
						continue
					var by_head := false
					var bottom := 0
					var patch_top := 1 << 30
					var sum_x := 0
					for i in comp:
						bottom = maxi(bottom, i / w)
						patch_top = mini(patch_top, i / w)
						sum_x += i % w
						for q in _neighbours(i, w, cell):
							if head.has(q):
								by_head = true
					var mid_x := float(sum_x) / comp.size()
					var kept := false
					for p in keep_skin:
						if (p.y * w + p.x) in comp:
							kept = true
					if kept or _has_eyes(comp, black, w):
						continue
					var face := by_head and mid_x >= head_box.position.x and mid_x < head_box.end.x and patch_top > head_box.position.y
					if not face and bottom < shorts_row:
						for i in comp:
							_put(d, i, GLOVE)
	return Image.create_from_data(w, img.get_height(), false, Image.FORMAT_RGBA8, d)


## A face seen from the front: in some row, black (eyes) with this patch's skin on both sides.
static func _has_eyes(comp: PackedInt32Array, black: PackedByteArray, w: int) -> bool:
	var mine := {}
	for i in comp:
		mine[i] = true
	for i in comp:
		var j := i + 1
		while j % w != 0 and black[j]:
			j += 1
		if j > i + 1 and j % w != 0 and mine.has(j):
			return true
	return false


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
