class_name PlayerFaces
extends RefCounted
## v2 (andre, 8 Dec: "on the team player view and pick/view teams can the players heads be shown
## too"): a player's head and shoulders, cut from the disk's player sheet (s1a.iff, the standing
## frame facing the camera) in his skin, hair and eye colours (Looks, as in matches: the look
## set for him, else the one his name picks) and his team's shirt. Made once and kept.
## Rating stars (andre, 8 Dec): 85 and over get a star by the name, bronze at 85-86, silver at
## 87-88, gold at 89 and over; at 90 and over it turns and glints (star()).

const CELL := Rect2i(4 * 16, 0, 16, 24)   # cell 4: standing, facing the camera
const CROP := Rect2i(0, 0, 16, 13)         # head and shoulders within the cell
static var _plans := {}
static var _cache := {}


## The head of player p of a team whose shirt is `shirt` (Color), as a small texture (16 x 13,
## draw it scaled with nearest filtering). null without the disks.
static func head(p: TeamFile.Player, shirt: Color, team_name := "", _side := 0) -> Texture2D:
	var look := Looks.with_set(Looks.look_for(look_key(team_name, p.name)), p.look)
	var key := "%s|%d|%d|%d" % [shirt.to_html(false), look.x, look.y, look.z]
	if _cache.has(key):
		return _cache[key]
	var plan := _plan(shirt)
	if plan.is_empty():
		return null
	var img := Looks.planned(plan, Looks.SKINS[look.x], Looks.hair_colour(look), Looks.EYES[look.z], false)
	var cell := img.get_region(Rect2i(CELL.position + CROP.position, CROP.size))
	var tex := ImageTexture.create_from_image(cell)
	_cache[key] = tex
	return tex


## The name a player's look is picked from (Looks.look_for), the same in matches (MatchView)
## and menus, so his head on a menu is the player on the pitch: his club and his name.
static func look_key(team_name: String, player_name: String) -> String:
	return "%s:%s" % [team_name.to_upper(), player_name.to_upper()]


static func _plan(shirt: Color) -> Dictionary:
	var key := shirt.to_html(false)
	if not _plans.has(key):
		var iff := OriginalBinary.file("s1a.iff")
		if iff.is_empty():
			return {}
		var sheet := Kits.player_sheet(iff, shirt, shirt.darkened(0.25), Color(0, 0, 0, 0))
		var plain := Kits.player_sheet(iff, Color8(0x20, 0x40, 0xf0), Color8(0xf0, 0x20, 0xf0))
		if sheet == null or plain == null:
			return {}
		var eyes := Looks.eye_mask(plain)
		_plans[key] = Looks.plan(sheet, Looks.hair_mask(plain, eyes), eyes)
	return _plans[key]


## A team's shirt colour (its first kit's main colour), white if unknown.
static func shirt_of(team: TeamFile.Team) -> Color:
	if team == null:
		return Color.WHITE
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if pal.size() == Kits.COLOURS and team.kit.size() >= 3:
		return pal[int(team.kit_of(0).main) & 15].colour
	return Color.WHITE


## The shirt colour of a match side's kit (OriginalAssets.side_kit), white if unknown.
static func side_shirt(side: int) -> Color:
	var kit := OriginalAssets.side_kit(side)
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	if kit.is_empty() or pal.size() != Kits.COLOURS:
		return Color.WHITE
	return pal[int(kit.main) & 15].colour


## The star's colour for an overall rating, or transparent under 85.
static func star_colour(overall: int) -> Color:
	if overall >= 89:
		return Color(1.0, 0.82, 0.2)       # gold
	if overall >= 87:
		return Color(0.82, 0.85, 0.9)      # silver
	if overall >= 85:
		return Color(0.80, 0.50, 0.25)     # bronze
	return Color(0, 0, 0, 0)


## Draws the rating star centred at `at`, `r` its outer radius. At 90 and over it turns slowly
## and glints (t: seconds, Time.get_ticks_msec() / 1000.0). False if the rating gets no star.
static func star(ci: CanvasItem, at: Vector2, r: float, overall: int, t := 0.0) -> bool:
	var c := star_colour(overall)
	if c.a == 0.0:
		return false
	var turn := 0.0
	if overall >= 90:
		turn = sin(t * 2.0) * 0.5
		var glint := 0.5 + 0.5 * sin(t * 5.0)
		c = c.lerp(Color(1, 1, 0.85), glint * 0.6)
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + turn + i * PI / 5.0
		pts.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	var edge := pts.duplicate()
	edge.append(pts[0])
	ci.draw_colored_polygon(pts, c)
	ci.draw_polyline(edge, c.darkened(0.45), maxf(r * 0.12, 1.0), true)
	return true
