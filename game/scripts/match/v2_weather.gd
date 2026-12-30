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
const FANS_SHADE := 0.3     # over the fans, whose colours are brighter than the grass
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
## v2 (owner, 13 Dec: "weather changing during a match"): by the fixture (setup()'s seed), the
## weather may change part-way through: a dry day may have a shower (the sun goes in, the
## shadows fade), a wet day's rain may stop, falling snow may ease off. Presentation only: the
## pitch plays as it started. progress(): 0 at kick-off to 1 at full time. Chances and timings
## are v2's choices. Option match/weather_changes (with match/weather).
var _base := Weather.CLEAR
var _change := {}              # {kind: "shower"/"stop", from, to (progress; to -1: for good)}
var amount := 1.0              # how much of the sky's rain or snow falls now (0-1)
var sun := 1.0                 # how strong the shadows are now (0-1)
## 24 Dec (owner: "I've yet to see the weather change during a game so wet to dry or dry to wet"): a
## muddy day too, and the pitch goes with it: wetness() soaks it in a shower and dries it after; the sun comes out when the rain stops.
## Later on 24 Dec (owner: half the matches "is probably too frequent"): about one in four (was 45 and 50 in 100 in 1.3.30).
const SHOWER := 0.25
const STOPS := 0.3
const SOAK := 0.06             # of the match, from the first drops to a wet pitch
const DRY := 0.2               # and from the last to a dry one
const CHANGE_EASE := 0.04      # progress over which it starts or stops


## What the day looks like from the pitch: wet rains, snow snows, the others are dry and sunny.
func setup(surface: String, weather_on: bool, shadow_on: bool, seed := 0, changes := false) -> void:
	sky = Weather.CLEAR
	if weather_on and surface == "wet":
		sky = Weather.RAIN
	elif weather_on and surface in ["snow", "thaw"]:
		sky = Weather.SNOW
	shadow = shadow_on and surface in ["norm", "wembl", "dry", "plastic"]
	_wet = 1.0 if surface in ["wet", "thaw"] else 0.0
	_base = sky
	_change = {}
	amount = 1.0 if sky != Weather.CLEAR else 0.0
	sun = 1.0
	if not (changes and weather_on):
		return
	var r := _hash(seed, 11)
	var at := 0.12 + 0.48 * _hash(seed, 12)
	if sky == Weather.CLEAR and surface in ["norm", "wembl", "dry", "plastic", "muddy"] and r < SHOWER:
		_change = {"kind": "shower", "from": at, "to": at + 0.1 + 0.2 * _hash(seed, 13)}
		sky = Weather.RAIN   # drawn with amount 0 until it starts
	elif sky != Weather.CLEAR and r < STOPS:
		_change = {"kind": "stop", "from": at, "to": -1.0}
		if surface == "wet":
			shadow = shadow_on
			sun = 0.0


var _wet := 0.0
## How wet the pitch is at this point of the match, 0-1. Worked out from the match's own time alone, as the ball goes by it.
func wetness(p: float) -> float:
	if _change.is_empty() or _wet > 0.0 and sky == Weather.SNOW:
		return _wet
	var f := float(_change.from)
	if _change.kind == "stop":
		return clampf(1.0 - (p - f) / DRY, 0.0, 1.0) if _wet > 0.0 else 0.0
	var t := float(_change.to)
	return clampf((p - f) / SOAK, 0.0, 1.0) if p <= t else clampf(1.0 - (p - t) / DRY, 0.0, 1.0)


## The grass a little darker as it gets wet, or lighter as a wet pitch dries; clear when it's as it was at kick-off.
func grass_tint(p: float) -> Color:
	var by := wetness(p) - _wet
	return Color(0.02, 0.07, 0.10, 0.20 * by) if by >= 0.0 else Color(0.80, 0.86, 0.35, -0.10 * by)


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
		sun = on if _base == Weather.RAIN else 1.0


## True when a change of weather is set for this match (tests, the rain's sound).
func changes() -> bool:
	return not _change.is_empty()


## The shadow as polygons in world pixels as drawn (the screen's way up, whichever end each
## team attacks), darkest first: [[points, alpha], ...]: one straight band along the stand on the sunny side.
## v2 (owner, 19 Dec: "something wrong with the shadows"): it lies on the grass only (clip, v2_stands.gd
## grass_shape()), not on the fans behind the goals or at the corners; the stepped edge some grounds had, with its
## jagged notches, is gone (as the stripes, 18 Dec: "shadows look terrble").
var clip := PackedVector2Array()   # the grass inside the stands; empty: the original's ground, to the corner of the field
var gap_end := true                # the stand ends in the open at the sunny end: the light slants in there
func shadow_polygons(across := false) -> Array:
	if not shadow or sun <= 0.01:
		return []
	var out := []
	var reach := (REACH_ACROSS if across else REACH) * shadow_reach
	for band in SOFT + 1:
		var pts := _band(across, reach - SOFT * SOFT_WIDTH + band * SOFT_WIDTH, (SOFT - band) * SOFT_WIDTH)
		var alpha := SHADE if band == 0 else SHADE / float(SOFT + 1)
		if clip.is_empty():
			out.append([pts, alpha * sun])
		else:
			for part in Geometry2D.intersect_polygons(pts, clip):
				if part.size() >= 3 and not Geometry2D.triangulate_polygon(part).is_empty():
					out.append([part, alpha * sun])
	return out


## The same shadow over the fans of the stand that casts it, and round its corners (owner, 22 Dec: "the pitch has a shadow but
## not the crowd"): seats is v2_stands.gd seats_shape(), so the roofs stay in the sun. The match draws it before the LED boards.
var seats := PackedVector2Array()
var _fans := []                    # [what it was worked out for, the polygons]
func crowd_polygons(across := false) -> Array:
	if not shadow or sun <= 0.01 or clip.is_empty() or seats.is_empty():
		return []
	var key := [across, shadow_reach, bends, bend_cut, gap_end, hash(clip), hash(seats)]
	if _fans.is_empty() or _fans[0] != key:
		var found := []
		var reach := (REACH_ACROSS if across else REACH) * shadow_reach
		for band in SOFT + 1:
			var pts := _band(across, reach - SOFT * SOFT_WIDTH + band * SOFT_WIDTH, (SOFT - band) * SOFT_WIDTH)
			for part in Geometry2D.intersect_polygons(pts, seats):
				for piece in Geometry2D.clip_polygons(part, clip):
					if piece.size() >= 3 and not Geometry2D.triangulate_polygon(piece).is_empty():
						found.append([piece, FANS_SHADE if band == 0 else FANS_SHADE / float(SOFT + 1)])
		_fans = [key, found]
	return _fans[1].map(func(p): return [p[0], p[1] * sun])


## How far each ground's shadow reaches (x REACH).
var shadow_reach := 1.0
func ground_look(seed: int) -> void:
	shadow_reach = 0.8 + 1.0 * _hash(seed, 21)


## v2 (owner, 18 Dec: "look at the stadium shadows in respect to the size and type of stadium"): the
## reach goes with the stand's height: a big ground's by its levels, a middling one's shorter, a
## small ground's low roof only a strip, a run-down one's the least. The
## name still varies it a little (within a tenth). v2's figures. level: 0 big, 1 middling, 2 small, 3 tiny.
func ground_size(level: int, tiers: int, seed: int) -> void:
	var tall: float = [0.95 + 0.25 * (tiers - 1), 0.65 + 0.15 * (tiers - 1), 0.38, 0.24][clampi(level, 0, 3)]
	shadow_reach = tall * (0.9 + 0.2 * _hash(seed, 21))


## The shadow out to e from the touchline. The stand is left of the field (below it in the view across) and the sun
## beyond its bottom (left) end: an end in the open lets the light in on a slant, the sun's way. Where the stand goes
## round a corner its shadow does too (owner, 22 Dec: "this stadium shadow should curve in each corner like the
## stadium"): the same curve, or the same cut on an angled one. inset: a soft band's step back from the end.
var bends := [0.0, 0.0]            # the corner's radius at the sunny end and at the other, 0 where the stand ends in the open
var bend_cut := false              # angled corners, not round
func _band(across: bool, e: float, inset := 0.0) -> PackedVector2Array:
	var far := -400.0  # well into the stand
	var k := -SUN.y / SUN.x   # 2: down the screen per px across, along the sun
	var front := 0.0          # the stand's front, px out from the touchline
	var lit := 0.0            # the grass's sunny end and its other end, along the stand from the sunny goal line
	var last := FIELD.y
	for v in clip:
		front = maxf(front, v.y - FIELD.x if across else -v.x)
		lit = minf(lit, v.x if across else FIELD.y - v.y)
		last = maxf(last, v.x if across else FIELD.y - v.y)
	var pts := []             # (along from the sunny goal line, out from the touchline)
	var foot := 0.0 if clip.is_empty() else -48.0   # v2_stands.gd: where a stand stops at an open corner
	if bends[0] > 0.0:
		pts.append_array([Vector2(lit - 300.0, far), Vector2(lit - 300.0, e + bends[0] - 300.0)])   # up an end stand's rows the shadow is shorter
		pts.append_array(_bend(lit - inset, 1.0, e, bends[0]))
	elif gap_end:
		pts.append_array([Vector2(foot, far), Vector2(foot, -front), Vector2(foot + (k if not across else 1.0 / k) * (e + front), e)])
	else:
		pts.append_array([Vector2(lit - 300.0, far), Vector2(lit - 300.0, e - 300.0), Vector2(lit, e)])
	if bends[1] > 0.0:
		var turn := _bend(last + inset, -1.0, e, bends[1])
		turn.reverse()
		pts.append_array(turn)
		pts.append_array([Vector2(last + 300.0, e + bends[1] - 300.0), Vector2(last + 300.0, far)])
	else:
		pts.append_array([Vector2(last, e), Vector2(last + 300.0, e - 300.0), Vector2(last + 300.0, far)])
	return PackedVector2Array(pts.map(func(p): return Vector2(p.x, FIELD.x - p.y) if across else Vector2(p.y, FIELD.y - p.x)))


## The shadow's edge round a corner, from the end stand's front (along = end) to its edge along the touchline (out = e).
func _bend(end: float, way: float, e: float, r: float) -> Array:
	var out := []
	for n in ([0, 8] if bend_cut else range(9)):
		var a: float = PI / 2.0 * n / 8.0
		out.append(Vector2(end + way * r * (1.0 - cos(a)), e + r * (1.0 - sin(a))))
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
