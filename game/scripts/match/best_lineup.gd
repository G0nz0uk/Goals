class_name BestLineup
extends RefCounted
## v2 (andre, 13 Dec: "why are the best players not in the starting 11 for most teams?" and
## "man city only plays with 1 forward which is haaland, so change those tactics"): a team's
## eleven and tactic chosen from its squad, in place of the team file's order (the original plays
## shirts 1-11 as the file has them, in the file's tactic). Option match/best_eleven.
##
## For each of the original's four tactics (TeamFile.TACTICS, from the disks' .tac files) the
## slots (the .tac file's ten roles, shirts 2-11) are sorted into defenders, midfielders and
## forwards by how deep each role's targets lie on average (the side's own goal at high y), with the tactic's name giving how many of each. The best
## keeper goes in goal; the outfield places are filled greedily, best fit first, a player out of
## his position counting OUT_ONE less a line away (D in midfield, M up front) and OUT_TWO less two
## away (D up front). The tactic with the best total is used (the team's own on a tie). Starters
## already in a slot of their line keep their shirt; the bench is ordered by rating. v2's rule.

const OUT_ONE := 6
const OUT_TWO := 14

static var _lines := {}     # tactic index -> [line of slot 1..10 (0 D, 1 M, 2 F)]


## The line (0 D, 1 M, 2 F) of each outfield slot (shirts 2-11) in tactic ti; [] without the
## disks' tactic file.
static func lines_of(ti: int) -> Array:
	if _lines.has(ti):
		return _lines[ti]
	var roles := TacticFile.decode(OriginalBinary.file(TeamFile.TACTICS[ti] + ".tac"))
	var out := []
	if roles.size() >= 10:   # one role per outfield shirt, 2-11 (TacticFile.ROLES)
		var depth := []
		for r in 10:
			depth.append([_mean_y(roles[r]), r])
		# The side's own goal is at the high y end: the deepest roles are the defenders.
		depth.sort_custom(func(a, b): return a[0] > b[0])
		var counts := (TeamFile.TACTICS[ti] as String).split("-")
		var d := int(counts[0])
		var m := int(counts[1])
		out.resize(10)
		for k in depth.size():
			out[int(depth[k][1])] = 0 if k < d else (1 if k < d + m else 2)
	_lines[ti] = out
	return out


static func _mean_y(pts: PackedVector2Array) -> float:
	var total := 0.0
	for p in pts:
		total += p.y
	return total / maxf(pts.size(), 1)


## The player's line: 0 D, 1 M, 2 F (keepers -1).
static func line_of(p: TeamFile.Player) -> int:
	return clampi(p.position, 0, 3) - 1   # TeamFile: 0 G, 1 D, 2 M, 3 F


static func fit(p: TeamFile.Player, line: int) -> int:
	var own := line_of(p)
	var r := PlayerRating.of(p)
	if own < 0:
		return r - 40
	var gap := absi(own - line)
	return r - (0 if gap == 0 else (OUT_ONE if gap == 1 else OUT_TWO))


## Chooses team's eleven and tactic (changes the team: use a copy). False when it can't (no
## tactic files, fewer than 11 players).
static func apply(team: TeamFile.Team) -> bool:
	if team == null or team.players.size() < 11:
		return false
	var best_total := -INF
	var best_pick := {}
	var best_ti := -1
	for ti in TeamFile.TACTICS.size():
		var lines := lines_of(ti)
		if lines.size() != 10:
			return false
		var pick := _pick(team, lines)
		var total := int(pick.total) + (1 if ti == team.default_tactic else 0)
		if total > best_total:
			best_total = total
			best_pick = pick
			best_ti = ti
	if best_ti < 0:
		return false
	var by_shirt: Dictionary = best_pick.slots   # shirt -> player
	var starters := {}
	for shirt in by_shirt:
		starters[by_shirt[shirt]] = true
	var bench := team.players.filter(func(p): return not starters.has(p))
	bench.sort_custom(func(a, b): return PlayerRating.of(a) > PlayerRating.of(b))
	for shirt in by_shirt:
		(by_shirt[shirt] as TeamFile.Player).shirt = int(shirt)
	for k in bench.size():
		(bench[k] as TeamFile.Player).shirt = 12 + k
	team.default_tactic = best_ti
	return true


## The best eleven for one tactic: {slots: {shirt: player}, total}.
static func _pick(team: TeamFile.Team, lines: Array) -> Dictionary:
	var slots := {}
	var used := {}
	var total := 0
	# The keeper: the best keeper, else whoever fits best.
	var keeper: TeamFile.Player = null
	for p in team.players:
		if p.position == 0 and (keeper == null or PlayerRating.of(p) > PlayerRating.of(keeper)):
			keeper = p
	if keeper == null:
		keeper = team.players[0]
	slots[1] = keeper
	used[keeper] = true
	total += PlayerRating.of(keeper)
	# Starters already in a slot of their own line keep it if they'd be chosen anyway: first
	# the greedy choice of who plays, then their shirts.
	var open := {}   # shirt -> line
	for k in 10:
		open[k + 2] = int(lines[k])
	while not open.is_empty():
		var best := -INF
		var who: TeamFile.Player = null
		var where := -1
		for p in team.players:
			if used.has(p):
				continue
			for shirt in open:
				var v := fit(p, int(open[shirt]))
				# Prefer his own shirt on a tie (keeps the file's order where it is right).
				var score := float(v) + (0.5 if p.shirt == int(shirt) else 0.0)
				if score > best:
					best = score
					who = p
					where = int(shirt)
		if who == null:
			break
		# His line's slot he already wears, if it's open.
		if open.has(who.shirt) and int(open[who.shirt]) == int(open[where]):
			where = who.shirt
		slots[where] = who
		used[who] = true
		total += fit(who, int(open[where]))
		open.erase(where)
	return {"slots": slots, "total": total}
