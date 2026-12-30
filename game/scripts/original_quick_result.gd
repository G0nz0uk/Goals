class_name OriginalQuickResult
extends RefCounted
## The original's result for a match between two computer teams (SR $10460-$1054a, called from
## the league at $f25a), traced 2 Dec. Both teams are loaded at match speed 200 ($10478: d1 = $c8,
## the team loader $baf8), then:
##  - each team's rating ($1042a): the sum over the ten outfield players of
##    ((pace x stamina) x passing / 10000) x shooting x tackling / 2000, with the 68000's 16-bit
##    multiplies and divides (mulu.w takes the low word); the keeper's keeping kept apart;
##  - (half length / 50) + 1 chances ($104a8: -$2f0e / $32, dbra), each an attack with chance
##    100 in 1000; who attacks: random % rating A against random % rating B (A when greater);
##    a goal when random % 110 is greater than the defending keeper's keeping.
## Every random draw steps the generator 20 times ($21ce4 with d0 = $13). This is the only place
## the original uses passing (its pass-error routine $13e86 is never called).

const SPEED := 200        # $10478: the match speed the teams are loaded at
const DRAW_STEPS := 20    # $21ce4 with d0 = $13: dbra runs 20 times


## Rating and keeper for a team's figures (OriginalAssets.sample_from at SPEED):
## {rating, keeper}.
static func rating(sample: Dictionary) -> Dictionary:
	var total := 0
	for slot in range(1, 11):
		var d1 := (int(sample.maximum_speeds[slot]) * int(sample.stamina_skills[slot])) & 0xffff
		d1 = (d1 * int(sample.passing_skills[slot])) / 10000
		d1 = ((d1 & 0xffff) * int(sample.shooting_skills[slot])) & 0xffff
		d1 = (d1 * int(sample.contact_skills[slot])) / 2000
		total = (total + (d1 & 0xffff)) & 0xffff
	return {"rating": total, "keeper": int(sample.keeping_skills[0])}


static func _draw(rng: OriginalShooting) -> int:
	for i in DRAW_STEPS:
		rng.next_word()
	return rng.random_words.x


## Goals [home, away] for two teams' figures and the half's length in updates.
static func play(home: Dictionary, away: Dictionary, half_updates: int, rng: OriginalShooting) -> Vector2i:
	var a := rating(home)
	var b := rating(away)
	var goals := Vector2i.ZERO
	var chances := ((half_updates / 50) & 0xffff) + 1
	for i in chances:
		if _draw(rng) % 1000 >= 100:
			continue
		var r1: int = _draw(rng) % maxi(int(a.rating), 1)
		var r2: int = _draw(rng) % maxi(int(b.rating), 1)
		if r1 > r2:
			if _draw(rng) % 110 > int(b.keeper):
				goals.x += 1
		elif _draw(rng) % 110 > int(a.keeper):
			goals.y += 1
	return goals


## A generator seeded from v2's (the original's starts from whatever the game had reached).
static func generator(rng: RandomNumberGenerator) -> OriginalShooting:
	var g := OriginalShooting.new()
	g.random_words = Vector3i(rng.randi() & 0xffff, rng.randi() & 0xffff, (rng.randi() & 0xffff) | 1)
	return g
