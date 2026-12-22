class_name TacticList
extends RefCounted
## Every tactic a team can play: the original's four (TeamFile.TACTICS, the disks' .tac files) and v2's own after them (owner, 22 Dec:
## "are there any new tactics you can create ... more defensive or attacking, i wanted an extra player moved into the center of defense
## like a sweeper ... or one where the wingers are out wider or further up").
## v2's are worked out while the game runs from the player's own .tac files: some of the ten roles moved, for each of the twelve
## places the ball can be and each man who can have it (OriginalTactics.target). The numbers below are v2's.
## A tactic is its place in the list everywhere (Team.default_tactic; saves, LAN set-ups): only ever add at the end.
## Tried and left out (22 Dec, tests/tactics_probe.gd): 5-4-1 twice (0.89 and 0.92 let in, worse than any of the original's), 4-3-3 with
## its forwards on the wings (0.63 scored) and 3-4-3 twice (no more goals than 4-4-2, more let in).
## Option match/new_tactics: off, only the original's are offered. A team already set to one still plays it (LAN: both computers
## must agree whatever their options). Computer teams keep to the original's four (BestLineup.apply).
##
## In a .tac file your own goal is at y 1392 and the other's at 0; x 0 is the left of the side attacking the top.

const DEEP := 1392
const EXTRA := [
	{"name": "5-3-2 SWEEPER", "short": "SWEEPER", "base": 2, "says": "A MIDFIELDER DROPS BEHIND THE BACK FOUR, IN THE MIDDLE"},
	{"name": "4-4-2 WIDE", "short": "442 WIDE", "base": 2, "says": "THE WINGERS STAY OUT BY THE TOUCHLINES AND FURTHER UP"},
	{"name": "4-2-4 WINGS", "short": "424 WINGS", "base": 2, "says": "THE WINGERS JOIN THE FORWARDS, OUT WIDE, AND COME BACK WHEN THEY HAVE THE BALL"}]
const SWEEPER := 4
const WIDE := 5
const WINGS := 6
## Roles (from 0) in another line than the base tactic's: 0 D, 1 M, 2 F.
const MOVED := {4: {2: 0}, 6: {6: 2, 8: 2}}
const ORDER := [4, 3, 2, 5, 1, 0, 6]      # as offered: the most defensive first
const LEFT := 60.0           # the x of a man out by the touchline
const RIGHT := 852.0

static var _roles := {}


static func count() -> int:
	return TeamFile.TACTICS.size() + EXTRA.size()


static func valid(ti: int) -> int:
	return ti if ti >= 0 and ti < count() else 2


static func is_new(ti: int) -> bool:
	return ti >= TeamFile.TACTICS.size() and ti < count()


static func names() -> Array:
	return range(count()).map(func(i): return name_of(i))


static func name_of(ti: int) -> String:
	ti = valid(ti)
	return String(EXTRA[ti - 4].name) if is_new(ti) else String(TeamFile.TACTICS[ti])


static func short_name(ti: int) -> String:
	return String(EXTRA[ti - 4].short) if is_new(ti) else name_of(ti)


## What a new one does, in a line; "" for the original's.
static func says(ti: int) -> String:
	return String(EXTRA[ti - 4].says) if is_new(ti) else ""


## The tactics offered, in order: all, or the original's four with the option off.
static func choices() -> Array:
	return ORDER.duplicate() if Settings.get_value("match", "new_tactics") else ORDER.filter(func(i): return not is_new(i))


static func next(ti: int, by: int) -> int:
	var list := choices()
	var at := list.find(ti)
	return list[posmod(at + by, list.size())] if at >= 0 else 2


## How many in each line: [defenders, midfielders, forwards].
static func counts(ti: int) -> Array:
	return Array(name_of(ti).get_slice(" ", 0).split("-")).map(func(s): return int(s))


## The ten roles' 152 points each, as TacticFile.decode gives them; [] without the disks.
static func roles(ti: int) -> Array[PackedVector2Array]:
	ti = valid(ti)
	if _roles.has(ti):
		return _roles[ti]
	var base: int = EXTRA[ti - 4].base if is_new(ti) else ti
	var out := TacticFile.decode(OriginalBinary.file(TeamFile.TACTICS[base] + ".tac"))
	if out.size() != TacticFile.ROLES:
		return out
	if is_new(ti):
		out = _shaped(ti, out)
	_roles[ti] = out
	return out


## The same as lists of [x, y], as the simulation takes them.
static func role_lists(ti: int) -> Array:
	return roles(ti).map(func(r): return Array(r).map(func(p): return [int(p.x), int(p.y)])) as Array


static func _shaped(ti: int, was: Array[PackedVector2Array]) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	for r in was:
		out.append(r.duplicate())
	for c in TacticFile.POINTS:
		# Cells 0-11 nobody has it, 12-23 they do, 24-143 one of ours does; 144-147 corners stay as the base tactic has them,
		# 148-149 goal kicks, 150-151 kick-offs.
		if c >= 144 and c < 148:
			continue
		var theirs := c >= 12 and c < 24
		match ti:
			SWEEPER:
				# Role 3, a central midfielder, plays behind both centre backs (4 and 5), who part a little.
				var back := maxf(was[3][c].y, was[4][c].y)
				_put(out, 2, c, lerpf((was[3][c].x + was[4][c].x) / 2.0, 456.0, 0.5), minf(back + 110.0, maxf(back, 1290.0)))
				_put(out, 3, c, was[3][c].x - 30.0, was[3][c].y)
				_put(out, 4, c, was[4][c].x + 30.0, was[4][c].y)
				_put(out, 5, c, lerpf(was[5][c].x, 456.0, 0.6), was[5][c].y)   # role 6 has the middle of midfield alone
			WIDE:
				# Roles 7 and 9 are the wide midfielders.
				var up := 0.0 if theirs else 110.0
				_put(out, 6, c, lerpf(was[6][c].x, RIGHT, 0.8), was[6][c].y - up)
				_put(out, 8, c, lerpf(was[8][c].x, LEFT, 0.8), was[8][c].y - up)
			WINGS:
				# The same two level with the forwards while they don't have it, back in midfield when they do.
				if not theirs:
					_put(out, 6, c, lerpf(was[6][c].x, RIGHT, 0.7), minf(was[6][c].y, maxf(was[7][c].y, was[9][c].y) + 40.0))
					_put(out, 8, c, lerpf(was[8][c].x, LEFT, 0.7), minf(was[8][c].y, maxf(was[7][c].y, was[9][c].y) + 40.0))
		if c >= 150:   # kick-offs: nobody over the halfway line who wasn't
			for r in 10:
				if was[r][c].y >= 696.0:
					out[r][c].y = maxf(out[r][c].y, 710.0)
	return out


static func _put(out: Array[PackedVector2Array], r: int, c: int, x: float, y: float) -> void:
	out[r][c] = Vector2(roundf(clampf(x, 30.0, 882.0)), roundf(clampf(y, 12.0, DEEP - 12.0)))
