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


## v2 (owner, 18 Dec: really small grounds' "pitch has the odd bump in it too you can't really see so if
## you pass it bobbles up"): no mud, nothing to see; scattered bumps that make a rolling ball hop and
## turn a little (GENTLE_TURN at most). Option match/small_ground_bumps, off unless chosen (it
## changes how the original plays). The same bumps at the same ground every time.
const GENTLE_TURN := 0.07        # radians, about 4 degrees
var gentle := false
func setup_gentle(level: int, seed_text: String) -> void:
	setup(Condition.GOOD, seed_text)
	condition = Condition.WORN
	gentle = true
	for i in (260 if level >= 3 else 120):
		bumps[(_next() % ROWS) * COLS + _next() % COLS] = 110 + _next() % 146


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
		var turn := (float(_next() % 2001) - 1000.0) / 1000.0 * (GENTLE_TURN if gentle else 0.26) * bumps[i] / 255.0
		v = Vector2i(Vector2(v).rotated(turn))
		if gentle or _next() % 3 == 0:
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
