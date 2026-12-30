class_name OriginalFoulEvent
extends "res://scripts/original_foul_preamble.gd"
## $1854e-$189e8 through the penalty/free-kick entry boundary.
## Injury/substitution and player protest/send-off callbacks are explicit requests.
const Referee = preload("res://scripts/original_referee.gd")
const Motion = preload("res://scripts/original_ball_motion.gd")
var ball: OriginalBallMotion
var random: OriginalShooting
var discipline: Dictionary
var victim_side := 0
var victim_resilience := 150
var aerial_skill := 50
var fouler_x := 456
var foul_position := Vector2i.ZERO
var yellow_cards := 0
var dismissals := 0
var team_reset := false
var fouler_action := "unchanged"
var fouler_animation_normal := false
var restart := ""
var next_mode := ""
var victim_maximum_speed := 235
var minor_injuries := 0
var serious_injuries := 0
var injury_scale := 1       # v2 (MatchFlow.injury_scale): one in this many of the injuries drawn happens
var force_injury := false   # v2 tests (--test-injury): the injury check always hurts him
var victim_team_field_66 := 0 # Raw substitution-related gate; external choice follows.

func _wait(count: int, after: String) -> void:
	# The source calls its delay helper immediately upon pushing the wait.
	timer = count-1
	next_mode = after
	mode = "wait" if timer > 0 else after

func _victim_focus() -> void:
	focus_victim = true
	_wait(100,"injury_check")

func _stand() -> void:
	fouler_animation_normal = true
	fouler_action = "formation"
	_victim_focus()

func _judge() -> void:
	ball.position_fixed = Vector2i((Motion.signed_word(foul_position.x)<<16)|(ball.position_fixed.x&65535),(Motion.signed_word(foul_position.y)<<16)|(ball.position_fixed.y&65535))
	ball.height_fixed = (16<<16)|(ball.height_fixed&65535)
	ball.wind_fixed = Vector2i.ZERO
	ball.velocity_fixed = Vector2i.ZERO
	ball.vertical_velocity_fixed = 0
	discipline = Referee.discipline(discipline,random)
	match int(discipline.result):
		1: _wait(100,"stand")
		2:
			yellow_cards = Motion.signed_word(yellow_cards+1)
			_wait(100,"stand")
		3:
			if dismissals < 4:
				dismissals = Motion.signed_word(dismissals+1)
				fouler_action = "send_off"
				mode = "send_off"
				_send_off()
			else: _stand()
		_: _stand()

func _send_off() -> void:
	if Motion.signed_word(fouler_x) <= 0: _wait(50,"victim_focus")

func _finish_restart() -> void:
	victim_control = 0
	restart = "penalty" if Referee.penalty(foul_position,victim_side) else "free_kick"
	mode = "restart"

func _injury() -> void:
	# $1880a: consume this extra draw only after the injury decision succeeds.
	if random.next_word()%100 < 50 and Motion.signed_word(victim_resilience) >= 30:
		victim_maximum_speed = maxi(Motion.signed_word(victim_maximum_speed-40),150)
		victim_resilience = maxi(Motion.signed_word(victim_resilience-40),0)
		minor_injuries = Motion.signed_word(minor_injuries+1)
	else:
		victim_maximum_speed = 140
		serious_injuries = Motion.signed_word(serious_injuries+1)
		if Motion.signed_word(victim_team_field_66) > 0:
			mode = "injury_pending"
			return
	_finish_restart()

func step() -> void:
	if mode in ["start","first_wait","first_return","second_wait","second_return"]:
		super.step()
		if mode == "reset_teams":
			team_reset = true
			owners[victim_side] = true
			fouler_action = "protest"
			focus_victim = false
			_wait(100,"judge")
		return
	if mode == "wait":
		timer -= 1
		if timer <= 0: mode = next_mode
		return
	if mode == "judge": _judge()
	elif mode == "stand": _stand()
	elif mode == "send_off": _send_off()
	elif mode == "victim_focus": _victim_focus()
	elif mode == "injury_check":
		var injured := Referee.injury(int(discipline.direction),aerial_skill,victim_resilience,int(discipline.denominator),random)
		if injured and injury_scale > 1:
			# The generator's next word is the last one doubled and a bit, so it follows from the draw just made: mixed (23 Dec).
			random.next_word()
			injured = posmod(hash([random.random_words, foul_position]), injury_scale) == 0
		if (injured or force_injury) and dismissals < 4:
			_injury()
			return
		_finish_restart()
