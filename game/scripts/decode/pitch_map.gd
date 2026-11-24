class_name PitchMap
extends RefCounted
## Goal! .pit files: a 30-byte header, a width x height map of BE16 tile numbers,
## then one or more embedded 320x192 ILBM tile banks of 240 16x16 tiles each.
## (Header layout from the v1 research: loader $7ae2/$7b26/$7b46 in master.dex.)

const TILE := 16
const TILES_PER_BANK := 240

var name := ""
var map_width := 0
var map_height := 0
var bounce_multiplier := 0
var friction_shift := 0
var cells := PackedInt32Array()
var banks: Array[Image] = []
var error := ""


static func decode(data: PackedByteArray) -> PitchMap:
	var p := PitchMap.new()
	p._decode(data)
	return p


func _decode(data: PackedByteArray) -> void:
	name = ByteUtil.cstr(data, 0, 16)
	bounce_multiplier = ByteUtil.be16(data, 16)
	friction_shift = ByteUtil.be16(data, 18)
	map_width = ByteUtil.be16(data, 26)
	map_height = ByteUtil.be16(data, 28)
	if map_width < 1 or map_width > 256 or map_height < 1 or map_height > 256:
		error = "invalid pitch dimensions"
		return
	var end := 30 + map_width * map_height * 2
	if end >= data.size():
		error = "truncated tile map"
		return
	cells.resize(map_width * map_height)
	for i in cells.size():
		cells[i] = ByteUtil.be16(data, 30 + i * 2)
	var pos := end
	while pos + 8 <= data.size():
		if data.slice(pos, pos + 4).get_string_from_ascii() != "FORM":
			error = "expected embedded ILBM at %d" % pos
			return
		var size := ByteUtil.be32(data, pos + 4) + 8
		var bank := Ilbm.decode(data.slice(pos, pos + size))
		if not bank.ok() or bank.width != 320 or bank.height != 192:
			error = "bad tile bank"
			return
		# Pitch colours are OCS registers: expand the high nibbles as the Amiga does.
		var img := bank.to_image(true, 999)
		img.convert(Image.FORMAT_RGB8)
		banks.append(img)
		pos += size


func ok() -> bool:
	return error.is_empty()


## Assembles the full pitch image (one texel per original pixel).
func to_image() -> Image:
	var img := Image.create_empty(map_width * TILE, map_height * TILE, false, Image.FORMAT_RGB8)
	for i in cells.size():
		var index := cells[i]
		var bank := index / TILES_PER_BANK
		var cell := index % TILES_PER_BANK
		if bank >= banks.size():
			continue
		var src := Rect2i((cell % 20) * TILE, (cell / 20) * TILE, TILE, TILE)
		img.blit_rect(banks[bank], src, Vector2i((i % map_width) * TILE, (i / map_width) * TILE))
	return img
