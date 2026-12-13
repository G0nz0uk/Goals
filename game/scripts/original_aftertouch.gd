class_name OriginalAftertouch
extends RefCounted
## SR $9e4a-$9ee2, original tables at $250d2 and $250f2.
const Motion = preload("res://scripts/original_ball_motion.gd")
const LATERAL := [0,15,15,15,0,-15,-15,-15]
const LIFT := [-5500,-5500,0,5500,5500,5500,0,-5500]
static var ROTATION: Array = OriginalBinary.table("original_aftertouch.gd:ROTATION")
# For raw overhead indices, caller must supply current SR RAM words.
# The 68000 shifts a WORD then sign-extends it; it does not mask to eight ways.
var runtime_vector_reader: Callable
var remaining := 0
var cutoff := 0
var shot_direction := 0
var last_lift := 0
var last_bend := 0
## v2 (andre, 13 Dec: "bending and dipping the ball needs to be easier too on a free kick"): the
## stick's lift and bend times boost, and with boost above 1 a change of direction late on still
## counts (the original stops the effect instead). 1 is the original; MatchFlow sets it for a
## direct free kick (option free_kick_aftertouch) and it goes back to 1 when the touch ends.
var boost := 1.0

func begin(direction: int) -> void:
	boost = 1.0
	remaining = 25
	cutoff = 0
	shot_direction = direction & 7

func tick(ball: OriginalBallMotion, joystick_direction: int) -> void:
	if remaining <= cutoff:
		boost = 1.0
		return
	remaining -= 1
	if joystick_direction < 0:
		last_lift = 0
		last_bend = 0
		return
	var relative := (joystick_direction-shot_direction) & 7
	var lift: int = LIFT[relative]
	if remaining >= 15 or boost > 1.0:
		last_lift = lift
	elif lift != last_lift:
		lift = 0
	if boost != 1.0:
		lift = roundi(lift * boost)
	ball.vertical_velocity_fixed = Motion.signed_long(ball.vertical_velocity_fixed + Motion.signed_word((lift*remaining) >> 4))
	var bend: int = LATERAL[relative]
	if remaining >= 15 or boost > 1.0:
		last_bend = bend
	elif bend != last_bend:
		bend = 0
	if boost != 1.0:
		bend = roundi(bend * boost)
	var vector: Vector2i
	if shot_direction>=0 and shot_direction<8:
		vector = ROTATION[shot_direction]
	else:
		assert(runtime_vector_reader.is_valid(),"Raw overhead aftertouch requires verified runtime RAM lookup")
		vector = runtime_vector_reader.call(0x250f2+Motion.signed_word(shot_direction<<2))
	var dx := (Motion.signed_word(vector.x*remaining)*bend) >> 4
	var dy := (Motion.signed_word(vector.y*remaining)*bend) >> 4
	ball.velocity_fixed = Vector2i(Motion.signed_long(ball.velocity_fixed.x+dx),Motion.signed_long(ball.velocity_fixed.y+dy))
