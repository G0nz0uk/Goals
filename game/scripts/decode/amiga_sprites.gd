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


## The menu pointer: a small football in 16 roll positions, hardware sprite 0 in master.dex
## (SPS 1817 A5-$2466 = $2a872; SR A5-$268c). 16 records of $48 bytes (4 control bytes,
## 16 rows x 2 words, 4-byte terminator), colours 17-19 set to $000/$AAA/$FFF by SPS $2086a.
## The frame shown is ((x roll & 6) << 1) | ((y roll & 6) >> 1) (SPS $20a9c). Returns a
## 256x16 atlas, frame n at x = n * 16; colour 0 is transparent.
const POINTER_ADDRESS := 0x2a872
const POINTER_FRAMES := 16

static func decode_pointer(payload: PackedByteArray, offset: int) -> Image:
	if offset < 0 or offset + POINTER_FRAMES * 0x48 > payload.size():
		return null
	var pal := [Color(0, 0, 0, 0), Color8(0, 0, 0), Color8(0xaa, 0xaa, 0xaa), Color8(0xff, 0xff, 0xff)]
	var img := Image.create_empty(POINTER_FRAMES * 16, 16, false, Image.FORMAT_RGBA8)
	for frame in POINTER_FRAMES:
		var base := offset + frame * 0x48
		for y in 16:
			var w0 := ByteUtil.be16(payload, base + 4 + y * 4)
			var w1 := ByteUtil.be16(payload, base + 6 + y * 4)
			for x in 16:
				var index := ((w0 >> (15 - x)) & 1) | (((w1 >> (15 - x)) & 1) << 1)
				img.set_pixel(frame * 16 + x, y, pal[index])
	return img
