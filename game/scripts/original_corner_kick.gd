extends RefCounted
## $1cc22-$1cdd4 corner aiming configuration and AI plan.
## Human modal input/rendering, actor run-up and shot execution are external.

static func human_parameters(position: Vector2i) -> Array:
	# Parameters in original callee stack order after controller pointer.
	var upper := position.y<696
	if position.x<456:
		return [107,16,460,170,90,45,0,550,100] if upper else [73,16,460,90,10,45,0,550,100]
	return [253,16,460,270,190,45,0,550,100] if upper else [-73,16,460,-10,-90,45,0,550,100]

static func automatic_plan(position: Vector2i, random: OriginalShooting) -> Dictionary:
	var power := random.next_word()%80
	power += random.next_word()%80+380
	var angle := 107 if position.y<696 else 73
	if position.x>=456: angle = 253 if position.y<696 else -73
	var spread := random.next_word()%17
	spread += random.next_word()%17-17
	angle += spread
	var loft := random.next_word()%16
	loft += random.next_word()%16+1
	return {"angle":angle,"loft":loft,"power":power}
