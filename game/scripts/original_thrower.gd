class_name OriginalThrower
extends RefCounted
## $1c3f6-$1c692 controlled/AI thrower and $1245e hand attachment/animation.
## Modal selection and AI cached roster/ranking inputs are supplied externally.
## $1c500 raw A0 write assumes an explicit controller target in this exercise;
## full-scheduler register provenance remains to be established.
const Motion = preload("res://scripts/original_ball_motion.gd")
const Keeper = preload("res://scripts/original_goalkeeper.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")
const Aim = preload("res://scripts/original_set_piece_aim.gd")
const Tables = preload("res://scripts/original_throw_tables.gd")
const Recipient = preload("res://scripts/original_recipient_ai.gd")
static var ROTATION: Array = OriginalBinary.table("original_thrower.gd:ROTATION")
var mode := "start"
var exit_position := Vector2i.ZERO
var target := Vector2i.ZERO
var desired_direction := 0
var requested_speed := 0
var quadrant := -1
var control_counter := 0
var timer := 0
var owner := false
var last_contact := false
var ball_status := 1
var ball_flag := -1
var controller_charge := 0
var animation := "normal"
var anchor := Vector2i(8,17)
var rotated := false
var controlled := true
var recipient := -1
var cooldown := 0
var sounds: Array = []
var receiver_requests: Array = []
var modal_requests: Array = []
var modal_parameters: Array = []

func tick_action(ball: OriginalBallMotion, movement: OriginalLocomotion, ball_direction: int, own_contact: bool, selection: Variant = null, ai_context: Dictionary = {}) -> void:
	last_contact = own_contact
	modal_requests.clear()
	sounds.clear()
	receiver_requests.clear()
	if mode == "start":
		target = Vector2i(-8 if exit_position.x<0 else 920,clampi(exit_position.y,32,1360))
		mode = "approach"
	if mode == "approach":
		var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
		var ball_xy := Vector2i(ball.position_fixed.x>>16,ball.position_fixed.y>>16)
		var state := Keeper.target_motion(position,target,ball_xy,{"speed":movement.speed_fixed>>16,"maximum":movement.maximum_speed,"requested_speed":requested_speed,"desired_direction":desired_direction,"quadrant":quadrant})
		requested_speed = int(state.requested_speed)
		desired_direction = int(state.desired_direction)
		quadrant = int(state.quadrant)
		if (movement.speed_fixed>>16)!=0 or requested_speed!=0: return
		last_contact = true
		owner = true
		control_counter = 1
		desired_direction = 2 if exit_position.x<456 else 6
		mode = "face"
	if mode == "face":
		if movement.direction!=desired_direction: return
		ball.gravity = 0
		ball_status = 1
		ball_flag = 1
		animation = "throw"
		movement.phase = 0
		requested_speed = 0
		timer = 5
		mode = "settle"
	if mode == "settle":
		timer = Motion.signed_word(timer-1)
		if timer>0: return
		timer = 75 if controlled else 50
		mode = "controlled_wait" if controlled else "ai_wait"
	if mode=="ai_wait":
		timer = Motion.signed_word(timer-1)
		if timer>0: return
		assert(ai_context.has("teammates") and ai_context.has("opponents"),"AI throw requires explicit cached roster inputs")
		var position := Vector2i(movement.fixed_position.x>>16,movement.fixed_position.y>>16)
		var own := Recipient.build(position,ai_context.teammates,0,97344,int(ai_context.self_index))
		var enemy := Recipient.build(position,ai_context.opponents,3600,97344)
		var order := Recipient.preference(position,Vector2i(456,int(ai_context.goal_y)))
		var choice := Recipient.throw_choice(own,enemy,order)
		if int(choice.rank)>=8:
			timer = 49 # $1c602 re-enters and decrements the 50-update wait immediately.
			return
		recipient = int(choice.player)
		desired_direction = int(choice.direction)
		movement.direction = desired_direction
		var target_actor: Dictionary = ai_context.teammates[recipient]
		var target_fixed: Vector2i = target_actor.position_fixed
		var speed := Motion.signed_word(int(target_actor.speed_fixed)>>16)
		var lead: Vector2i = target_fixed+OriginalLocomotion.VECTORS[int(target_actor.direction)]*Motion.signed_word(speed<<3)
		var distance := Vector2i((lead.x>>16)-position.x,(lead.y>>16)-position.y)
		var length := BallControl.original_sqrt(distance.length_squared())
		var strength := (mini(length,400)>>3)+70
		sounds.append([3,32-clampi((strength>>4)-3,0,7)])
		var passed := BallControl.pass_to(ball,movement.fixed_position,target_fixed,speed,int(target_actor.direction))
		assert(passed,"Original selection must supply a nonzero-distance recipient")
		cooldown = 10
		receiver_requests.append({"index":recipient,"cooldown":0,"receive_timer":100,"owner":int(target_actor.get("role",recipient))!=0})
		# $13fa0 skips the owner assignment for a keeper recipient; in that case
		# the thrower remains the stored owner until later original handling.
		if int(target_actor.get("role",recipient))!=0: owner = false
		movement.phase = 256
		var vx := Motion.signed_word(ball.velocity_fixed.x>>6)
		var vy := Motion.signed_word(ball.velocity_fixed.y>>6)
		length = Motion.signed_word(BallControl.original_sqrt(Motion.signed_long(vx*vx+vy*vy)))
		ball.vertical_velocity_fixed = Motion.signed_long((length<<4)-150000)
		requested_speed = int(float(length&0xffffffff)/28.0)&65535
		control_counter = 2
		mode = "animation_wait"
	if mode == "controlled_wait":
		timer = Motion.signed_word(timer-1)
		if timer>0: return
		controller_charge = 20000
		ball.gravity = 3460
		modal_parameters = [90,-10,200,175,5,30,-30,350,100] if exit_position.x<456 else [270,-10,200,355,185,30,-30,350,100]
		modal_requests.append(modal_parameters.duplicate())
		mode = "modal"
	if mode == "modal":
		if selection == null: return # Modal loop suspends match/actor updates.
		var impulse := Aim.impulse(selection.x,selection.y,selection.z)
		ball.velocity_fixed = impulse.velocity
		ball.vertical_velocity_fixed = int(impulse.vertical_velocity)
		ball.gravity = 0
		owner = false
		desired_direction = ball_direction # Source uses previously cached ball direction.
		mode = "throw_face"
	if mode == "throw_face":
		if movement.direction!=desired_direction: return
		var vx := Motion.signed_word(ball.velocity_fixed.x>>6)
		var vy := Motion.signed_word(ball.velocity_fixed.y>>6)
		var length := Motion.signed_word(BallControl.original_sqrt(Motion.signed_long(vx*vx+vy*vy)))
		requested_speed = int(float(length&0xffffffff)/28.0)&65535
		control_counter = 2
		mode = "animation_wait"
	if mode == "animation_wait":
		if movement.phase!=-1: return
		requested_speed = 0
		animation = "normal"
		movement.phase = 0
		ball.gravity = 3460
		ball_flag = -1
		last_contact = true
		mode = "contact_wait"
	if mode == "contact_wait" and not last_contact: mode = "normal_start"

func animate(ball: OriginalBallMotion, movement: OriginalLocomotion) -> void:
	if mode == "modal": return
	if animation == "normal":
		movement.tick_direction(desired_direction,requested_speed)
		anchor = Vector2i(8,17)
		if rotated:
			movement.pose = int(ROTATION[movement.direction]) if (movement.speed_fixed>>16)==0 else 8+int(ROTATION[movement.direction])*8+(movement.phase>>8)
		return
	# $1245e uses normal speed/turn arithmetic, then clears the speed HIGH word,
	# never translates the actor, and advances phase by requested throw speed.
	var phase := movement.phase
	var position := movement.fixed_position
	movement.tick_direction(desired_direction,requested_speed)
	movement.fixed_position = position
	movement.speed_fixed &= 65535
	var effective := 512
	if phase>=0:
		phase = Motion.signed_word(phase+requested_speed)
		if phase>=768: phase = -1
		else: effective = phase
	movement.phase = phase
	var direction: int = ROTATION[movement.direction] if rotated else movement.direction
	var index := direction*3+(effective>>8)
	movement.pose = 72+index
	anchor = Vector2i(int(Tables.ANCHORS[index][0]),int(Tables.ANCHORS[index][1]))
	if phase>=0:
		var offset := Vector2i(int(Tables.BALL_OFFSETS[index][0]),int(Tables.BALL_OFFSETS[index][1]))
		if rotated: offset = Vector2i(offset.y,offset.x)
		ball.position_fixed = Vector2i(Motion.signed_long(((position.x>>16)+offset.x)<<16)|(ball.position_fixed.x&65535),Motion.signed_long(((position.y>>16)+offset.y)<<16)|(ball.position_fixed.y&65535))
		ball.height_fixed = (24<<16)|(ball.height_fixed&65535)
