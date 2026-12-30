class_name OriginalBinary
extends RefCounted
## Runtime access to the player's own Goal! files without the GameData autoload, so
## v1 simulation scripts can load their tables from static initialisers.
##
## Tables that v1 embedded as literals (copied from the SR executable) are read from
## SPS 1817 master.dex using the address manifest res://data/sps1817_tables.json,
## which tools/sync_v1.py generates. The manifest holds addresses only, never values.

const PAYLOAD_OFFSET := 0x22  # hunk payload start in master.dex
const BASE := 0x5900          # payload load address
const A5 := 0x2ccd8           # SPS 1817 A5 (small-data base)
const MANIFEST := "res://data/sps1817_tables.json"

static var _disks := {}
static var _payload := PackedByteArray()
static var _manifest := {}


static func disk(n: int) -> GoalDisk:
	if not _disks.has(n):
		var path := "user://gamedata/disk%d.adf" % n
		_disks[n] = GoalDisk.open(FileAccess.get_file_as_bytes(path)) if FileAccess.file_exists(path) else null
		if _disks[n] == null:
			push_error("Goal! disk %d has not been imported." % n)
	return _disks[n]


## A file from either disk.
static func file(file_name: String) -> PackedByteArray:
	for n in [1, 2]:
		var d := disk(n)
		if d != null and d.has(file_name):
			return d.read(file_name)
	push_error("No original file named %s" % file_name)
	return PackedByteArray()


static func payload() -> PackedByteArray:
	if _payload.is_empty():
		var master := file("master.dex")
		if master.size() > PAYLOAD_OFFSET:
			_payload = master.slice(PAYLOAD_OFFSET)
	return _payload


## Reads count elements at a runtime address. enc: s8 u8 s16 u16 s32.
static func values(address: int, enc: String, count: int) -> Array:
	var d := payload()
	var out := []
	var size: int = {"s8": 1, "u8": 1, "s16": 2, "u16": 2, "s32": 4}[enc]
	var o := address - BASE
	if o < 0 or o + count * size > d.size():
		push_error("Original table at $%x out of range" % address)
		return out
	for i in count:
		var p := o + i * size
		match enc:
			"s8": out.append(d[p] - 256 if d[p] >= 128 else d[p])
			"u8": out.append(d[p])
			"s16": out.append(ByteUtil.be16s(d, p))
			"u16": out.append(ByteUtil.be16(d, p))
			"s32": out.append(ByteUtil.be32s(d, p))
	return out


## [[x, y], ...] pairs of signed words.
static func pairs(address: int, count: int) -> Array:
	var flat := values(address, "s16", count * 2)
	var out := []
	for i in range(0, flat.size(), 2):
		out.append([flat[i], flat[i + 1]])
	return out


## A table named in the manifest ("original_shot_table.gd:VALUES").
static func table(key: String) -> Array:
	if _manifest.is_empty():
		_manifest = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
	var e: Dictionary = _manifest.get("tables", {}).get(key, {})
	if e.is_empty():
		push_error("No original table %s in manifest" % key)
		return []
	if e.has("rows"):
		var out := []
		for r in e.rows:
			out.append(values(int(r.address), r.enc, int(r.count)))
		return out
	var flat := values(int(e.address), e.enc, int(e.count))
	var shape: String = e.get("shape", "flat")
	if shape.begins_with("rows"):
		var w := int(shape.substr(4))
		var rows := []
		for i in range(0, flat.size(), w):
			rows.append(flat.slice(i, i + w))
		return rows
	if shape == "vec2":
		var v := []
		for i in range(0, flat.size(), 2):
			v.append(Vector2i(flat[i], flat[i + 1]))
		return v
	return flat
