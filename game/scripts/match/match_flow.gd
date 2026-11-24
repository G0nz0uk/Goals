class_name MatchFlow
extends RefCounted
## v2 match flow around v1's simulation.
##
## Original parts:
##  - clock: v1's OriginalMatchClock kernel ($17f00, verified against the CPU), started like
##    the original: elapsed = period length, deadline 0 ($150f6, $1537a).
##  - period lengths: the match-length table in master.dex (SPS $2811c / SR $2658c):
##    3000, 9000, 15000, 30000, 60000 updates per half = the menu's 2*1 ... 2*20 minutes.
##  - goals: OriginalBallBoundaries status 3 (top goal) / 4 (bottom goal), via the
##    simulation's v2 goal-frame hook. The human side attacks the top goal (opposing keeper
##    starts at y 6).
##  - sound requests: the clock's end-of-period whistle [3, 8]; goal [2, 0] and [3, 1] as
##    OriginalGoalEvent requests them.
## Simplified until v1 integrates the original sequences: after a goal or at half time the
## positions reset (no kick-off routine, no change of ends); full time stops the match.

const DURATIONS := 0x2811c       # 5 x u32, updates per half
const SPEEDS := 0x2811c + 20     # 5 x u16, match speed option (150 200 250 300 320)
const LENGTH_NAMES := ["2*1", "2*3", "2*5", "2*10", "2*20"]  # menu text (text.eng, Options)
const HOLD := 150                # v2: 3 s pause for messages

var duration := 15000
var half := 1
var clock := {}
var score := [0, 0]
var message := ""
var finished := false
var sounds: Array = []
var goals: Array = []            # [{side, half, elapsed}]
var _hold := 0
var _then := ""


static func durations() -> Array:
	return OriginalBinary.values(DURATIONS, "s32", 5)


static func speeds() -> Array:
	return OriginalBinary.values(SPEEDS, "u16", 5)


func _init(length_option := 2) -> void:
	var d := durations()
	duration = int(d[clampi(length_option, 0, 4)]) if d.size() == 5 else 15000
	_start_period()


func _start_period() -> void:
	clock = {"sound_timer": 0, "sound_channel": 0, "sound_sample": 0, "update_counter": 0,
		"clock_enabled": 1, "elapsed_counter": duration, "deadline": 0}


## Call once per simulation tick, before model.tick(). Returns false while the match is
## paused (messages, full time), when the simulation must not advance.
func before_tick(model: GoalSimulation) -> bool:
	sounds.clear()
	if finished:
		return false
	if _hold > 0:
		_hold -= 1
		if _hold == 0:
			_resume(model)
		return false
	clock = OriginalMatchClock.step(clock)
	sounds.append_array(clock.sounds)
	if clock.end_period:
		if half == 1:
			_pause("HALF TIME", "second_half")
		else:
			message = "FULL TIME"
			finished = true
		return false
	return true


## Call after model.tick(): scores goals reported by the goal-frame hook.
func after_tick(model: GoalSimulation) -> void:
	sounds.append_array(model.v2_sounds)
	model.v2_sounds.clear()
	if "goal" in model.v2_events:
		var side := 0 if int(model.v2_boundary.status) == 3 else 1
		score[side] += 1
		goals.append({"side": side, "half": half, "elapsed": duration - int(clock.elapsed_counter)})
		sounds.append([2, 0])
		sounds.append([3, 1])
		_pause("GOAL!", "restart")
	model.v2_events.clear()


func _pause(text: String, then: String) -> void:
	message = text
	_hold = HOLD
	_then = then


func _resume(model: GoalSimulation) -> void:
	message = ""
	if _then == "second_half":
		half = 2
		_start_period()
	model.reset()
	model.v2_boundary = {"status": 0, "exit_position": Vector2i.ZERO, "hit_timer": 0}
	model.v2_keeper = OriginalKeeperActor.new(1)


## Match minute for display (v2 presentation: the half's updates scaled to 45 minutes).
func minute() -> int:
	var done := duration - int(clock.get("elapsed_counter", duration))
	return clampi(done * 45 / maxi(duration, 1), 0, 45) + (45 if half == 2 else 0)
