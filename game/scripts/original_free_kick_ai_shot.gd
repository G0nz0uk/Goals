class_name OriginalFreeKickAIShot
extends RefCounted
## Bounded SR $1cf86-$1cfde: AI recipient choice, facing and pass.
const Recipients = preload("res://scripts/original_recipient_ai.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")

var mode := "choose"
var retry_timer := 0
var desired_direction := 0
var requested_speed := 0
var quadrant := 0
var selected_index := -1
var rank := 8
var owner_index := -1
var counter := 0
var passer_cooldown := 1000
var recipient_timer := 0
var recipient_cooldown := 0

func step(ball: OriginalBallMotion, movement: OriginalLocomotion, teammates: Array, opponents: Array, goal_y: int, self_index: int = -1) -> bool:
	if mode == "retry":
		retry_timer -= 1
		if retry_timer > 0: return false
		mode = "choose"
	if mode == "choose":
		var player := Vector2i(movement.fixed_position.x >> 16, movement.fixed_position.y >> 16)
		var own: Dictionary = Recipients.build(player, teammates, 0, 207936, self_index)
		var enemy: Dictionary = Recipients.build(player, opponents, 11664, 207936)
		var order: Array = Recipients.preference(player, Vector2i(456, goal_y))
		var choice: Dictionary = Recipients.throw_choice(own, enemy, order)
		selected_index = int(choice.player)
		rank = int(choice.rank)
		if selected_index < 0:
			mode = "retry"
			retry_timer = 24 # $1cf72 sets 25, then immediately enters $1cf7e.
			return false
		desired_direction = int(choice.direction)
		mode = "turn"
	assert(mode == "turn")
	if movement.direction != desired_direction: return false
	var recipient: Dictionary = teammates[selected_index]
	# The pass is made outside the assert: release builds leave asserts out (8 Dec: in the game
	# the computer's free kicks were never kicked, and the taker ran on with the ball).
	var kicked := BallControl.pass_to(ball, movement.fixed_position, recipient.position_fixed, int(recipient.speed_fixed) >> 16, int(recipient.direction))
	assert(kicked)
	owner_index = selected_index
	recipient_timer = 100
	recipient_cooldown = 0
	passer_cooldown = 10
	movement.phase = 256
	counter = 1
	mode = "done"
	return true

func animate(movement: OriginalLocomotion) -> void:
	movement.tick_direction(desired_direction, requested_speed)

func recovery_callback(last_contact_is_taker: bool) -> int:
	assert(mode in ["done", "normal_pending"])
	if not last_contact_is_taker: mode = "normal_pending"
	return 0x23704 if mode == "normal_pending" else 0x1cfec



