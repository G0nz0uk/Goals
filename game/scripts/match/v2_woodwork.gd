class_name V2Woodwork
extends RefCounted
## v2 option match/more_woodwork (the owner agreed, 26 Dec: "hitting the crossbar ... tipping the ball onto the bar and the ball comes
## back out ... onto the post and out for a corner ... hits the underside of the bar and down onto the line and back into play").
## Not in the original. With it on:
##  - a keeper's tip (option keeper_tips) goes onto the bar or a post more often, the bar's back out into play, and some of the post's
##    out for a corner (OriginalKeeperActor._try_catch; the aim is found by trying the flight against the original's own frame);
##  - a shot that would just clear the bar often dips onto it, and a few going in just under it rise onto it (dip);
##  - a shot that hits the bar sometimes comes straight down by the line and back into play (drop).
## The rolls are hashes of the update and the ball, so no random number of the match's is drawn, and both computers in a LAN match
## agree. All the figures are v2's.
static var on := false
const OVER_BAR := 45        # % of high tips over the bar; the rest onto it (OriginalKeeperActor.TIP_OVER_BAR without the option)
const ON_POST := 55         # % of low tips onto the post (TIP_ON_POST without it),
const POST_OUT := 30        # % of low tips, of those, that go out off it for a corner
const NEAR := 16            # px over the bar's top (36) that a shot can be and still dip onto it,
const NEAR_CHANCE := 85     # % of them that do
const UNDER := 24           # and one going in this high or more (20 touched more goals), under the bar (28),
const UNDER_CHANCE := 12    # % of them: few shots are only just too high, so without these the bar was hardly hit
const DIP_TO := 34
const CLOSE := 60          # px from the line, where it is decided
const SHOT_SPEED := 4.0     # px an update: slower balls (lobs, crosses) are left alone
const DROP_CHANCE := 50     # % of shots onto the bar that come down by the line
const DROP_OUT := 49152     # 16.16 px an update back up the pitch: 0.75 (under 0.5 the frame would count it as going in),
const DROP_DOWN := -131072  # and 2.0 down


static func roll(ball: OriginalBallMotion, frame: int, salt: int) -> int:
	return posmod(hash([frame, salt, ball.position_fixed.x, ball.position_fixed.y, ball.height_fixed]), 100)


static func _fast(velocity: Vector2i) -> bool:
	return (Vector2(velocity) / 65536.0).length() >= SHOT_SPEED


## A shot on its way to the goal and CLOSE to the line.
static func close(ball: OriginalBallMotion, state: Dictionary) -> bool:
	var y := ball.position_fixed.y >> 16
	var up := ball.velocity_fixed.y < 0
	var far := y if up else 1391 - y
	return on and int(state.get("status", 0)) == 0 and far >= 0 and far <= CLOSE and ball.velocity_fixed.y != 0 and _fast(ball.velocity_fixed)


## One that would just clear the bar dips onto it, and now and then one going in just under it rises onto it (open play only: a free kick
## or penalty put under the bar is the taker's own aim). Looked at once a shot (GoalSimulation._v2_goal_frame), so the change is spread
## over the rest of its flight.
static func dip(ball: OriginalBallMotion, frame: int, open_play := true) -> bool:
	var line := 0.0 if ball.velocity_fixed.y < 0 else 1391.0
	var height := OriginalKeeperActor._height_at_line(ball, ball.velocity_fixed, ball.vertical_velocity_fixed, line)
	var updates := absf((line - ball.position_fixed.y / 65536.0) / (ball.velocity_fixed.y / 65536.0))
	var x := ball.position_fixed.x / 65536.0 + ball.velocity_fixed.x / 65536.0 * updates
	if x < 414 or x > 498:
		return false
	var chance := NEAR_CHANCE if height > 36 and height <= 36 + NEAR else (UNDER_CHANCE if open_play and height >= UNDER and height < 28 else 0)
	if roll(ball, frame, 1) >= chance:
		return false
	ball.vertical_velocity_fixed = OriginalKeeperActor._lift(ball, ball.velocity_fixed, line, DIP_TO)
	return true


## After the frame's own step: a shot that has just hit the bar.
static func drop(ball: OriginalBallMotion, velocity: Vector2i, state: Dictionary, frame: int) -> bool:
	if not on or not (39 in state.sounds or 41 in state.sounds) or not _fast(velocity) or roll(ball, frame, 2) >= DROP_CHANCE:
		return false
	var top := (ball.position_fixed.y >> 16) < 696
	ball.velocity_fixed = Vector2i(ball.velocity_fixed.x / 4, DROP_OUT if top else -DROP_OUT)
	ball.vertical_velocity_fixed = DROP_DOWN
	state.status = 0
	for e in ["goal", "end_line"]:
		state.events.erase(e)
	if not "rebound" in state.events:
		state.events.append("rebound")
	state.events.append("bar_drop")
	return true


## What becomes of a ball sent at the frame: "in" (a goal), "out", "back" (into play off the woodwork) or "" (none in time, or it
## went by without touching). The flight and the frame are the original's own.
static func outcome(ball: OriginalBallMotion, velocity: Vector2i, lift: int) -> String:
	var b := OriginalBallMotion.new()
	b.position_fixed = ball.position_fixed
	b.height_fixed = ball.height_fixed
	b.velocity_fixed = velocity
	b.vertical_velocity_fixed = lift
	b.gravity = ball.gravity if ball.gravity != 0 else 0x0d84
	b.bounce_multiplier = ball.bounce_multiplier
	b.friction_shift = ball.friction_shift
	var state := {"status": 0, "exit_position": Vector2i.ZERO, "hit_timer": 0}
	var hit := false
	for t in 200:
		var p := b.position_fixed
		var v := b.velocity_fixed
		b.tick()
		state = OriginalBallBoundaries.step(b, p, v, state)
		hit = hit or not state.sounds.is_empty()
		if int(state.status) != 0:
			return ("in" if int(state.status) >= 3 else "out") if hit else ""
		if hit and int(state.hit_timer) == 0:
			return "back"
	return ""
