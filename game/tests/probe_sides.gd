extends SceneTree
## Prints which goal each side defends in the lab simulation.
func _init() -> void:
	var m: GoalSimulation = load("res://scripts/simulation.gd").new(true)
	print("opposing keeper at ", m.opposing_keeper.movement.position_pixels())
	print("human player 0 at ", m.players[0].position_pixels(), " controlled at ", m.movement.position_pixels())
	var ys := []
	for a in m.opponents.actors:
		ys.append(a.movement.position_pixels().y)
	print("opponent outfield y: ", ys)
	quit()
