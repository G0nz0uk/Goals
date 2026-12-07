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


## What the day looks like from the pitch: wet rains, snow snows, the others are dry and sunny.
func setup(surface: String, weather_on: bool, shadow_on: bool) -> void:
	sky = Weather.CLEAR
	if weather_on and surface == "wet":
		sky = Weather.RAIN
	elif weather_on and surface == "snow":
		sky = Weather.SNOW
	shadow = shadow_on and surface in ["norm", "wembl", "dry", "plastic"]


## The shadow as polygons in world pixels as drawn (the screen's way up, whichever end each
## team attacks), darkest first: [[points, alpha], ...].
func shadow_polygons(across := false) -> Array:
	if not shadow:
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
		out.append([pts, alpha])
	return out


## Draws the rain or snow over the screen (screen pixels; frame: a running count, fractional
## for smooth motion).
func draw_sky(ci: CanvasItem, size: Vector2, frame: float) -> void:
	match sky:
		Weather.RAIN:
			ci.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.07, 0.12, 0.12))
			var k := size.y / 256.0
			var fall := Vector2(-2.2, 9.0) * k
			for i in DROPS:
				var x := fposmod(_hash(i, 1) * size.x - frame * fall.x * 0.5, size.x + 40.0) - 20.0
				var y := fposmod(_hash(i, 2) * size.y + frame * fall.y * (0.8 + 0.4 * _hash(i, 3)), size.y + 40.0) - 20.0
				var p := Vector2(x, y)
				ci.draw_line(p, p + fall * 0.9, Color(0.78, 0.84, 0.95, 0.35 + 0.25 * _hash(i, 4)), maxf(1.0, k * 0.35))
		Weather.SNOW:
			var k := size.y / 256.0
			for i in FLAKES:
				var drift := sin(frame * 0.03 + _hash(i, 5) * TAU) * 6.0 * k
				var x := fposmod(_hash(i, 1) * size.x + drift, size.x)
				var y := fposmod(_hash(i, 2) * size.y + frame * (0.6 + 0.6 * _hash(i, 3)) * k, size.y + 10.0) - 5.0
				ci.draw_circle(Vector2(x, y), (0.7 + 0.8 * _hash(i, 4)) * k, Color(1, 1, 1, 0.8))


## A fixed number from 0 to 1 for drop i (no random number generator).
static func _hash(i: int, salt: int) -> float:
	var h := (i * 73856093) ^ (salt * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(h & 0xffff) / 65535.0
