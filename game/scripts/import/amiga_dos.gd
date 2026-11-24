class_name AmigaDos
extends RefCounted
## Minimal read-only AmigaDOS OFS/FFS reader for ADF and partition-only HDF images.
## Lists every file as {path, size, header_block}. RDB ("RDSK") drives are not
## supported yet.

const BSIZE := 512
const T_HEADER := 2
const ST_ROOT := 1
const ST_USERDIR := 2
const ST_FILE := -3
const MAX_DEPTH := 16

var data: PackedByteArray
var ffs := false
var root := 0
var error := ""


static func open(bytes: PackedByteArray) -> AmigaDos:
	var fs := AmigaDos.new()
	fs.data = bytes
	if bytes.size() < BSIZE * 4 or bytes.size() % BSIZE != 0:
		fs.error = "not a whole number of 512-byte blocks"
		return fs
	if bytes.slice(0, 4).get_string_from_ascii() == "RDSK":
		fs.error = "hard drive images with a Rigid Disk Block are not supported yet"
		return fs
	if bytes[0] != 0x44 or bytes[1] != 0x4f or bytes[2] != 0x53:
		fs.error = "no AmigaDOS boot block"
		return fs
	fs.ffs = (bytes[3] & 1) == 1
	var blocks := bytes.size() / BSIZE
	fs.root = (blocks - 1 + 2) / 2
	if not fs._is_header(fs.root, ST_ROOT):
		fs.error = "no standard root block (custom disk format)"
	return fs


func ok() -> bool:
	return error.is_empty()


func _is_header(block: int, sec_type: int) -> bool:
	var o := block * BSIZE
	if o < 0 or o + BSIZE > data.size():
		return false
	return ByteUtil.be32(data, o) == T_HEADER and ByteUtil.be32s(data, o + 508) == sec_type


func _name(block: int) -> String:
	var o := block * BSIZE + 432
	return ByteUtil.latin1(data.slice(o + 1, o + 1 + mini(data[o], 30)))


## Returns [{path, size, block}] for every file, depth first.
func list_files() -> Array:
	var out := []
	if ok():
		_walk(root, "", out, 0, {})
	return out


func _walk(dir_block: int, prefix: String, out: Array, depth: int, seen: Dictionary) -> void:
	if depth > MAX_DEPTH:
		return
	var o := dir_block * BSIZE
	for slot in 72:
		var b := ByteUtil.be32(data, o + 24 + slot * 4)
		while b != 0 and not seen.has(b) and b * BSIZE + BSIZE <= data.size():
			seen[b] = true
			var hb := b * BSIZE
			if ByteUtil.be32(data, hb) != T_HEADER:
				break
			var sec := ByteUtil.be32s(data, hb + 508)
			var path := prefix + _name(b)
			if sec == ST_USERDIR:
				_walk(b, path + "/", out, depth + 1, seen)
			elif sec == ST_FILE:
				out.append({"path": path, "size": ByteUtil.be32(data, hb + 324), "block": b})
			b = ByteUtil.be32(data, hb + 496)


## Reads a file's bytes from its header block, following extension blocks.
func read(header_block: int) -> PackedByteArray:
	var size := ByteUtil.be32(data, header_block * BSIZE + 324)
	var out := PackedByteArray()
	var hb := header_block
	var guard := 0
	while hb != 0 and out.size() < size and guard < 100000:
		guard += 1
		var o := hb * BSIZE
		var count := ByteUtil.be32(data, o + 8)
		for i in count:
			var db := ByteUtil.be32(data, o + 24 + (71 - i) * 4)
			if db == 0 or out.size() >= size:
				break
			var d := db * BSIZE
			if ffs:
				out.append_array(data.slice(d, d + BSIZE))
			else:
				var n := ByteUtil.be32(data, d + 12)
				out.append_array(data.slice(d + 24, d + 24 + mini(n, 488)))
		hb = ByteUtil.be32(data, o + 504)
	out.resize(mini(out.size(), size))
	return out
