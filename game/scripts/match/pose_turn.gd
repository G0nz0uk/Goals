class_name PoseTurn
extends RefCounted
## Poses for the horizontal view: every direction-indexed pose turned by two directions
## (a quarter turn clockwise), with its anchor, using the same tables v1 animates from.
##
## The original's horizontal mode runs in rotated game coordinates (its goal-frame code
## takes a `rotated` flag), so poses chosen by direction there correspond to these turned
## entries. Direction-indexed sources:
##   outfield standing  pose = dir                     running  pose = 8 + dir*8 + phase
##   aerial   POSES[dir]          header   POSES[dir*8 + frame]   overhead POSES[dir*6 + frame]
##   falls / get-ups  FALL, GETUP[dir*3 + frame]
##   keeper   standing 560 + dir, running 568 + dir*7 + phase, throw 808 + dir*3 + frame
## Keeper carrying and dives depend on side, not direction, and are left as they are.

static var _map: Dictionary = {}  # raw pose -> [turned raw pose, turned anchor or null]
static var conflicts := 0


static func turned(raw: int) -> Array:
	if _map.is_empty():
		_build()
	return _map.get(raw, [raw, null])


static func _put(src: int, dst: int, anchor: Variant) -> void:
	if _map.has(src) and _map[src][0] != dst:
		conflicts += 1  # same pose used in two directions: keep the first
		return
	_map[src] = [dst, anchor]


static func _table(poses: Array, anchors: Array, stride: int) -> void:
	for d in 8:
		for f in stride:
			var i := d * stride + f
			var j := ((d + 2) % 8) * stride + f
			if i >= poses.size() or j >= poses.size():
				continue
			var anchor: Variant = Vector2(anchors[j * 2], anchors[j * 2 + 1]) if anchors.size() > j * 2 + 1 else null
			_put(int(poses[i]), int(poses[j]), anchor)


static func _build() -> void:
	_map = {}
	conflicts = 0
	for d in 8:
		var t := (d + 2) % 8
		_put(d, t, null)
		_put(560 + d, 560 + t, null)
		for p in 8:
			_put(8 + d * 8 + p, 8 + t * 8 + p, null)
		for p in 7:
			_put(568 + d * 7 + p, 568 + t * 7 + p, null)
		for p in 3:
			_put(808 + d * 3 + p, 808 + t * 3 + p, null)
	var header: Script = load("res://scripts/original_header_tables.gd")
	var overhead: Script = load("res://scripts/original_overhead_tables.gd")
	var aerial: Script = load("res://scripts/original_aerial_tables.gd")
	var interruption: Script = load("res://scripts/original_interruption.gd")
	_table(header.POSES, header.ANCHORS, 8)
	_table(overhead.POSES, overhead.ANCHORS, 6)
	_table(aerial.POSES, aerial.ANCHORS, 1)
	_table(interruption.FALL, interruption.FALL_ANCHORS, 3)
	_table(interruption.GETUP, interruption.GETUP_ANCHORS, 3)


## Number of poses with a turned counterpart (for tests and notes).
static func size() -> int:
	if _map.is_empty():
		_build()
	return _map.size()
