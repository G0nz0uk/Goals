extends RefCounted
## v2 option match/bicycle_button, off by default (29 Dec, the owner: "can we have a option to have the bicycle kick as a
## button too? y maybe"). Not in the original, where the stick reversed under a high ball is the only way (V2Slide, $1a6f2);
## that still works. The kick itself is the original's own ($1b73e, OriginalOverheadAction): its reach, heights, shot and
## get-up. The button chooses the moment and the way he faces:
##  - Pressed up to WAIT updates early. He jumps once the ball, played out on a copy, will be at a height he can kick it, near
##    enough, EARLIEST to LATEST updates on. If it never will be, he does nothing: no jump at a ball he can't reach.
##  - The kick goes the way the stick points, or towards the goal with the stick let go.
##  - He is carried up to REACH px towards the ball as he jumps.
## WAIT, REACH, STEP and LATEST are v2's own figures. Player 1 against the computer only.

const WAIT := 25
const EARLIEST := 6     # the original's strike starts with its second picture, 6 updates in
const LATEST := 18
const REACH := 28.0
const STEP := 3.0       # px an update, about his running speed
const LOW := 12         # the original's heights for the strike
const HIGH := 32
const GOAL := Vector2i(456, 0)

var on := false
var asked := false           # pressed since the last update (MatchView)
var started := 0             # kicks begun with the button (tests)
var _wait := 0
var _carry := Vector2i.ZERO  # 16.16 px an update, for _carry_for more updates
var _carry_for := 0


## Once an update, whatever he is doing: a press is kept for WAIT updates.
func press() -> void:
	if asked and on:
		_wait = WAIT
	elif _wait > 0:
		_wait -= 1
	asked = false


func clear() -> void:
	asked = false
	_wait = 0
	_carry_for = 0


## True when he should jump now; he is then turned, and `carry` moves him to the ball.
func jump(sim, joy: int) -> bool:
	if not on or _wait <= 0 or sim.opposition_keeper_holds() or sim.v2_keeper.holds_ball():
		return false
	var me: OriginalLocomotion = sim.movement
	var aim := joy if joy >= 0 else OriginalBallControl.direction_sector(GOAL - Vector2i(me.fixed_position.x >> 16, me.fixed_position.y >> 16))
	var facing := (aim + 4) & 7
	# He goes on the way he was running only if that is about the way he will face.
	var speed: int = me.speed_fixed if ((facing - me.direction + 1) & 7) < 3 else 0
	var at := Vector2(me.fixed_position) / 65536.0
	var run := speed
	var ball := OriginalBallMotion.new()
	for p in ["position_fixed", "velocity_fixed", "height_fixed", "vertical_velocity_fixed", "gravity", "bounce_multiplier", "friction_shift", "wind_fixed"]:
		ball.set(p, sim.ball_motion.get(p))
	for t in range(1, LATEST + 1):
		run -= run >> 4
		at += Vector2(OriginalLocomotion.VECTORS[facing] * (run >> 16)) / 65536.0
		ball.tick()
		var height := ball.height_fixed >> 16
		if t < EARLIEST or t < int(sim.contact_cooldown) or height < LOW or height > HIGH:
			continue
		var gap := Vector2(ball.position_fixed) / 65536.0 - at
		if gap.length() > minf(REACH, STEP * t):
			continue
		me.speed_fixed = speed
		me.direction = facing
		_carry = Vector2i((gap / float(t) * 65536.0).round())
		_carry_for = t
		_wait = 0
		started += 1
		return true
	return false


## Each update of his kick: a little nearer the ball, until he strikes it.
func carry(me: OriginalLocomotion, struck: bool) -> void:
	if struck:
		_carry_for = 0
	if _carry_for > 0:
		_carry_for -= 1
		me.fixed_position += _carry
