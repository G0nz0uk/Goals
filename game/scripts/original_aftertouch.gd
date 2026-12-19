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
## v2 (owner, 13 Dec: "bending and dipping the ball needs to be easier too on a free kick"): the
## stick's lift and bend times boost, and with boost above 1 a change of direction late on still
## counts (the original stops the effect instead). 1 is the original; MatchFlow sets it for a
## direct free kick (option free_kick_aftertouch) and it goes back to 1 when the touch ends.
var boost := 1.0
## v2 (owner, 18 Dec), free kicks aimed at a mark in the goal (scripts/match/v2_free_kick.gd): the
## stick only curls the ball (no lift), and the kick's own topspin pulls it down by `dip` an update
## for dip_ticks updates. 0 and false are the original.
var curl_only := false
var dip := 0
var dip_ticks := 0
## v2 (owner, 14 Dec, after watching the recordings: "bending the ball needs to be realistic, not
## crazy bending/curving"): with boost above 1 the bend is spin, not the original's push. The
## original pushes the ball sideways hardest straight after the kick, fading to nothing (times the
## updates left), which doubled throws it sideways. Spin turns the ball's path a little each
## update, the same all through the touch, so it curves in an even arc: SPIN x boost / 4096 of a
## radian an update, with the stick square to the ball's way (diagonals 3/4 of it). A free kick
## (boost 2, 35 updates) turns at most about 23 degrees, a shot with match/shot_bend (2.5 for 25
## updates) about 21. In whole numbers, so it plays the same on every machine (LAN, replays).
## The lift (dip) stays the original's, times at most LIFT_MAX. v2's figures.
const SPIN := 24
const LIFT_MAX := 2.0
const SPIN_SHARE := [0, 3, 4, 3, 0, -3, -4, -3]   # quarters, by the stick's eighth from the ball's way

func begin(direction: int) -> void:
	boost = 1.0
	curl_only = false
	dip_ticks = 0
	remaining = 25
	cutoff = 0
	shot_direction = direction & 7

func tick(ball: OriginalBallMotion, joystick_direction: int) -> void:
	if dip_ticks > 0:
		dip_ticks -= 1
		ball.vertical_velocity_fixed = Motion.signed_long(ball.vertical_velocity_fixed - dip)
	if remaining <= cutoff:
		boost = 1.0
		curl_only = false
		return
	remaining -= 1
	if joystick_direction < 0:
		last_lift = 0
		last_bend = 0
		return
	var relative := (joystick_direction-shot_direction) & 7
	var lift: int = 0 if curl_only else LIFT[relative]
	if remaining >= 15 or boost > 1.0:
		last_lift = lift
	elif lift != last_lift:
		lift = 0
	if boost != 1.0:
		lift = roundi(lift * minf(boost, LIFT_MAX))
	ball.vertical_velocity_fixed = Motion.signed_long(ball.vertical_velocity_fixed + Motion.signed_word((lift*remaining) >> 4))
	if boost > 1.0:
		_spin(ball, relative)
		return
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


## v2 spin (see SPIN): the ball's path turned by a small angle, right for the stick to the right
## of its way. A first-order turn in whole numbers (its speed grows by under 0.01% an update).
func _spin(ball: OriginalBallMotion, relative: int) -> void:
	var k := roundi(SPIN * boost) * int(SPIN_SHARE[relative]) / 4   # /4096 of a radian
	if k == 0:
		return
	var v := ball.velocity_fixed
	ball.velocity_fixed = Vector2i(v.x - ((v.y * k) >> 12), v.y + ((v.x * k) >> 12))
