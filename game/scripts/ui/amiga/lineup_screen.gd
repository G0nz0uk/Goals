class_name LineupScreen
extends TeamSheetScreen
## v2 (the owner, 27 Dec, with a picture of the television's: "after that screen can you show something like this too for each team? we can
## skip it if we press fire"): after the line-ups side by side, a page for each side: its eleven on a pitch in the tactic's lines, facing
## down the screen, and beside it the manager, the last five results and the substitutes. The home side first; fire goes on, and so does
## each page by itself after HOLD. Option match/lineup_pages. modern/modern_lineup.gd is the modern menus' drawing of it.

const HOLD := 10.0
const SUIT := Color8(0x22, 0x24, 0x2c)
const LETTERS := {"W": Color8(0x1f, 0x9d, 0x45), "D": Color8(0x7c, 0x80, 0x88), "L": Color8(0xc0, 0x35, 0x30)}
const SMALL_WORDS := ["VAN", "DE", "DA", "DI", "DER", "DEN", "DOS", "EL", "AL", "LA", "LE", "MAC", "ST.", "SAN", "TEN"]

var side := 0
var spots: Array = []        # [player, across (0-1), up the pitch (0 his goal, 1 the front line)]
var bench: Array = []
var form: Array = []         # "W", "D", "L", the latest last
var match_name := ""


func _ready() -> void:
	super._ready()
	var t: TeamFile.Team = _teams[side]
	if t == null:
		return
	var squad := BestLineup.by_number(t)
	spots = placed(t, squad.slice(0, 11))
	bench = squad.slice(11)
	var about := results(side)
	form = about[0]
	match_name = about[1]


func _process(delta: float) -> void:
	super._process(delta)
	if _age > HOLD:
		_age = -1000.0
		done.emit()


## Each of the eleven's place: his tactic's line, spread across in the order the tactic has them, the ones it has further up a little ahead.
static func placed(t: TeamFile.Team, xi: Array) -> Array:
	var lines := BestLineup.lines_of(t.default_tactic)
	var roles := TacticList.roles(t.default_tactic)
	var rows := [[], [], []]
	var out := []
	for i in xi.size():
		var p: TeamFile.Player = xi[i]
		var r := p.shirt - 2
		if r < 0:
			out.append([p, 0.5, 0.0])
		elif r < lines.size() and r < roles.size():
			var mid := Vector2.ZERO
			for q in roles[r]:
				mid += q / roles[r].size()
			rows[int(lines[r])].append([p, mid])
		else:
			rows[clampi(p.position - 1, 0, 2)].append([p, Vector2(i, 0)])
	for l in 3:
		var row: Array = rows[l]
		row.sort_custom(func(a, b): return a[1].x > b[1].x)     # they face us: his left is our right
		var deep := 0.0
		for e in row:
			deep += e[1].y / row.size()
		for i in row.size():
			var step := minf(0.27, 0.82 / maxf(row.size() - 1, 1))
			out.append([row[i][0], 0.5 + (i - (row.size() - 1) / 2.0) * step, (l + 1) / 3.0 + clampf((deep - row[i][1].y) / 1392.0, -0.045, 0.045)])
	return out


## The name on his plate: without his first name or initial.
static func surname(name: String) -> String:
	var n := name.strip_edges().to_upper()
	var dot := n.find(".")
	if dot >= 0 and dot <= 2 and dot < n.length() - 1:
		return n.substr(dot + 1).strip_edges()
	var words := n.split(" ", false)
	return " ".join(words.slice(1)) if words.size() > 1 and not words[0] in SMALL_WORDS else n


## [a match side's last five results in what is being played, the latest last; what is being played].
static func results(s: int) -> Array:
	var played := []             # [goals for, against]
	if not OriginalAssets.c26_match.is_empty():
		var c := C26Career.current(C26Career.slot)
		if c == null:
			return [[], ""]
		var m: Dictionary = OriginalAssets.c26_match
		var id := c.club if s == 0 else String(m.away if m.home == c.club else m.home)
		for f in C26View.fixtures(c, id):
			if f.played:
				played.append([int(f.hg), int(f.ag)] if f.home == id else [int(f.ag), int(f.hg)])
		var comp := ""
		match String(m.kind):
			"league": comp = String(c.season.s.divisions[int(m.ref[0])].name)
			"cup": comp = "%s %s" % [C26View.competition_name(c, String(m.ref[0])), String(c.season.s.cups[m.ref[0]].rounds[int(m.ref[1])].name)]
			_: comp = "%s PLAY-OFFS" % m.ref[0]
		if played.is_empty():    # a club from abroad: its own league
			for i in c.season.s.get("abroad", []).size():
				if c.season.s.abroad[i].teams.has(id):
					for r in c.season.abroad_table(i):
						if String(r.team) == id:
							return [r.form, comp.to_upper()]
		return [_letters(played), comp.to_upper()]
	if OriginalAssets.intl_match >= 0:
		var t := Tournament.load_from()
		if t == null or OriginalAssets.intl_match >= t.fixtures.size():
			return [[], ""]
		var f: Dictionary = t.fixtures[OriginalAssets.intl_match]
		var ti := int(f.home if (s == 0) != OriginalAssets.intl_swapped else f.away)
		for x in t.fixtures:
			if x.played and (int(x.home) == ti or int(x.away) == ti):
				played.append([int(x.hg), int(x.ag)] if int(x.home) == ti else [int(x.ag), int(x.hg)])
		return [_letters(played), t.occasion(OriginalAssets.intl_match).to_upper()]
	if OriginalAssets.league_fixture >= 0 and not OriginalAssets.career_match:
		var l := League.load_from()
		if l == null or OriginalAssets.league_fixture >= l.fixtures.size():
			return [[], ""]
		var f: Dictionary = l.fixtures[OriginalAssets.league_fixture]
		var ti := int(f.home if (s == 0) != OriginalAssets.league_swapped else f.away)
		for x in l.fixtures:
			if x.played and (int(x.home) == ti or int(x.away) == ti):
				played.append([int(x.home_goals), int(x.away_goals)] if int(x.home) == ti else [int(x.away_goals), int(x.home_goals)])
		return [_letters(played), l.name.to_upper()]
	return [[], ""]


static func _letters(played: Array) -> Array:
	return played.slice(-5).map(func(g): return "W" if g[0] > g[1] else ("L" if g[0] < g[1] else "D"))


func manager_head() -> Texture2D:
	var t: TeamFile.Team = _teams[side]
	var man := TeamFile.Player.new()
	man.name = "MANAGER " + t.manager.strip_edges()      # PlayerFaces.manager_key
	return PlayerFaces.head(man, SUIT, t.name)


func _head_of(p: TeamFile.Player) -> Texture2D:
	return PlayerFaces.head(p, PlayerFaces.keeper_shirt(side) if p.shirt == 1 else _shirts[side], _teams[side].name, side)


func draw_screen() -> void:
	var t: TeamFile.Team = _teams[side]
	panel(Rect2(6, 6, 308, 220), PANEL)
	if _kits[side]:
		draw_texture_rect(_kits[side], Rect2(11, 9, 24, 22), false)
	label(Rect2(40, 10, 150, 12), t.name.to_upper() if t else "", GoalFont.Style.BIG_SILVER, Color.WHITE, false, true)
	label(Rect2(40, 22, 260, 9), (match_name + "  " if match_name != "" else "") + _tactics[side], GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
	if t:
		PlayerFaces.team_badge(self, Vector2(300, 20), 24, PlayerRating.team_overall(t))
	var g := Rect2(11, 35, 208, 186)
	for i in 8:
		fill_rect(Rect2(g.position.x, g.position.y + i * g.size.y / 8, g.size.x, g.size.y / 8 + 0.5), Color8(0x2c, 0x86, 0x30) if i % 2 else Color8(0x27, 0x7a, 0x2b))
	var chalk := Color(1, 1, 1, 0.45)
	for r in [g.grow(-3), Rect2(g.position.x + 54, g.position.y + 3, 100, 34), Rect2(g.position.x + 82, g.position.y + 3, 44, 13)]:
		draw_rect(r, chalk, false, 1.0)
	for e in spots:
		var p: TeamFile.Player = e[0]
		var at := Vector2(g.position.x + e[1] * g.size.x, g.position.y + 26 + e[2] * 148)
		var head := _head_of(p)
		if head:
			draw_texture_rect(head, Rect2(at.x - 12, at.y - 19, 24, 19.5), false)
		var plate := Rect2(clampf(at.x - 24, g.position.x + 1, g.end.x - 49), at.y, 48, 9)
		var leads := Captains.of(t) == p
		fill_rect(plate, Color8(0x8a, 0x5a, 0x10) if leads else DARK)
		label(plate, "%d %s%s" % [BestLineup.number(p, t), surname(p.name), Captains.mark(p, t)], GoalFont.Style.SMALL_SILVER, Color.WHITE)
	if t == null:
		return
	var x := 225.0
	label(Rect2(x, 37, 84, 9), "MANAGER", GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
	var boss := manager_head()
	if boss:
		draw_texture_rect(boss, Rect2(x, 47, 24, 19.5), false)
	label(Rect2(x + 27, 52, 58, 9), t.manager.to_upper(), GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
	var y := 72.0
	if not form.is_empty():
		label(Rect2(x, y, 84, 9), "LAST RESULTS", GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
		for i in form.size():
			var b := Rect2(x + i * 16, y + 11, 13, 11)
			fill_rect(b, LETTERS[form[i]])
			label(b, form[i], GoalFont.Style.SMALL_SILVER)
		y += 28
	label(Rect2(x, y, 84, 9), "SUBSTITUTES", GoalFont.Style.SMALL_ORANGE, Color.WHITE, false, true)
	for i in mini(bench.size(), int((218 - y - 10) / 11)):
		label(Rect2(x, y + 11 + i * 11, 14, 9), str(BestLineup.number(bench[i], t)), GoalFont.Style.SMALL_ORANGE, Color.WHITE, true)
		label(Rect2(x + 18, y + 11 + i * 11, 66, 9), surname(bench[i].name), GoalFont.Style.SMALL_SILVER, Color.WHITE, false, true)
	panel(Rect2(110, 230, 100, 18), PANEL)
	label(Rect2(110, 231, 100, 16), "PRESS FIRE", GoalFont.Style.BIG_ORANGE)
