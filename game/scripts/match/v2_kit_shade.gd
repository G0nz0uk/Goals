class_name V2KitShade
extends RefCounted
## v2 kit shading (owner, 1 Dec: the Mega Drive version's kits "are nice"; reference only, its
## data isn't used). There the shirts and shorts are shaded, a light side and a dark side, so the
## body looks rounded; the original Amiga kits are flat, one colour each. Option
## match/kit_shading.
##
## On the player's own sheet: in each row, every run of kit pixels (either kit colour, so
## stripes don't break a run) of MIN_RUN or more gets its first pixel lightened (LIGHT) and its
## last darkened (DARK): light from the left, as the crowd and the Mega Drive kits. The kit
## pixels are read from OriginalAssets.mask_sheet (the same frames, the kit in two marker
## colours), so hair, skin and boots are never touched. The amounts are v2's choices. The Mega
## Drive's white collar and cuffs aren't done: at 16 x 24 a white row reads as the shoulders.
const LIGHT := 0.22
const DARK := 0.3
const MIN_RUN := 3
const MARK_MAIN := Color8(0x20, 0x40, 0xf0)     # OriginalAssets.mask_sheet's kit colours
const MARK_SECOND := Color8(0xf0, 0x20, 0xf0)


## The sheet with its kit shaded; mask: the same sheet from OriginalAssets.mask_sheet.
static func shade(sheet: Image, mask: Image) -> Image:
	if sheet == null or mask == null or sheet.get_size() != mask.get_size():
		return sheet
	var out: Image = sheet.duplicate()
	out.convert(Image.FORMAT_RGBA8)
	var m: Image = mask.duplicate()
	m.convert(Image.FORMAT_RGBA8)
	var w := out.get_width()
	for y in out.get_height():
		var x := 0
		while x < w:
			if not _kit(m, x, y):
				x += 1
				continue
			var e := x
			while e + 1 < w and _kit(m, e + 1, y):
				e += 1
			if e - x + 1 >= MIN_RUN:
				# Black kit (stripes) stays black: lightened, it showed as a grey speck.
				if out.get_pixel(x, y).get_luminance() >= 0.1:
					out.set_pixel(x, y, out.get_pixel(x, y).lightened(LIGHT))
				out.set_pixel(e, y, out.get_pixel(e, y).darkened(DARK))
			x = e + 1
	return out


static func _kit(m: Image, x: int, y: int) -> bool:
	var c := m.get_pixel(x, y)
	return c.a > 0.5 and (c.is_equal_approx(MARK_MAIN) or c.is_equal_approx(MARK_SECOND))
