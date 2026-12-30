class_name OriginalInterruption
extends RefCounted
## $1b21c-$1b30c action stack, $12584/$12620 fall/get-up animation.
const Motion = preload("res://scripts/original_ball_motion.gd")
static var FALL: Array = OriginalBinary.table("original_interruption.gd:FALL")
static var GETUP: Array = OriginalBinary.table("original_interruption.gd:GETUP")
static var FALL_ANCHORS: Array = OriginalBinary.table("original_interruption.gd:FALL_ANCHORS")
static var GETUP_ANCHORS: Array = OriginalBinary.table("original_interruption.gd:GETUP_ANCHORS")
var mode := "normal"
var animation := "normal"
var timer := 0
var action_state := 0
var anchor := Vector2i(8,17)

func begin(kind: String) -> void:
	assert(kind in ["stun","fall"])
	mode = kind+"_start"
	action_state = 2 if kind == "stun" else 1

func tick_action(movement: OriginalLocomotion, referee_wait: bool = false, control_counter: int = 0) -> void:
	if mode == "stun_start":
		timer = 20
		mode = "stun"
	if mode == "stun":
		timer = Motion.signed_word(timer-1)
		if timer <= 0:
			action_state = 0
			mode = "normal"
		return
	if mode == "fall_start":
		animation = "fall"
		movement.phase = 0
		mode = "sliding"
	if mode == "sliding":
		if (movement.speed_fixed>>16) != 0:
			movement.speed_fixed = Motion.signed_long(movement.speed_fixed-(movement.speed_fixed>>4))
			return
		timer = 12
		mode = "ground_wait"
	if mode == "ground_wait":
		timer = Motion.signed_word(timer-1)
		if timer > 0: return
		mode = "referee_wait"
		# The source checks this condition only on entry to this wait.
		if not referee_wait: _get_up(movement)
	if mode == "referee_wait":
		if control_counter != 0: return
		_get_up(movement)
	if mode == "getting_up" and movement.phase < 0:
		animation = "normal"
		movement.phase = 0
		action_state = 0
		mode = "normal"

func _get_up(movement: OriginalLocomotion) -> void:
	animation = "getup"
	movement.phase = 0
	mode = "getting_up"

func animate(movement: OriginalLocomotion, desired_direction: int, requested_speed: int) -> void:
	if animation == "normal":
		movement.tick_direction(desired_direction,requested_speed)
		anchor = Vector2i(8,17)
		return
	var phase := movement.phase
	if phase >= 0:
		phase = Motion.signed_word(phase+(48 if animation == "fall" else 64))
		movement.phase = -1 if phase >= 768 else phase
	if movement.phase < 0: phase = 512
	var index := movement.direction*3+(phase>>8)
	var poses: Array = FALL if animation == "fall" else GETUP
	var anchors: Array = FALL_ANCHORS if animation == "fall" else GETUP_ANCHORS
	movement.pose = poses[index]
	anchor = Vector2i(anchors[index*2],anchors[index*2+1])
	# $12694 translates get-up too. Ordinary fall traces arrive with integer
	# speed zero; overhead recovery can enter this animation with speed1..9.
	movement.fixed_position += OriginalLocomotion.VECTORS[movement.direction]*(movement.speed_fixed>>16)
