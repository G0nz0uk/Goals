class_name OriginalKeeperAnimation
extends RefCounted
## SR $11de6/$11e90, $11f96/$120fa, $12048/$1220a: keeper poses/ball attachment.
const Movement = preload("res://scripts/original_locomotion.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
var tables: Dictionary = OriginalAssets.json("res://assets/original/keeper/animation.json").tables
var position_fixed := Vector2i(456 << 16, 24 << 16)
var phase := 0
var direction := 0
var desired_direction := 0
var speed := 0
var raw_pose := 560
var anchor := Vector2i(8,17)
var ball_position_fixed := Vector2i.ZERO
var ball_draw_order := 0

func tick(kind: String, holding: bool = false) -> void:
	assert(kind in ["high_standing", "low_diving", "high_diving"])
	direction = desired_direction
	var limit := 1536 if kind == "high_standing" else 1024
	var effective := phase
	if phase >= 0:
		phase = Motion.signed_word(phase + 36)
		effective = phase
		if phase >= limit: phase = -1
	if phase < 0: effective = limit - 256
	var frame_index := effective >> 8
	if kind == "high_standing":
		if frame_index >= 3: frame_index = 5 - frame_index
		frame_index += direction * 3
	else:
		frame_index += 12 if direction == 1 else (4 if direction == 3 else (0 if direction == 5 else 8))
	var table: Dictionary = tables[kind]
	raw_pose = int(table.poses[frame_index])
	anchor = Vector2i(int(table.anchors[frame_index][0]),int(table.anchors[frame_index][1]))
	position_fixed += Movement.VECTORS[direction] * speed
	if holding:
		# $11e90/$120fa/$1220a retain fractional ball words when attaching it.
		var offset: Array = table.ball_offsets[frame_index]
		var bx := Motion.signed_word((position_fixed.x >> 16) + int(offset[0]))
		var by := Motion.signed_word((position_fixed.y >> 16) + int(offset[1]))
		ball_position_fixed = Vector2i(Motion.signed_long((bx << 16) | (ball_position_fixed.x & 65535)),
			Motion.signed_long((by << 16) | (ball_position_fixed.y & 65535)))
		if kind == "high_standing":
			raw_pose = (raw_pose + 160) & 65535
			ball_draw_order = 68 if ((direction + 1) & 7) < 3 else 100
		else:
			ball_draw_order = 68 if direction in [1,7] else 100

func state() -> Dictionary:
	return {"x": position_fixed.x, "y": position_fixed.y, "phase": phase,
		"direction": direction, "raw_pose": raw_pose, "anchor": [anchor.x, anchor.y],
		"ball_x": ball_position_fixed.x, "ball_y": ball_position_fixed.y, "ball_draw_order": ball_draw_order}
