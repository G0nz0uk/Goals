extends RefCounted
## $1abe8-$1ac5c acquisition/controller handover, before owner callback body.
const Motion = preload("res://scripts/original_ball_motion.gd")

static func apply(players: Array, index: int, team: int, state: Dictionary, receiving: bool = false) -> void:
	var actor: Dictionary = players[index]
	if not receiving:
		state.owners[team] = index
		state.owners[1-team] = -1
		state.last_contact = index
		state.last_team = team
	if bool(state.controller_present[team]):
		var previous := int(state.controlled[team])
		if previous>=0: players[previous].controlled = false
		state.controlled[team] = index
		actor.controlled = true
	actor.flags_byte = int(actor.flags_byte)&254
	if not receiving and bool(actor.controlled):
		state.controllers[team].held_ticks = 20000
		state.controllers[team].remembered_direction = -1
	state.speed_cap = Motion.signed_word(int(actor.maximum))
