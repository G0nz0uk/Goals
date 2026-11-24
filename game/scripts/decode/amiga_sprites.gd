class_name AmigaSprites
extends RefCounted
## Sprite formats from the Goal! disks.


## .spr: 16 BE16 OCS colours, then pairs of 72-byte attached hardware-sprite
## records (4 control bytes, 16 rows x 2 words, 4-byte terminator).
## Returns a horizontal atlas of 16x16 frames; colour 0 is transparent.
static func decode_spr(data: PackedByteArray) -> Image:
	if data.size() < 32 or (data.size() - 32) % 144 != 0:
		return null
	var pal: Array[Color] = []
	for i in 16:
		var w := ByteUtil.be16(data, i * 2)
		pal.append(Color8(((w >> 8) & 15) * 17, ((w >> 4) & 15) * 17, (w & 15) * 17))
	var count := (data.size() - 32) / 144
	var img := Image.create_empty(count * 16, 16, false, Image.FORMAT_RGBA8)
	for frame in count:
		var base := 32 + frame * 144
		for y in 16:
			var words := [
				ByteUtil.be16(data, base + 4 + y * 4), ByteUtil.be16(data, base + 6 + y * 4),
				ByteUtil.be16(data, base + 72 + 4 + y * 4), ByteUtil.be16(data, base + 72 + 6 + y * 4)]
			for x in 16:
				var index := 0
				for p in 4:
					index |= ((words[p] >> (15 - x)) & 1) << p
				img.set_pixel(frame * 16 + x, y, pal[index] if index != 0 else Color(0, 0, 0, 0))
	return img


## Player/keeper sheets (s1a.iff..., keeper.iff): 16x24 cells on a 20-wide grid.
## Background colour (palette entry 0) becomes transparent; OCS colours expanded.
static func decode_sheet(data: PackedByteArray) -> Image:
	var ilbm := Ilbm.decode(data)
	if not ilbm.ok():
		return null
	var img := ilbm.to_image(true, 999)
	# Match the v1 pipeline: any pixel whose colour equals the background is clear.
	var bg := Color8((ilbm.palette_bytes[0] >> 4) * 17, (ilbm.palette_bytes[1] >> 4) * 17, (ilbm.palette_bytes[2] >> 4) * 17)
	var rgba := img.get_data()
	var bgr := bg.r8
	var bgg := bg.g8
	var bgb := bg.b8
	for o in range(0, rgba.size(), 4):
		if rgba[o] == bgr and rgba[o + 1] == bgg and rgba[o + 2] == bgb:
			rgba[o + 3] = 0
	return Image.create_from_data(img.get_width(), img.get_height(), false, Image.FORMAT_RGBA8, rgba)
