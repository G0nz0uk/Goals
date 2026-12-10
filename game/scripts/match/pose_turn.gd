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
##   keeper   standing 560 + dir, running 568 + dir*7 + phase, throw 808 + dir*3 + frame,
##            carrying the ball 160 on from standing and running (720 + dir, 728 + dir*7 + phase:
##            OriginalKeeperLocomotion.tick_carry)
## Keeper dives depend on side, not direction (half_turned). Until 7 Dec carrying was left out
## too, so in the half with the ends changed (and in the view across) a keeper carrying the
## ball was drawn facing back the way he came (owner: "the keeper keeps running backwards
## when he has the ball").

static var _map: Dictionary = {}  # raw pose -> [turned raw pose, turned anchor or null]
static var _half: Dictionary = {} # keeper save pose -> [the pose turned right round, its anchor]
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
		_put(720 + d, 720 + t, null)              # carrying the ball, standing
		for p in 7:
			_put(728 + d * 7 + p, 728 + t * 7 + p, null)   # and running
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


## The keeper's save frames turned right round (180 degrees), for the second half, when the view
## has the pitch the other way up. Saves are drawn by the side of the pitch the keeper is on
## (OriginalKeeperAnimation: dives to directions 1/7 up the screen for the bottom keeper, 3/5
## down it for the top one; standing saves by direction), so two quarter turns leave them
## as they were, and the bottom keeper was drawn with the top one's dive, back to front
## (owner, 29 Nov: "the keeper just dives with his feet and not hands ... it's the bottom
## keeper only ... doing things in reverse compared to the top keeper"). Directions 1 and 5,
## 3 and 7 swap: frame blocks 12 and 0, 4 and 8. Caught standing saves are 160 on.
static func half_turned(raw: int, kind := "") -> Array:
	if _half.is_empty():
		_build_half()
	# v2 (andre, 10 Dec): low and high dives share their poses but not their anchors or ball
	# places, so the turned frame is looked up in the dive's own table when it's known.
	if kind != "":
		var f := save_frame(kind, raw)
		if not f.is_empty():
			var t: Dictionary = _tables().get(kind, {})
			var j := _half_index(kind, int(f[0]))
			var anchors: Array = t.anchors
			return [(int(t.poses[j]) + int(f[1])) & 65535, Vector2(float(anchors[j][0]), float(anchors[j][1]))]
	return _half.get(raw, [raw, null])


static var _save_frames := {}   # kind -> {raw pose: [frame index, added]}


static func _tables() -> Dictionary:
	return OriginalAssets.json("res://assets/original/keeper/animation.json").get("tables", {})


## The frame of a save table (low_diving, high_diving, high_standing) a keeper's raw pose is,
## as [index, 160 if it's the caught version of a standing save, else 0]; [] if none.
static func save_frame(kind: String, raw: int) -> Array:
	if not _save_frames.has(kind):
		var m := {}
		var t: Dictionary = _tables().get(kind, {})
		var poses: Array = t.get("poses", [])
		for i in poses.size():
			if not m.has(int(poses[i])):
				m[int(poses[i])] = [i, 0]
			if kind == "high_standing" and not m.has((int(poses[i]) + 160) & 65535):
				m[(int(poses[i]) + 160) & 65535] = [i, 160]
		_save_frames[kind] = m
	return _save_frames[kind].get(raw, [])


## The frame drawn in the half with the ends changed for frame i of a save table.
static func _half_index(kind: String, i: int) -> int:
	if kind == "high_standing":
		return ((i / 3 + 4) % 8) * 3 + i % 3
	var block := i / 4 * 4
	var swapped: int = {0: 12, 12: 0, 4: 8, 8: 4}.get(block, block)
	return swapped + i % 4


## Where a caught ball shows, from the keeper's feet on the screen, for the save frame drawn
## (andre, 10 Dec: "when the keeper dives and saves the ball shows at the keeper's feet instead
## of his hands"): the original's own ball place for that frame ($11e90/$120fa/$1220a), so
## the ball stays in his hands with the ends changed. null if the pose isn't a save frame.
static func save_ball(kind: String, raw: int, ends_swapped: bool) -> Variant:
	var f := save_frame(kind, raw)
	if f.is_empty():
		return null
	var t: Dictionary = _tables().get(kind, {})
	var j := _half_index(kind, int(f[0])) if ends_swapped else int(f[0])
	var b: Array = t.ball_offsets[j]
	return Vector2(float(b[0]), float(b[1]))


static func _build_half() -> void:
	_half = {"built": [0, null]}
	var tables: Dictionary = OriginalAssets.json("res://assets/original/keeper/animation.json").get("tables", {})
	for kind in ["low_diving", "high_diving"]:
		if not tables.has(kind):
			continue
		var t: Dictionary = tables[kind]
		for pair in [[12, 0], [0, 12], [4, 8], [8, 4]]:
			for f in 4:
				_put_half(t, int(pair[0]) + f, int(pair[1]) + f, 0)
	if tables.has("high_standing"):
		var t: Dictionary = tables["high_standing"]
		for d in 8:
			for f in 3:
				_put_half(t, d * 3 + f, ((d + 4) % 8) * 3 + f, 0)
				_put_half(t, d * 3 + f, ((d + 4) % 8) * 3 + f, 160)


static func _put_half(t: Dictionary, i: int, j: int, add: int) -> void:
	var poses: Array = t.poses
	if i >= poses.size() or j >= poses.size():
		return
	var src := (int(poses[i]) + add) & 65535
	if _half.has(src):
		return  # the same frame in two places: keep the first
	var anchors: Array = t.anchors
	var anchor: Variant = Vector2(float(anchors[j][0]), float(anchors[j][1])) if j < anchors.size() else null
	_half[src] = [(int(poses[j]) + add) & 65535, anchor]
