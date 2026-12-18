extends RefCounted
## v2 free kicks at goal (andre, 18 Dec: "free kicks need to be better, we should be able to aim and
## play with the colour bar and power and the shot is fast, plus you can curve it. Better players can
## shoot faster and have a better chance of scoring"). Option match/free_kick_aim "target" (the
## default); "dots" is the original's aim, angle, loft and power (OriginalModalAim).
##
## The stick puts a mark in the goal, fire held fills the bar and letting go shoots. In the green the
## ball goes where it was aimed, fast; short of it (white) it is slow and the keeper has time; past it
## (red) it flies high and wide. The stick curls it after the kick (OriginalAftertouch's spin).
## The taker's shooting skill (0-100) sets the pace, the green's width, how far the ball strays from
## the mark, how much it dips to clear the wall and still come down under the bar, and how late the
## keeper sees it. All figures are v2's, none the original's. Same inputs and random words, same
## kick: nothing here is drawn or timed by the screen.

const CENTRE := 456
const AIM_WIDE := 80          # px either side of the goal's middle (the posts are 42-44): room to aim outside and curl in
const AIM_LOW := 2
const AIM_HIGH := 34          # the bar is 28 up
const FILL := 50              # updates for a full bar (a second)
const TAP := 5                # a press shorter than this is not a kick
const GREEN := 720            # the green's middle, in thousandths of the bar
const CLEAR := 27             # px: over a wall man (he meets a ball up to 22, and it is falling as it passes him)
const NEAR := 330             # px: from further out, or a tight angle, it starts on the original's aim (a cross)

var skill := 60
var x := CENTRE * 16          # the mark, in sixteenths of a pixel
var height := 14 * 16
var held := 0                 # updates fire has been held, 0 when it isn't
var done := false
var _pace := 0                # the mark's speed
var _armed := false           # fire has been seen up since the aim began


static func suits(spot: Vector2, goal_y: int) -> bool:
	var dy := absf(spot.y - goal_y)
	return spot.distance_to(Vector2(CENTRE, goal_y)) <= NEAR and absf(spot.x - CENTRE) <= dy * 1.2


## One update: direction 0-7 or -1; 2 is world +x and 0 is higher (MatchView turns the stick).
func step(direction: int, fire: bool) -> void:
	if fire and _armed:
		held = mini(held + 1, FILL)
		return
	if not fire:
		_armed = true
		if held >= TAP:
			done = true
			return
		held = 0
	if direction < 0:
		_pace = 0
		return
	_pace = mini(_pace + 2, 32)
	if direction in [1, 2, 3]: x += 8 + _pace
	if direction in [5, 6, 7]: x -= 8 + _pace
	if direction in [7, 0, 1]: height += 4 + _pace / 4
	if direction in [3, 4, 5]: height -= 4 + _pace / 4
	x = clampi(x, (CENTRE - AIM_WIDE) * 16, (CENTRE + AIM_WIDE) * 16)
	height = clampi(height, AIM_LOW * 16, AIM_HIGH * 16)


## How full the bar is, 0-1000.
func power() -> int:
	return held * 1000 / FILL


## Half the green's width, in thousandths of the bar.
func green_half() -> int:
	return 30 + skill * 70 / 100


## -1 (an empty bar) ... 0 (in the green) ... 1 (a full bar).
func error(p: int) -> float:
	var w := green_half()
	if p < GREEN - w:
		return -float(GREEN - w - p) / float(GREEN - w)
	if p > GREEN + w:
		return float(p - GREEN - w) / float(1000 - GREEN - w)
	return 0.0


## White (short) ... green ... red (too hard), for the bar and the dots.
func colour(p: int) -> Color:
	var e := error(p)
	var green := Color(0.35, 1.0, 0.35)
	return green.lerp(Color.WHITE, minf(-e * 1.5, 1.0)) if e < 0.0 else green.lerp(Color(1.0, 0.2, 0.15), minf(e * 2.5 + (0.35 if e > 0.0 else 0.0), 1.0))


## The furthest a kick in the green strays from the mark, px.
func spread() -> float:
	return lerpf(20.0, 6.5, skill / 100.0)


## The pace in the green, px an update (the original's hardest free kick is about 8.4).
func top_pace() -> float:
	return 7.6 + 3.4 * skill / 100.0


## The kick: {velocity, vertical, dip, ticks}, for `ball` at rest, aimed at goal line goal_y, over
## the men of `wall` (world px) who stand in its way. random null: the aim itself, nothing astray.
func kick(ball: OriginalBallMotion, goal_y: int, wall: Array, p: int, random) -> Dictionary:
	var e := error(p)
	var to := Vector2(x / 16.0, float(goal_y))
	var up := height / 16.0
	if random != null:
		var stray := spread() * (1.0 + 0.5 * maxf(-e, 0.0) + 2.0 * maxf(e, 0.0))
		to.x += (int(random.next_word()) % 201 - 100) / 100.0 * stray
		up += (int(random.next_word()) % 201 - 100) / 100.0 * stray * 0.35
	up = maxf(up + maxf(e, 0.0) * 34.0, 1.0)
	var pace := top_pace() * (1.0 + 0.45 * minf(e, 0.0) + 0.06 * maxf(e, 0.0))
	var from := Vector2(ball.position_fixed) / 65536.0
	var line := to - from
	var far := line.length()
	var way := line / far
	# Flown once with the ball's own drag (3/512 an update, OriginalBallMotion): its height after n
	# updates is rise x a - fall x b, rise and fall (gravity and dip together) to be found.
	var men := []
	for m in wall:
		var rel: Vector2 = Vector2(m) - from
		var along := rel.dot(way)
		if along > 30.0 and along < far - 40.0 and absf(rel.x * way.y - rel.y * way.x) < 14.0:
			men.append(along)
	var keep := 1.0 - 3.0 / 512.0
	var v := pace
	var gone := 0.0
	var ua := 1.0
	var ub := 0.0
	var a := 0.0
	var b := 0.0
	var ticks := 0
	var over := []
	while gone < far and ticks < 200:
		v *= keep
		ua *= keep
		ub = (ub + 1.0) * keep
		a += ua
		b += ub
		gone += v
		ticks += 1
		for i in range(men.size() - 1, -1, -1):
			if gone >= men[i]:
				over.append([a, b])
				men.remove_at(i)
	# The least fall that clears every man and still comes down to the mark.
	var gravity := ball.gravity / 65536.0
	var fall := gravity
	for m in over:
		var share: float = m[0] / a
		var room: float = b * share - m[1]
		if room > 0.0:
			fall = maxf(fall, (CLEAR - up * share) / room)
	var most := lerpf(3000.0, 15000.0, skill / 100.0) / 65536.0
	fall = minf(fall, gravity + most)
	var rise := (up + fall * b) / a
	return {"velocity": Vector2i((way * pace * 65536.0).round()), "vertical": roundi(rise * 65536.0),
		"dip": roundi((fall - gravity) * 65536.0), "ticks": ticks}


## Dots along the flight as aimed (a steady kick in the green, or the bar's power while it fills).
func preview(ball: OriginalBallMotion, goal_y: int, wall: Array) -> Array:
	var k := kick(ball, goal_y, wall, power() if held >= TAP else GREEN, null)
	var b := OriginalBallMotion.new()
	for key in ["position_fixed", "height_fixed", "gravity", "bounce_multiplier", "friction_shift"]:
		b.set(key, ball.get(key))
	b.velocity_fixed = k.velocity
	b.vertical_velocity_fixed = k.vertical
	var points := []
	for i in int(k.ticks):
		b.vertical_velocity_fixed -= int(k.dip)
		b.tick()
		if i % 4 == 3:
			points.append({"position": b.position_fixed, "height": b.height_fixed})
	return points


## The computer's free kicks at goal (andre, 18 Dec, "yes" to the computer shooting too): the same kick
## by the same rules, so only its aim and its eye for the bar are its own. v2's figures.
const COMPUTER_SLIP := Vector2(700.0, 650.0)   # thousandths the bar is misjudged by at most, shooting 0 and 100

## Whether it shoots from `spot`: always near the box, less often further out, the better the sooner.
static func computer_shoots(spot: Vector2, goal_y: int, shooting: int, random) -> bool:
	if not suits(spot, goal_y):
		return false
	var far := spot.distance_to(Vector2(CENTRE, goal_y))
	var chance := clampi(roundi(100.0 - (far - 250.0) * 1.1) + shooting - 60, 10, 100)
	return int(random.next_word()) % 100 < chance


## Its mark (anywhere in the goal, more often the side away from the keeper at keeper_x), curl (one
## kick in three) and bar; tuned to score about 7, 17 and 21 in 100 at shooting 50, 70 and 90:
## {power, curl (the stick, -1 for none)}.
func computer(ball: OriginalBallMotion, goal_y: int, wall: Array, keeper_x: float, random) -> Dictionary:
	var side := -1 if keeper_x > CENTRE else 1
	if int(random.next_word()) % 100 < 50:
		side = -side
	var want := CENTRE + side * (int(random.next_word()) % 38)
	height = (5 + int(random.next_word()) % 18) * 16
	x = want * 16
	var bend: int = [2, 6, -1, -1, -1, -1][int(random.next_word()) % 6]
	if bend >= 0:   # aimed off by as much as the curl brings it back
		var flown := _curled_x(ball, goal_y, wall, bend)
		x = clampi(x + roundi((want - flown) * 16.0), (CENTRE - AIM_WIDE) * 16, (CENTRE + AIM_WIDE) * 16)
	var slip := lerpf(COMPUTER_SLIP.x, COMPUTER_SLIP.y, skill / 100.0)
	var eye := (int(random.next_word()) % 101 + int(random.next_word()) % 101 - 100) / 100.0
	return {"power": clampi(GREEN + roundi(eye * slip), 300, 1000), "curl": bend}


## Where a kick at the mark crosses the goal line with the stick held to `bend` all the way.
func _curled_x(ball: OriginalBallMotion, goal_y: int, wall: Array, bend: int) -> float:
	var k := kick(ball, goal_y, wall, GREEN, null)
	var b := OriginalBallMotion.new()
	for key in ["position_fixed", "height_fixed", "gravity", "bounce_multiplier", "friction_shift"]:
		b.set(key, ball.get(key))
	b.velocity_fixed = k.velocity
	b.vertical_velocity_fixed = k.vertical
	var touch := OriginalAftertouch.new()
	touch.begin(0 if goal_y < ball.position_fixed.y >> 16 else 4)
	touch.curl_only = true
	touch.boost = curl()
	touch.remaining = 35
	for i in int(k.ticks):
		touch.tick(b, bend)
		b.tick()
	return b.position_fixed.x / 65536.0


## The keeper's reach for this kick, squared px: he sees a good taker's late, a soft one early.
func keeper_reach(p: int) -> int:
	var r := lerpf(17.0, 10.5, skill / 100.0)
	r = lerpf(r, 18.0, minf(absf(minf(error(p), 0.0)) * 1.5, 1.0))
	return roundi(r * r)


## The curl's strength (OriginalAftertouch.boost).
func curl() -> float:
	return 1.4 + 1.0 * skill / 100.0
