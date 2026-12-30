class_name GoalDisk
extends RefCounted
## Reader for Goal!'s custom disk catalogue (see docs/disk-format.md).
##
## The catalogue starts at byte 0x400: a 16-byte header naming the disk
## ("disk1.dsk"/"disk2.dsk"), then 16-byte records until a zero record:
##   0-11  file name (NUL terminated)
##   12-13 packed word p: offset = (p & 0xfff0) << 5, length high bits = p & 0xf
##   14-15 length low word

const CATALOGUE := 0x400

var image: PackedByteArray
var label := ""
## name -> {offset, length}
var entries := {}
var order: PackedStringArray = []


static func open(data: PackedByteArray) -> GoalDisk:
	if data.size() != KnownReleases.ADF_SIZE:
		return null
	var disk := GoalDisk.new()
	disk.image = data
	disk.label = ByteUtil.cstr(data, CATALOGUE, 12)
	if not disk.label.ends_with(".dsk"):
		return null
	var pos := CATALOGUE + 16
	while pos + 16 <= data.size():
		if data[pos] == 0:
			break
		var file_name := ByteUtil.cstr(data, pos, 12)
		var packed := ByteUtil.be16(data, pos + 12)
		var offset := (packed & 0xfff0) << 5
		var length := ((packed & 0xf) << 16) | ByteUtil.be16(data, pos + 14)
		if offset + length > data.size():
			return null
		disk.entries[file_name] = {"offset": offset, "length": length}
		disk.order.append(file_name)
		pos += 16
	return disk if disk.order.size() > 0 else null


func has(file_name: String) -> bool:
	return entries.has(file_name)


func read(file_name: String) -> PackedByteArray:
	var e: Dictionary = entries.get(file_name, {})
	if e.is_empty():
		push_error("Goal disk %s has no file %s" % [label, file_name])
		return PackedByteArray()
	return image.slice(e.offset, e.offset + e.length)
