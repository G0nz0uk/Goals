class_name PlayerFaces
extends RefCounted
## v2 (owner, 8 Dec: "on the team player view and pick/view teams can the players heads be shown
## too"): a player's head and shoulders, cut from the disk's player sheet (s1a.iff, the standing
## frame facing the camera) in his skin, hair and eye colours (Looks, as in matches: the look
## set for him, else the one his name picks) and his team's shirt. Made once and kept.
## Rating stars (owner, 8 Dec): 85 and over get a star by the name, bronze at 85-86, silver at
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


## v2 (owner, 24 Dec: "when searching for players in the transfer it doesn't show what they look like or what country they are
## from"): what the career's lists need to draw player p (a squad's dictionary) of squad sq ({} for none): {player, shirt, team,
## nation}. The head itself is only made for the rows on show (of).
static func who(p: Dictionary, sq: Dictionary) -> Dictionary:
	var pl := C26Squads.to_player(p)
	var shirt := Color.WHITE
	if pl.position == 0:
		shirt = KEEPER
	elif not (sq.get("kit", []) as Array).is_empty():
		shirt = _main_colour(int(sq.kit[0]))
	return {"player": pl, "shirt": shirt, "team": String(sq.get("name", "")), "nation": Nations.name_of(pl)}


const KEEPER := Color8(0x33, 0x99, 0x55)   # the lists' keepers, all alike: in a match it depends on the other side's shirts


static func of(w: Dictionary) -> Texture2D:
	return head(w.player, w.shirt, String(w.team)) if w.get("player") != null else null


static var _pal := []
static func _main_colour(i: int) -> Color:
	if _pal.is_empty():
		_pal = Kits.palette(OriginalBinary.file("master.dex"))
	return _pal[i & 15].colour if _pal.size() == Kits.COLOURS else Color.WHITE


## The name a player's look is picked from (Looks.look_for), the same in matches (MatchView)
## and menus, so his head on a menu is the player on the pitch: his club and his name.
static func look_key(team_name: String, player_name: String) -> String:
	return "%s:%s" % [team_name.to_upper(), player_name.to_upper()]


## A team's manager: the same man by his dugout, in the line-ups and with the cup.
static func manager_key(team: TeamFile.Team) -> String:
	var who := team.manager.strip_edges()
	return look_key(team.name, "MANAGER " + who)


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


## The colour a match side's keeper wears (V2KeeperKits), for his head.
static var _keepers := []
static var _keepers_key := ""
static func keeper_shirt(side: int) -> Color:
	var key := str([OriginalAssets.side_spec(0), OriginalAssets.side_spec(1), OriginalAssets.side_kit(0), OriginalAssets.side_kit(1), Settings.get_value("match", "keeper_kits")])
	if key != _keepers_key:
		_keepers_key = key
		_keepers = V2KeeperKits.for_match()
	return _keepers[side]


## The star's colour for an overall rating, or transparent under 85.
static func star_colour(overall: int) -> Color:
	if overall >= 89:
		return Color(1.0, 0.82, 0.2)       # gold
	if overall >= 87:
		return Color(0.82, 0.85, 0.9)      # silver
	if overall >= 85:
		return Color(0.80, 0.50, 0.25)     # bronze
	return Color(0, 0, 0, 0)


## v2 (owner, 8 Dec: "show the team's overall rating in a badge and larger so you can see
## it"): a shield centred at `at`, `h` high, with the team's overall (PlayerRating.team_overall)
## large in it and, 40 high or more, "OVR" small above. Its colour is the level: bronze, silver and gold at 85,
## 87 and 89 as the stars; under that green from 80, blue from 70, grey below.
static func team_badge(ci: CanvasItem, at: Vector2, h: float, overall: int) -> void:
	var c := star_colour(overall)
	if c.a == 0.0:
		c = Color(0.25, 0.62, 0.35) if overall >= 80 else (Color(0.25, 0.45, 0.75) if overall >= 70 else Color(0.45, 0.47, 0.5))
	var w := h * 0.82
	var tl := at + Vector2(-w / 2.0, -h / 2.0)
	var pts := PackedVector2Array([tl, tl + Vector2(w, 0), tl + Vector2(w, h * 0.55),
		at + Vector2(0, h / 2.0), tl + Vector2(0, h * 0.55)])
	var edge := pts.duplicate()
	edge.append(pts[0])
	ci.draw_colored_polygon(pts, c.darkened(0.2))
	var inner := PackedVector2Array()
	for p in pts:
		inner.append(at + (p - at) * 0.84)
	ci.draw_colored_polygon(inner, c)
	ci.draw_polyline(edge, c.darkened(0.6), maxf(h * 0.045, 1.0), true)
	var ink := Color(0.08, 0.08, 0.1) if c.get_luminance() > 0.45 else Color.WHITE
	var f := ModernStyle.font()
	var num := str(overall)
	var big := h >= 40.0   # small badges (the original-style screens): the number alone
	var size := maxi(int(h * (0.46 if big else 0.5)), 6)
	var nw := f.get_string_size(num, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(f, Vector2(at.x - nw / 2.0, at.y + h * (0.2 if big else 0.1)), num, HORIZONTAL_ALIGNMENT_LEFT, -1, size, ink)
	if not big:
		return
	var small := maxi(int(h * 0.17), 4)
	var lw := f.get_string_size("OVR", HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	ci.draw_string(f, Vector2(at.x - lw / 2.0, at.y - h * 0.22), "OVR", HORIZONTAL_ALIGNMENT_LEFT, -1, small, ink)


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
