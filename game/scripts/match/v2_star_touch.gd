extends RefCounted
## v2: how the best players keep the ball (option match/star_control; not in the original). Grades (GoalSimulation.star_grade):
## 0 under 85 (the original's touch), 1 from 85, 2 from 87, 3 from 90. For both people playing; the computer's men have the original's.
## Owner, 13 Dec: "the ball is kept very close to the player so you can turn with it much easier"; 22 Dec: "keep the ball very close
## to them so you can dribble much better". Until then a star knocked it on and ran until it was back within a few px of him, and
## past 11 px he no longer touched it at all. Now he touches it at every stride, towards a spot just ahead of his feet, and has a
## little more reach. v2's figures, measured by tests/star_touch_probe.gd.
const Movement = preload("res://scripts/original_locomotion.gd")
const BallControl = preload("res://scripts/original_ball_control.gd")

const FASTER := [2, 4, 5, 6]                       # the ball's speed: his own and a 2 to the nth of it
const PULL := [0x800, 0x1800, 0x1c00, 0x2000]      # how firmly it's drawn to the spot
const SPOT := [16, 10, 9, 8]                       # how far ahead the spot is, in sixteenths of the original's
const REACH := [121, 196, 225, 256]                # how near the ball must be, px squared


## Within this many steps of 45 degrees either side of where he faces he turns with the ball.
static func turn(grade: int) -> int:
	return 3 if grade >= 3 else 2


static func turns(grade: int, facing: int, direction: int) -> bool:
	return ((direction - facing + turn(grade)) & 7) < 2 * turn(grade) + 1


static func touch(ball: OriginalBallMotion, player: Vector2i, speed: int, direction: int, grade: int) -> void:
	var way: Vector2i = Movement.VECTORS[direction & 7]
	@warning_ignore("integer_division")
	var spot: Vector2i = way * int(SPOT[grade]) / 16
	ball.velocity_fixed = BallControl.control_velocity(ball.position_fixed, player, spot, 0, PULL[grade]) + way * (speed + (speed >> int(FASTER[grade])))
	if (ball.height_fixed >> 16) < 5:
		ball.vertical_velocity_fixed = 80 * mini(speed + 150, 350)
