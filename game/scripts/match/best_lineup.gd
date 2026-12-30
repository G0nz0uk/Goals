class_name BestLineup
extends RefCounted
## v2 (owner, 13 Dec: "why are the best players not in the starting 11 for most teams?" and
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

## 18 Dec (owner: "Kanna who is a defender is a number 10 and playing as a forward"): out of line
## counts for more (was 6 and 14), so a natural defender plays unless he is far weaker.
const OUT_ONE := 10
const OUT_TWO := 30

static var _lines := {}     # tactic index -> [line of slot 1..10 (0 D, 1 M, 2 F)]


## The line (0 D, 1 M, 2 F) of each outfield slot (shirts 2-11) in tactic ti; [] without the
## disks' tactic file.
static func lines_of(ti: int) -> Array:
	ti = TacticList.base_of(ti)   # the player's own: as the one it was made from
	if _lines.has(ti):
		return _lines[ti]
	if TacticList.is_new(ti):   # v2's own: the base tactic's, but for the men moved to another line
		var own := lines_of(int(TacticList.EXTRA[ti - 4].base)).duplicate()
		var moved: Dictionary = TacticList.MOVED.get(ti, {})
		for k in moved:
			if own.size() == 10:
				own[int(k)] = int(moved[k])
		_lines[ti] = own
		return own
	var roles := TacticList.roles(ti)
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


## v2 (owner, 18 Dec: "G, D, M, F in order and low numbers are defenders like 2,3,4,5, middle number
## are midfield ... 9,10,11 are forwards"): the number shown for a starter. The original's shirts
## are the .tac files' slots, where 4 is a midfielder in 4-4-2; the slots can't move (the match
## plays by them), so the number shown is the slot's place in the tactic: defenders from 2 up, then
## midfielders, then forwards to 11, each line from the right to the left. Option
## match/position_numbers (off: the shirts as the team file has them). Team files aren't changed.
static var _numbers := {}
static func number_of(shirt: int, ti: int) -> int:
	if shirt < 2 or shirt > 11 or not Settings.get_value("match", "position_numbers"):
		return shirt
	ti = TacticList.base_of(ti)
	if not _numbers.has(ti):
		var lines := lines_of(ti)
		var by := {}
		if lines.size() == 10:
			var roles := TacticList.roles(ti)
			var slots := range(10)
			var x := func(r: int) -> float:
				var total := 0.0
				for p in roles[r]:
					total += p.x
				return total
			slots.sort_custom(func(a, b): return int(lines[a]) < int(lines[b]) or (int(lines[a]) == int(lines[b]) and x.call(a) > x.call(b)))
			for k in 10:
				by[int(slots[k]) + 2] = k + 2
		_numbers[ti] = by
	return int(_numbers[ti].get(shirt, shirt))


static func number(p: TeamFile.Player, team: TeamFile.Team) -> int:
	return number_of(p.shirt, team.get_meta("numbers_from", team.default_tactic)) if team != null else p.shirt


## During a match the numbers stay those of the kick-off, whatever tactic is chosen (the owner, 29 Dec: "players number should never
## change it seems they change if I change tactics").
static func keep_numbers(team: TeamFile.Team, keep: bool) -> void:
	if team != null and keep:
		team.set_meta("numbers_from", TacticList.base_of(team.default_tactic))
	elif team != null and team.has_meta("numbers_from"):
		team.remove_meta("numbers_from")


## Players with a shirt in the order shown: the eleven by number_of, then the bench as it is.
static func by_number(team: TeamFile.Team) -> Array:
	var out := team.players.filter(func(p): return p.shirt > 0)
	out.sort_custom(func(a, b): return number(a, team) < number(b, team))
	return out


## The same eleven put into the places of the team's tactic that suit them (a copy's shirts are
## changed): after another tactic is chosen, where each shirt may be in another line (18 Dec: that
## is how a defender ended up front). The keeper and the bench stay.
static func reseat(team: TeamFile.Team) -> void:
	var lines := lines_of(TacticList.valid(team.default_tactic))
	var xi := team.players.filter(func(p): return p.shirt >= 2 and p.shirt <= 11)
	if lines.size() != 10 or xi.size() != 10:
		return
	# Everyone in his line already: nothing to do.
	if xi.all(func(p): return line_of(p) == int(lines[p.shirt - 2])):
		return
	var open := range(2, 12)
	var left := xi.duplicate()
	var seats := {}
	var rated := {}
	for p in xi:
		rated[p] = PlayerRating.of(p)
	while not left.is_empty():
		var best := -INF
		var who: TeamFile.Player = null
		var where := -1
		for p in left:
			for shirt in open:
				var gap := absi(line_of(p) - int(lines[shirt - 2])) if line_of(p) >= 0 else 3
				# Own line first, then his own shirt, then the better player.
				var score := -1000.0 * gap * gap + (200.0 if p.shirt == shirt else 0.0) + float(rated[p])
				if score > best:
					best = score
					who = p
					where = shirt
		seats[who] = where
		left.erase(who)
		open.erase(where)
	for p in seats:
		p.shirt = int(seats[p])


## Players who can't play (why: NAME -> reason) taken out of the eleven, each for the best player
## of his position on the bench who can (else the best of the rest); they change places. They
## get no shirt, so they aren't among the match's substitutes either.
static func leave_out(team: TeamFile.Team, why: Dictionary) -> void:
	if team == null or why.is_empty():
		return
	for p in team.players:
		if not why.has(p.name.to_upper()):
			continue
		if p.shirt >= 1 and p.shirt <= 11:
			var best: TeamFile.Player = null
			for q in team.players:
				if (q.shirt >= 1 and q.shirt <= 11) or why.has(q.name.to_upper()):
					continue
				if best == null or _cover(q, p) > _cover(best, p):
					best = q
			if best != null:
				var shirt := best.shirt
				var role := best.role
				best.shirt = p.shirt
				best.role = p.role
				p.shirt = shirt
				p.role = role
		if p.shirt >= 12:
			p.shirt = 0
	# The bench numbered from 12 again, in the same order.
	var bench := team.players.filter(func(q): return q.shirt >= 12)
	bench.sort_custom(func(a, b): return a.shirt < b.shirt)
	for k in bench.size():
		bench[k].shirt = 12 + k


static func _cover(q: TeamFile.Player, p: TeamFile.Player) -> int:
	return PlayerRating.of(q) + (100 if q.position == p.position else 0) - (200 if (q.position == 0) != (p.position == 0) else 0)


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
