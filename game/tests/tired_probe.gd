extends SceneTree
# Probe (13 Dec): stronger tiring with tired effects on: injuries from tiredness, the computer's
# substitutions, goals; against tired effects off.
var _n := 0
func _process(_d: float) -> bool:
	_n += 1
	if _n < 3: return false
	for on in [false, true]:
		MatchRunner.tired_effects = on
		var goals := 0
		var hurt := 0
		var subs := 0
		var fouls := 0
		var cards := 0
		var low := 0.0
		for i in 6:
			var r := MatchRunner.play(300 + i, 0, 0, [0, 0], MatchFlow.TIRING_STRONGER)
			goals += int(r.score[0]) + int(r.score[1])
			hurt += (r.injuries as Array).size()
			subs += (r.subs as Array).size()
			fouls += int(r.fouls[0]) + int(r.fouls[1])
			cards += int(r.cards)
			for side in 2:
				for e in r.energy[side]:
					low = minf(low if low > 0 else 9.0, float(e))
			print("  seed %d: %d-%d  injuries %s  subs %s" % [300 + i, r.score[0], r.score[1], r.injuries, r.subs])
		print("tired effects %s: goals %d, injuries %d, subs %d, fouls %d, cards %d, lowest energy at the end %.2f" % [on, goals, hurt, subs, fouls, cards, low])
	return true
