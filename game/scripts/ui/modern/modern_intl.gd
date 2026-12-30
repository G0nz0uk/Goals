extends Control
## The modern style's International screens (owner, 11 Dec: "it's awful presentation, no team
## ratings, kits, flags, it just all a bit flat and boring"). v2's own; the original-style lists
## (main.gd _intl_menu, _intl_pick, _intl_table with c26_list.gd) stay for Menu style ORIGINAL.
## One control, three views (`view`):
##  - "menu": the World Finals and the European Finals as big cards (a drawn trophy, the format, the
##    favourites' flags), and the tournament in progress (your nation, its next match);
##  - "pick": every nation as a card (flag, name, confederation, rating), filtered by tabs
##    (in the tournament, all, by confederation) and by typing; the nation in focus is shown
##    large on the right: flag, rating, both kits, its best players;
##  - "hub": the tournament: your nation, the next match (flag v flag), the groups as cards
##    (flags, P W D L GD PTS, the places that go through) or the knockout as a bracket that
##    meets at the final.
## Flags are NationFlags' (v2's drawings). chosen(id) carries the choice; main.gd acts on it:
## menu "world", "euro", "africa", "continue", "exit"; pick "nation:<spec>", "watch", "back";
## hub "play", "skip", "stats", "exit", "view:groups", "view:knockout", "view:results", and "view:playoffs" in the Nations
## League (owner, 23 Dec), whose groups are shown a league at a time.
## Mouse, keys and pad: the arrows move the focus to the nearest choice that way; fire chooses;
## Escape (B) goes back; on "pick" typing searches and Page Up / Page Down (L1 / R1) change tab.

signal chosen(id: String)

var view := "menu"
var note := ""
var tournament: Tournament
var kind := "world"            # pick: the tournament being started
var levels := MatchLevels.options()   # pick: its computer and keeper level (MatchLevels, 28 Dec)
var hub_view := "groups"       # hub: "groups" or "knockout" (and the Nations Series's "playoffs")
var _league := 0               # hub: the Nations Series's league shown in "groups"

const CONFS := ["UEFA", "CONMEBOL", "CONCACAF", "CAF", "AFC", "OFC"]
const TROPHY_GOLD := Color8(0xe8, 0xbf, 0x4a)
const TROPHY_SILVER := Color8(0xd8, 0xe0, 0xe8)
const KIND_COLOURS := {"world": [Color8(0x7a, 0x5a, 0x10), Color8(0x1d, 0x4d, 0x2e)],
	"euro": [Color8(0x1a, 0x3a, 0x8a), Color8(0x10, 0x1c, 0x44)],
	"africa": [Color8(0x9a, 0x3c, 0x12), Color8(0x1c, 0x4a, 0x22)],
	"nations": [Color8(0x5a, 0x1e, 0x7a), Color8(0x14, 0x3a, 0x5a)]}
const KIND_NAMES := {"world": ["World Finals", "The best of every continent"], "euro": ["European Finals", "Europe's finest"],
	"africa": ["African Finals", "Africa's champions"], "nations": ["Nations Series", "Up or down"]}
const KIND_TEXT := {
	"world": ["48 nations in 12 groups of four", "The top two and the eight best thirds go through",
		"Round of 32 to the final: 104 matches"],
	"euro": ["24 nations in 6 groups of four", "The top two and the four best thirds go through",
		"Round of 16 to the final: 51 matches"],
	"africa": ["24 nations in 6 groups of four", "The top two and the four best thirds go through",
		"Round of 16, third place, final: 52 matches"],
	"nations": ["54 nations in four leagues, A to D", "Everyone at home and away in the group",
		"Two-legged ties, then the finals: 184 matches"]}

static var _ratings := {}      # spec -> rating
static var _teams := {}        # spec -> TeamFile.Team
static var _fields := {}       # kind -> default field

var _u := 1.0
var _hot: Array = []           # [[id, Rect2]] drawn this frame, for the pointer and the keys
var _focus := ""
var _hover := ""
var _born := 0.0
## Flags go on a layer of their own, smoothly filtered (the menus' pixel art is drawn without
## smoothing): [[texture, Rect2]] gathered while drawing.
var _layer: Control
var _flag_jobs: Array = []

# pick
var _tabs: Array = []          # [[id, label]]
var _tab := 0
var _query := ""
var _list: Array = []          # nations on show: [{spec, name, conf, in_field}]
var _scroll := 0
var _cols := 3
var _grid := Rect2()
var _shown := 0                # the nation in the panel: the last card pointed at or moved to


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_ARROW
	resized.connect(queue_redraw)
	_born = ModernStyle.clock()
	grab_focus.call_deferred()
	set_process(ModernStyle.animated())
	_layer = Control.new()
	_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_layer.draw.connect(func():
		for j in _flag_jobs:
			_layer.draw_texture_rect(j[0], j[1], false)
			_layer.draw_rect(j[1], Color(1, 1, 1, 0.18), false, maxf(_u, 1.0)))
	add_child(_layer)
	if view == "pick":
		_tabs = [["field", "In the tournament"], ["all", {"world": "All nations", "euro": "All of Europe", "africa": "All of Africa", "nations": "All of Europe"}[kind]]]
		if kind == "nations":
			for l in 4:
				_tabs.append(["league:%d" % l, "League " + Tournament.LEAGUES[l]])
		if kind == "world":
			for c in CONFS:
				_tabs.append([c, c])
		_load()
		_focus = "card:0"
	elif view == "menu":
		_focus = "continue" if tournament else "world"
	else:
		if tournament and tournament.kind == "nations":
			_league = Tournament.league_of(maxi(tournament._group_of(_human_team(tournament)), 0))
		_focus = "play" if tournament and tournament.next_index() >= 0 else "view:" + ("knockout" if hub_view == "groups" else "groups")
	queue_redraw()


func _process(_d: float) -> void:
	queue_redraw()


# ---- data ----

static func team(spec: String) -> TeamFile.Team:
	if not _teams.has(spec):
		_teams[spec] = Teams.find(spec)
	return _teams[spec]


static func rating(spec: String) -> int:
	if not _ratings.has(spec):
		var t := team(spec)
		_ratings[spec] = TeamCatalogue.rating(t, spec) if t else 0
	return _ratings[spec]


static func field(k: String) -> Array:
	var key := "%s%s" % [k, Settings.get_value("teams", "russia")]
	if not _fields.has(key):
		_fields[key] = Tournament.default_field(k)
	return _fields[key]


static func flag(name: String, spec := "") -> Texture2D:
	var t := team(spec) if spec != "" else null
	return NationFlags.texture(name, [ModernStyle.kit_colour(t), ModernStyle.kit_colour(t, true)])


func _load() -> void:
	var in_field := {}
	for n in field(kind):
		in_field[n.spec] = true
	var tab: String = _tabs[_tab][0]
	_list = []
	for n in Tournament.eligible(kind):
		var inside: bool = in_field.has(n.spec)
		if _query != "":
			if not String(n.name).to_lower().contains(_query.to_lower()):
				continue
		elif tab == "field" and not inside:
			continue
		elif tab in CONFS and n.conf != tab:
			continue
		var conf := String(n.conf)
		if kind == "nations" and inside:   # its group instead: they are all UEFA's
			var g := Tournament.nations_group(n.name)
			if _query == "" and tab.begins_with("league:") and (g < 0 or Tournament.league_of(g) != int(tab.get_slice(":", 1))):
				continue
			if g >= 0:
				conf = "Group " + String(Tournament.NATIONS_GROUPS[g][0])
		elif _query == "" and tab.begins_with("league:"):
			continue
		_list.append({"spec": n.spec, "name": n.name, "conf": conf, "in_field": inside})
	_list.sort_custom(func(a, b): return rating(a.spec) > rating(b.spec) if rating(a.spec) != rating(b.spec) else String(a.name) < String(b.name))
	_scroll = 0
	_shown = 0


# ---- drawing helpers ----

func _hotspot(id: String, r: Rect2) -> void:
	_hot.append([id, r])


func _lit(id: String) -> bool:
	return _hover == id or (_focus == id and has_focus())


func _button(id: String, r: Rect2, s: String, primary := false) -> void:
	_hotspot(id, r)
	ModernStyle.button(self, r, s, _u, _lit(id), primary)


func _flag(tex: Texture2D, r: Rect2) -> void:
	draw_rect(Rect2(r.position + Vector2(2, 2) * _u, r.size), Color(0, 0, 0, 0.35))
	_flag_jobs.append([tex, r])


func _rating_tag(r: Rect2, value: int) -> void:
	ModernStyle.tag(self, r, str(value), _u, Color(1, 1, 1, 0.1).lerp(Color(ModernStyle.ZONES.up, 0.55), clampf((value - 40) / 40.0, 0, 1)))


func _gradient(r: Rect2, top: Color, bottom: Color, radius: float) -> void:
	ModernStyle.box(self, r, bottom, radius)
	var steps := 12
	for i in steps:
		var t := float(i) / steps
		var band := Rect2(r.position.x + radius * 0.3, r.position.y + r.size.y * t, r.size.x - radius * 0.6, r.size.y / steps + 1)
		if i == 0:
			band = band.grow_individual(0, -radius * 0.3, 0, 0)
		draw_rect(band, Color(top.lerp(bottom, t), 0.9))


## A trophy drawn by v2 (not either cup's real shape): World Finals a golden figure holding a globe
## on a green-banded base, the European Finals a silver cup with handles.
func _trophy(k: String, c: Vector2, h: float) -> void:
	var s := h / 100.0
	var p := func(x: float, y: float) -> Vector2: return c + Vector2(x, y) * s
	if k == "world":
		var gold := TROPHY_GOLD
		var dark := gold.darkened(0.35)
		draw_rect(Rect2(p.call(-16, 34), Vector2(32, 16) * s), dark)
		draw_rect(Rect2(p.call(-16, 38), Vector2(32, 3) * s), Color8(0x1d, 0x7a, 0x3e))
		draw_rect(Rect2(p.call(-16, 44), Vector2(32, 3) * s), Color8(0x1d, 0x7a, 0x3e))
		draw_colored_polygon(PackedVector2Array([p.call(-14, 34), p.call(14, 34), p.call(6, 6), p.call(16, -14), p.call(-16, -14), p.call(-6, 6)]), gold)
		draw_colored_polygon(PackedVector2Array([p.call(-6, 6), p.call(0, -6), p.call(6, 6), p.call(2, 30), p.call(-2, 30)]), dark)
		draw_circle(p.call(0, -30), 19 * s, gold)
		draw_arc(p.call(0, -30), 19 * s, 0, TAU, 32, dark, 1.5 * s, true)
		draw_arc(p.call(0, -30), 11 * s, PI * 0.1, PI * 0.9, 16, dark, 1.5 * s, true)
		draw_line(p.call(-19, -30), p.call(19, -30), dark, 1.5 * s, true)
		draw_circle(p.call(-6, -38), 4 * s, Color(1, 1, 1, 0.45))
	elif k == "nations":   # v2's own: a tall silver cup of four bands, one for each league
		var dark := TROPHY_SILVER.darkened(0.45)
		draw_rect(Rect2(p.call(-20, 40), Vector2(40, 10) * s), Color8(0x24, 0x1a, 0x36))
		for i in 4:
			var y := 38.0 - i * 21.0
			var w := 9.0 + i * 5.0
			draw_colored_polygon(PackedVector2Array([p.call(-w, y), p.call(w, y), p.call(w + 5, y - 19), p.call(-w - 5, y - 19)]), TROPHY_SILVER.darkened(0.08 * (3 - i)))
			draw_line(p.call(-w - 4, y - 19), p.call(w + 4, y - 19), dark, 1.5 * s, true)
		draw_colored_polygon(PackedVector2Array([p.call(-20, -40), p.call(-13, -40), p.call(-5, 36), p.call(-7, 36)]), Color(1, 1, 1, 0.35))
	elif k == "africa":   # v2's own: a round golden bowl on a tall foot
		var gold := Color8(0xd9, 0x9a, 0x2e)
		var dark := gold.darkened(0.4)
		draw_rect(Rect2(p.call(-20, 40), Vector2(40, 10) * s), Color8(0x2a, 0x1c, 0x14))
		draw_colored_polygon(PackedVector2Array([p.call(-12, 40), p.call(12, 40), p.call(4, 14), p.call(-4, 14)]), dark)
		draw_circle(p.call(0, -14), 27 * s, gold)
		draw_rect(Rect2(p.call(-22, -46), Vector2(44, 18) * s), gold)
		draw_rect(Rect2(p.call(-25, -48), Vector2(50, 6) * s), gold.lightened(0.35))
		for i in 5:
			var x := -20.0 + i * 8.0
			draw_colored_polygon(PackedVector2Array([p.call(x, -18), p.call(x + 4, -28), p.call(x + 8, -18)]), dark)
		draw_circle(p.call(-9, -4), 4 * s, Color(1, 1, 1, 0.4))
	else:
		var silver := TROPHY_SILVER
		var dark := silver.darkened(0.4)
		draw_rect(Rect2(p.call(-18, 38), Vector2(36, 12) * s), Color8(0x2a, 0x2a, 0x30))
		draw_colored_polygon(PackedVector2Array([p.call(-10, 38), p.call(10, 38), p.call(4, 20), p.call(-4, 20)]), dark)
		draw_colored_polygon(PackedVector2Array([p.call(-22, -40), p.call(22, -40), p.call(16, 4), p.call(6, 20), p.call(-6, 20), p.call(-16, 4)]), silver)
		for side in [-1.0, 1.0]:
			draw_arc(p.call(side * 25, -18), 11 * s, -PI / 2 if side > 0 else PI / 2, PI / 2 if side > 0 else PI * 1.5, 20, silver, 4 * s, true)
		draw_line(p.call(-22, -40), p.call(22, -40), Color.WHITE, 2 * s, true)
		draw_colored_polygon(PackedVector2Array([p.call(-14, -34), p.call(-8, -34), p.call(-6, 8), p.call(-10, 4)]), Color(1, 1, 1, 0.4))


func _title(s: String, sub: String) -> void:
	var m := 40 * _u
	ModernStyle.text(self, Rect2(m, 26 * _u, size.x * 0.6, 46 * _u), s, 36 * _u, ModernStyle.TEXT, 0)
	if sub != "":
		ModernStyle.text(self, Rect2(m, 70 * _u, size.x * 0.6, 24 * _u), sub, 17 * _u, ModernStyle.DIM, 0)
	draw_rect(Rect2(m, 98 * _u, 64 * _u, 3 * _u), ModernStyle.ACCENT)


func _draw() -> void:
	_u = ModernStyle.unit(size)
	_hot = []
	_flag_jobs = []
	ModernStyle.page(self, size)
	match view:
		"pick":
			_draw_pick()
		"hub":
			_draw_hub()
		_:
			_draw_menu()
	if _layer:
		_layer.queue_redraw()


# ---- menu ----

func _draw_menu() -> void:
	var m := 40 * _u
	_title("International", "The World Finals, the European Finals, the African Finals and the Nations Series")
	var top := 124 * _u
	var bottom := size.y - 96 * _u
	var progress_h := 132 * _u if tournament else 0.0
	var ch := bottom - top - (progress_h + 16 * _u if tournament else 0.0)
	var kinds: Array = Tournament.KINDS.keys()
	var cw := (size.x - 2 * m - 20 * _u * (kinds.size() - 1)) / kinds.size()
	for i in kinds.size():
		var k: String = kinds[i]
		var r := Rect2(m + i * (cw + 20 * _u), top, cw, ch)
		var a := ModernStyle.enter(i, _born)
		r.position.y += (1.0 - a) * 30 * _u
		_kind_card(k, r)
	if tournament:
		_progress_card(Rect2(m, bottom - progress_h, size.x - 2 * m, progress_h))
	var y := size.y - 72 * _u
	_button("exit", Rect2(m, y, 200 * _u, 48 * _u), "BACK")
	var info := note if note != "" else "Choose a tournament, then your nation.  Knockout matches go to extra time and penalties."
	ModernStyle.text(self, Rect2(m + 220 * _u, y, size.x - 2 * m - 440 * _u, 48 * _u), info, 16 * _u,
		ModernStyle.ACCENT if note != "" else ModernStyle.DIM, 1)


func _kind_card(k: String, r: Rect2) -> void:
	_hotspot(k, r)
	var lit := _lit(k)
	ModernStyle.box(self, r, ModernStyle.CARD, 16 * _u, ModernStyle.ACCENT if lit else ModernStyle.CARD_EDGE, (2.5 if lit else 1.0) * _u)
	var head := Rect2(r.position, Vector2(r.size.x, minf(150 * _u, r.size.y * 0.45)))
	_gradient(head.grow(-3 * _u), KIND_COLOURS[k][0], KIND_COLOURS[k][1], 13 * _u)
	var bob := sin(ModernStyle.clock() * 1.6 + (0.0 if k == "world" else 1.5)) * 3 * _u if ModernStyle.animated() and lit else 0.0
	_trophy(k, Vector2(head.position.x + 52 * _u, head.get_center().y + bob), head.size.y * 0.75)
	var tx := head.position.x + 98 * _u
	ModernStyle.text(self, Rect2(tx, head.position.y + head.size.y * 0.22, head.end.x - tx - 20 * _u, 44 * _u),
		KIND_NAMES[k][0], 28 * _u, Color.WHITE, 0)
	ModernStyle.text(self, Rect2(tx, head.position.y + head.size.y * 0.22 + 44 * _u, head.end.x - tx - 20 * _u, 26 * _u),
		KIND_NAMES[k][1], 16 * _u, Color(1, 1, 1, 0.75), 0)
	var start := Rect2(head.end.x - 150 * _u, head.end.y - 46 * _u, 130 * _u, 34 * _u)
	ModernStyle.box(self, start, ModernStyle.ACCENT if lit else Color(1, 1, 1, 0.14), 17 * _u)
	ModernStyle.text(self, start, "START  ›", 16 * _u, ModernStyle.DARK_TEXT if lit else Color.WHITE, 1)
	var y := head.end.y + 14 * _u
	for line in KIND_TEXT[k]:
		draw_circle(Vector2(r.position.x + 30 * _u, y + 12 * _u), 3 * _u, ModernStyle.ACCENT)
		ModernStyle.text(self, Rect2(r.position.x + 44 * _u, y, r.size.x - 64 * _u, 24 * _u), line, 17 * _u, ModernStyle.TEXT, 0)
		y += 28 * _u
	# The favourites.
	var fav: Array = field(k).duplicate()
	fav.sort_custom(func(a, b): return rating(a.spec) > rating(b.spec))
	var room := r.end.y - y - 16 * _u
	if room < 70 * _u or fav.is_empty():
		return
	y += 6 * _u
	ModernStyle.text(self, Rect2(r.position.x + 24 * _u, y, 300 * _u, 20 * _u), "THE FAVOURITES", 13 * _u, ModernStyle.DIM, 0)
	y += 24 * _u
	var n := 5   # six until there were four cards (23 Dec)
	var gap := 10 * _u
	var fw := minf((r.size.x - 48 * _u - gap * (n - 1)) / n, 72 * _u)
	var fh := fw * 2.0 / 3.0
	var x0 := r.position.x + 24 * _u
	for i in mini(n, fav.size()):
		var f: Dictionary = fav[i]
		var fr := Rect2(x0 + i * (fw + gap), y, fw, fh)
		_flag(flag(f.name, f.spec), fr)
		ModernStyle.text(self, Rect2(fr.position.x - 4 * _u, fr.end.y + 3 * _u, fw + 8 * _u, 18 * _u), String(f.name), 12 * _u, ModernStyle.TEXT, 1)
		ModernStyle.text(self, Rect2(fr.position.x, fr.end.y + 20 * _u, fw, 16 * _u), str(rating(f.spec)), 12 * _u, ModernStyle.DIM, 1)


func _progress_card(r: Rect2) -> void:
	var t := tournament
	_hotspot("continue", r)
	var lit := _lit("continue")
	ModernStyle.box(self, r, Color(ModernStyle.ACCENT, 0.14 if lit else 0.08), 16 * _u, ModernStyle.ACCENT if lit else Color(ModernStyle.ACCENT, 0.4), (2.5 if lit else 1.0) * _u)
	var mine := _human_team(t)
	var x := r.position.x + 24 * _u
	if mine >= 0:
		var fr := Rect2(x, r.get_center().y - 36 * _u, 108 * _u, 72 * _u)
		_flag(flag(t.team_name(mine), String(t.teams[mine].spec)), fr)
		x = fr.end.x + 22 * _u
	else:
		_trophy(t.kind, Vector2(x + 40 * _u, r.get_center().y), r.size.y * 0.8)
		x += 100 * _u
	ModernStyle.text(self, Rect2(x, r.position.y + 18 * _u, 500 * _u, 22 * _u), "IN PROGRESS", 13 * _u, ModernStyle.ACCENT, 0)
	ModernStyle.text(self, Rect2(x, r.position.y + 40 * _u, 560 * _u, 38 * _u),
		"%s%s" % [_kind_name(t.kind), (": " + t.team_name(mine)) if mine >= 0 else ": watching"], 28 * _u, ModernStyle.TEXT, 0)
	var line := ""
	if t.completed():
		line = "%s are the champions" % t.team_name(t.champion())
	elif t.next_index() >= 0:
		line = "Next: %s  ·  %s" % [_fixture_line(t, t.next_index()), _stage_text(t, t.next_index())]
	ModernStyle.text(self, Rect2(x, r.position.y + 80 * _u, r.end.x - x - 260 * _u, 26 * _u), line, 17 * _u, ModernStyle.DIM, 0)
	ModernStyle.button(self, Rect2(r.end.x - 224 * _u, r.get_center().y - 24 * _u, 200 * _u, 48 * _u), "CONTINUE", _u, lit, true)


static func _kind_name(k: String) -> String:
	return {"world": "World Finals", "africa": "African Finals", "nations": "Nations Series"}.get(k, "European Finals")


static func _human_team(t: Tournament) -> int:
	for i in t.teams.size():
		if bool(t.teams[i].human):
			return i
	return -1


static func _fixture_line(t: Tournament, i: int) -> String:
	var f: Dictionary = t.fixtures[i]
	return "%s v %s" % [t.team_name(f.home), t.team_name(f.away)]


static func _stage_text(t: Tournament, i: int) -> String:
	var f: Dictionary = t.fixtures[i]
	if String(f.stage) == "group":
		var per_day := maxi(t.groups.size() * 2, 1)
		return "Group %s, matchday %d" % [t.group_name(int(f.group)), int(f.get("md", i / per_day + 1))]
	return stage_title(String(f.stage)) + (", leg %d" % int(f.leg) if f.has("leg") else "")


const STAGE_TITLES := {"group": "Group stage", "r32": "Round of 32", "r16": "Round of 16", "qf": "Quarter-finals",
	"sf": "Semi-finals", "third": "Third place", "final": "Final", "po": "Play-offs"}
static func stage_title(stage: String) -> String:
	return STAGE_TITLES.get(stage, stage.capitalize())


# ---- pick ----

func _draw_pick() -> void:
	var m := 40 * _u
	_title("%s: choose your nation" % _kind_name(kind), "The strongest first.  League A plays for the trophy, the others to go up." if kind == "nations" else
		"The strongest first.  A nation from outside the %d takes the place of the weakest of its confederation." % field(kind).size())
	var panel_w := 360 * _u
	var search := Rect2(size.x - m - panel_w, 44 * _u, panel_w, 46 * _u)
	ModernStyle.field(self, search, _query, "Type a nation's name to search", _u, _query != "")
	# Tabs.
	var x := m
	var ty := 116 * _u
	if _query != "":
		ModernStyle.text(self, Rect2(m, ty, 700 * _u, 40 * _u), "%d nations match \"%s\"   ·   Escape clears the search" % [_list.size(), _query], 17 * _u, ModernStyle.DIM, 0)
	else:
		for i in _tabs.size():
			var s: String = _tabs[i][1]
			var w := ModernStyle.font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, int(15 * _u)).x + 26 * _u
			var r := Rect2(x, ty, w, 40 * _u)
			if r.end.x > size.x - m - panel_w - 20 * _u:
				break
			_hotspot("tab:%d" % i, r)
			var on := i == _tab
			ModernStyle.box(self, r, ModernStyle.ACCENT if on else (ModernStyle.BUTTON_HOVER if _lit("tab:%d" % i) else ModernStyle.BUTTON), r.size.y / 2.0)
			ModernStyle.text(self, r, s, 15 * _u, ModernStyle.DARK_TEXT if on else ModernStyle.TEXT, 1)
			x = r.end.x + 6 * _u
	# Cards.
	_grid = Rect2(m, 168 * _u, size.x - 2 * m - panel_w - 20 * _u, size.y - 96 * _u - 168 * _u - 12 * _u)
	ModernStyle.box(self, _grid, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	_cols = clampi(int(_grid.size.x / (270 * _u)), 2, 5)
	var inner := _grid.grow_individual(-12 * _u, -10 * _u, -26 * _u, -10 * _u)
	var gap := 10 * _u
	var cw := (inner.size.x - gap * (_cols - 1)) / _cols
	var chh := 64 * _u
	var vis := _visible_rows()
	var rows := ceili(_list.size() / float(_cols))
	_scroll = clampi(_scroll, 0, maxi(rows - vis, 0))
	for i in _list.size():
		var row := i / _cols - _scroll
		if row < 0 or row >= vis:
			continue
		var r := Rect2(inner.position.x + (i % _cols) * (cw + gap), inner.position.y + row * (chh + gap), cw, chh)
		var a := ModernStyle.enter(i % (vis * _cols), _born)
		r.position.x += (1.0 - a) * 20 * _u
		_nation_card(r, i)
	if _list.is_empty():
		ModernStyle.text(self, _grid, "No nation's name has \"%s\" in it" % _query if _query != "" else "No nations", 19 * _u, ModernStyle.DIM, 1)
	if rows > vis:
		var track := Rect2(_grid.end.x - 14 * _u, _grid.position.y + 12 * _u, 5 * _u, _grid.size.y - 24 * _u)
		ModernStyle.box(self, track, Color(1, 1, 1, 0.06), 3 * _u)
		var h := maxf(track.size.y * vis / rows, 24 * _u)
		ModernStyle.box(self, Rect2(track.position.x, track.position.y + (track.size.y - h) * _scroll / maxf(rows - vis, 1), track.size.x, h), Color(1, 1, 1, 0.35), 3 * _u)
	# The nation in focus.
	if _hover.begins_with("card:"):
		_shown = int(_hover.get_slice(":", 1))
	elif _focus.begins_with("card:") and not _hover.begins_with("choose"):
		_shown = int(_focus.get_slice(":", 1))
	var shown := _shown if _shown < _list.size() else -1
	var panel := Rect2(size.x - m - panel_w, 116 * _u, panel_w, size.y - 96 * _u - 116 * _u - 12 * _u)
	_nation_panel(panel, shown)
	var y := size.y - 72 * _u
	_button("back", Rect2(m, y, 130 * _u, 48 * _u), "BACK")
	_button("random", Rect2(m + 142 * _u, y, 210 * _u, 48 * _u), "RANDOM NATION")
	_button("watch", Rect2(m + 364 * _u, y, 230 * _u, 48 * _u), "NO NATION: WATCH")
	var lw := 230 * _u
	for i in 2:
		_button("level:%d" % i, Rect2(size.x - m - (2 - i) * lw - (1 - i) * 12 * _u, y, lw, 48 * _u), "%s: %s" % [["COMPUTER", "KEEPERS"][i], String(MatchLevels.NAMES[levels[i]]).to_upper()])
	ModernStyle.text(self, Rect2(m + 600 * _u, y, size.x - 2 * m - 600 * _u - 2 * lw - 20 * _u, 48 * _u),
		"PgUp / PgDn: the next tab", 15 * _u, ModernStyle.DIM, 1)


func _visible_rows() -> int:
	return maxi(int((_grid.size.y - 20 * _u + 10 * _u) / (74 * _u)), 1)


func _nation_card(r: Rect2, i: int) -> void:
	var n: Dictionary = _list[i]
	var id := "card:%d" % i
	_hotspot(id, r)
	var focused := _focus == id and has_focus()
	var hover := _hover == id
	ModernStyle.box(self, r, ModernStyle.BUTTON_HOVER if hover or focused else Color(1, 1, 1, 0.05), 10 * _u,
		ModernStyle.ACCENT if focused else Color(1, 1, 1, 0.06), (2.0 if focused else 1.0) * _u)
	var fh := r.size.y - 24 * _u
	var fr := Rect2(r.position.x + 12 * _u, r.position.y + 12 * _u, fh * 1.5, fh)
	_flag(flag(n.name, n.spec), fr)
	var tx := fr.end.x + 12 * _u
	var tag_w := 48 * _u
	ModernStyle.text(self, Rect2(tx, r.position.y + 8 * _u, r.end.x - tx - tag_w - 18 * _u, 28 * _u), String(n.name), 18 * _u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(tx, r.position.y + 35 * _u, r.end.x - tx - tag_w - 18 * _u, 20 * _u),
		String(n.conf) + ("" if n.in_field else "  ·  not drawn"), 13 * _u, ModernStyle.DIM, 0)
	_rating_tag(Rect2(r.end.x - tag_w - 10 * _u, r.get_center().y - 13 * _u, tag_w, 26 * _u), rating(n.spec))


func _nation_panel(r: Rect2, i: int) -> void:
	ModernStyle.box(self, r, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	if i < 0 or i >= _list.size():
		ModernStyle.text(self, r, "Choose a nation", 18 * _u, ModernStyle.DIM, 1)
		return
	var n: Dictionary = _list[i]
	var t := team(n.spec)
	var pad := 20 * _u
	var fw := r.size.x - 2 * pad
	var fh := minf(fw * 2.0 / 3.0, r.size.y * 0.24)
	fw = fh * 1.5
	var fr := Rect2(r.get_center().x - fw / 2, r.position.y + pad, fw, fh)
	_flag(flag(n.name, n.spec), fr)
	var y := fr.end.y + 10 * _u
	ModernStyle.text(self, Rect2(r.position.x + pad, y, r.size.x - 2 * pad, 36 * _u), String(n.name), 28 * _u, ModernStyle.TEXT, 1)
	y += 36 * _u
	ModernStyle.text(self, Rect2(r.position.x + pad, y, r.size.x - 2 * pad, 20 * _u),
		"%s  ·  %s" % [n.conf, "in the tournament" if n.in_field else "takes the weakest %s nation's place" % n.conf], 14 * _u, ModernStyle.DIM, 1)
	y += 26 * _u
	# Rating and kits.
	var rt := rating(n.spec)
	var cx := r.position.x + pad + 34 * _u
	var cy := y + 28 * _u
	draw_circle(Vector2(cx, cy), 28 * _u, Color(1, 1, 1, 0.08))
	draw_arc(Vector2(cx, cy), 28 * _u, -PI / 2, -PI / 2 + TAU * clampf(rt / 99.0, 0, 1), 48, ModernStyle.skill_colour(int(rt * 2)), 4 * _u, true)
	ModernStyle.text(self, Rect2(cx - 28 * _u, cy - 18 * _u, 56 * _u, 36 * _u), str(rt), 24 * _u, ModernStyle.TEXT, 1)
	ModernStyle.text(self, Rect2(cx - 40 * _u, cy + 30 * _u, 80 * _u, 16 * _u), "RATING", 11 * _u, ModernStyle.DIM, 1)
	if t:
		for k in 2:
			var icon := ModernStyle.kit_icon(t, k)
			var kx := r.position.x + pad + 100 * _u + k * 90 * _u
			if icon:
				draw_texture_rect(icon, Rect2(kx, y + 2 * _u, 58 * _u, 50 * _u), false)
			ModernStyle.text(self, Rect2(kx - 10 * _u, cy + 30 * _u, 78 * _u, 16 * _u), "HOME" if k == 0 else "AWAY", 11 * _u, ModernStyle.DIM, 1)
	y += 84 * _u
	if t == null:
		return
	ModernStyle.text(self, Rect2(r.position.x + pad, y, r.size.x - 2 * pad, 20 * _u), "THE BEST PLAYERS", 13 * _u, ModernStyle.DIM, 0)
	y += 24 * _u
	var best: Array = t.players.duplicate()
	best.sort_custom(func(a, b): return PlayerRating.of(a) > PlayerRating.of(b))
	var line_h := 23 * _u
	var room := int((r.end.y - pad - 52 * _u - y) / line_h)
	for k in mini(clampi(room, 0, 6), best.size()):
		var p: TeamFile.Player = best[k]
		var ly := y + k * line_h
		ModernStyle.text(self, Rect2(r.position.x + pad, ly, 24 * _u, line_h), TeamFile.POSITIONS[p.position] if p.position < 4 else "?", 14 * _u, ModernStyle.ACCENT, 0)
		ModernStyle.text(self, Rect2(r.position.x + pad + 28 * _u, ly, r.size.x - 2 * pad - 70 * _u, line_h), p.name, 15 * _u, ModernStyle.TEXT, 0)
		ModernStyle.text(self, Rect2(r.end.x - pad - 40 * _u, ly, 40 * _u, line_h), str(PlayerRating.of(p)), 15 * _u, ModernStyle.TEXT, 2)
	_button("choose", Rect2(r.position.x + pad, r.end.y - pad - 46 * _u, r.size.x - 2 * pad, 46 * _u), "PLAY AS " + String(n.name).to_upper(), true)


# ---- hub ----

func _draw_hub() -> void:
	var t := tournament
	var m := 40 * _u
	var mine := _human_team(t)
	var next := t.next_index()
	var stage := "Champions decided" if t.completed() else (_stage_text(t, next) if next >= 0 else "")
	var tx := m
	if mine >= 0:
		_flag(flag(t.team_name(mine), String(t.teams[mine].spec)), Rect2(m, 30 * _u, 84 * _u, 56 * _u))
		tx = m + 100 * _u
	var views := ["groups", "playoffs", "knockout", "results"] if t.kind == "nations" else ["groups", "knockout", "results"]
	var tw := (130 if t.kind == "nations" else 150) * _u
	if t.completed() and mine >= 0 and t.move_text(mine) != "":
		stage = t.move_text(mine)
	ModernStyle.text(self, Rect2(tx, 26 * _u, minf(size.x * 0.5, size.x - m - views.size() * (tw + 8 * _u) - tx), 44 * _u), "%s%s" % [_kind_name(t.kind), (": " + t.team_name(mine)) if mine >= 0 else ""], 34 * _u, ModernStyle.TEXT, 0)
	ModernStyle.text(self, Rect2(tx, 68 * _u, size.x * 0.5, 22 * _u), stage, 17 * _u, ModernStyle.DIM, 0)
	# GROUPS / KNOCKOUT / RESULTS (results: main.gd's list of every match with its scorers).
	for k in views.size():
		var v: String = views[k]
		var r := Rect2(size.x - m - (views.size() - k) * (tw + 8 * _u) + 8 * _u, 40 * _u, tw, 42 * _u)
		var on := hub_view == v
		_hotspot("view:" + v, r)
		ModernStyle.box(self, r, ModernStyle.ACCENT if on else (ModernStyle.BUTTON_HOVER if _lit("view:" + v) else ModernStyle.BUTTON), r.size.y / 2.0,
			Color(1, 1, 1, 0.5) if _lit("view:" + v) and not on else Color(0, 0, 0, 0), 1.5 * _u)
		ModernStyle.text(self, r, "PLAY-OFFS" if v == "playoffs" else v.to_upper(), 16 * _u, ModernStyle.DARK_TEXT if on else ModernStyle.TEXT, 1)
	var banner := Rect2(m, 108 * _u, size.x - 2 * m, 132 * _u)
	_banner(banner)
	var area := Rect2(m, banner.end.y + 14 * _u, size.x - 2 * m, size.y - 96 * _u - banner.end.y - 20 * _u)
	if hub_view == "groups":
		_groups(area)
	elif hub_view == "playoffs":
		_playoffs(area)
	else:
		_bracket(area)
	var y := size.y - 72 * _u
	_button("exit", Rect2(m, y, 200 * _u, 48 * _u), "EXIT")
	_button("stats", Rect2(m + 216 * _u, y, 200 * _u, 48 * _u), "STATS")
	if TrophyScreen.won(t):
		_button("trophy", Rect2(m + 432 * _u, y, 200 * _u, 48 * _u), "TROPHY")
	if next >= 0:
		var mine_next := t.human_in(next)
		_button("play", Rect2(size.x - m - 240 * _u, y, 240 * _u, 48 * _u), "PLAY" if mine_next else "PLAY (QUICK)", true)
		_button("skip", Rect2(size.x - m - 496 * _u, y, 240 * _u, 48 * _u), "SKIP TO MY MATCH" if mine >= 0 else "SKIP")
	# The small "Last:" line only for a save from before the banner showed it (no last_index).
	var old_line := t.last_index < 0 and t.last_result != ""
	var info := note if note != "" else (("Last: " + t.last_result) if old_line else "")
	# Your injured and banned players (18 Dec), where they are missed most: by PLAY.
	var absent := t.absent_lines(mine) if mine >= 0 and note == "" else []
	if not absent.is_empty():
		info = "; ".join(absent.slice(0, 3)) + ("; and %d more" % (absent.size() - 3) if absent.size() > 3 else "")
	if note == "" and old_line and not t.last_details.is_empty():
		var scorers := MatchDetails.line({"goals": t.last_details.get("goals", [])})
		if scorers != "":
			info += "  ·  " + scorers
	ModernStyle.text(self, Rect2(m + 432 * _u, y, size.x - 2 * m - 432 * _u - (512 * _u if next >= 0 else 0.0), 48 * _u), info, 15 * _u,
		ModernStyle.ACCENT if note != "" else (Color8(0xe0, 0x6f, 0x5f) if not absent.is_empty() else ModernStyle.DIM), 1)


func _banner(r: Rect2) -> void:
	var t := tournament
	var cols: Array = KIND_COLOURS[t.kind]
	_gradient(r, Color(cols[0], 0.85), Color(cols[1], 0.85), 16 * _u)
	var next := t.next_index()
	var mid := r.get_center()
	if t.completed():
		var champ := t.champion()
		_trophy(t.kind, Vector2(r.position.x + 70 * _u, mid.y), r.size.y * 0.85)
		_flag(flag(t.team_name(champ), String(t.teams[champ].spec)), Rect2(mid.x - 300 * _u, mid.y - 33 * _u, 99 * _u, 66 * _u))
		ModernStyle.text(self, Rect2(mid.x - 180 * _u, mid.y - 34 * _u, 600 * _u, 44 * _u), t.team_name(champ), 36 * _u, Color.WHITE, 0)
		ModernStyle.text(self, Rect2(mid.x - 180 * _u, mid.y + 8 * _u, 600 * _u, 26 * _u), "%s CHAMPIONS" % _kind_name(t.kind).to_upper(), 18 * _u, TROPHY_GOLD, 0)
		var f: Dictionary = t.fixtures[-1]
		var won_home := champ == int(f.home)
		var other := int(f.away) if won_home else int(f.home)
		var a := int(f.hg) if won_home else int(f.ag)
		var b := int(f.ag) if won_home else int(f.hg)
		var how := "Beat %s %d-%d in the final" % [t.team_name(other), a, b]
		if bool(f.et):
			how += " after extra time"
		if (f.pens as Array).size() == 2:
			how += ", %d-%d on penalties" % [int(f.pens[0 if won_home else 1]), int(f.pens[1 if won_home else 0])]
		ModernStyle.text(self, Rect2(mid.x - 180 * _u, mid.y + 34 * _u, 700 * _u, 22 * _u), how, 15 * _u, Color(1, 1, 1, 0.8), 0)
		return
	if next < 0:
		return
	# v2 (owner, 13 Dec: "you can't see the match scores ... show the scorers"): the match just
	# played on the left, large, with both sides' scorers; the next match on the right.
	var last := t.last_index
	if last >= 0 and last < t.fixtures.size() and bool(t.fixtures[last].played):
		var half := r.size.x / 2.0
		_last_match(Rect2(r.position.x, r.position.y, half, r.size.y), last)
		draw_rect(Rect2(r.position.x + half - 1 * _u, r.position.y + 14 * _u, 2 * _u, r.size.y - 28 * _u), Color(1, 1, 1, 0.25))
		_next_match(Rect2(r.position.x + half, r.position.y, half, r.size.y), next, true)
	else:
		_next_match(r, next, false)


## The next match: flags and names either side of "v" (compact: in half the banner).
func _next_match(r: Rect2, next: int, compact: bool) -> void:
	var t := tournament
	var mid := r.get_center()
	var f: Dictionary = t.fixtures[next]
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 8 * _u, r.size.x, 22 * _u),
		("YOUR NEXT MATCH" if t.human_in(next) else "NEXT MATCH") + "  ·  " + _stage_text(t, next).to_upper(), 14 * _u, Color(1, 1, 1, 0.75), 1)
	var fw := (72 if compact else 96) * _u
	var fh := (48 if compact else 64) * _u
	var gap := (40 if compact else 70) * _u
	var name_w := minf(400 * _u, r.size.x / 2.0 - gap - fw - 30 * _u)
	var fy := mid.y - fh / 2 + 10 * _u
	for side in 2:
		var ti: int = f.home if side == 0 else f.away
		var human := bool(t.teams[ti].human)
		var fr := Rect2(mid.x - gap - fw, fy, fw, fh) if side == 0 else Rect2(mid.x + gap, fy, fw, fh)
		_flag(flag(t.team_name(ti), String(t.teams[ti].spec)), fr)
		var nr := Rect2(fr.position.x - 14 * _u - name_w, fy - 4 * _u, name_w, fh * 0.65) if side == 0 else Rect2(fr.end.x + 14 * _u, fy - 4 * _u, name_w, fh * 0.65)
		ModernStyle.text(self, nr, t.team_name(ti), (24 if compact else 30) * _u, ModernStyle.ACCENT if human else Color.WHITE, 2 if side == 0 else 0)
		_rating_tag(Rect2(nr.end.x - 48 * _u if side == 0 else nr.position.x, fy + fh * 0.62, 48 * _u, 22 * _u), rating(String(t.teams[ti].spec)))
	ModernStyle.text(self, Rect2(mid.x - gap, fy, gap * 2, fh), "v", (24 if compact else 30) * _u, Color(1, 1, 1, 0.85), 1)


## The match just played: flags, names and a large score, the time note (AET, penalties)
## under the score and each side's scorers and minutes under its name.
func _last_match(r: Rect2, i: int) -> void:
	var t := tournament
	var mid := r.get_center()
	var f: Dictionary = t.fixtures[i]
	var d: Dictionary = f.get("details", {})
	ModernStyle.text(self, Rect2(r.position.x, r.position.y + 8 * _u, r.size.x, 22 * _u),
		("YOUR LAST MATCH" if t.human_in(i) else "LAST RESULT") + "  ·  " + _stage_text(t, i).to_upper(), 14 * _u, TROPHY_GOLD, 1)
	var fw := 60 * _u
	var fh := 40 * _u
	var gap := 58 * _u
	var fy := r.position.y + 36 * _u
	var name_w := r.size.x / 2.0 - gap - fw - 30 * _u
	for side in 2:
		var ti: int = f.home if side == 0 else f.away
		var human := bool(t.teams[ti].human)
		var fr := Rect2(mid.x - gap - fw, fy, fw, fh) if side == 0 else Rect2(mid.x + gap, fy, fw, fh)
		_flag(flag(t.team_name(ti), String(t.teams[ti].spec)), fr)
		var nr := Rect2(fr.position.x - 12 * _u - name_w, fy, name_w, fh) if side == 0 else Rect2(fr.end.x + 12 * _u, fy, name_w, fh)
		ModernStyle.text(self, nr, t.team_name(ti), 22 * _u, ModernStyle.ACCENT if human else Color.WHITE, 2 if side == 0 else 0)
		var goals := MatchDetails.side_goals(d, side)
		var gr := Rect2(r.position.x + 14 * _u, fy + fh + 6 * _u, mid.x - gap - r.position.x - 22 * _u, 24 * _u) if side == 0 \
			else Rect2(mid.x + gap + 8 * _u, fy + fh + 6 * _u, r.end.x - mid.x - gap - 22 * _u, 24 * _u)
		ModernStyle.text(self, gr, goals, 16 * _u, Color(1, 1, 1, 0.9), 2 if side == 0 else 0)
	ModernStyle.text(self, Rect2(mid.x - gap, fy - 6 * _u, gap * 2, fh + 12 * _u), "%d - %d" % [int(f.hg), int(f.ag)], 36 * _u, Color.WHITE, 1)
	var note := "AET" if bool(f.et) else ""
	if (f.pens as Array).size() == 2:
		note = "%d-%d PENS" % [int(f.pens[0]), int(f.pens[1])]
	elif f.has("first"):
		note = ("AET  " if bool(f.et) else "") + "AGG %d-%d" % [int(f.hg) + int(f.first[0]), int(f.ag) + int(f.first[1])]
	if note != "":
		ModernStyle.text(self, Rect2(mid.x - gap, fy + fh + 6 * _u, gap * 2, 24 * _u), note, 14 * _u, TROPHY_GOLD, 1)


func _groups(area: Rect2) -> void:
	var t := tournament
	var shown: Array = range(t.groups.size())
	if t.kind == "nations":   # a league at a time
		shown = shown.filter(func(g): return Tournament.league_of(g) == _league)
		for l in 4:
			var lr := Rect2(area.position.x + l * 118 * _u, area.position.y, 110 * _u, 32 * _u)
			var id := "league:%d" % l
			_hotspot(id, lr)
			ModernStyle.box(self, lr, ModernStyle.ACCENT if l == _league else (ModernStyle.BUTTON_HOVER if _lit(id) else ModernStyle.BUTTON), lr.size.y / 2.0,
				Color(1, 1, 1, 0.5) if _lit(id) and l != _league else Color(0, 0, 0, 0), 1.5 * _u)
			ModernStyle.text(self, lr, "League " + Tournament.LEAGUES[l], 15 * _u, ModernStyle.DARK_TEXT if l == _league else ModernStyle.TEXT, 1)
		var key: String = ["Green: quarter-finals   ·   amber: play-off to stay up   ·   red: down to League B", "Green: up to League A   ·   amber: a play-off, second to go up, fourth to stay up",
			"Green: up to League B   ·   amber: a play-off to go up", "All six go up: there is no League D next time"][_league]
		var kr := Rect2(area.position.x + 484 * _u, area.position.y, area.size.x - 484 * _u, 32 * _u)
		ModernStyle.box(self, kr, ModernStyle.CARD, 10 * _u)
		ModernStyle.text(self, kr.grow_individual(-12 * _u, 0, -12 * _u, 0), key, 14 * _u, ModernStyle.TEXT, 1)
		area = area.grow_individual(0, -42 * _u, 0, 0)
	var n := shown.size()
	var cols := 2 if t.kind == "nations" else (4 if n > 6 else 3)
	var rows := ceili(n / float(cols))
	var gap := 12 * _u
	var cw := (area.size.x - gap * (cols - 1)) / cols
	var gh := (area.size.y - gap * (rows - 1)) / rows
	if n <= 2:
		gh = minf(gh, area.size.y * 0.55)
	var wide := cw > 340 * _u
	for at in n:
		var g: int = shown[at]
		var r := Rect2(area.position.x + (at % cols) * (cw + gap), area.position.y + (at / cols) * (gh + gap), cw, gh)
		var a := ModernStyle.enter(at, _born)
		r.position.y += (1.0 - a) * 20 * _u
		var has_me := false
		for ti in t.groups[g]:
			has_me = has_me or bool(t.teams[ti].human)
		ModernStyle.box(self, r, ModernStyle.CARD, 12 * _u, Color(ModernStyle.ACCENT, 0.6) if has_me else ModernStyle.CARD_EDGE, (1.5 if has_me else 1.0) * _u)
		var head_h := minf(26 * _u, gh * 0.2)
		var line_h := (gh - head_h - 8 * _u) / 4.0
		var heads := ["P", "W", "D", "L", "GD", "PTS"] if wide else ["P", "GD", "PTS"]
		var col_w := 30 * _u
		var cx := r.end.x - 10 * _u - col_w * heads.size()
		ModernStyle.text(self, Rect2(r.position.x + 12 * _u, r.position.y + 4 * _u, 120 * _u, head_h), "GROUP " + t.group_name(g), 14 * _u, ModernStyle.ACCENT, 0)
		for k in heads.size():
			ModernStyle.text(self, Rect2(cx + k * col_w, r.position.y + 4 * _u, col_w, head_h), heads[k], 11 * _u, ModernStyle.DIM, 1)
		var table := t.group_table(g)
		for k in table.size():
			var row: Dictionary = table[k]
			var ly := r.position.y + head_h + 4 * _u + k * line_h
			var lr := Rect2(r.position.x + 6 * _u, ly, r.size.x - 12 * _u, line_h - 2 * _u)
			var human := bool(t.teams[row.team].human)
			if human:
				ModernStyle.box(self, lr, ModernStyle.MINE, 6 * _u)
			var zone := t.zone(g, k)
			if zone != "" and int(row.p) > 0:
				draw_rect(Rect2(lr.position.x, lr.position.y + 3 * _u, 3 * _u, lr.size.y - 6 * _u), ModernStyle.ZONES[zone])
			var fh := minf(lr.size.y - 6 * _u, 20 * _u)
			var fr := Rect2(lr.position.x + 10 * _u, lr.get_center().y - fh / 2, fh * 1.5, fh)
			_flag(flag(String(row.name), String(t.teams[row.team].spec)), fr)
			ModernStyle.text(self, Rect2(fr.end.x + 8 * _u, ly, cx - fr.end.x - 12 * _u, lr.size.y), String(row.name), minf(16 * _u, lr.size.y * 0.6), ModernStyle.TEXT, 0)
			var gd := int(row.gf) - int(row.ga)
			var vals := [row.p, row.w, row.d, row.l, ("+%d" % gd) if gd > 0 else str(gd), row.pts] if wide else [row.p, ("+%d" % gd) if gd > 0 else str(gd), row.pts]
			for c in vals.size():
				ModernStyle.text(self, Rect2(cx + c * col_w, ly, col_w, lr.size.y), str(vals[c]), minf(15 * _u, lr.size.y * 0.58),
					ModernStyle.TEXT if c == vals.size() - 1 else Color(1, 1, 1, 0.75), 1)


## The Nations Series's play-offs: the ties for the places in League A on the left, in League B on the right.
func _playoffs(area: Rect2) -> void:
	var t := tournament
	var by := {}
	for i in t.fixtures.size():
		if String(t.fixtures[i].stage) == "po":
			by[int(t.fixtures[i].slot)] = i   # the second leg comes later in the list
	ModernStyle.box(self, area, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	var gap := 24 * _u
	var cw := (area.size.x - 3 * gap) / 2.0
	for half in 2:
		var x := area.position.x + gap + half * (cw + gap)
		ModernStyle.text(self, Rect2(x, area.position.y + 12 * _u, cw, 24 * _u), "FOR A PLACE IN LEAGUE " + ["A", "B"][half], 15 * _u, ModernStyle.ACCENT, 1)
		var h := (area.size.y - 80 * _u) / 4.0
		for k in 4:
			_tie(Rect2(x, area.position.y + 44 * _u + k * h, cw, minf(h - 10 * _u, 72 * _u)), by.get(half * 4 + k, -1), true)
	ModernStyle.text(self, Rect2(area.position.x, area.end.y - 32 * _u, area.size.x, 24 * _u),
		"Drawn when the groups are over" if by.is_empty() else "Two legs, the goals added up; the higher league's team is at home in the second", 14 * _u, ModernStyle.DIM, 1)


## The knockout as a bracket: the first round's two halves on the left and right, meeting at the
## final in the middle (Tournament._advance: round r+1's slot k is the winners of slots 2k, 2k+1).
func _bracket(area: Rect2) -> void:
	var t := tournament
	var stages: Array = {"world": ["r32", "r16", "qf", "sf"], "nations": ["qf", "sf"]}.get(t.kind, ["r16", "qf", "sf"])
	var first_n := 1 << stages.size()
	var by := {}
	for i in t.fixtures.size():
		var f: Dictionary = t.fixtures[i]
		if String(f.stage) != "group":
			by["%s:%d" % [f.stage, int(f.slot)]] = i
	ModernStyle.box(self, area, ModernStyle.CARD, 14 * _u, ModernStyle.CARD_EDGE, 1.0)
	var inner := area.grow(-12 * _u)
	var ncols := stages.size() * 2 + 1
	var gap := 14 * _u
	const FINAL_W := 1.6            # the final's column, against the others
	var cw := (inner.size.x - gap * (ncols - 1)) / (ncols - 1 + FINAL_W)
	var fw := cw * FINAL_W
	var fx := inner.position.x + stages.size() * (cw + gap)
	# Column x: the left side from the left edge, the right side from the right edge.
	var col_x := func(side: int, r: int) -> float:
		return inner.position.x + r * (cw + gap) if side == 0 else inner.end.x - (r + 1) * cw - r * gap
	var header := 20 * _u
	var body := Rect2(inner.position.x, inner.position.y + header, inner.size.x, inner.size.y - header)
	for side in 2:
		for r in stages.size():
			var x: float = col_x.call(side, r)
			var stage: String = stages[r]
			ModernStyle.text(self, Rect2(x, inner.position.y, cw, header), stage_title(stage), 12 * _u, ModernStyle.DIM, 1)
			var count: int = first_n >> r
			var half := count / 2
			for j in half:
				var slot := j + side * half
				var cy := body.position.y + (j + 0.5) * body.size.y / half
				var bh := minf(body.size.y / half - 6 * _u, 48 * _u)
				var br := Rect2(x, cy - bh / 2, cw, bh)
				_tie(br, by.get("%s:%d" % [stage, slot], -1))
				# The line to the next round.
				var last := r == stages.size() - 1
				var ny := body.get_center().y if last else body.position.y + (j / 2 + 0.5) * body.size.y / maxi(half / 2, 1)
				var from := Vector2(br.end.x if side == 0 else br.position.x, cy)
				var to_x: float
				if side == 0:
					to_x = fx if last else col_x.call(0, r + 1)
				else:
					to_x = fx + fw if last else col_x.call(1, r + 1) + cw
				var elbow := (from.x + to_x) / 2.0
				var lc := Color(1, 1, 1, 0.16)
				draw_polyline(PackedVector2Array([from, Vector2(elbow, cy), Vector2(elbow, ny), Vector2(to_x, ny)]), lc, maxf(1.5 * _u, 1.0), true)
	# The final, and the third place play-off under it.
	var c := body.get_center()
	_trophy(t.kind, Vector2(fx + fw / 2, c.y - 92 * _u), 80 * _u)
	ModernStyle.text(self, Rect2(fx, c.y - 52 * _u, fw, 20 * _u), "FINAL", 14 * _u, TROPHY_GOLD, 1)
	_tie(Rect2(fx, c.y - 30 * _u, fw, 60 * _u), by.get("final:0", -1), true)
	if t.kind in ["world", "nations"]:
		ModernStyle.text(self, Rect2(fx, c.y + 56 * _u, fw, 18 * _u), "Third place", 12 * _u, ModernStyle.DIM, 1)
		_tie(Rect2(fx + (fw - cw) / 2, c.y + 76 * _u, cw, 44 * _u), by.get("third:0", -1))
	if by.is_empty():
		ModernStyle.text(self, Rect2(fx - cw, body.end.y - 30 * _u, fw + 2 * cw, 24 * _u), "Drawn when the groups are over", 14 * _u, ModernStyle.DIM, 1)


## One tie in the bracket: two lines (flag, name, score), the winner bright.
func _tie(r: Rect2, i: int, big := false) -> void:
	var t := tournament
	var f: Dictionary = t.fixtures[i] if i >= 0 else {}
	var human := i >= 0 and t.human_in(i)
	var first: Array = f.get("first", [])      # a second leg: both legs' goals are shown
	var next := i >= 0 and (i == t.next_index() or (int(f.get("leg", 0)) == 2 and first.is_empty() and _same_tie(i, t.next_index())))
	ModernStyle.box(self, r, Color(1, 1, 1, 0.07) if i >= 0 else Color(1, 1, 1, 0.03), 6 * _u,
		ModernStyle.ACCENT if next else (Color(ModernStyle.ACCENT, 0.5) if human else Color(1, 1, 1, 0.06)), (2.0 if next else 1.0) * _u)
	var lh := r.size.y / 2.0
	var winner := Tournament.winner_of(f) if i >= 0 and bool(f.played) else -1
	for side in 2:
		var lr := Rect2(r.position.x, r.position.y + side * lh, r.size.x, lh)
		if i < 0:
			draw_rect(Rect2(lr.position.x + 6 * _u, lr.get_center().y - 1, lr.size.x - 12 * _u, 2 * _u), Color(1, 1, 1, 0.06))
			continue
		var ti: int = f.home if side == 0 else f.away
		var fh := minf(lh - 6 * _u, (22 if big else 15) * _u)
		var fr := Rect2(lr.position.x + 5 * _u, lr.get_center().y - fh / 2, fh * 1.5, fh)
		_flag(flag(t.team_name(ti), String(t.teams[ti].spec)), fr)
		var lost := winner >= 0 and winner != ti
		var colour := ModernStyle.ACCENT if bool(t.teams[ti].human) else (Color(1, 1, 1, 0.45) if lost else ModernStyle.TEXT)
		var pens := (f.pens as Array).size() == 2
		var score_w := (20 if big else 16) * _u
		var pens_w := (24 if pens else 0) * _u
		var px := minf((16 if big else 13) * _u, lh * 0.62)
		ModernStyle.text(self, Rect2(fr.end.x + 5 * _u, lr.position.y, lr.size.x - fr.size.x - score_w - pens_w - 16 * _u, lh), t.team_name(ti), px, colour, 0)
		if bool(f.played) or not first.is_empty():
			var goals := int(f.hg if side == 0 else f.ag) + (int(first[side]) if not first.is_empty() else 0)
			ModernStyle.text(self, Rect2(lr.end.x - score_w - pens_w - 4 * _u, lr.position.y, score_w, lh), str(goals), px, colour, 2)
			if pens:
				ModernStyle.text(self, Rect2(lr.end.x - pens_w - 2 * _u, lr.position.y, pens_w, lh), "(%d)" % int(f.pens[side]), px * 0.75, Color(colour, colour.a * 0.8), 1)


func _same_tie(i: int, j: int) -> bool:
	var t := tournament
	return j >= 0 and t.fixtures[i].stage == t.fixtures[j].stage and t.fixtures[i].slot == t.fixtures[j].slot


# ---- input ----

func _hit(p: Vector2) -> String:
	for k in range(_hot.size() - 1, -1, -1):
		if (_hot[k][1] as Rect2).has_point(p):
			return _hot[k][0]
	return ""


func _rect_of(id: String) -> Rect2:
	for h in _hot:
		if h[0] == id:
			return h[1]
	return Rect2()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var h := _hit(event.position)
		if h != _hover:
			_hover = h
			queue_redraw()
		return
	if event is InputEventMouseButton and event.pressed:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and view == "pick":
			_scroll += -1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 1
			_hover = ""
		elif event.button_index == MOUSE_BUTTON_LEFT:
			var h := _hit(event.position)
			if h != "":
				_focus = h
				_activate(h)
		accept_event()
		queue_redraw()
		return
	if view == "pick" and _type(event):
		accept_event()
		queue_redraw()
		return
	if _keys(event):
		accept_event()
		queue_redraw()


func _type(event: InputEvent) -> bool:
	if not (event is InputEventKey and event.pressed):
		return false
	if event.keycode == KEY_BACKSPACE and _query != "":
		_query = _query.substr(0, _query.length() - 1)
	elif event.keycode == KEY_ESCAPE and _query != "":
		_query = ""
	elif event.unicode >= 32 and event.unicode < 127 and (String.chr(event.unicode).is_valid_identifier() or event.unicode == 32 or String.chr(event.unicode) in ["-", "."]) \
			and not (event.unicode == 32 and _query == ""):
		_query += String.chr(event.unicode)
	else:
		return false
	_load()
	_focus = "card:0"
	_shown = 0
	return true


func _keys(event: InputEvent) -> bool:
	if view == "pick":
		var page_key: bool = event is InputEventKey and event.pressed and event.keycode in [KEY_PAGEUP, KEY_PAGEDOWN]
		var page_pad: bool = event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]
		if page_key or page_pad:
			var d := -1 if (page_key and event.keycode == KEY_PAGEUP) or (page_pad and event.button_index == JOY_BUTTON_LEFT_SHOULDER) else 1
			_tab = posmod(_tab + d, _tabs.size())
			_query = ""
			_load()
			_focus = "card:0"
			return true
	if event.is_action_pressed("ui_cancel"):
		_activate({"menu": "exit", "pick": "back", "hub": "exit"}[view])
		return true
	if event.is_action_pressed("ui_accept"):
		if _focus != "":
			_activate(_focus)
		return true
	for d in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN]]:
		if event.is_action_pressed(d[0]):
			_move(d[1])
			return true
	return false


## The focus moves to the nearest choice that way (cards within the grid by rows and columns,
## scrolling it).
func _move(d: Vector2) -> void:
	if view == "pick" and _focus.begins_with("card:") and not _list.is_empty():
		var i := int(_focus.get_slice(":", 1))
		var j := i
		if d == Vector2.LEFT and i % _cols > 0:
			j = i - 1
		elif d == Vector2.RIGHT and i % _cols < _cols - 1 and i + 1 < _list.size():
			j = i + 1
		elif d == Vector2.UP and i >= _cols:
			j = i - _cols
		elif d == Vector2.DOWN and i + _cols < _list.size():
			j = i + _cols
		elif d == Vector2.DOWN and i / _cols < (_list.size() - 1) / _cols:
			j = _list.size() - 1
		if j != i:
			_focus = "card:%d" % j
			var row := j / _cols
			if row < _scroll:
				_scroll = row
			elif row >= _scroll + _visible_rows():
				_scroll = row - _visible_rows() + 1
			return
	var from := _rect_of(_focus)
	if from.size == Vector2.ZERO:
		if not _hot.is_empty():
			_focus = _hot[0][0]
		return
	var c := from.get_center()
	var best := ""
	var best_score := INF
	for h in _hot:
		if h[0] == _focus:
			continue
		var r: Rect2 = h[1]
		if r.encloses(from) or from.encloses(r):
			continue
		var v: Vector2 = r.get_center() - c
		var along := v.dot(d)
		if along <= 1.0:
			continue
		var across := absf(v.dot(Vector2(d.y, d.x)))
		var score := along + across * 2.0
		if score < best_score:
			best_score = score
			best = h[0]
	if best != "":
		_focus = best


func _activate(id: String) -> void:
	if id == "random":   # 28 Dec: any of the nations it may have
		var all := Tournament.eligible(kind)
		chosen.emit("nation:" + String(all[randi() % all.size()].spec))
		return
	if id.begins_with("tab:"):
		_tab = int(id.get_slice(":", 1))
		_query = ""
		_load()
		_focus = "card:0"
		return
	if id.begins_with("level:"):
		var i := int(id.get_slice(":", 1))
		levels[i] = MatchLevels.harder(levels[i])
		return
	if id.begins_with("league:"):
		_league = int(id.get_slice(":", 1))
		_born = ModernStyle.clock()
		return
	if id.begins_with("card:"):
		var i := int(id.get_slice(":", 1))
		if i < _list.size():
			chosen.emit("nation:" + String(_list[i].spec))
		return
	if id == "choose":
		var i := _shown
		if i < _list.size():
			chosen.emit("nation:" + String(_list[i].spec))
		return
	chosen.emit(id)
