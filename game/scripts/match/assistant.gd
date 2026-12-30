class_name Assistant
extends RefCounted
## v2 (owner, 22 Dec: "the assistant coach can advise on what tactics might help. For example West London Bees seemed to run through the
## centre of my defence, would there have been a better tactic to change to? If so agree and apply. Maybe before the game he
## recommends the best tactics too as he can look at the oppositions players and tactics"): his advice, a tactic
## (TacticList) and, at half time, substitutions. He goes by:
##  - where the other side has had the ball in your half (V2 heatmap's attacks), or before a match their tactic's shape;
##  - how each tactic did in 1,300 or so computer matches (MEASURED), and, for less, how many men it keeps near the ball there: counted
##    from the disks' own .tac files (cover());
##  - how your eleven suits each tactic's lines (BestLineup's fit);
##  - the score, or before a match which side is the stronger.
## The weights are v2's own. He is a help, not a promise: the best tactic was worth about an eighth of a goal a match, though 4-4-2,
## with the most men near the ball in the middle, let in the fewest (tests/tactics_probe.gd; NOTES.md, 22 Dec). Nothing here touches the simulation; advice() is {tactic, lines, subs}.

const NEAR := 220.0          # px from the ball
const COVER := 0.5
## Goals scored and let in a match by each tactic, against all four (tests/tactics_probe.gd, 22 Dec; each about 0.05 either way, v2's
## own about 0.06).
const MEASURED := {"4-2-4": [0.80, 0.85], "4-3-3": [0.71, 0.79], "4-4-2": [0.80, 0.67], "5-3-2": [0.72, 0.72],
	"5-3-2 SWEEPER": [0.84, 0.74], "4-4-2 WIDE": [0.90, 0.86], "4-2-4 WINGS": [0.83, 0.80]}
const TRUST := 5.0           # what a goal a match is worth beside a man's rating
const CHASE := 0.4           # for each forward when a goal or two behind (or much the stronger side)
const HOLD := 0.4            # for each defender when ahead (or much the weaker side)
const WORTH := 0.7           # better than the tactic you have by this, or he says keep it
const STRONGER := 4
const TIRED := 0.78          # energy under which he'd take a man off
const POOR := 5.5
const SUBS := 2              # the most he'd make at half time, the injured apart

static var _cover := {}


## Men near the ball in your own half while the other side has it: {centre, wings}, on average over the tactic's zones there.
static func cover(ti: int) -> Dictionary:
	if _cover.has(ti):
		return _cover[ti]
	var roles := TacticList.role_lists(ti)
	var n := [0.0, 0.0, 0.0]
	if roles.size() == 10:
		for col in 3:
			for row in [2, 3]:   # your own half: your goal is at y 1392 (22 Dec: this took the other half)
				var ball := Vector2(col * 304 + 152, row * 348 + 174)
				for role in range(1, 11):
					if Vector2(OriginalTactics.target(roles, role, col * 4 + row, 1, -1, true)).distance_to(ball) < NEAR:
						n[col] += 0.5
	_cover[ti] = {"centre": n[1], "wings": (n[0] + n[2]) / 2.0}
	return _cover[ti]


static func _count(ti: int, line: int) -> int:
	return int(TacticList.counts(ti)[line])


## How well these eleven suit a tactic: their ratings, less for anyone out of his line, a man on average.
static func suits(eleven: Array, ti: int) -> float:
	var lines := BestLineup.lines_of(ti)
	if lines.size() != 10 or eleven.size() < 11:
		return 0.0
	var t := TeamFile.Team.new()
	for p in eleven:
		t.players.append(p)
	return float(BestLineup._pick(t, lines).total) / 10.0


## centre: the share of their attacks through the middle, 0 to 1; push: over 0 more forwards, under 0 more defenders.
static func _best(eleven: Array, now: int, centre: float, push: float) -> int:
	var best := now
	var best_v := -INF
	for ti in TacticList.built_in() + ([now] if TacticList.is_mine(now) else []):
		var c := cover(ti)
		var goals: Array = MEASURED.get(TacticList.name_of(ti), [0.75, 0.75])
		var v := suits(eleven, ti) + TRUST * (float(goals[0]) * (1.0 + push) - float(goals[1]) * (1.0 - push)) + COVER * (centre * float(c.centre) + (1.0 - centre) * float(c.wings)) \
			+ maxf(push, 0.0) * CHASE * _count(ti, 2) + maxf(-push, 0.0) * HOLD * _count(ti, 0) + (WORTH if ti == now else 0.0)
		if v > best_v:
			best_v = v
			best = ti
	return best


## Why the new tactic: what it does better there, in the tactic's own figures.
static func _why(best: int, now: int, centre: float, push: float, eleven: Array) -> Array:
	var name := TacticList.name_of(best)
	if best == now:
		return ["KEEP %s: NOTHING ELSE SUITS THIS MATCH AND YOUR PLAYERS BETTER" % name]
	var out := ["CHANGE FROM %s TO %s" % [TacticList.name_of(now), name]]
	if TacticList.is_new(best):
		out.append(TacticList.says(best))
	var where := "centre" if centre >= 0.5 else "wings"
	var a: float = cover(best)[where]
	var b: float = cover(now)[where]
	if a > b:
		out.append("IT KEEPS ABOUT %s MEN NEAR THE BALL %s IN YOUR HALF, %s ABOUT %s" % [_n(a), "IN THE MIDDLE" if where == "centre" else "ON THE WINGS", TacticList.name_of(now), _n(b)])
	if push > 0.0 and _count(best, 2) > _count(now, 2):
		out.append("IT PUTS %d UP FRONT INSTEAD OF %d" % [_count(best, 2), _count(now, 2)])
	if push < 0.0 and _count(best, 0) > _count(now, 0):
		out.append("IT HAS %d AT THE BACK INSTEAD OF %d" % [_count(best, 0), _count(now, 0)])
	if suits(eleven, best) > suits(eleven, now) + 0.3:
		out.append("IT SUITS YOUR PLAYERS' POSITIONS BETTER")
	if push > 0.0 and float(MEASURED.get(name, [0.75, 0.75])[0]) > float(MEASURED.get(TacticList.name_of(now), [0.75, 0.75])[0]) + 0.02:
		out.append("IT SCORES A FEW MORE GOALS")
	if float(MEASURED.get(name, [0.75, 0.75])[1]) < float(MEASURED.get(TacticList.name_of(now), [0.75, 0.75])[1]) - 0.04:
		out.append("IT LETS IN FEWER GOALS OVER A SEASON")
	if out.size() == 1:
		out.append("IT SHOULD SUIT THIS MATCH A LITTLE BETTER")
	return out


static func _n(v: float) -> String:
	return "%d" % roundi(v) if is_equal_approx(v, roundf(v)) else "%.1f" % v


## Before a match: your team against theirs.
static func before(mine: TeamFile.Team, theirs: TeamFile.Team) -> Dictionary:
	var now := TacticList.valid(mine.default_tactic)
	var other := TacticList.valid(theirs.default_tactic)
	var wide := _count(other, 2) >= 3
	var centre := 0.4 if wide else 0.6
	var gap := PlayerRating.team_overall(theirs) - PlayerRating.team_overall(mine)
	var push := -1.0 if gap >= STRONGER else (1.0 if gap <= -STRONGER else 0.0)
	var xi: Array = mine.lineup()
	var best := _best(xi, now, centre, push)
	var lines := ["%s PLAY %s: EXPECT THEM %s" % [theirs.name.to_upper(), TacticList.name_of(other), "ON THE WINGS" if wide else "THROUGH THE MIDDLE"]]
	var star = null
	for p in theirs.lineup():
		if int(p.position) > 0 and (star == null or PlayerRating.of(p) > PlayerRating.of(star)):
			star = p
	if star != null:
		lines.append("WATCH %s, THEIR BEST AT %d OVERALL" % [String(star.name).to_upper(), PlayerRating.of(star)])
	if push < 0.0:
		lines.append("THEY ARE THE STRONGER SIDE, %d OVERALL TO YOUR %d" % [PlayerRating.team_overall(theirs), PlayerRating.team_overall(mine)])
	elif push > 0.0:
		lines.append("WE ARE THE STRONGER SIDE, %d OVERALL TO THEIR %d: GO AT THEM" % [PlayerRating.team_overall(mine), PlayerRating.team_overall(theirs)])
	return {"tactic": best, "now": now, "lines": lines + _why(best, now, centre, push, xi), "subs": []}


## At half time, for side `side` playing tactic `now`.
static func half_time(flow, side: int, now: int) -> Dictionary:
	var at: Array = flow.heat.attacks[1 - side]
	var all: float = at[0] + at[1] + at[2]
	var centre: float = at[1] / all if all > 0.0 else 0.5
	var diff: int = int(flow.score[side]) - int(flow.score[1 - side])
	# Behind by a goal or two, more up front; by more, stop the goals first; ahead, hold it.
	var push := 1.0 if diff in [-1, -2] else (-1.0 if diff != 0 else 0.0)
	var other := OriginalAssets.side_team(1 - side)
	var who: String = other.name.to_upper() if other else "THEY"
	var lines := []
	if all > 0.0:
		lines.append("%s'S ATTACKS: %d%% THROUGH THE MIDDLE, %d%% ON THE WINGS" % [who, roundi(centre * 100.0), 100 - roundi(centre * 100.0)])
	if diff <= -3:
		lines.append("%d BEHIND: STOP THE GOALS FIRST" % -diff)
	elif diff < 0:
		lines.append("%d BEHIND: WE NEED GOALS" % -diff)
	elif diff > 0:
		lines.append("%d AHEAD: LET'S HOLD IT" % diff)
	var xi: Array = flow.on_pitch[side]
	# Even wings and middle would be a third in the middle: more than half is a lot.
	var best := _best(xi, now, centre, push)
	return {"tactic": best, "now": now, "lines": lines + _why(best, now, centre, push, xi), "subs": subs(flow, side)}


## Who he'd bring on: [{slot, off, on, why}], the worst off first.
static func subs(flow, side: int) -> Array:
	if not flow.substitutions or flow.subs_left(side) == 0:
		return []
	var rated := {}
	for r in flow.player_ratings():
		if int(r.side) == side:
			rated[String(r.name)] = float(r.rating)
	var want := []
	for slot in range(1, mini(flow.on_pitch[side].size(), 11)):
		if flow.sent_off(side).has(slot):
			continue
		var p = flow.on_pitch[side][slot]
		var c: Dictionary = flow.condition(side, slot)
		var v: float = rated.get(String(p.name).to_upper(), 6.0)
		var need := (5.0 if c.injured else 0.0) + maxf(TIRED - float(c.energy), 0.0) * 10.0 + maxf(POOR - v, 0.0)
		if need > 0.0:
			want.append({"slot": slot, "off": p, "need": need, "hurt": c.injured,
				"left": PlayerRating.of(p) * (0.6 if c.injured else 0.5 + 0.5 * float(c.energy)),
				"why": "HE'S HURT" if c.injured else ("HE'S TIRED" if float(c.energy) < TIRED else "RATED %.1f SO FAR" % v)})
	want.sort_custom(func(a, b): return a.need > b.need or (a.need == b.need and a.slot < b.slot))
	var bench: Array = flow.bench(side).filter(func(q): return int(q.position) != 0)
	var out := []
	for w in want:
		if out.size() >= flow.subs_left(side) or (out.size() >= SUBS and not w.hurt):
			continue
		var on = null
		for q in bench:
			if int(q.position) == int(w.off.position) and float(PlayerRating.of(q)) > float(w.left) and (on == null or PlayerRating.of(q) > PlayerRating.of(on)):
				on = q
		if on == null:
			continue
		bench.erase(on)
		out.append({"slot": w.slot, "off": w.off, "on": on, "why": w.why})
	return out


## A tactic's roles handed out so that each man on the pitch stays in his own line where he can (a change during a match keeps
## the match slots, and a slot is a midfielder's in one tactic and a defender's in another). roles: ten lists of 152 [x, y];
## positions: slots 1 to 10's (TeamFile's D 1, M 2, F 3). Each role's targets with a team-mate on the ball go by whose role he has.
static func seated(roles: Array, ti: int, positions: Array) -> Array:
	return by_seats(roles, seats(ti, positions))


## Who has which role by that rule: slot (from 0) -> role (from 0).
static func seats(ti: int, positions: Array) -> Array:
	var lines := BestLineup.lines_of(ti)
	if lines.size() != 10 or positions.size() != 10:
		return range(10)
	var takes := []
	takes.resize(10)
	takes.fill(-1)
	var open := range(10)
	for gap in 3:            # his own line, then one away, then two; his own slot's role first
		for own in [true, false]:
			for slot in 10:
				if int(takes[slot]) >= 0:
					continue
				for r in open:
					if absi(int(positions[slot]) - 1 - int(lines[r])) == gap and (not own or r == slot):
						takes[slot] = r
						open.erase(r)
						break
	for slot in 10:
		if int(takes[slot]) < 0:
			takes[slot] = open.pop_front()
	return takes


static func by_seats(roles: Array, takes: Array) -> Array:
	if roles.size() != 10 or takes.size() != 10 or (roles[0] as Array).size() != TacticFile.POINTS:
		return roles
	var out := []
	for slot in 10:
		var from: Array = roles[takes[slot]]
		var pts := from.duplicate()
		for mate in 10:      # cells 24 to 143: a dozen for each role on the ball (OriginalTactics.target)
			for z in 12:
				pts[(mate + 2) * 12 + z] = from[(int(takes[mate]) + 2) * 12 + z]
		out.append(pts)
	return out
