class_name LhaReader
extends RefCounted
## Read-only LHA/LZH archive reader (header levels 0-2; methods -lh0-, -lh5-, -lh6-, -lh7-).
## WHDLoad installs are normally distributed as level-1 -lh5- archives.

var data: PackedByteArray
var error := ""
## [{path, method, packed, size, data_offset}]
var entries := []


static func looks_like_lha(bytes: PackedByteArray) -> bool:
	return bytes.size() > 21 and bytes[2] == 0x2d and bytes[3] == 0x6c and bytes[6] == 0x2d


static func open(bytes: PackedByteArray) -> LhaReader:
	var r := LhaReader.new()
	r.data = bytes
	r._parse()
	return r


func _parse() -> void:
	var p := 0
	while p + 22 <= data.size() and data[p] != 0:
		var method := ByteUtil.latin1(data.slice(p + 2, p + 7))
		var packed := ByteUtil.le32(data, p + 7)
		var size := ByteUtil.le32(data, p + 11)
		var level := data[p + 20]
		var path := ""
		var dir := ""
		var data_offset := 0
		var ext_pos := 0
		var next_size := 0
		if level == 0 or level == 1:
			var header_size := data[p]
			var name_len := data[p + 21]
			path = ByteUtil.latin1(data.slice(p + 22, p + 22 + name_len))
			if level == 0:
				data_offset = p + header_size + 2
			else:
				ext_pos = p + header_size + 2
				next_size = ByteUtil.le16(data, ext_pos - 2)
				var ext_total := 0
				while next_size != 0 and ext_pos + next_size <= data.size():
					var r := _read_ext(ext_pos, next_size)
					if r[0] != "": path = r[0]
					if r[1] != "": dir = r[1]
					ext_total += next_size
					ext_pos += next_size
					next_size = ByteUtil.le16(data, ext_pos - 2)
				data_offset = ext_pos
				packed -= ext_total
		elif level == 2:
			var total := ByteUtil.le16(data, p)
			ext_pos = p + 26
			next_size = ByteUtil.le16(data, p + 24)
			while next_size != 0 and ext_pos + next_size <= p + total:
				var r := _read_ext(ext_pos, next_size)
				if r[0] != "": path = r[0]
				if r[1] != "": dir = r[1]
				ext_pos += next_size
				next_size = ByteUtil.le16(data, ext_pos - 2)
			data_offset = p + total
		else:
			error = "unsupported LHA header level %d" % level
			return
		if data_offset + packed > data.size() or packed < 0:
			error = "truncated LHA archive"
			return
		path = path.replace("\\", "/")
		if dir != "":
			path = dir + path
		entries.append({"path": path, "method": method, "packed": packed, "size": size, "data_offset": data_offset})
		p = data_offset + packed


## Returns [file name, directory] from one extended header.
func _read_ext(pos: int, size: int) -> Array:
	var kind := data[pos]
	var body := data.slice(pos + 1, pos + size - 2)
	if kind == 0x01:
		return [ByteUtil.latin1(body), ""]
	if kind == 0x02:
		var d := PackedByteArray()
		for b in body:
			d.append(0x2f if b == 0xff else b)
		var s := ByteUtil.latin1(d)
		if not s.ends_with("/"):
			s += "/"
		return ["", s]
	return ["", ""]


func read(entry: Dictionary) -> PackedByteArray:
	var src := data.slice(entry.data_offset, entry.data_offset + entry.packed)
	match entry.method:
		"-lh0-", "-lz4-":
			return src
		"-lh5-":
			return LhDecoder.new(src, 13).decode(entry.size)
		"-lh6-":
			return LhDecoder.new(src, 15).decode(entry.size)
		"-lh7-":
			return LhDecoder.new(src, 16).decode(entry.size)
	push_warning("LHA method %s not supported (%s)" % [entry.method, entry.path])
	return PackedByteArray()


## Static-Huffman LZSS decoder used by -lh5-/-lh6-/-lh7- (after Okumura/Yoshizaki LHa).
class LhDecoder:
	const NC := 510
	const NT := 19
	const TBIT := 5
	const CBIT := 9

	var src: PackedByteArray
	var pos := 0
	var bitbuf := 0
	var subbitbuf := 0
	var bitcount := 0
	var np := 0
	var pbit := 0
	var blocksize := 0
	var c_len := PackedInt32Array()
	var pt_len := PackedInt32Array()
	var c_table := PackedInt32Array()
	var pt_table := PackedInt32Array()
	var left := PackedInt32Array()
	var right := PackedInt32Array()

	func _init(source: PackedByteArray, dicbit: int) -> void:
		src = source
		np = dicbit + 1
		pbit = 4 if dicbit <= 13 else 5
		c_len.resize(NC)
		pt_len.resize(maxi(NT, np))
		c_table.resize(4096)
		pt_table.resize(256)
		left.resize(2 * NC - 1)
		right.resize(2 * NC - 1)

	func fillbuf(n: int) -> void:
		bitbuf = (bitbuf << n) & 0xffff
		while n > bitcount:
			n -= bitcount
			bitbuf |= (subbitbuf << n) & 0xffff
			if pos < src.size():
				subbitbuf = src[pos]
				pos += 1
			else:
				subbitbuf = 0
			bitcount = 8
		bitcount -= n
		bitbuf |= subbitbuf >> bitcount

	func getbits(n: int) -> int:
		if n == 0:
			return 0
		var x := bitbuf >> (16 - n)
		fillbuf(n)
		return x

	func make_table(nchar: int, bitlen: PackedInt32Array, tablebits: int, table: PackedInt32Array) -> void:
		var count := PackedInt32Array(); count.resize(17)
		var weight := PackedInt32Array(); weight.resize(17)
		var start := PackedInt32Array(); start.resize(18)
		for i in nchar:
			count[bitlen[i]] += 1
		start[1] = 0
		for i in range(1, 17):
			start[i + 1] = start[i] + (count[i] << (16 - i))
		var jutbits := 16 - tablebits
		for i in range(1, tablebits + 1):
			start[i] >>= jutbits
			weight[i] = 1 << (tablebits - i)
		for i in range(tablebits + 1, 17):
			weight[i] = 1 << (16 - i)
		var i0 := start[tablebits + 1] >> jutbits
		var limit := 1 << tablebits
		while i0 < limit:
			table[i0] = 0
			i0 += 1
		var avail := nchar
		var mask := 1 << (15 - tablebits)
		for ch in nchar:
			var length := bitlen[ch]
			if length == 0:
				continue
			var k := start[length]
			var nextcode := k + weight[length]
			if length <= tablebits:
				for j in range(k, mini(nextcode, limit)):
					table[j] = ch
			else:
				# Walk/extend the tree: (where, index) acts as a pointer into
				# table (0), left (1) or right (2).
				var where := 0
				var idx := k >> jutbits
				var n := length - tablebits
				while n != 0:
					var cur := _node_get(where, idx, table)
					if cur == 0:
						right[avail] = 0
						left[avail] = 0
						_node_set(where, idx, table, avail)
						cur = avail
						avail += 1
					where = 2 if (k & mask) != 0 else 1
					idx = cur
					k <<= 1
					n -= 1
				_node_set(where, idx, table, ch)
			start[length] = nextcode

	func _node_get(where: int, idx: int, table: PackedInt32Array) -> int:
		return table[idx] if where == 0 else (left[idx] if where == 1 else right[idx])

	func _node_set(where: int, idx: int, table: PackedInt32Array, v: int) -> void:
		if where == 0: table[idx] = v
		elif where == 1: left[idx] = v
		else: right[idx] = v

	func read_pt_len(nn: int, nbit: int, i_special: int) -> void:
		var n := getbits(nbit)
		if n == 0:
			var c := getbits(nbit)
			for i in nn: pt_len[i] = 0
			for i in 256: pt_table[i] = c
			return
		var i := 0
		while i < n and i < pt_len.size():
			var c := bitbuf >> 13
			if c == 7:
				var mask := 1 << 12
				while (mask & bitbuf) != 0:
					mask >>= 1
					c += 1
			fillbuf(3 if c < 7 else c - 3)
			pt_len[i] = c
			i += 1
			if i == i_special:
				var z := getbits(2)
				while z > 0 and i < pt_len.size():
					pt_len[i] = 0
					i += 1
					z -= 1
		while i < nn:
			pt_len[i] = 0
			i += 1
		make_table(nn, pt_len, 8, pt_table)

	func read_c_len() -> void:
		var n := getbits(CBIT)
		if n == 0:
			var c := getbits(CBIT)
			for i in NC: c_len[i] = 0
			for i in 4096: c_table[i] = c
			return
		var i := 0
		while i < n:
			var c := pt_table[bitbuf >> 8]
			if c >= NT:
				var mask := 1 << 7
				while c >= NT:
					c = right[c] if (bitbuf & mask) != 0 else left[c]
					mask >>= 1
			fillbuf(pt_len[c])
			if c <= 2:
				if c == 0: c = 1
				elif c == 1: c = getbits(4) + 3
				else: c = getbits(CBIT) + 20
				while c > 0 and i < NC:
					c_len[i] = 0
					i += 1
					c -= 1
			else:
				c_len[i] = c - 2
				i += 1
		while i < NC:
			c_len[i] = 0
			i += 1
		make_table(NC, c_len, 12, c_table)

	func decode_c() -> int:
		if blocksize == 0:
			blocksize = getbits(16)
			read_pt_len(NT, TBIT, 3)
			read_c_len()
			read_pt_len(np, pbit, -1)
		blocksize -= 1
		var j := c_table[bitbuf >> 4]
		if j >= NC:
			var mask := 1 << 3
			while j >= NC:
				j = right[j] if (bitbuf & mask) != 0 else left[j]
				mask >>= 1
		fillbuf(c_len[j])
		return j

	func decode_p() -> int:
		var j := pt_table[bitbuf >> 8]
		if j >= np:
			var mask := 1 << 7
			while j >= np:
				j = right[j] if (bitbuf & mask) != 0 else left[j]
				mask >>= 1
		fillbuf(pt_len[j])
		if j != 0:
			j = (1 << (j - 1)) + getbits(j - 1)
		return j

	func decode(size: int) -> PackedByteArray:
		var out := PackedByteArray()
		out.resize(size)
		fillbuf(16)
		var o := 0
		while o < size:
			var c := decode_c()
			if c < 256:
				out[o] = c
				o += 1
			else:
				var length := c - 256 + 3
				var from := o - decode_p() - 1
				for k in length:
					if o >= size:
						break
					out[o] = out[from] if from >= 0 else 0x20
					o += 1
					from += 1
		return out
