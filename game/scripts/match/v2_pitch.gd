extends RefCounted
## v2 pitch condition (owner, 26 Nov: lower-league clubs have worse pitches; "a bad pitch and
## the ball is unpredictable in areas like mud and bumps"). Not in the original, whose pitch
## types change bounce and friction over the whole pitch (.pit header, $9c82). v2 adds patches:
##  - mud: worn goalmouths and centre circle, and on a poor pitch random patches; a ball rolling
##    through loses up to MUD_MAX of its speed each update, so it holds up or dies;
##  - bumps: scattered cells; a ball rolling into one at speed is knocked off line by up to
##    about 15 degrees and sometimes hops.
## Condition from the home club's level (level()): its starting XI's average ability against
## every team in the original team files: top third good (no patches), middle worn, bottom poor.
## Deterministic: the patches and the bumps' own random numbers come from a seed (the home
## club's name), so a replay or a repeated match plays the same. Field coordinates (912x1392).
## Option match/pitch_wear.

enum Condition { GOOD, WORN, POOR }
const FIELD := Vector2i(912, 1392)
const CELL := 16
const COLS := FIELD.x / CELL     # 57
const ROWS := FIELD.y / CELL     # 87
const MUD_MAX := 0.12            # speed lost per update at full mud
const BUMP_SPEED := 1 << 16      # bumps only bother a ball moving 1 px an update or more

var condition := Condition.GOOD
var mud := PackedByteArray()     # 0-255 per cell
var bumps := PackedByteArray()   # 0-255 per cell
var _rng := 1
var _last_cell := -1


func setup(p_condition: int, seed_text: String) -> void:
	condition = p_condition
	mud.resize(COLS * ROWS)
	mud.fill(0)
	bumps.resize(COLS * ROWS)
	bumps.fill(0)
	_rng = (seed_text.hash() & 0x7fffffff) | 1
	if condition == Condition.GOOD:
		return
	var poor := condition == Condition.POOR
	# Worn goalmouths and centre circle: where the original's players run most.
	for goal_y in [40, FIELD.y - 40]:
		_patch(Vector2(456, goal_y), Vector2(110, 70) if poor else Vector2(70, 45), 230 if poor else 150)
	_patch(Vector2(456, FIELD.y / 2), Vector2(80, 80) if poor else Vector2(45, 45), 170 if poor else 90)
	if poor:
		for i in 7:
			var at := Vector2(80 + _next() % (FIELD.x - 160), 160 + _next() % (FIELD.y - 320))
			_patch(at, Vector2(30 + _next() % 50, 25 + _next() % 40), 120 + _next() % 110)
	for i in (90 if poor else 30):
		var c := (_next() % ROWS) * COLS + _next() % COLS
		bumps[c] = 120 + _next() % 136


## v2 (owner, 19 Dec: "it just needs to be a normal grass pitch with some small bumpy areas. the ball should
## react differently on the mud and in the weather too"; "patches are hard in normal weather, but slower in wet
## days"): the worn pitches of non-league grounds, and a small ground's bumpy spots. The picture (v2_stands.gd
## pitch()) and the ball ask the same questions of the same field point, so what is seen is what plays.
##   look: "grass", "dry", "bare", "muddy", "busy" (19 Dec, the owner: "just muddy in the goal mouths and center
##         circals, the busy areas"), or "" for bumpy spots only (the first version's bumps, 18 Dec, were
##         unseen, and sent a pass up to four times too far through the air).
##   A bare patch: baked hard on a dry day (HARD: the ball runs on and bounces higher), mud on a wet one
##         (SOFT: the disks' own muddy pitch). Elsewhere the ball plays on base, the whole pitch's figures.
##   A bumpy spot: one small hop and a turn of up to TURN as the ball rolls into it.
## The disks' wet pitch has the very figures of the normal one, so WET is v2's, as are HARD and the bumps.
## [bounce, friction shift] (a higher shift: less friction).
const WET := [38, 3]
const HARD := [54, 3]
const SOFT := [25, 1]
const TURN := 0.07               # radians, about 4 degrees
const KEEP := 0.42               # of its pace, after a bump
const HOP := 17000               # 1/65536 px an update, upwards
var look := ""
var wet := false
var worn_on := false
var spots: Array = []            # bumpy spots: [centre, radius], field px
var base := [45, 2]
var swapped := false             # the sides have changed ends, the ground hasn't (MatchView)
var _in_spot := -1


## p_base: [bounce, friction shift] of the whole pitch.
func setup_worn(p_look: String, seed_text: String, p_wet: bool, p_base: Array, with_spots := true) -> void:
	setup(Condition.GOOD, seed_text)
	worn_on = true
	look = p_look
	wet = p_wet
	base = p_base
	spots.clear()
	var seed := absi(hash(seed_text)) % 10007
	for i in (9 if with_spots else 0):
		spots.append([Vector2(70 + hsh(i * 7 + 1, seed) % 772, 110 + hsh(i * 11 + 2, seed) % 1170), 9.0 + hsh(i, seed + 5) % 9])


static func hsh(x: int, y: int) -> int:
	var n := (x * 374761393 + y * 668265263) & 0x7fffffff
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7fffffff
	return n ^ (n >> 16)


## Smooth noise, 0 to 1, patches of about s px.
static func noise(x: float, y: float, s: float, k := 0) -> float:
	x /= s
	y /= s
	var ix := int(floor(x))
	var iy := int(floor(y))
	var fx := x - ix
	var fy := y - iy
	fx = fx * fx * (3.0 - 2.0 * fx)
	fy = fy * fy * (3.0 - 2.0 * fy)
	ix += k * 91
	return lerpf(lerpf(hsh(ix, iy) % 1000, hsh(ix + 1, iy) % 1000, fx), lerpf(hsh(ix, iy + 1) % 1000, hsh(ix + 1, iy + 1) % 1000, fx), fy) / 1000.0


## How far into a bumpy spot f is: 0 outside to 1 at its middle.
func bump_at(f: Vector2) -> float:
	var m := 0.0
	for s in spots:
		m = maxf(m, 1.0 - f.distance_to(s[0]) / float(s[1]))
	return m


## How worn the ground is at f (0 and below: grass; above about 0.3 bare).
static func worn(f: Vector2, p_look: String) -> float:
	var n := noise(f.x, f.y, 34.0, 11) * 0.6 + noise(f.x, f.y, 11.0, 12) * 0.4
	var gy := minf(f.y, 1391.0 - f.y)
	n -= maxf(maxf(-gy, maxf(-f.x, f.x - 912.0)) - 8.0, 0.0) * 0.035   # less and less past the lines
	var mouth := 1.0 - Vector2((f.x - 456.0) / 120.0, (gy - 8.0) / 80.0).length()
	var centre := 1.0 - Vector2((f.x - 456.0) / 125.0, (f.y - 696.0) / 105.0).length()
	var spine := (1.0 - absf(f.x - 456.0) / 230.0) * 0.35
	match p_look:
		"grass": return maxf(mouth * 0.75, centre * 0.35) + (n - 0.6) * 0.7
		"bare": return maxf(maxf(mouth * 1.35, centre * 1.35), spine) + (n - 0.5) * 1.1
		"busy": return maxf(mouth * 1.5, centre * 1.35) + (n - 0.5) * 0.7
		"muddy": return maxf(maxf(mouth * 1.4, centre * 1.3), spine * 0.9 - 0.02) + (n - 0.5) * 1.4   # 19 Dec: "less muddy with a bit more grass" (was spine + 0.12, 1.5)
	return maxf(maxf(mouth * 1.1, centre * 0.8), 0.22) + (n - 0.5) * 1.6


## Above 0 where the ground at f is bare: what the ball plays on (the picture's edges are ragged about it).
static func bare(f: Vector2, p_look: String) -> float:
	if p_look == "":
		return -1.0
	if p_look == "dry":     # its worn grass is only straw: bare in the goalmouths and the middle
		var gy := minf(f.y, 1391.0 - f.y)
		var mouth := 1.0 - Vector2((f.x - 456.0) / 120.0, (gy - 8.0) / 80.0).length()
		var centre := 1.0 - Vector2((f.x - 456.0) / 110.0, (f.y - 696.0) / 90.0).length()
		return maxf(mouth * 1.2, centre) + noise(f.x, f.y, 34.0, 11) * 0.6 + noise(f.x, f.y, 11.0, 12) * 0.4 - 0.9
	return (worn(f, p_look) - 0.08) * 2.6 - 0.6


static func earth(f: Vector2, p_look: String) -> bool:
	return bare(f, p_look) > 0.0


func _worn_tick(ball: OriginalBallMotion) -> void:
	var f := Vector2(ball.position_fixed) / 65536.0
	if swapped:
		f = Vector2(912.0, 1392.0) - f
	var now: Array = base
	if look != "" and earth(f, look):
		now = SOFT if wet else HARD
	ball.bounce_multiplier = now[0]
	ball.friction_shift = now[1]
	if (ball.height_fixed >> 16) > 1:
		_in_spot = -1
		return
	var spot := -1
	for i in spots.size():
		if f.distance_to(spots[i][0]) < float(spots[i][1]):
			spot = i
	if spot >= 0 and spot != _in_spot:
		var v := ball.velocity_fixed
		if maxi(absi(v.x), absi(v.y)) >= BUMP_SPEED:
			var turn := (float(_next() % 2001) - 1000.0) / 1000.0 * TURN
			ball.velocity_fixed = Vector2i(Vector2(v).rotated(turn) * KEEP)
			ball.vertical_velocity_fixed += HOP
	_in_spot = spot


## An uneven, roughly oval patch of mud.
func _patch(centre: Vector2, radius: Vector2, strength: int) -> void:
	for row in ROWS:
		for col in COLS:
			var p := Vector2(col * CELL + CELL / 2, row * CELL + CELL / 2)
			var d := ((p - centre) / radius).length()
			var edge := 0.75 + float(_next() % 50) / 100.0   # ragged edges
			if d < edge:
				var v := int(strength * clampf(1.2 - d / edge, 0.0, 1.0))
				var i := row * COLS + col
				mud[i] = mini(255, mud[i] + v)


func _next() -> int:
	_rng = (_rng * 1103515245 + 12345) & 0x7fffffff
	return _rng >> 8


func mud_at(field_pos: Vector2) -> int:
	var i := _cell(field_pos)
	return 0 if i < 0 else mud[i]


func _cell(p: Vector2) -> int:
	var col := int(p.x) / CELL
	var row := int(p.y) / CELL
	if col < 0 or row < 0 or col >= COLS or row >= ROWS:
		return -1
	return row * COLS + col


## After the original's ball step: mud drags a rolling ball; a bump knocks it off line.
func after_tick(ball: OriginalBallMotion) -> void:
	if worn_on:
		_worn_tick(ball)
		return
	if condition == Condition.GOOD or (ball.height_fixed >> 16) > 1:
		_last_cell = -1
		return
	var i := _cell(Vector2(ball.position_fixed) / 65536.0)
	if i < 0:
		return
	var v := ball.velocity_fixed
	if mud[i] > 0:
		var keep := 1.0 - MUD_MAX * mud[i] / 255.0
		v = Vector2i(int(v.x * keep), int(v.y * keep))
	if bumps[i] > 0 and i != _last_cell and maxi(absi(v.x), absi(v.y)) >= BUMP_SPEED:
		# Up to about 15 degrees either way, scaled by the bump.
		var turn := (float(_next() % 2001) - 1000.0) / 1000.0 * 0.26 * bumps[i] / 255.0
		v = Vector2i(Vector2(v).rotated(turn))
		if _next() % 3 == 0:
			ball.vertical_velocity_fixed += int(Vector2(v).length() * 0.35)
	ball.velocity_fixed = v
	_last_cell = i


## A club's level from its starting XI's average ability: 0 big, 1 middle, 2 small. Thresholds
## are the thirds of every team in the original team files (worked out once).
static var _thirds := Vector2(-1, -1)
static func level(team: TeamFile.Team) -> int:
	if team == null:
		return 1
	if _thirds.x < 0:
		var all: Array[float] = []
		for f in ["english.tms", "scotland.tms", "european.tms", "national.tms", "france.tms", "german.tms", "italy.tms", "spain.tms"]:
			for t in Teams.load_file(f):
				all.append(_ability(t))
		all.sort()
		if all.size() >= 3:
			_thirds = Vector2(all[all.size() / 3], all[all.size() * 2 / 3])
		else:
			_thirds = Vector2(0, 0)
	var a := _ability(team)
	return 0 if a >= _thirds.y else (1 if a >= _thirds.x else 2)


static func _ability(t: TeamFile.Team) -> float:
	var xi := t.lineup()
	if xi.is_empty():
		return 0.0
	var sum := 0
	for p in xi:
		for s in p.skills:
			sum += s
	return float(sum) / xi.size()
