class_name Kits
extends RefCounted
## Team kits: 16 kit colours read from master.dex, plus kit-style icons recoloured
## the way the original kit designer does it.
##
## The original colour routine ($9086 SR / $90b4 SPS) indexes a table of 16 entries
## {u16 OCS colour $0RGB, u16 colour group 0-8} at A5-$60f2 (SPS 1817). The group is
## probably used to detect kit clashes (not yet traced).

## SPS 1817 master.dex: hunk payload starts at file offset 0x22, loads at $5900, A5 = $2ccd8.
const SPS_TABLE_OFFSET := 0x2ccd8 - 0x60f2 - 0x5900 + 0x22
const COLOURS := 16
## Icon palette indices the original paints with the main / second kit colour.
const ICON_MAIN := 8
const ICON_SECOND := 9


## Returns [{colour: Color, group: int}] x 16, or [] if master.dex doesn't look right.
static func palette(master: PackedByteArray) -> Array:
	var out := []
	var o := SPS_TABLE_OFFSET
	if master.size() < o + COLOURS * 4:
		return out
	for i in COLOURS:
		var w := ByteUtil.be16(master, o + i * 4)
		var g := ByteUtil.be16(master, o + i * 4 + 2)
		if w > 0xfff or g > 15:
			return []
		out.append({"colour": ocs(w), "group": g})
	return out


static func ocs(w: int) -> Color:
	return Color8(((w >> 8) & 15) * 17, ((w >> 4) & 15) * 17, (w & 15) * 17)


## Player sheet indices (s1a.iff-s6b.iff, 3 planes; sheet N = kit style N-1), found
## by inspecting the sheets: 0 background, 1 black (hair, boots), 3 skin,
## 4 main kit colour (shirt, socks), 5 second kit colour (shorts, stripes/sleeves...),
## 7 the player's shadow.
const SHEET_MAIN := 4
const SHEET_SECOND := 5
const SHEET_SHADOW := 7


## Recoloured player sheet. shadow: colour for index 7 (original is opaque dark green;
## pass Color(0, 0, 0, 0.35) for a modern translucent shadow).
static func player_sheet(sheet_iff: PackedByteArray, main: Color, second: Color, shadow := Color(0, 0, 0, 0.35)) -> Image:
	var ilbm := Ilbm.decode(sheet_iff)
	if not ilbm.ok():
		return null
	var lut: Array[Color] = []
	for i in 256:
		if i < ilbm.palette.size():
			var p := ilbm.palette_bytes
			lut.append(Color8((p[i * 3] >> 4) * 17, (p[i * 3 + 1] >> 4) * 17, (p[i * 3 + 2] >> 4) * 17))
		else:
			lut.append(Color.MAGENTA)
	lut[0] = Color(0, 0, 0, 0)
	lut[SHEET_MAIN] = main
	lut[SHEET_SECOND] = second
	lut[SHEET_SHADOW] = shadow
	var rgba := PackedByteArray()
	rgba.resize(ilbm.width * ilbm.height * 4)
	for i in ilbm.indices.size():
		var c := lut[ilbm.indices[i]]
		rgba[i * 4] = c.r8
		rgba[i * 4 + 1] = c.g8
		rgba[i * 4 + 2] = c.b8
		rgba[i * 4 + 3] = c.a8
	return Image.create_from_data(ilbm.width, ilbm.height, false, Image.FORMAT_RGBA8, rgba)


## First and second kit icons side by side (60x23). icons[i] = kit{i+1}ico.iff bytes.
static func team_badge(team: TeamFile.Team, pal: Array, icons: Array) -> Image:
	var both := Image.create_empty(60, 23, false, Image.FORMAT_RGBA8)
	if pal.size() != COLOURS:
		return both
	for k in 2:
		var kit := team.kit_of(k)
		var img := icon(icons[mini(kit.style, 5)], pal[kit.main & 15].colour, pal[kit.second & 15].colour)
		if img:
			both.blit_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i(k * 31, 0))
	return both


## Kit-style icon (27x23) in the given colours. style 0-5 -> kit1ico.iff..kit6ico.iff.
static func icon(icon_iff: PackedByteArray, main: Color, second: Color) -> Image:
	var ilbm := Ilbm.decode(icon_iff)
	if not ilbm.ok():
		return null
	var img := ilbm.to_image(true, 999)
	for y in ilbm.height:
		for x in ilbm.width:
			var idx := ilbm.indices[y * ilbm.width + x]
			if idx == ICON_MAIN:
				img.set_pixel(x, y, main)
			elif idx == ICON_SECOND:
				img.set_pixel(x, y, second)
	return img
