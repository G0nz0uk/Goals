class_name Ilbm
extends RefCounted
## Decoder for planar IFF ILBM images (1-8 planes, uncompressed or ByteRun1).
## Keeps the colour indices so kits and palettes can be remapped later.

var width := 0
var height := 0
var planes := 0
var masking := 0
var transparent_index := 0
var palette: Array[Color] = []
## Raw 8-bit CMAP triples, kept for exact comparisons.
var palette_bytes := PackedByteArray()
var indices := PackedByteArray()
var mask := PackedByteArray()  # 1 = opaque, only when masking == 1
var error := ""


static func decode(data: PackedByteArray) -> Ilbm:
	var img := Ilbm.new()
	img._decode(data)
	return img


func _decode(data: PackedByteArray) -> void:
	if data.size() < 12 or data.slice(0, 4).get_string_from_ascii() != "FORM" \
			or data.slice(8, 12).get_string_from_ascii() != "ILBM":
		error = "not an ILBM"
		return
	var chunks := {}
	var pos := 12
	var end := mini(data.size(), ByteUtil.be32(data, 4) + 8)
	while pos + 8 <= end:
		var tag := data.slice(pos, pos + 4).get_string_from_ascii()
		var size := ByteUtil.be32(data, pos + 4)
		chunks[tag] = data.slice(pos + 8, pos + 8 + size)
		pos += 8 + size + (size & 1)
	if not chunks.has("BMHD") or not chunks.has("BODY"):
		error = "missing BMHD/BODY"
		return
	var h: PackedByteArray = chunks["BMHD"]
	width = ByteUtil.be16(h, 0)
	height = ByteUtil.be16(h, 2)
	planes = h[8]
	masking = h[9]
	var compression := h[10]
	transparent_index = ByteUtil.be16(h, 12)
	if planes < 1 or planes > 8 or compression > 1:
		error = "unsupported encoding"
		return
	palette_bytes = chunks.get("CMAP", PackedByteArray())
	for i in range(0, palette_bytes.size() - 2, 3):
		palette.append(Color8(palette_bytes[i], palette_bytes[i + 1], palette_bytes[i + 2]))
	var body: PackedByteArray = chunks["BODY"]
	var stride := ((width + 15) / 16) * 2
	var rows_per_line := planes + (1 if masking == 1 else 0)
	indices.resize(width * height)
	if masking == 1:
		mask.resize(width * height)
	var cursor := 0
	var row := PackedByteArray()
	row.resize(stride)
	var plane_rows: Array[PackedByteArray] = []
	for p in rows_per_line:
		var r := PackedByteArray()
		r.resize(stride)
		plane_rows.append(r)
	for y in height:
		for p in rows_per_line:
			var out := plane_rows[p]
			if compression == 0:
				for i in stride:
					out[i] = body[cursor + i] if cursor + i < body.size() else 0
				cursor += stride
			else:
				var o := 0
				while o < stride and cursor < body.size():
					var n := body[cursor]
					cursor += 1
					if n < 128:
						for i in n + 1:
							if o < stride:
								out[o] = body[cursor + i]
							o += 1
						cursor += n + 1
					elif n > 128:
						var v := body[cursor]
						cursor += 1
						for i in 257 - n:
							if o < stride:
								out[o] = v
							o += 1
		var base := y * width
		for x in width:
			var byte := x >> 3
			var bit := 7 - (x & 7)
			var index := 0
			for p in planes:
				index |= ((plane_rows[p][byte] >> bit) & 1) << p
			indices[base + x] = index
			if masking == 1:
				mask[base + x] = (plane_rows[planes][byte] >> bit) & 1


func ok() -> bool:
	return error.is_empty()


## Builds an RGBA image.
##  ocs: expand colours to the 4-bit-per-channel values the Amiga displays.
##  transparent: colour index to make transparent (-1 = honour ILBM masking only).
func to_image(ocs := false, transparent := -1) -> Image:
	var rgba := PackedByteArray()
	rgba.resize(width * height * 4)
	var lut := PackedByteArray()
	lut.resize(256 * 3)
	for i in palette.size():
		for c in 3:
			var v := palette_bytes[i * 3 + c]
			lut[i * 3 + c] = (v >> 4) * 17 if ocs else v
	var o := 0
	for i in indices.size():
		var idx := indices[i]
		rgba[o] = lut[idx * 3]
		rgba[o + 1] = lut[idx * 3 + 1]
		rgba[o + 2] = lut[idx * 3 + 2]
		var alpha := 255
		if idx == transparent:
			alpha = 0
		elif masking == 2 and idx == transparent_index and transparent == -1:
			alpha = 0
		elif masking == 1 and mask[i] == 0:
			alpha = 0
		rgba[o + 3] = alpha
		o += 4
	return Image.create_from_data(width, height, false, Image.FORMAT_RGBA8, rgba)
