class_name OriginalFormation
extends RefCounted
## Ordinary formation $14352-$1440c, excluding set-piece target selection.
const Motion = preload("res://scripts/original_ball_motion.gd")

static func word_bearing(player: Vector2i, target: Vector2i) -> Dictionary:
	# $1387a/$14218 preserve WORD overflow, important for the high-ball stop
	# path's inherited D2/D3 words. Ordinary pitch coordinates do not overflow.
	var x := Motion.signed_word(target.x-player.x)
	var y := Motion.signed_word(target.y-player.y)
	var left := x < 0
	var up := y < 0
	if left: x = Motion.signed_word(-x)
	if up: y = Motion.signed_word(-y)
	var quadrant: int
	if not left: quadrant = (0 if y >= x else 1) if up else (2 if y <= x else 3)
	else: quadrant = (7 if y >= x else 6) if up else (5 if y <= x else 4)
	var twice_y := Motion.signed_word(y<<1)
	var direction: int
	if twice_y < x: direction = 6 if left else 2
	elif Motion.signed_word(x<<2) < twice_y: direction = 0 if up else 4
	else: direction = (7 if left else 1) if up else (5 if left else 3)
	return {"direction":direction,"quadrant":quadrant}

static func ordinary(player: Vector2i, destination: Vector2i, ball: Vector2i, height: int, own_last_contact: bool, initial: Dictionary, entry_words: Vector2i) -> Dictionary:
	var result := initial.duplicate()
	var target := destination
	var stop := Motion.signed_word(height>>16) > 48 and own_last_contact
	if stop:
		# $13674-$13688 supplies D2=dx², D3=dx²+dy² at normal entry.
		# This branch reaches steering without loading the tactical target.
		target = entry_words
	else:
		var dx := Motion.signed_word(target.x-player.x)
		var dy := Motion.signed_word(target.y-player.y)
		var distance := dx*dx+dy*dy
		stop = distance < 64
		if not stop:
			result.moved_count = Motion.signed_word(int(result.moved_count)+1)
			var braking := (int(initial.speed)*int(initial.speed))>>3
			braking += braking>>6
			result.requested_speed = 10 if distance < braking else int(initial.maximum)
	if stop:
		result.requested_speed = 0
		if int(initial.speed) == 0:
			if int(initial.tested_index) == int(initial.player_index):
				result.desired_direction = int(word_bearing(player,ball).direction)
			return result
	var bearing := word_bearing(player,target)
	if ((int(result.desired_direction)-int(bearing.direction)+1)&7) > 2 or int(result.quadrant) != int(bearing.quadrant):
		result.desired_direction = int(bearing.direction)
		result.quadrant = int(bearing.quadrant)
	return result
