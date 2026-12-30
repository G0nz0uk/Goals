class_name MatchLevels
extends RefCounted
## v2 (28 Dec, the owner: "when starting a career or cup/league competition add the option for the computer level and keeper
## level on that screen"): the original Options' COMPUTER LEVEL and KEEPER LEVEL (0 hard, 1 medium, 2 easy;
## GoalSimulation.set_levels), kept by each competition (Cup, League, Tournament, C26Career: `levels`, saved with it). -1: as
## Options, which is what a competition started before this has. The original's league kept its own copy of the computer level
## too (A5-$4abc); a keeper level of its own is v2's.
## Not the same as DESIGN LEAGUE's COMPUTER LEVEL (NOVICE to ACE: how good the computer's teams are), so it is called
## "difficulty" on the screens.

const NAMES := ["Hard", "Medium", "Easy"]
const KEYS := ["difficulty", "keeper_level"]   # in a design screen's settings
const UNSET := [-1, -1]


## Options' own two levels.
static func options() -> Array:
	return [clampi(int(Settings.get_value("match", "computer_level")), 0, 2), clampi(int(Settings.get_value("match", "keeper_level")), 0, 2)]


## Both levels from a save (whose numbers come back as decimals; nothing in an older one).
static func read(saved: Variant) -> Array:
	var out := UNSET.duplicate()
	if saved is Array:
		for i in mini(2, saved.size()):
			out[i] = clampi(int(saved[i]), -1, 2)
	return out


## The levels to play at: a competition's own, or Options' where it has none.
static func resolve(levels: Array) -> Array:
	var out := options()
	for i in mini(2, levels.size()):
		if int(levels[i]) >= 0:
			out[i] = clampi(int(levels[i]), 0, 2)
	return out


## For the match about to be played (OriginalAssets says which competition it is in).
static func for_match() -> Array:
	var of: Object = null
	if Lan.active():
		return options()
	if not OriginalAssets.c26_match.is_empty():
		of = C26Career.current(C26Career.slot)
	elif not OriginalAssets.cup_match.is_empty():
		of = Cup.load_from()
	elif OriginalAssets.intl_match >= 0:
		of = Tournament.load_from()
	elif OriginalAssets.league_fixture >= 0 and not OriginalAssets.career_match:
		of = League.load_from()
	return resolve(of.levels) if of != null else options()


## The next one harder, then round to easy again (a button pressed).
static func harder(level: int) -> int:
	return posmod(level - 1, 3)


## A design screen's settings after its OPTIONS page: a level changed there is taken over. before: options() on the way in.
static func follow(settings: Dictionary, before: Array) -> void:
	var now := options()
	for i in 2:
		if now[i] != before[i]:
			settings[KEYS[i]] = now[i]
