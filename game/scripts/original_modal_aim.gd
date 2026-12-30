extends RefCounted
## $1e3a8-$1e604 modal aiming state. Drawing and VBL polling are external.
const Aim = preload("res://scripts/original_set_piece_aim.gd")
var state: Dictionary = {}
var complete := false

func begin(parameters: Array) -> void:
	assert(parameters.size()==9)
	state = {"yaw":int(parameters[0]),"elevation":int(parameters[1]),"power":int(parameters[2]),"yaw_max":int(parameters[3]),"yaw_min":int(parameters[4]),"elevation_max":int(parameters[5]),"elevation_min":int(parameters[6]),"power_max":int(parameters[7]),"power_min":int(parameters[8]),"acceleration":16,"latch":0,"pending_key":0}
	complete = false

func step(direction: int, fire: bool, held_ticks: int) -> void:
	# $1e414-$1e420: a short press then release accepts; a long hold permits
	# loft adjustment and needs a later short press to accept.
	if not fire and held_ticks<24:
		complete = true
		return
	state = Aim.adjust(state,direction,fire)

func selection() -> Vector3i:
	return Vector3i(int(state.yaw),int(state.elevation),int(state.power))

func preview(ball: OriginalBallMotion) -> Array:
	# Original modal preview marks four samples, eight ball updates apart.
	var projected := preload("res://scripts/original_ball_motion.gd").new()
	for key in ["position_fixed","height_fixed","gravity","bounce_multiplier","friction_shift","wind_fixed"]: projected.set(key,ball.get(key))
	var impulse := Aim.impulse(int(state.yaw),int(state.elevation),int(state.power))
	projected.velocity_fixed = impulse.velocity
	projected.vertical_velocity_fixed = int(impulse.vertical_velocity)
	var points: Array = []
	for mark in range(4):
		for update in range(8): projected.tick()
		points.append({"position":projected.position_fixed,"height":projected.height_fixed})
	return points
