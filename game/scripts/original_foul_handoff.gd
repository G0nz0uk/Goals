class_name OriginalFoulHandoff
extends RefCounted
## Transfer the accepted aerial-foul request and explicit live match state.
## The match owner must supply state absent from the research roster.

static func make_event(roster: RefCounted, random: OriginalShooting, request: Dictionary, state: Dictionary) -> OriginalFoulEvent:
	for key in ["fouler","victim","direction","position","callback"]: assert(request.has(key),"Foul request missing %s" % key)
	for key in ["clock_value","elapsed_counter","owners","fouls","pressure","points","denominator","multipliers","yellow_cards","dismissals","victim_resilience","victim_maximum_speed","victim_team_field_66","aerial_skill","minor_injuries","serious_injuries"]:
		assert(state.has(key),"Live foul state missing %s" % key)
	var fouler := int(request.fouler)
	var victim := int(request.victim)
	assert(fouler>=0 and fouler<22 and victim>=0 and victim<22 and fouler/11!=victim/11)
	assert(int(request.callback)==0x1854e and request.position is Vector2i)
	assert(roster.ball!=null and random!=null and state.owners is Array and state.owners.size()==2 and state.multipliers is Array and state.multipliers.size()==3)
	var event := OriginalFoulEvent.new()
	event.ball = roster.ball
	event.random = random
	event.clock_value = int(state.clock_value)
	event.elapsed_counter = int(state.elapsed_counter)
	event.team_states = roster.team_states
	event.owners = [int(state.owners[0])>=0,int(state.owners[1])>=0]
	event.victim_side = int(roster.team_sides[victim/11])
	event.fouler_x = roster.rows[fouler].movement.fixed_position.x>>16
	event.foul_position = request.position
	event.victim_resilience = int(state.victim_resilience)
	event.aerial_skill = int(state.aerial_skill)
	event.victim_maximum_speed = int(state.victim_maximum_speed)
	event.victim_team_field_66 = int(state.victim_team_field_66)
	event.yellow_cards = int(state.yellow_cards)
	event.dismissals = int(state.dismissals)
	event.minor_injuries = int(state.minor_injuries)
	event.serious_injuries = int(state.serious_injuries)
	event.discipline = {"fouls":int(state.fouls),"pressure":int(state.pressure),"points":int(state.points),"direction":int(request.direction),"denominator":int(state.denominator),"multipliers":state.multipliers.duplicate()}
	return event
