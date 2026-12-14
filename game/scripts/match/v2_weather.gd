extends RefCounted
## v2 weather and light over the match (owner's presentation list: "rain, stadium shadows").
## Not in the original. Presentation only: nothing here reaches the simulation, and it uses no
## random numbers (every drop's place comes from its number and the frame), so a replay looks
## the same. Options match/weather (rain on a wet pitch, snow falling on a snow pitch) and
## match/stadium_shadow (on a dry day, the main stand's shadow over one side of the pitch).
##
## Rain: thin slanting streaks falling across the screen, the picture a shade darker. Snow: soft
## flakes drifting down. Shadow: the stand on the left (upright view; the top in the view across)
## shades a band of the pitch with a soft edge, and the players in it, as a mid-afternoon sun
## would. Numbers of drops, speeds, shade and the shadow's shape are v2's choices.

enum Weather { CLEAR, RAIN, SNOW }

const DROPS := 170
const FLAKES := 110
const SHADE := 0.2          # how dark the shadow is
const SOFT := 5             # bands in its soft edge
const SOFT_WIDTH := 3.0     # field pixels a band
## The sun (owner, 6 Dec: "stadium shadows must follow the same direction as the players and goal
## shadows"): shadows fall up and to the right on the screen, per pixel of height (v2_goal.gd's
## SUN, from the original's ball shadow). The main stand runs along the left touchline (the
## bottom one in the view across), so its shadow reaches in from the left with a straight edge
## (up from the bottom across), and its end casts a slanting edge in the sun's direction. Was
## (before 6 Dec) a left-hand stand whose shadow reached further down the pitch: the wrong way.
const SUN := Vector2(0.25, -0.5)
const REACH := 150.0         # upright view: how far the shadow reaches across (world x)
const REACH_ACROSS := 220.0  # view across: how far up the screen it reaches (world y)
const FIELD := Vector2(912, 1392)

var sky := Weather.CLEAR
var shadow := false
## v2 (andre, 13 Dec: "floodlight shadows on sunny days"): four pylons at the corners of the
## end stands, PYLON_OUT px behind each goal line and PYLON_ALONG of the way in from each side
## (unseen: the stands' pictures have none), cast long thin shadows the sun's way (up and right),
## a lamp head's grid at the end: the far end's fall on the stand, the near end's across the
## pitch in the sun (clear of the main stand's shadow, where they wouldn't show). On a sunny day
## with stands (MatchView sets it). v2's sizes.
var floodlights := false
const PYLON_OUT := 130.0       # px behind the goal line (drawn)
const PYLON_ALONG := 0.2       # of the field's width in from each side
const PYLON_HIGH := 540.0      # its height, in px of shadow per SUN
const PYLON_WIDE := 5.0
const LAMPS := Vector2(44.0, 14.0)   # the lamp head's shadow
const PYLON_SHADE := 0.2
## v2 (andre, 13 Dec: "weather changing during a match"): by the fixture (setup()'s seed), the
## weather may change part-way through: a dry day may have a shower (the sun goes in, the
## shadows fade), a wet day's rain may stop, falling snow may ease off. Presentation only: the
## pitch plays as it started. progress(): 0 at kick-off to 1 at full time. Chances and timings
## are v2's choices. Option match/weather_changes (with match/weather).
var _base := Weather.CLEAR
var _change := {}              # {kind: "shower"/"stop", from, to (progress; to -1: for good)}
var amount := 1.0              # how much of the sky's rain or snow falls now (0-1)
var sun := 1.0                 # how strong the shadows are now (0-1)
const CHANGE_EASE := 0.04      # progress over which it starts or stops


## What the day looks like from the pitch: wet rains, snow snows, the others are dry and sunny.
func setup(surface: String, weather_on: bool, shadow_on: bool, seed := 0, changes := false) -> void:
	sky = Weather.CLEAR
	if weather_on and surface == "wet":
		sky = Weather.RAIN
	elif weather_on and surface == "snow":
		sky = Weather.SNOW
	shadow = shadow_on and surface in ["norm", "wembl", "dry", "plastic"]
	_base = sky
	_change = {}
	amount = 1.0 if sky != Weather.CLEAR else 0.0
	sun = 1.0
	if not (changes and weather_on):
		return
	var r := _hash(seed, 11)
	var at := 0.2 + 0.5 * _hash(seed, 12)
	if sky == Weather.CLEAR and surface in ["norm", "wembl", "dry", "plastic"] and r < 0.3:
		_change = {"kind": "shower", "from": at, "to": at + 0.1 + 0.2 * _hash(seed, 13)}
		sky = Weather.RAIN   # drawn with amount 0 until it starts
	elif sky != Weather.CLEAR and r < 0.35:
		_change = {"kind": "stop", "from": at, "to": -1.0}


## The weather at this point of the match (0 kick-off ... 1 full time).
func progress(p: float) -> void:
	if _change.is_empty():
		return
	var f := float(_change.from)
	var t := float(_change.to)
	var on := clampf((p - f) / CHANGE_EASE, 0.0, 1.0)
	if t >= 0.0:
		on = minf(on, clampf((t - p) / CHANGE_EASE, 0.0, 1.0))
	if _change.kind == "shower":
		amount = on
		sun = 1.0 - on
	else:
		amount = 1.0 - on


## True when a change of weather is set for this match (tests, the rain's sound).
func changes() -> bool:
	return not _change.is_empty()


## The floodlight pylons' shadows, as shadow_polygons() (drawn pixels; across: the view across).
func floodlight_polygons(across := false) -> Array:
	if not floodlights or not shadow or sun <= 0.01:
		return []
	var field := Vector2(FIELD.y, FIELD.x) if across else FIELD
	var out := []
	var reach := SUN * PYLON_HIGH
	var side := Vector2(-reach.y, reach.x).normalized() * PYLON_WIDE * 0.5
	for c: Vector2 in [Vector2(PYLON_ALONG, -1), Vector2(1.0 - PYLON_ALONG, -1), Vector2(PYLON_ALONG, 1), Vector2(1.0 - PYLON_ALONG, 1)]:
		var base := Vector2(field.x * c.x, -PYLON_OUT if c.y < 0.0 else field.y + PYLON_OUT)
		var tip := base + reach
		out.append([PackedVector2Array([base - side, base + side, tip + side * 0.5, tip - side * 0.5]), PYLON_SHADE * sun])
		# The lamp head: a frame with a grid of lamps (gaps of light).
		var head := tip + Vector2(0, -LAMPS.y * 0.5)
		var r := Rect2(head - Vector2(LAMPS.x * 0.5, LAMPS.y * 0.5), LAMPS)
		var lean := SUN.x / -SUN.y * LAMPS.y   # the head's shadow leans with the sun
		for row in 3:
			for col in 6:
				var cell := Vector2(LAMPS.x / 6.0, LAMPS.y / 3.0)
				var p0 := r.position + Vector2(col * cell.x, row * cell.y)
				var sh := lean * (1.0 - (row + 0.5) / 3.0)
				var q0 := p0 + Vector2(sh + 0.6, 0.6)
				var q1 := p0 + Vector2(sh + cell.x - 0.6, cell.y - 0.6)
				out.append([PackedVector2Array([q0, Vector2(q1.x, q0.y), q1, Vector2(q0.x, q1.y)]), PYLON_SHADE * sun])
	return out


## The shadow as polygons in world pixels as drawn (the screen's way up, whichever end each
## team attacks), darkest first: [[points, alpha], ...].
func shadow_polygons(across := false) -> Array:
	if not shadow or sun <= 0.01:
		return []
	var out := []
	var far := -400.0  # well into the stand
	for band in SOFT + 1:
		var grow := band * SOFT_WIDTH
		var pts: PackedVector2Array
		if not across:
			# The stand at x < 0 from the top to the bottom of the field; its height reaches e across.
			var e := REACH - SOFT * SOFT_WIDTH + grow
			var up := e / SUN.x * -SUN.y
			pts = PackedVector2Array([Vector2(far, -300), Vector2(e, -300), Vector2(e, FIELD.y - up), Vector2(0, FIELD.y), Vector2(far, FIELD.y)])
		else:
			# The stand below the field (y > its width) from the left end to the right.
			var u := REACH_ACROSS - SOFT * SOFT_WIDTH + grow
			var right := u / -SUN.y * SUN.x
			pts = PackedVector2Array([Vector2(0, FIELD.x), Vector2(right, FIELD.x - u), Vector2(FIELD.y + 300, FIELD.x - u),
				Vector2(FIELD.y + 300, FIELD.x - far), Vector2(0, FIELD.x - far)])
		var alpha := SHADE if band == 0 else SHADE / float(SOFT + 1)
		out.append([pts, alpha * sun])
	return out


## Draws the rain or snow over the screen (screen pixels; frame: a running count, fractional
## for smooth motion).
func draw_sky(ci: CanvasItem, size: Vector2, frame: float) -> void:
	match sky:
		Weather.RAIN:
			if amount <= 0.0:
				return
			ci.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.12, 0.12 * amount))
			var k := size.y / 256.0
			var fall := Vector2(-2.2, 9.0) * k
			for i in int(DROPS * amount):
				var x := fposmod(_hash(i, 1) * size.x - frame * fall.x * 0.5, size.x + 40.0) - 20.0
				var y := fposmod(_hash(i, 2) * size.y + frame * fall.y * (0.8 + 0.4 * _hash(i, 3)), size.y + 40.0) - 20.0
				var p := Vector2(x, y)
				ci.draw_line(p, p + fall * 0.9, Color(0.78, 0.84, 0.95, 0.35 + 0.25 * _hash(i, 4)), maxf(1.0, k * 0.35))
		Weather.SNOW:
			var k := size.y / 256.0
			for i in int(FLAKES * amount):
				var drift := sin(frame * 0.03 + _hash(i, 5) * TAU) * 6.0 * k
				var x := fposmod(_hash(i, 1) * size.x + drift, size.x)
				var y := fposmod(_hash(i, 2) * size.y + frame * (0.6 + 0.6 * _hash(i, 3)) * k, size.y + 10.0) - 5.0
				ci.draw_circle(Vector2(x, y), (0.7 + 0.8 * _hash(i, 4)) * k, Color(1, 1, 1, 0.8))


## A fixed number from 0 to 1 for drop i (no random number generator).
static func _hash(i: int, salt: int) -> float:
	var h := (i * 73856093) ^ (salt * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0xffff) / 65535.0
