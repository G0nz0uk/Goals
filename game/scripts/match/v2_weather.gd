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


## The shadow as polygons in world pixels as drawn (the screen's way up, whichever end each
## team attacks), darkest first: [[points, alpha], ...].
func shadow_polygons(across := false) -> Array:
	if not shadow or sun <= 0.01:
		return []
	var out := []
	var segs := _segments(across)
	var base := SHADE * (SEE_THROUGH if shadow_style == "bars" else 1.0)
	for si in segs.size():
		var seg: Vector3 = segs[si]
		for band in SOFT + 1:
			var e := seg.z - SOFT * SOFT_WIDTH + band * SOFT_WIDTH
			var pts := _segment(across, seg.x, seg.y, e, si == 0, si == segs.size() - 1)
			var alpha := base if band == 0 else base / float(SOFT + 1)
			out.append([pts, alpha * sun])
	if shadow_style == "bars":
		out.append_array(_bars(across, segs[0].z - SOFT * SOFT_WIDTH))
	return out


## v2 (andre, 14 Dec, photos of real grounds: the roof's shadow over the pitch with sun coming
## through its frame in slanting bars, or a big shadow with a stepped edge): each ground's own
## shadow, from its club's name (ground_look()): how far it reaches (shadow_reach x REACH), and
## its style: "plain" (a straight edge, as before), "steps" (roof sections of different heights:
## a stepped edge, the steps slanting the sun's way) or "bars" (a see-through roof, SEE_THROUGH of
## the shade, its frame's shadow in bars slanting the sun's way). v2's figures.
var shadow_style := "plain"
var shadow_reach := 1.0
var _steps: Array = []          # "steps": [[from, to (0-1 along the stand), reach x]]
const SEE_THROUGH := 0.45
const BAR_EVERY := 46.0
const BAR_WIDE := 0.55          # of BAR_EVERY

func ground_look(seed: int) -> void:
	shadow_style = ["plain", "steps", "bars"][posmod(seed, 3)]
	shadow_reach = 0.8 + 1.0 * _hash(seed, 21)
	_steps.clear()
	if shadow_style == "steps":
		var n := 3 + posmod(seed >> 4, 3)
		var at := 0.0
		for i in n:
			var to := 1.0 if i == n - 1 else at + (1.0 - at) / float(n - i) * (0.7 + 0.6 * _hash(seed, 30 + i))
			_steps.append([at, to, 0.7 + 0.6 * _hash(seed, 40 + i)])
			at = to


## v2 (andre, 18 Dec: "look at the stadium shadows in respect to the size and type of stadium"): the
## reach goes with the stand's height: a big ground's by its levels, a middling one's shorter, a
## small ground's low roof only a strip, a run-down one's the least. The style goes with the roof:
## glass lets the sun through in bars, the others are solid; a small ground's is always plain. The
## name still varies it a little (within a tenth). v2's figures. level: 0 big, 1 middling, 2 small, 3 tiny.
func ground_size(level: int, tiers: int, roof: String, seed: int) -> void:
	var tall: float = [0.95 + 0.25 * (tiers - 1), 0.65 + 0.15 * (tiers - 1), 0.38, 0.24][clampi(level, 0, 3)]
	var reach := tall * (0.9 + 0.2 * _hash(seed, 21))
	if level >= 2:
		shadow_style = "plain"
	elif roof == "glass":
		shadow_style = "bars"
	elif shadow_style == "bars":
		shadow_style = "steps" if seed % 2 == 0 else "plain"
	if shadow_style != "steps":
		_steps.clear()
	elif _steps.is_empty():
		_steps = [[0.0, 0.3, 0.85], [0.3, 0.7, 1.1], [0.7, 1.0, 0.9]]
	shadow_reach = reach


## The stand's sections: Vector3(from, to along the stand, reach across), drawn pixels.
func _segments(across: bool) -> Array:
	var length := FIELD.x if across else FIELD.y
	var reach := (REACH_ACROSS if across else REACH) * shadow_reach
	if _steps.is_empty():
		return [Vector3(-300.0, length + 300.0, reach)]
	var out := []
	for st in _steps:
		var from := -300.0 + (length + 600.0) * float(st[0])
		var to := -300.0 + (length + 600.0) * float(st[1])
		out.append(Vector3(from, to, reach * float(st[2])))
	if across:
		# The view across: the stand runs along x (0 ... the field's length).
		var flip := []
		for v: Vector3 in out:
			flip.append(Vector3(v.x * FIELD.y / FIELD.x, v.y * FIELD.y / FIELD.x, v.z))
		return flip
	return out


## One section's shadow out to e. Its ends slant the sun's way; the stand's own end (the field's
## far end in the upright view, its left end across) stops at the corner.
func _segment(across: bool, from: float, to: float, e: float, first: bool, last: bool) -> PackedVector2Array:
	var far := -400.0  # well into the stand
	var k := -SUN.y / SUN.x   # 2: down the screen per px across, along the sun
	if not across:
		# The stand at x < 0, from top to bottom; its height reaches e across.
		var pts := PackedVector2Array()
		if first:
			pts.append_array([Vector2(far, from), Vector2(e, from)])
		else:
			pts.append_array([Vector2(far, from - k * far), Vector2(e, from - k * e)])
		if last:
			pts.append_array([Vector2(e, FIELD.y - k * e), Vector2(0, FIELD.y), Vector2(far, FIELD.y)])
		else:
			pts.append_array([Vector2(e, to - k * e), Vector2(far, to - k * far)])
		return pts
	# The view across: the stand below the field (y > its width), from left to right; reaching u up.
	var w := FIELD.x
	var u := e
	var pts := PackedVector2Array()
	if first:
		var right := u / k
		pts.append_array([Vector2(0, w), Vector2(right, w - u)])
	else:
		pts.append_array([Vector2(from - far / k, w - far), Vector2(from + u / k, w - u)])
	if last:
		pts.append_array([Vector2(FIELD.y + 300, w - u), Vector2(FIELD.y + 300, w - far)])
	else:
		pts.append_array([Vector2(to + u / k, w - u), Vector2(to - far / k, w - far)])
	if first:
		pts.append(Vector2(0, w - far))
	return pts


## The see-through roof's frame: bars of shade slanting the sun's way across the shadow.
func _bars(across: bool, e: float) -> Array:
	var out := []
	var far := -400.0
	var k := -SUN.y / SUN.x
	var wide := BAR_EVERY * BAR_WIDE
	var alpha := SHADE * (1.0 - SEE_THROUGH) * 1.4 * sun
	if not across:
		var c := -300.0 + 2.0 * e
		while c < FIELD.y - wide:
			out.append([PackedVector2Array([Vector2(maxf(far, 0.0 - 0.0), c), Vector2(e, c - k * e),
				Vector2(e, c + wide - k * e), Vector2(0.0, c + wide)]), alpha])
			c += BAR_EVERY
		return out
	var w := FIELD.x
	var c2 := 0.0
	while c2 < FIELD.y + 300.0:
		out.append([PackedVector2Array([Vector2(c2, w), Vector2(c2 + wide, w), Vector2(c2 + wide + e / k, w - e), Vector2(c2 + e / k, w - e)]), alpha])
		c2 += BAR_EVERY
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
