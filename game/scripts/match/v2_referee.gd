extends RefCounted
## v2 referee on the pitch (owner's presentation list: "an on-pitch referee"). Not in the
## original, whose referee is only a name and his rules. Presentation only: he never touches the
## ball or the players and nothing here reaches the simulation; he runs on no random numbers.
## Option match/referee_on_pitch.
##
## He keeps up with play on the diagonal, as referees are taught: about 90 pixels from the ball,
## to its left and behind it as the play goes up the screen, to its right and ahead of it as it
## comes down, so he sees between the players and stays out of the way. He jogs to keep up,
## sprints when play gets away from him and stops when he's close enough. He is drawn with the
## player sheet in black (MatchView: "referee" sheet). Distances and speeds are v2's choices.

const FIELD := Vector2(912, 1392)
const OFFSET := Vector2(-64, 64)  # from the ball, on the diagonal
const NEAR := 26.0                # px from his spot: close enough, he stops
const JOG := 1.2                  # px an update
const SPRINT := 2.6
const ACCEL := 0.08

var at := Vector2(456 - 70, 696 + 40)
var speed := 0.0
var facing := 4                   # 0 up the screen, clockwise; 4 down
var step := 0
var hidden := false


## v2 (owner, 18 Dec: "the referee should hold up a red or yellow card"): the cards to show, one
## after another (a second yellow, then the red), each CARD_TICKS updates; he stands still, facing
## the player, with his arm up. 1 yellow, 2 red.
const CARD_TICKS := 90
var _cards: Array = []
var _card_left := 0
var _card_at := Vector2.ZERO


func book(red: bool, player: Vector2) -> void:
	_cards.append(2 if red else 1)
	_card_at = player
	if _cards.size() == 1:
		_card_left = CARD_TICKS


## The card he is holding up now: 0 none, 1 yellow, 2 red.
func card() -> int:
	return int(_cards[0]) if not _cards.is_empty() and not hidden else 0


## Puts him by the centre circle for a kick-off.
func reset() -> void:
	at = Vector2(456 - 70, 696 + 40)
	speed = 0.0
	facing = 1
	hidden = false


## Walking out at the head of the teams (MatchFlow.referee_walk): put where the line has him.
func lead(spot: Vector2, facing_dir: int, moving: bool) -> void:
	hidden = false
	at = spot
	facing = facing_dir
	speed = JOG if moving else 0.0
	if moving:
		step += 1


## One update: ball where the ball is (pixels), away true while the teams are off the pitch.
func tick(ball: Vector2, away: bool) -> void:
	hidden = away
	if away:
		_cards.clear()
		return
	if not _cards.is_empty():
		speed = 0.0
		var to_him := _card_at - at
		if to_him.length() > 1.0:
			facing = posmod(roundi(atan2(to_him.x, -to_him.y) / (PI / 4.0)), 8)
		_card_left -= 1
		if _card_left <= 0:
			_cards.pop_front()
			_card_left = CARD_TICKS
		return
	# His spot: on the diagonal from the ball, kept inside the pitch with a margin.
	var spot := (ball + OFFSET).clamp(Vector2(20, 120), FIELD - Vector2(20, 120))  # not in the goal area
	var to := spot - at
	var d := to.length()
	var want := 0.0
	if d > NEAR:
		want = SPRINT if d > 160.0 else JOG
	speed = move_toward(speed, want, ACCEL)
	if speed > 0.01 and d > 0.5:
		at += to / d * minf(speed, d)
		facing = posmod(roundi(atan2(to.x, -to.y) / (PI / 4.0)), 8)
		step += 1
	else:
		# Standing: he watches the ball.
		var look := ball - at
		if look.length() > 4.0:
			facing = posmod(roundi(atan2(look.x, -look.y) / (PI / 4.0)), 8)


## The sprite cell: running (8 + facing * 8 + frame) while moving, standing (facing) when not.
func cell() -> int:
	if speed < 0.2:
		return facing
	var rate := 3 if speed > 2.0 else 5
	return 8 + facing * 8 + (step / rate) % 8
