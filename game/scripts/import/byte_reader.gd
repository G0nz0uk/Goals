class_name ByteUtil
extends RefCounted
## Big- and little-endian helpers for PackedByteArray (Amiga data is big-endian).


static func u8(d: PackedByteArray, o: int) -> int:
	return d[o]


static func be16(d: PackedByteArray, o: int) -> int:
	return (d[o] << 8) | d[o + 1]


static func be16s(d: PackedByteArray, o: int) -> int:
	var v := be16(d, o)
	return v - 0x10000 if v >= 0x8000 else v


static func be32(d: PackedByteArray, o: int) -> int:
	return (d[o] << 24) | (d[o + 1] << 16) | (d[o + 2] << 8) | d[o + 3]


static func be32s(d: PackedByteArray, o: int) -> int:
	var v := be32(d, o)
	return v - 0x100000000 if v >= 0x80000000 else v


static func le16(d: PackedByteArray, o: int) -> int:
	return d[o] | (d[o + 1] << 8)


static func le32(d: PackedByteArray, o: int) -> int:
	return d[o] | (d[o + 1] << 8) | (d[o + 2] << 16) | (d[o + 3] << 24)


## Reads a NUL-terminated Latin-1 string of at most max_len bytes.
static func cstr(d: PackedByteArray, o: int, max_len: int) -> String:
	var end := o
	var limit := mini(o + max_len, d.size())
	while end < limit and d[end] != 0:
		end += 1
	return latin1(d.slice(o, end))


static func latin1(d: PackedByteArray) -> String:
	var s := ""
	for b in d:
		s += char(b)
	return s


static func sha1_hex(d: PackedByteArray) -> String:
	var ctx := HashingContext.new()
	ctx.start(HashingContext.HASH_SHA1)
	ctx.update(d)
	return ctx.finish().hex_encode()
