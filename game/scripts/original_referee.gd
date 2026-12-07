class_name OriginalReferee
extends RefCounted
## $180aa foul-notice gate. Set-piece callbacks and match restart remain separate.
const Motion = preload("res://scripts/original_ball_motion.gd")
static var FOUL_WEIGHTS: Array = OriginalBinary.table("original_referee.gd:FOUL_WEIGHTS") # A5-$2da8, signed bytes.
static var INJURY_WEIGHTS: Array = OriginalBinary.table("original_referee.gd:INJURY_WEIGHTS") # A5-$2da0.

static func notice_foul(busy: int, threshold: int, random: OriginalShooting) -> Dictionary:
	# A busy referee submits no sound and consumes no RNG.
	if Motion.signed_word(busy) != 0:
		return {"accepted":false,"busy":Motion.signed_word(busy),"callback":0}
	var accepted := random.next_word()%100 < Motion.signed_word(threshold)
	return {"accepted":accepted,"busy":1 if accepted else 0,"callback":0x1854e if accepted else 0}

static func discipline(initial: Dictionary, random: OriginalShooting) -> Dictionary:
	# $18af4: three conditional draws; preserve signed low-word products.
	var state := initial.duplicate()
	assert(int(state.denominator) > 0 and int(state.denominator) <= 65535)
	state.fouls = Motion.signed_word(int(state.fouls)+1)
	state.pressure = Motion.signed_word(int(state.pressure)+FOUL_WEIGHTS[int(state.direction)&7])
	state.result = 0
	for index in range(3):
		# v2 (owner, 7 Dec: too many cards): optional larger denominators, one per draw (MatchFlow.card_scale).
		var denominators: Array = state.get("card_denominators", [state.denominator, state.denominator, state.denominator])
		var sample := Motion.signed_word(random.next_word()%int(denominators[index]))
		var threshold := Motion.signed_word((int(state.pressure)&65535)*(int(state.multipliers[index])&65535))
		if sample < threshold:
			state.points = Motion.signed_word(int(state.points)+3-index)
			state.pressure = 0
			state.result = 3 if int(state.points) > 2 else 2 if int(state.points) == 2 else 1
			break
	return state

static func injury(direction: int, aerial_skill: int, resilience: int, denominator: int, random: OriginalShooting) -> bool:
	# $18bae: chance gate first; the second divisor uses unsigned DIVU.
	assert(denominator > 0 and denominator <= 65535)
	if Motion.signed_word(random.next_word()%denominator) >= 100: return false
	var divisor: int = (650-INJURY_WEIGHTS[direction&7]*(aerial_skill&65535))&65535
	assert(divisor != 0,"Original injury DIVU would divide by zero")
	return Motion.signed_word(random.next_word()%divisor) < Motion.signed_word(150-resilience)

static func penalty(foul_position: Vector2i, victim_side: int) -> bool:
	# $18a0a: retain original inclusive X edges and asymmetric Y comparisons.
	var x := Motion.signed_word(foul_position.x)
	var y := Motion.signed_word(foul_position.y)
	if y >= 216 and y < 1176: return false
	if x < 192 or x > 720: return false
	return y > 696 if Motion.signed_word(victim_side) == 0 else y <= 696
