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


## The keeper sheet with the original green replaced.
static func recolour(img: Image, colour: Color) -> Image:
	var out := img.duplicate()
	out.convert(Image.FORMAT_RGBA8)
	for y in out.get_height():
		for x in out.get_width():
			var p: Color = out.get_pixel(x, y)
			if p.a > 0.0 and p.is_equal_approx(ORIGINAL_GREEN):
				out.set_pixel(x, y, Color(colour, p.a))
	return out
