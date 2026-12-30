class_name V2KeeperKits
extends RefCounted
## v2 option match/keeper_kits (owner, 29 Nov, with a picture of modern keepers' shirts):
## "original" = the original's one dark green for both keepers (keeper.iff, #004400);
## "varied" = each keeper in a colour from the owner's list that doesn't clash with either
## team's kit as worn in this match or with the other keeper. Presentation only.
##
## keeper.iff and keeperwb.iff draw the whole kit in one colour (the original's #004400, as
## decoded from the player's disks); black is the outline, hair and boots and is left alone, so
## "charcoal" is a dark grey, not black.

const ORIGINAL_GREEN := Color8(0x00, 0x44, 0x00)
## The owner's list. Values are v2's choices, in Amiga 12-bit steps to sit with the palette.
const CHOICES := [
	["charcoal", Color8(0x33, 0x33, 0x33)],
	["bright green", Color8(0x22, 0xcc, 0x22)],
	["pink", Color8(0xee, 0x66, 0xaa)],
	["red", Color8(0xcc, 0x11, 0x11)],
	["dark green", Color8(0x00, 0x44, 0x00)],
	["yellow", Color8(0xee, 0xdd, 0x00)],
	["pale yellow", Color8(0xff, 0xee, 0x99)],
]
## Two colours closer than this (RGB distance, 0-1.73) count as a clash. v2's choice: red
## against a kit's orange-red (#bb2200) is 0.12, pale yellow against white (#eeeeee) 0.34 and
## charcoal against black 0.35, all clashes.
const CLASH := 0.36


## Colour for each keeper: [home, away]. clubs: the two club names (a club's keeper starts from
## the same colour every match); kit_colours: [home colours, away colours] as worn.
static func pick(clubs: Array, kit_colours: Array) -> Array:
	var all_kits: Array = kit_colours[0] + kit_colours[1]
	var chosen: Array = []
	for side in 2:
		var first := absi(hash(String(clubs[side]))) % CHOICES.size()
		var colour = null
		var furthest := -1.0
		var fallback: Color = CHOICES[first][1]
		for step in CHOICES.size():
			var c: Color = CHOICES[(first + step) % CHOICES.size()][1]
			if not _clashes(c, all_kits) and not _clashes(c, chosen):
				colour = c
				break
			# None fits (kits in most of the list's colours): the one furthest from the rest.
			var nearest := INF
			for o in all_kits + chosen:
				nearest = minf(nearest, Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length())
			if nearest > furthest:
				furthest = nearest
				fallback = c
		chosen.append(colour if colour != null else fallback)
	return chosen


## Both keepers' colours for the match being set up or played: pick() with the kits each side wears
## (OriginalAssets.side_kit), or the original's green with the option off. The pitch, the line-ups
## and the menus all use this (owner, 18 Dec: "when the teams are displayed before a game and at
## half time the keeper kit colours are wrong": the menus drew the keeper in the team's shirt).
static func for_match() -> Array:
	if str(Settings.get_value("match", "keeper_kits")) != "varied":
		return [ORIGINAL_GREEN, ORIGINAL_GREEN]
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	var clubs := []
	var worn := []
	for side in 2:
		var team := OriginalAssets.side_team(side)
		var kit := OriginalAssets.side_kit(side)
		clubs.append(team.name if team else str(side))
		worn.append([] if kit.is_empty() or pal.size() != Kits.COLOURS else [pal[kit.main & 15].colour, pal[kit.second & 15].colour])
	return pick(clubs, worn)


## Also a clash: two strong colours (saturation and value over 0.3) within HUE of each other,
## so pale yellow counts against a yellow kit (distance 0.61, but they read as one colour).
const HUE := 1.0 / 12.0


static func _clashes(c: Color, others: Array) -> bool:
	for o in others:
		if Vector3(c.r - o.r, c.g - o.g, c.b - o.b).length() < CLASH:
			return true
		var dh := absf(c.h - o.h)
		if minf(dh, 1.0 - dh) < HUE and minf(c.s, o.s) > 0.3 and minf(c.v, o.v) > 0.3:
			return true
	return false


## The keeper sheet with the original green replaced on the kit only. The original draws the
## keeper's kit in the shadow colour (index 7, #004400, the outfield sheets' shadow), so kit and
## shadow are one colour on the disk (owner, 7 Dec: "something wrong with the keepers shadow": a
## pink keeper had a pink shadow). The shadow falls down and to the right, so in each pose a green
## pixel is kit when it has black or skin to its right on its row (the row's edge taken with the
## rows up to two above and below, for rows of shirt alone) or below it in its column (shorts,
## legs, boots); the rest is shadow and keeps the original green.
## v2's rule, checked by eye on every pose of keeper.iff (7 Dec).
## 12 Dec (owner: "when a keeper has a coloured top other than the default green there is some
## shadow bleed"): a pose 32 px wide (the dives) is one pose, not two 16 px cells (cells the
## keeper's body runs across are taken together), and the column rule stops at a gap, so shadow
## lying apart from the body isn't coloured because a hand or boot is lower down.
## 13 Dec: the row rule stops at a gap too (_unbroken_to).

static func recolour(img: Image, colour: Color) -> Image:
	var out := img.duplicate()
	out.convert(Image.FORMAT_RGBA8)
	var src := out.duplicate()
	var cols: int = src.get_width() / 16
	for cy in src.get_height() / 24:
		var y0: int = cy * 24
		var cx := 0
		while cx < cols:
			var span := 1
			while cx + span < cols and _joined(src, (cx + span) * 16, y0):
				span += 1
			_recolour_pose(src, out, cx * 16, y0, span * 16, colour)
			cx += span
	return out


## The keeper himself (black or skin) runs across the cell edge at x (the last column of one cell
## and the first of the next, on the same row): one pose 32 px wide. (Kit or shadow touching
## isn't enough: a pose's shadow can touch the next pose.)
## 13 Dec (owner, a yellow keeper diving: "showed yellow and original green colours"): or the
## pose runs across the edge on JOIN_ROWS rows or more (any colour): in some flat dives only kit
## and black-against-kit meet at the edge, and the dive's left half was taken as a pose alone.
const JOIN_ROWS := 6
static func _joined(src: Image, x: int, y0: int) -> bool:
	var rows := 0
	for y in range(y0, y0 + 24):
		if _detail(src.get_pixel(x - 1, y)) and _detail(src.get_pixel(x, y)):
			return true
		if src.get_pixel(x - 1, y).a > 0.0 and src.get_pixel(x, y).a > 0.0:
			rows += 1
	return rows >= JOIN_ROWS


static func _recolour_pose(src: Image, out: Image, x0: int, y0: int, w: int, colour: Color) -> void:
	var lasts := []
	for y in range(y0, y0 + 24):
		var last := -1
		for x in range(x0, x0 + w):
			if _detail(src.get_pixel(x, y)):
				last = x
		lasts.append(last)
	for y in range(y0, y0 + 24):
		var i: int = y - y0
		var edge: int = lasts[i]
		for k in [1, 2]:
			if i - k >= 0 and i + k < 24:
				edge = maxi(edge, mini(int(lasts[i - k]), int(lasts[i + k])))
		for x in range(x0, x0 + w):
			var p: Color = src.get_pixel(x, y)
			if p.a > 0.0 and p.is_equal_approx(ORIGINAL_GREEN) and ((x < edge and (_unbroken_to(src, x, y, edge) or _kit_above(src, out, x, y, x0, w, y0)))
					or (not (int(lasts[i]) >= 0 and x > int(lasts[i])) and _detail_below(src, x, y, y0 + 24))):
				out.set_pixel(x, y, Color(colour, p.a))
	_shadow_under(src, out, x0, y0, w)


## 14 Dec (owner, screenshots: a yellow keeper with kit colour between his legs, a red keeper's
## flat dive with a red shadow): the rules above took green left of the body's right edge for kit,
## also the gap between the legs and the strip under a flat dive, which are shadow. Kit always
## has the keeper (black or skin) below it in its column; shadow lies on grass. So kit-coloured
## green with none of the keeper below it, touching shadow already found below it or on its left
## (shadow falls down and to the right), is shadow too, and so is such green joined to it along
## its row or above it. (A diving keeper in the air has only grass below his shirt as well, but
## his shirt doesn't touch his shadow.)
static func _shadow_under(src: Image, out: Image, x0: int, y0: int, w: int) -> void:
	var loose := {}   # kit-coloured green with none of the keeper below it
	var gap := []     # of those, the gap between two legs
	var feet := y0    # the keeper's lowest row (black or skin)
	for y in range(y0, y0 + 24):
		for x in range(x0, x0 + w):
			if _detail(src.get_pixel(x, y)):
				feet = y
	for y in range(y0, y0 + 24):
		for x in range(x0, x0 + w):
			var p := src.get_pixel(x, y)
			if p.a > 0.0 and p.is_equal_approx(ORIGINAL_GREEN) and not out.get_pixel(x, y).is_equal_approx(p) \
					and not _detail_below(src, x, y, y0 + 24):
				if y >= feet - LEG_ROWS and _between_legs(src, x, y, x0, w, y0 + 24):
					gap.append(Vector2i(x, y))
				elif _outlined(src, x, y, x0, w):
					continue
				loose[Vector2i(x, y)] = true
	var shade := func(q: Vector2i) -> bool:   # shadow the rules above left green
		if q.x < x0 or q.x >= x0 + w or q.y < y0 or q.y >= y0 + 24:
			return false
		var c := src.get_pixel(q.x, q.y)
		return c.a > 0.0 and c.is_equal_approx(ORIGINAL_GREEN) and out.get_pixel(q.x, q.y).is_equal_approx(c)
	var todo: Array = gap.duplicate()
	for q in loose:
		if shade.call(q + Vector2i(0, 1)) or shade.call(q + Vector2i(-1, 0)):
			todo.append(q)
	var shadow := {}
	while not todo.is_empty():
		var q: Vector2i = todo.pop_back()
		if shadow.has(q):
			continue
		shadow[q] = true
		for d in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
			if loose.has(q + d) and not shadow.has(q + d):
				todo.append(q + d)
	for q in shadow:
		out.set_pixel(q.x, q.y, src.get_pixel(q.x, q.y))


## 14 Dec (owner, screenshots: "in certain frames between his legs, but not all frames"): green
## with none of the keeper below it, with a leg on both sides along its row (green that has the
## keeper, a boot, below it, within LEG_REACH px, through the legs' black outline too) is the gap
## between the legs: shadow. The
## outline rule (_outlined) took it for inside a leg, so the crouching keeper's gap was kit in
## some frames and shadow in the next.
## Only in the LEG_ROWS rows above his feet: higher up, kit between the body and an arm looks the
## same and is a sleeve.
const LEG_REACH := 3
const LEG_ROWS := 5
static func _between_legs(src: Image, x: int, y: int, x0: int, w: int, bottom: int) -> bool:
	for step in [-1, 1]:
		var xx: int = x + step
		var leg := false
		while xx >= x0 and xx < x0 + w and absi(xx - x) <= LEG_REACH:
			var p := src.get_pixel(xx, y)
			if p.a == 0.0:
				break
			if p.is_equal_approx(ORIGINAL_GREEN) and _detail_below(src, xx, y, bottom):
				leg = true
				break
			xx += step
		if not leg:
			return false
	return true


## Black outline on both sides of (x, y) along its row, through green only: inside the keeper (a
## sock, a leg), not shadow.
static func _outlined(src: Image, x: int, y: int, x0: int, w: int) -> bool:
	for step in [-1, 1]:
		var xx: int = x + step
		while true:
			if xx < x0 or xx >= x0 + w:
				return false
			var p := src.get_pixel(xx, y)
			if p.a == 0.0:
				return false
			if _detail(p):
				if p.r + p.g + p.b > 0.2:
					return false   # skin, not the outline
				break
			xx += step
	return true


## No gap (a clear pixel) on the row between x and the body's edge, or the body itself is met
## first. 13 Dec (owner: the colour bleeds again on some dives): in a flat dive a boot or hand far
## to the right put the edge past a strip of shadow lying apart from the body below the arm.
static func _unbroken_to(src: Image, x: int, y: int, edge: int) -> bool:
	for xx in range(x + 1, edge):
		var p := src.get_pixel(xx, y)
		if p.a == 0.0:
			return false
		if _detail(p):
			return true
	return true


## Kit already coloured just above (x, y) (up or up-right; not up-left, whose shadow could fall
## here: a sock beside the gap between the legs): a sleeve or shirt part cut
## off from the body's edge by a gap on its row (a raised arm) is still kit. Shadow falls down
## and to the right, so it lies under the body (black or skin), not under kit.
## 13 Dec (owner, the line-up: the standing keeper's shadow coloured beside him): not a pixel
## with the keeper himself (black or skin) just to its left: that's the shadow beside his body,
## which lies under his shoulder's kit (and the rule ran down the whole strip).
static func _kit_above(src: Image, out: Image, x: int, y: int, x0: int, w: int, y0: int) -> bool:
	if y <= y0:
		return false
	if x > x0 and _detail(src.get_pixel(x - 1, y)):
		return false
	for dx in [0, 1]:
		var xx: int = x + dx
		if xx < x0 or xx >= x0 + w:
			continue
		var p := src.get_pixel(xx, y - 1)
		if p.a > 0.0 and p.is_equal_approx(ORIGINAL_GREEN) and not out.get_pixel(xx, y - 1).is_equal_approx(p):
			return true
	return false


## 13 Dec (owner: the line-up, the standing keeper's head shadow coloured above his shoulder):
## the column rule only for green joined to the keeper on its row, leftwards, without a gap (the
## head's shadow lies apart from the head, with a clear gap on its left), and inside the row's
## outline (left of its last black or skin: a strip just outside the shoulder is shadow).
static func _attached_left(src: Image, x: int, y: int, x0: int) -> bool:
	for xx in range(x - 1, x0 - 1, -1):
		var p := src.get_pixel(xx, y)
		if p.a == 0.0:
			return false
		if _detail(p):
			return true
	return false


## Black or skin under (x, y) in its column, reached through kit-or-shadow green only (a gap
## means what is below is another piece).
static func _detail_below(src: Image, x: int, y: int, bottom: int) -> bool:
	for yy in range(y + 1, bottom):
		var p := src.get_pixel(x, yy)
		if _detail(p):
			return true
		if p.a == 0.0:
			return false
	return false


## Black or skin: the keeper himself, not his kit or shadow.
static func _detail(p: Color) -> bool:
	return p.a > 0.0 and not p.is_equal_approx(ORIGINAL_GREEN)
