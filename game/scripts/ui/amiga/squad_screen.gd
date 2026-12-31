extends AmigaScreen
## PICK/VIEW TEAMS, rebuilt from the recording (reference/session4, measured with
## tools/winuae/measure_screen.py). Three views:
##  - SQUAD (frame 1100): the squad in shirt order (NO. / PLAYER / POS), the side's name and kit,
##    the formation on a green pitch with each player's shirt number, ◄ tactic ► (cycled
##    4-4-2 > 4-3-3 > 4-2-4 in frames 1078-1120), PICK PLAYERS and OK.
##  - PICK (frame 1146): PICK PLAYERS, the whole squad in two columns of 14 with position and
##    shirt (1-11 start, 12+ on the bench), and OK.
##  - STATS (frame 1158): PLAYER STATISTICS, the player, shirt, position and eight skill bars,
##    and DONE.
## Strings come from text.eng (SquadOptions, EditPlayer, MatchState).
##
## Changes apply to this match's copy (OriginalAssets.match_team): the team files and the
## player's edits are untouched. v2 (owner, 12 Dec): the choice is remembered for the team's next
## match (OriginalAssets.remember_lineups).
## Unverified (not clear at 4 frames a second): how the original swaps players (v2: click one
## player, then another, to swap shirts and roles), how PLAYER STATISTICS opens (v2: click a
## name on the squad list; on PICK PLAYERS right-click or the pad's Y), the formation picture's points (v2: the middle of each role's
## tactic block's cell 5, which matches session 4 frame 1100 for nine of Aberdeen's ten outfield
## players; shirts 8 and 11 are swapped there, possibly a data difference between the SR disks in
## the recording and SPS 1817), and the bar scale (v2: 40 segments for a skill of 200).

signal closed
signal changed   # only with `own`: the line-up or the tactic is another

## v2 (owner, 23 Dec: SQUAD "is where you should be able to set your team up and tactics"): a career club's own team, its spec and who
## can't play ({NAME: "INJURED 2"}), shown away from a match. Null: a match side's.
var own: TeamFile.Team = null
var own_spec := ""
var own_out := {}

enum View { SQUAD, PICK, STATS }

const GREY6 := Color8(0x66, 0x66, 0x66)      # $666
const GREYA := Color8(0xaa, 0xaa, 0xaa)      # $AAA
const BLUE4 := Color8(0x44, 0x66, 0x88)      # $468
const BLUE_LIGHT := Color8(0xaa, 0xcc, 0xff)  # $ACF
const BLUE_TOP := Color8(0x77, 0x99, 0xcc)   # $79C
const GREEN := Color8(0x00, 0xaa, 0x55)      # $0A5
const PICK_BG := Color8(0x55, 0x66, 0x77)    # $567
const PICK_EDGE := Color8(0xaa, 0xcc, 0xdd)  # $ACD
const PICK_DARK := Color8(0x00, 0x33, 0x66)  # $036
const PICK_HEAD := Color8(0x33, 0x55, 0xbb)  # $35B
const MAGENTA := Color8(0xaa, 0x22, 0x66)    # $A26
const MAGENTA_HI := Color8(0xff, 0x77, 0x88)  # $F78
const STAT_BG := Color8(0x66, 0x66, 0x88)    # $668
const STAT_EDGE := Color8(0xcc, 0xcc, 0xee)  # $CCE
const STAT_LABEL := Color8(0x77, 0x44, 0x88)  # $748
const STAT_LABEL_HI := Color8(0xcc, 0x77, 0xcc)  # $C7C
const STAT_VALUE := Color8(0x00, 0x55, 0x77)  # $057
const TEXT_GREEN := Color(0.55, 1.0, 0.45)

## SQUAD view (frame 1100).
const SQ_ROWS := 16
const SQ_NO := 13
const SQ_NAME := 35
const SQ_POS := 151
const KIT_AT := Vector2(228, 53)
const NAME_BAR := Rect2(186, 39, 113, 11)
const PITCH := Rect2(206, 80, 68, 88)
const TACTIC_L := Rect2(180, 172, 21, 11)
const TACTIC_NAME := Rect2(204, 172, 73, 12)
const TACTIC_R := Rect2(280, 172, 21, 11)
const PICK_B := Rect2(182, 196, 53, 14)
const OK_B := Rect2(245, 196, 53, 14)
## v2 (23 Dec): the player's own tactics (tactic_editor.gd).
const EDIT_B := Rect2(204, 185, 73, 7)
## v2's cycle for ◄ ►, as the footage steps: 4-4-2, 4-3-3, 4-2-4, then 5-3-2.

## PICK view (frame 1146).
const PK_ROWS := 14
const PK_COLS := [[14, 108, 132], [169, 262, 286]]
const PK_OK := Rect2(250, 199, 53, 13)

## STATS view (frame 1158).
const ST_ROWS := 11
const ST_DONE := Rect2(110, 199, 111, 14)
## Skill rows in screen order: TeamFile skill index (pace, stamina, aggression, resilience,
## keeping, tackling, passing, shooting).
const ST_SKILLS := [0, 1, 3, 2, 7, 6, 4, 5]

var side := 0
var refused := ""   # why the last swap was refused (a suspended or injured player), shown on the pick view
var side_name := "PLAYER 1"
var view := View.SQUAD
var team: TeamFile.Team
var _picks: Array = []           # PICK rows: the whole squad, by position
var _squad: Array = []           # SQUAD rows: players with a shirt, in shirt order
var _selected: TeamFile.Player   # PICK: first player of a swap
var _stats_player: TeamFile.Player
var _stats_from := View.SQUAD
var _text := {}
var _kit: Texture2D
var _hover := ""
var _formation: Array = []       # 10 outfield points (pitch units), one per role 2-11
var _roles: Array = []           # the tactic's ten roles, all 152 points each (TacticFile)
## v2 (owner, 8 Dec: "make them slightly move ... showing the area the players will be moving
## in"): with menu animation on, a ball goes round the pitch and the players move to the
## tactic's spots for it, as they do in a match: the tactic has a spot for each of 12 ball zones
## (3 columns of 4 rows, OriginalTactics.ball_sector) when the ball is loose; shown mirrored, as
## for the side attacking the top (the ball in zone c is drawn at (912, 1392) less the zone's
## centre). The ball's round: up the middle, down the left, up the right. Still pictures show
## FORMATION_CELL, as before.
const TOUR := [5, 6, 7, 11, 10, 9, 8, 4, 0, 1, 2, 3, 7, 6]
const TOUR_HOLD := 1.6           # seconds at each zone, half of it moving on
## Tactic cell drawn in the formation picture (see the header comment).
const FORMATION_CELL := 5


func _ready() -> void:
	super._ready()
	focus_mode = Control.FOCUS_ALL
	grab_focus.call_deferred()
	var gt := GameText.decode(OriginalBinary.file("text.eng"))
	for s in ["SquadOptions", "EditPlayer"]:
		_text[s] = gt.sections.get(s, PackedStringArray())
	team = own if own != null else OriginalAssets.match_team_copy(side)
	var pal := Kits.palette(OriginalBinary.file("master.dex"))
	var kit := own.kit_of(0) if own != null else OriginalAssets.side_kit(side)
	if not kit.is_empty() and pal.size() == Kits.COLOURS:
		var img := Kits.icon(OriginalBinary.file("kit%dico.iff" % (mini(kit.style, 5) + 1)),
			pal[kit.main & 15].colour, pal[kit.second & 15].colour)
		if img:
			var bg := img.get_pixel(0, 0)
			for y in img.get_height():
				for x in img.get_width():
					if img.get_pixel(x, y) == bg:
						img.set_pixel(x, y, Color(0, 0, 0, 0))
			_kit = ImageTexture.create_from_image(img)
	_refresh()


func _t(section: String, i: int, fallback: String) -> String:
	var s: PackedStringArray = _text.get(section, PackedStringArray())
	return s[i].strip_edges().to_upper() if i < s.size() and s[i].strip_edges() != "" else fallback


func _refresh() -> void:
	_squad.clear()
	if team == null:
		return
	_squad = BestLineup.by_number(team)   # v2 (18 Dec): G, D, M, F, numbered in that order
	_scroll_squad(0)
	_picks = team.players.duplicate()
	if Settings.get_value("match", "position_numbers"):   # by position, the best first
		_picks.sort_custom(func(a, b):
			if a.position != b.position: return a.position < b.position
			var ra := PlayerRating.of(a)
			var rb := PlayerRating.of(b)
			return ra > rb if ra != rb else a.name < b.name)
	_formation.clear()
	_roles.clear()
	var roles := TacticList.roles(team.default_tactic)
	for r in roles:
		_formation.append(r[FORMATION_CELL])
		_roles.append(r)
	queue_redraw()


func draw_screen() -> void:
	match view:
		View.SQUAD: _draw_squad()
		View.PICK: _draw_pick()
		View.STATS: _draw_stats()


# --- SQUAD -------------------------------------------------------------------------------

func _sq_y(i: int) -> float:
	return roundf(68.6 + i * 9.6)


func _draw_squad() -> void:
	fill_rect(Rect2(9, 33, 302, 188), GREYA)
	fill_rect(Rect2(10, 34, 301, 187), GREY6)
	_raised(Rect2(12, 36, 157, 17), GREY6, GREYA, DARK)
	if team:   # v2 (owner, 8 Dec): the team's overall in a badge
		label(Rect2(16, 40, 120, 10), "TEAM OVERALL", GoalFont.Style.SMALL_SILVER, Color.WHITE, true)
		PlayerFaces.team_badge(self, Vector2(152, 44.5), 24, PlayerRating.team_overall(team))
	_blue(Rect2(SQ_NO, 58, 19, 7), "")
	label(Rect2(SQ_NO, 58, 19, 8), _t("SquadOptions", 1, "NO."), GoalFont.Style.SMALL_SILVER)
	_blue(Rect2(SQ_NAME, 58, 113, 7), "")
	label(Rect2(SQ_NAME, 58, 113, 8), _t("SquadOptions", 2, "PLAYER"), GoalFont.Style.SMALL_SILVER)
	_blue(Rect2(SQ_POS, 58, 20, 7), "")
	label(Rect2(SQ_POS, 58, 20, 8), _t("SquadOptions", 3, "POS"), GoalFont.Style.SMALL_SILVER)
	for i in SQ_ROWS:
		var y := _sq_y(i)
		_raised(Rect2(SQ_NO, y, 19, 7), GREY6, GREYA, DARK)
		_blue(Rect2(SQ_NAME, y, 113, 7), "sq%d" % (i + _sq_top))
		_raised(Rect2(SQ_POS, y, 20, 7), GREY6, GREYA, DARK)
		if i < _squad.size():
			var p: TeamFile.Player = _squad[i + _sq_top]
			label(Rect2(SQ_NO, y, 19, 8), str(BestLineup.number(p, team)), GoalFont.Style.SMALL_SILVER)
			var starred := PlayerFaces.star_colour(PlayerRating.of(p)).a > 0.0
			label(Rect2(SQ_NAME + 2, y, 101 if starred else 109, 8), p.name.to_upper() + Captains.mark(p, team), GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
			PlayerFaces.star(self, Vector2(SQ_NAME + 108, y + 3.5), 3.5, PlayerRating.of(p), Time.get_ticks_msec() / 1000.0)
			label(Rect2(SQ_POS, y, 20, 8), _pos_letter(p), GoalFont.Style.SMALL_SILVER)
	if _squad.size() > SQ_ROWS:   # how far down the list this is
		var track := Rect2(171, _sq_y(0), 3, SQ_ROWS * 9.6)
		fill_rect(track, DARK)
		fill_rect(Rect2(track.position + Vector2(0, track.size.y * _sq_top / _squad.size()), Vector2(3, track.size.y * SQ_ROWS / _squad.size())), GREYA)
	# Right-hand panel: side, kit, formation, tactic, buttons.
	_raised(Rect2(176, 37, 132, 182), GREY6, GREYA, DARK)
	_inset(NAME_BAR, BLUE4)
	label(NAME_BAR, side_name, GoalFont.Style.SMALL_ORANGE)
	if _kit:
		draw_texture(_kit, KIT_AT)
	_raised(Rect2(180, 78, 21, 91), GREY6, GREYA, DARK)
	_raised(Rect2(280, 78, 21, 91), GREY6, GREYA, DARK)
	fill_rect(PITCH.grow(2), DARK)
	fill_rect(Rect2(PITCH.end.x, PITCH.position.y - 2, 2, PITCH.size.y + 4), Color8(0xcc, 0xcc, 0xcc))
	fill_rect(PITCH, GREEN)
	_draw_formation()
	for b in [[TACTIC_L, "tactic_l", -1], [TACTIC_R, "tactic_r", 1]]:
		_raised(b[0], GREY6.lightened(0.12) if _hover == b[1] else GREY6, GREYA, DARK)
		_arrow(b[0].get_center(), b[2])
	_inset(TACTIC_NAME, DARK)
	label(TACTIC_NAME, TacticList.short_name(team.default_tactic) if team else "?", GoalFont.Style.BIG_SILVER)
	_blue(EDIT_B, "edit_tactic")
	label(Rect2(EDIT_B.position, Vector2(73, 8)), "MOVE PLAYERS", GoalFont.Style.SMALL_ORANGE)
	_big_button(PICK_B, _t("SquadOptions", 25, "PICK PLAYERS"), "pick")
	_big_button(OK_B, _t("SquadOptions", 11, "OK"), "ok")


## v2 (owner, 8 Dec): rating stars by the names of players rated 85 and over (PlayerFaces); those
## of 90 and over turn and glint, so the screen is redrawn each frame.
func _process(delta: float) -> void:
	super(delta)
	queue_redraw()


## Where role index i (0-9: roles 2-11) stands now, in pitch units, and the ball (index -1).
func _spot(i: int) -> Vector2:
	if not ModernStyle.animated() or _roles.size() != _formation.size():
		return Vector2(456, 870) if i < 0 else _formation[i]
	var t := Time.get_ticks_msec() / 1000.0 / TOUR_HOLD
	var k := int(t) % TOUR.size()
	var f := clampf((fmod(t, 1.0) - 0.5) * 2.0, 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)
	var a: int = TOUR[k]
	var b: int = TOUR[(k + 1) % TOUR.size()]
	if i < 0:
		var centre := func(c: int) -> Vector2: return Vector2(912, 1392) - Vector2(c / 4 * 304 + 152, c % 4 * 348 + 174)
		return (centre.call(a) as Vector2).lerp(centre.call(b), f)
	return (_roles[i][a] as Vector2).lerp(_roles[i][b], f)


func _draw_formation() -> void:
	if team == null:
		return
	var xi := team.lineup()
	var at := func(p: Vector2) -> Vector2:
		return PITCH.position + Vector2(p.x / TacticFile.PITCH.x * PITCH.size.x, p.y / TacticFile.PITCH.y * PITCH.size.y)
	if ModernStyle.animated():
		var bp: Vector2 = at.call(_spot(-1))
		draw_rect(Rect2(bp.x - 1.5, bp.y - 1.5, 3, 3), Color.WHITE)
	for p in xi:
		var spot: Vector2
		if p.shirt >= 2 and p.shirt - 2 < _formation.size():
			spot = at.call(_spot(p.shirt - 2))
		elif p.shirt == 1:
			spot = Vector2(PITCH.get_center().x, PITCH.end.y - 5)
		else:
			continue
		label(Rect2(spot.x - 6, spot.y - 4, 12, 8), str(BestLineup.number(p, team)), GoalFont.Style.SMALL_ORANGE)


func _pos_letter(p: TeamFile.Player) -> String:
	return _t("SquadOptions", 14 + clampi(p.position, 0, 3), TeamFile.POSITIONS[clampi(p.position, 0, 3)])


func _arrow(c: Vector2, dir: int) -> void:
	var tip := c + Vector2(4 * dir, 0)
	draw_colored_polygon([tip, c + Vector2(-2 * dir, -4), c + Vector2(-2 * dir, 4)], LIGHT)


# --- PICK --------------------------------------------------------------------------------

func _pk_y(i: int) -> float:
	return roundf(58 + i * 9.5)


func _draw_pick() -> void:
	fill_rect(Rect2(9, 31, 302, 13), PICK_EDGE)
	fill_rect(Rect2(12, 34, 297, 9), PICK_BG)
	label(Rect2(12, 33, 297, 10), _t("SquadOptions", 25, "PICK PLAYERS"), GoalFont.Style.BIG_SILVER, TEXT_GREEN)
	fill_rect(Rect2(9, 46, 302, 174), PICK_EDGE)
	fill_rect(Rect2(10, 47, 301, 172), PICK_BG)
	for col in PK_COLS:
		fill_rect(Rect2(col[0], 47, 91, 7), PICK_HEAD)
		fill_rect(Rect2(col[1], 47, 21, 7), PICK_HEAD)
		fill_rect(Rect2(col[2], 47, 21, 7), PICK_HEAD)
	var players: Array = _picks
	for i in PK_ROWS * 2:
		var col: Array = PK_COLS[i / PK_ROWS]
		var y := _pk_y(i % PK_ROWS)
		var id := "pk%d" % i
		var face := MAGENTA
		if i < players.size() and players[i] == _selected:
			face = MAGENTA_HI
		elif _hover == id:
			face = MAGENTA.lightened(0.2)
		fill_rect(Rect2(col[0] - 1, y - 1, 93, 9), PICK_DARK)
		fill_rect(Rect2(col[0] - 1, y - 1, 92, 1), MAGENTA_HI)
		fill_rect(Rect2(col[0] - 1, y - 1, 1, 8), MAGENTA_HI)
		fill_rect(Rect2(col[0], y, 91, 7), face)
		for x in [col[1], col[2]]:
			fill_rect(Rect2(x - 1, y - 1, 23, 9), PICK_DARK)
			fill_rect(Rect2(x - 1, y - 1, 22, 1), PICK_EDGE)
			fill_rect(Rect2(x - 1, y - 1, 1, 8), PICK_EDGE)
			fill_rect(Rect2(x, y, 21, 7), PICK_BG)
		if i < players.size():
			var p: TeamFile.Player = players[i]
			var starred := PlayerFaces.star_colour(PlayerRating.of(p)).a > 0.0
			label(Rect2(col[0] + 2, y, 79 if starred else 87, 8), p.name.to_upper() + Captains.mark(p, team), GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
			PlayerFaces.star(self, Vector2(col[0] + 85, y + 3.5), 3.5, PlayerRating.of(p), Time.get_ticks_msec() / 1000.0)
			label(Rect2(col[1], y, 21, 8), _pos_letter(p), GoalFont.Style.SMALL_SILVER, TEXT_GREEN)
			if p.shirt > 0:
				label(Rect2(col[2], y, 21, 8), str(BestLineup.number(p, team)), GoalFont.Style.SMALL_SILVER, TEXT_GREEN)
	fill_rect(Rect2(10, 195, 301, 24), PICK_BG)
	_inset(Rect2(17, 199, 55, 15), PICK_BG)
	_inset(Rect2(78, 199, 165, 15), PICK_BG)
	if _selected:
		label(Rect2(78, 199, 165, 15), _selected.name.to_upper(), GoalFont.Style.SMALL_SILVER, TEXT_GREEN)
	fill_rect(Rect2(PK_OK.position + Vector2(2, 2), PK_OK.size + Vector2(2, 2)), PICK_DARK)
	fill_rect(PK_OK.grow(2), PICK_HEAD.lightened(0.4))
	fill_rect(PK_OK, PICK_HEAD.lightened(0.15) if _hover == "pk_ok" else PICK_HEAD)
	label(PK_OK, _t("SquadOptions", 11, "OK"), GoalFont.Style.BIG_SILVER, TEXT_GREEN)


## Two clicks swap two players' shirts and roles (v2's reading of the screen, unverified).
func _out() -> Dictionary:
	if own != null:
		return own_out
	return OriginalAssets.unavailable[side] if side < OriginalAssets.unavailable.size() else {}


func _team_changed() -> void:
	if own != null:
		changed.emit()
	else:
		OriginalAssets.match_team_changed(side)


## The pace he runs with (DefenderPace).
func _pace(p: TeamFile.Player) -> int:
	return DefenderPace.in_match(p, own_spec if own != null else OriginalAssets.side_spec(side))


func _pick(i: int) -> void:
	if team == null or i >= team.players.size():
		return
	var p: TeamFile.Player = _picks[i]
	if _selected == null:
		_selected = p
	elif _selected == p:
		_selected = null
	else:
		# A suspended or injured player (a career match) can't go into the eleven.
		var out := _out()
		if (p.shirt <= 11 and out.has(_selected.name.to_upper())) or (_selected.shirt <= 11 and out.has(p.name.to_upper())):
			var who := _selected if out.has(_selected.name.to_upper()) else p
			refused = "%s IS %s" % [who.name.to_upper(), String(out[who.name.to_upper()]).get_slice(" ", 0)]
			_selected = null
			queue_redraw()
			return
		# Nor an outfield player in goal while a career's squad has a goalkeeper who can play (22 Dec).
		var goes: TeamFile.Player = _selected if p.shirt == 1 else (p if _selected.shirt == 1 else null)
		if goes != null and goes.position != 0 and (own != null or not OriginalAssets.c26_match.is_empty()) and team.players.any(func(q): return q.position == 0 and not out.has(q.name.to_upper())):
			refused = "%s ISN'T A GOALKEEPER" % goes.name.to_upper()
			_selected = null
			queue_redraw()
			return
		refused = ""
		var shirt := p.shirt
		var role := p.role
		p.shirt = _selected.shirt
		p.role = _selected.role
		_selected.shirt = shirt
		_selected.role = role
		_selected = null
		_team_changed()
		_refresh()
	queue_redraw()


# --- STATS -------------------------------------------------------------------------------

func _st_y(i: int) -> float:
	return roundf(59 + i * 12.45)


func _draw_stats() -> void:
	var p := _stats_player
	fill_rect(Rect2(19, 31, 292, 190), STAT_EDGE)
	fill_rect(Rect2(20, 32, 291, 188), STAT_BG)
	fill_rect(Rect2(24, 34, 283, 18), Color8(0x33, 0x33, 0x44))
	fill_rect(Rect2(24, 34, 282, 3), STAT_EDGE)
	fill_rect(Rect2(24, 34, 3, 17), Color8(0xee, 0xff, 0xff))
	fill_rect(Rect2(27, 37, 277, 12), STAT_BG)
	label(Rect2(27, 37, 277, 12), _t("EditPlayer", 0, "PLAYER STATISTICS"))
	fill_rect(Rect2(24, 54, 283, 140), BLACK)
	fill_rect(Rect2(25, 55, 281, 138), STAT_BG)
	for i in ST_ROWS:
		var y := _st_y(i)
		fill_rect(Rect2(35, y - 1, 116, 10), BLACK)
		fill_rect(Rect2(35, y - 1, 115, 1), STAT_LABEL_HI)
		fill_rect(Rect2(35, y - 1, 1, 9), STAT_LABEL_HI)
		fill_rect(Rect2(36, y, 114, 7), STAT_LABEL)
		label(Rect2(36, y, 114, 8), _t("EditPlayer", 2 + i, "?"), GoalFont.Style.SMALL_SILVER)
		fill_rect(Rect2(171, y - 1, 125, 10), Color8(0xaa, 0xaa, 0xbb))
		fill_rect(Rect2(172, y, 123, 7), STAT_VALUE if i < 3 else BLACK)
		if p == null:
			continue
		match i:
			0: label(Rect2(172, y, 123, 8), p.name.to_upper() + Captains.mark(p, team), GoalFont.Style.SMALL_ORANGE)
			1: label(Rect2(172, y, 123, 8), str(BestLineup.number(p, team)) if p.shirt > 0 else "", GoalFont.Style.SMALL_ORANGE)
			2: label(Rect2(172, y, 123, 8), _t("SquadOptions", 21 + clampi(p.position, 0, 3), "?"), GoalFont.Style.SMALL_ORANGE)
			_: _bar(y, (_pace(p) if i == 3 else int(p.skills[ST_SKILLS[i - 3]])) if p.skills.size() == 8 else 0)
	fill_rect(Rect2(24, 196, 283, 22), BLACK)
	fill_rect(Rect2(25, 197, 281, 20), STAT_BG)
	_inset(Rect2(33, 200, 70, 12), STAT_BG)
	_inset(Rect2(232, 200, 70, 12), STAT_BG)
	# v2 (owner, 5 Dec; wage 6 Dec): the player's overall rating and value in the two boxes, empty in the
	# original's footage (PlayerRating, C26Market).
	if p != null:
		label(Rect2(34, 202, 68, 8), "OVERALL %d" % PlayerRating.of(p), GoalFont.Style.SMALL_ORANGE)
		# Value and weekly wage (C26Market.wage) share the right box.
		label(Rect2(233, 202, 68, 8), "%s %s" % [C26Market.money(PlayerRating.value_of(p)).to_upper(), C26Market.wage_text(PlayerRating.with_tier(PlayerRating.as_dict(p), team.name if team else ""), true)], GoalFont.Style.SMALL_ORANGE)
	var d := ST_DONE
	fill_rect(Rect2(d.position + Vector2(-1, -1), d.size + Vector2(4, 4)), BLACK)
	fill_rect(Rect2(d.position - Vector2(3, 3), Vector2(d.size.x + 3, 3)), STAT_LABEL_HI)
	fill_rect(Rect2(d.position - Vector2(3, 3), Vector2(3, d.size.y + 3)), STAT_LABEL_HI)
	fill_rect(d, STAT_LABEL.lightened(0.15) if _hover == "done" else STAT_LABEL)
	label(d, _t("EditPlayer", 1, "DONE"))


## Skill bar: 2-pixel segments every 3 pixels; purple, then green, then yellow as in the footage.
func _bar(y: float, skill: int) -> void:
	var n := roundi(clampf(skill, 0, TeamFile.SKILL_MAX) * 40.0 / TeamFile.SKILL_MAX)
	for k in n:
		var c := Color8(0x99, 0x44, 0xaa) if k < 7 else (Color8(0x22, 0xcc, 0x22) if k < 26 else Color8(0xff, 0xff, 0x99))
		fill_rect(Rect2(176 + k * 3, y + 1, 2, 5), c)


func _open_stats(p: TeamFile.Player) -> void:
	_stats_player = p
	_stats_from = view
	view = View.STATS
	_hover = "done"
	queue_redraw()


# --- drawing helpers ---------------------------------------------------------------------

func _raised(r: Rect2, fill_colour: Color, light: Color, dark: Color) -> void:
	var o := r.grow(1)
	fill_rect(o, dark)
	fill_rect(Rect2(o.position, Vector2(o.size.x - 1, 1)), light)
	fill_rect(Rect2(o.position, Vector2(1, o.size.y - 1)), light)
	fill_rect(r, fill_colour)


func _inset(r: Rect2, fill_colour: Color) -> void:
	var o := r.grow(1)
	fill_rect(o, BLACK)
	fill_rect(Rect2(o.position.x, o.end.y - 1, o.size.x, 1), GREYA)
	fill_rect(Rect2(o.end.x - 1, o.position.y, 1, o.size.y), GREYA)
	fill_rect(r, fill_colour)


func _blue(r: Rect2, id: String) -> void:
	var o := r.grow(1)
	fill_rect(o, DARK)
	fill_rect(Rect2(o.position, Vector2(o.size.x - 1, 1)), BLUE_LIGHT)
	fill_rect(Rect2(o.position, Vector2(1, o.size.y - 1)), BLUE_LIGHT)
	fill_rect(r, BLUE4.lightened(0.15) if id != "" and _hover == id else BLUE4)


func _big_button(face: Rect2, text: String, id: String) -> void:
	var o := face.grow(3)
	fill_rect(Rect2(o.position + Vector2(3, 3), o.size), BLACK)
	fill_rect(o, DARK)
	fill_rect(Rect2(o.position, Vector2(o.size.x - 1, 3)), BLUE_TOP)
	fill_rect(Rect2(o.position, Vector2(3, o.size.y - 1)), BLUE_LIGHT)
	fill_rect(face, BLUE4.lightened(0.15) if _hover == id else BLUE4)
	label(face, fit_lines(text, face.size.x - 2), GoalFont.Style.BIG_ORANGE)


# --- input -------------------------------------------------------------------------------

func _areas() -> Array:
	var out := []
	match view:
		View.SQUAD:
			for i in mini(_squad.size(), SQ_ROWS):
				out.append([Rect2(SQ_NAME, _sq_y(i), 113, 7), "sq%d" % (i + _sq_top)])
			out.append_array([[TACTIC_L, "tactic_l"], [TACTIC_R, "tactic_r"], [EDIT_B, "edit_tactic"], [PICK_B, "pick"], [OK_B, "ok"]])
		View.PICK:
			for i in mini(team.players.size() if team else 0, PK_ROWS * 2):
				var col: Array = PK_COLS[i / PK_ROWS]
				out.append([Rect2(col[0], _pk_y(i % PK_ROWS), 91, 7), "pk%d" % i])
			out.append([PK_OK, "pk_ok"])
		View.STATS:
			out.append([ST_DONE, "done"])
	return out


func _hit(p: Vector2) -> String:
	for a in _areas():
		if (a[0] as Rect2).grow(1).has_point(p):
			return a[1]
	return ""


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var id := _hit(to_amiga(event.position))
		if id != _hover:
			_hover = id
			queue_redraw()
	elif event is InputEventMouseButton and event.pressed:
		var id := _hit(to_amiga(event.position))
		if event.button_index == MOUSE_BUTTON_RIGHT:
			_stats_for(id)
		elif event.button_index == MOUSE_BUTTON_LEFT and id != "":
			_press(id)
		elif view == View.SQUAD and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_scroll_squad(-2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 2)
			_hover = _hit(to_amiga(event.position))
	elif event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_Y:
		_stats_for(_hover)
		accept_event()
	elif event.is_action_pressed("ui_accept"):
		_press(_hover if _hover != "" else _default_button())
		accept_event()
	elif event.is_action_pressed("ui_cancel"):
		_back()
		accept_event()
	else:
		for action in ["ui_up", "ui_down", "ui_left", "ui_right"]:
			if event.is_action_pressed(action):
				_move(action)
				accept_event()
				return


func _default_button() -> String:
	return {View.SQUAD: "ok", View.PICK: "pk_ok", View.STATS: "done"}[view]


## v2 (the owner, 31 Dec: "can't select reserve players here in list"): the squad list goes on past the bench to the reserves, scrolling.
var _sq_top := 0


func _scroll_squad(d: int) -> void:
	_sq_top = clampi(_sq_top + d, 0, maxi(_squad.size() - SQ_ROWS, 0))
	queue_redraw()


## Onto row n of the squad, in sight.
func _to_squad_row(n: int) -> void:
	_hover = "sq%d" % n
	_sq_top = clampi(_sq_top, n - SQ_ROWS + 1, n)
	_scroll_squad(0)


var _last_row := ""   # the squad row left for PICK PLAYERS (right on the list)


## Pad/keys: step through the screen's areas in order.
func _move(action: String) -> void:
	var ids := []
	for a in _areas():
		ids.append(a[1])
	if ids.is_empty():
		return
	var i := ids.find(_hover)
	if view == View.PICK and _hover.begins_with("pk") and _hover != "pk_ok" and action in ["ui_left", "ui_right"]:
		var n := int(_hover.substr(2))
		n = n + PK_ROWS if n < PK_ROWS else n - PK_ROWS
		_hover = "pk%d" % n if ("pk%d" % n) in ids else _hover
	elif view == View.SQUAD and _hover.begins_with("tactic") and action in ["ui_left", "ui_right"]:
		_press("tactic_l" if action == "ui_left" else "tactic_r")
		return
	# the owner (7 Dec): right from the squad list jumps to PICK PLAYERS (it took a scroll past every
	# row); left from PICK PLAYERS goes back to the row you were on, from OK to PICK PLAYERS.
	elif view == View.SQUAD and (_hover == "" or _hover.begins_with("sq")) and action == "ui_right" and "pick" in ids:
		if _hover.begins_with("sq"):
			_last_row = _hover
		_hover = "pick"
	elif view == View.SQUAD and _hover == "pick" and action == "ui_left":
		_hover = _last_row if _last_row in ids else (ids[0] if String(ids[0]).begins_with("sq") else _hover)
	elif view == View.SQUAD and _hover == "ok" and action == "ui_left" and "pick" in ids:
		_hover = "pick"
	elif view == View.SQUAD and _hover.begins_with("sq") and int(_hover.substr(2)) + (1 if action == "ui_down" else -1) in range(_squad.size()):
		_to_squad_row(int(_hover.substr(2)) + (1 if action == "ui_down" else -1))
	elif view == View.SQUAD and not _hover.begins_with("sq") and not _squad.is_empty() and (_hover in ["", "ok"] and action == "ui_down" or _hover == "tactic_l" and action == "ui_up"):
		_to_squad_row(0 if action == "ui_down" else _squad.size() - 1)
	else:
		if view == View.SQUAD and _hover.begins_with("sq"):   # off an end of the list
			i = ids.find("tactic_l") - 1 if action == "ui_down" else 0
		i = i + 1 if action in ["ui_down", "ui_right"] else (i - 1 if i >= 0 else ids.size() - 1)
		_hover = ids[posmod(i, ids.size())]
	queue_redraw()


func _stats_for(id: String) -> void:
	if id.begins_with("sq"):
		_open_stats(_squad[int(id.substr(2))])
	elif id.begins_with("pk") and id != "pk_ok":
		_open_stats(_picks[int(id.substr(2))])


func _press(id: String) -> void:
	match id:
		"ok":
			closed.emit()
		"pick":
			view = View.PICK
			_selected = null
			_hover = "pk_ok"
		"pk_ok":
			view = View.SQUAD
			_selected = null
			_hover = "pick"
			_refresh()
		"done":
			view = _stats_from
			_hover = "sq%d" % _squad.find(_stats_player) if view == View.SQUAD and _stats_player in _squad else ""   # still on him
		"swap":   # PICK PLAYERS with him chosen: then the man to change places with
			view = View.PICK
			_selected = _stats_player
			refused = ""
			_hover = "pk%d" % maxi(_picks.find(_stats_player), 0)
		"tactic_l", "tactic_r":
			team.default_tactic = TacticList.next(team.default_tactic, 1 if id == "tactic_r" else -1)
			if Settings.get_value("match", "best_eleven"):
				BestLineup.reseat(team)   # v2 (18 Dec): the eleven keep to their own lines
			_team_changed()
			_refresh()
		"edit_tactic":
			_edit_tactic()
		_ when id.begins_with("sq"):
			_open_stats(_squad[int(id.substr(2))])
		_ when id.begins_with("pk"):
			_pick(int(id.substr(2)))
	queue_redraw()


## The page for the player's own tactics, over this one.
func _edit_tactic() -> void:
	if team == null or _roles.size() != 10:
		return
	var page := TacticEditor.new()
	page.from = TacticList.valid(team.default_tactic)
	page.team = team
	add_child(page)
	page.closed.connect(func(ti: int):
		page.queue_free()
		if ti >= 0:
			team.default_tactic = ti
			if Settings.get_value("match", "best_eleven"):
				BestLineup.reseat(team)
			_team_changed()
		_refresh()
		_hover = "edit_tactic"
		grab_focus())


func _back() -> void:
	match view:
		View.STATS: _press("done")
		View.PICK: _press("pk_ok")
		_: closed.emit()


## The pointer rolls to the button chosen by keys or pad (AmigaScreen).
func focus_rect() -> Rect2:
	for a in _areas():
		if a[1] == _hover:
			return a[0]
	return Rect2()
