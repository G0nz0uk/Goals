class_name Nations
extends RefCounted
## v2 (owner, 7 Dec: "maybe have the players country flag against each player?"): players'
## countries and simple flags.
##
## OpenSWOS gives every player a nationality number. Which country each number is comes from the
## national teams' squads at the import (build): a national team's commonest number is its own.
## That names 211 of the 214 numbers used (7 Dec). Kept in FILE with an index of names, for
## squads saved before nationalities were kept (career saves): a name found once only.
##
## The flags are v2's own simplified drawings (stripes, crosses, discs, stars), nothing from any
## disk; a country with no drawing here gets a plain tag with its first three letters.

const FILE := "user://packs/nations.json"

static var _codes := {}     # str(number) -> OpenSWOS country name ("HOLLAND")
static var _names := {}     # player name -> number (only names found once)
static var _stamp := -1


## From the import's OpenSWOS texts (file key -> JSON text): the numbers from the national teams'
## files (nation_files), the index of names from every file. Writes FILE.
static func build(texts: Dictionary, nation_files: Array) -> void:
	var d := work_out(texts, nation_files)
	DirAccess.make_dir_recursive_absolute(FILE.get_base_dir())
	var f := FileAccess.open(FILE, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()
	_stamp = -1


## {codes: str(number) -> country, names: player name -> number (-1: two countries)}.
static func work_out(texts: Dictionary, nation_files: Array) -> Dictionary:
	var codes := {}
	var names := {}
	for key in texts:
		var d = JSON.parse_string(texts[key])
		if not d is Dictionary or not d.has("teams"):
			continue
		for entry in d.teams:
			var everyone: Array = entry.get("players", []) + entry.get("extra_players", [])
			if key in nation_files:
				var count := {}
				for p in everyone:
					var n := int(p.get("nationality", -1))
					count[n] = int(count.get(n, 0)) + 1
				var best := -1
				for n in count:
					if best < 0 or count[n] > count[best]:
						best = n
				if best >= 0 and not codes.has(str(best)):
					codes[str(best)] = String(entry.team.team_name)
			for p in everyone:
				var nm := C26Squads.short_name(String(p.get("player_name", "")))
				var n := int(p.get("nationality", -1))
				if names.has(nm) and int(names[nm]) != n:
					names[nm] = -1   # two players of different countries: not used
				else:
					names[nm] = n
	return {"codes": codes, "names": names}


static func _refresh() -> void:
	var t := FileAccess.get_modified_time(FILE) if FileAccess.file_exists(FILE) else 0
	if t == _stamp:
		return
	_stamp = t
	_codes = {}
	_names = {}
	if t == 0:
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if d is Dictionary:
		_codes = d.get("codes", {})
		_names = d.get("names", {})


## A player's nationality number by his name alone, -1 when not known or shared by two countries.
static func number_of(name: String) -> int:
	_refresh()
	return int(_names.get(AlteredNames.of(name), -1))


## The player's country as OpenSWOS names it ("HOLLAND"), "" when not known.
static func name_of(p: TeamFile.Player) -> String:
	_refresh()
	var n := p.nation
	if n < 0:
		n = int(_names.get(AlteredNames.of(p.name), -1))
	return String(_codes.get(str(n), "")) if n >= 0 else ""


## A country's name for people ("HOLLAND" -> "Netherlands").
static func nice(name: String) -> String:
	return String(C26Teams.NATION_NAMES.get(name, name.capitalize()))


# Colours.
const R := Color8(0xd2, 0x10, 0x34)
const W := Color8(0xff, 0xff, 0xff)
const B := Color8(0x00, 0x30, 0x8c)
const L := Color8(0x6c, 0xac, 0xe4)   # light blue
const G := Color8(0x00, 0x8c, 0x45)
const Y := Color8(0xff, 0xcc, 0x00)
const K := Color8(0x10, 0x10, 0x10)
const O := Color8(0xff, 0x88, 0x00)
const M := Color8(0x8a, 0x15, 0x38)   # maroon

## name -> drawing: "h" stripes top to bottom or "v" left to right (repeat a colour for a wider
## stripe), or "field" one colour; then any of "nordic" [cross, inner], "cross" [colour] (St
## George), "swiss" [colour], "saltire" [colour], "tri" [colour] (a triangle at the hoist),
## "canton" [colour] or "union", "disc" [colour, size(, x, y)], "star" [colour, x, y, size],
## "diamond" [colour], "quarters" [4 colours], "bar" [colour] (at the hoist), "corner" [colour]
## (the lower right half), "diag" [colour, width], "wedge" [colour], "stripe" [colour],
## "crescent" [colour].
const FLAGS := {
	"ALBANIA": {"field": R, "disc": [K, 0.3]},
	"ALGERIA": {"v": [G, W], "star": [R, 0.5, 0.5, 0.3]},
	"ANDORRA": {"v": [B, Y, R]},
	"ANGOLA": {"h": [R, K]},
	"ARGENTINA": {"h": [L, W, L], "disc": [Y, 0.12]},
	"ARMENIA": {"h": [R, B, O]},
	"AUSTRALIA": {"field": B, "union": true, "star": [W, 0.75, 0.6, 0.18]},
	"AUSTRIA": {"h": [R, W, R]},
	"AZERBAIJAN": {"h": [L, R, G]},
	"BAHRAIN": {"v": [W, R, R]},
	"BANGLADESH": {"field": G, "disc": [R, 0.3]},
	"BELARUS": {"h": [R, R, G]},
	"BELGIUM": {"v": [K, Y, R]},
	"BENIN": {"h": [Y, R], "tri": [G]},
	"BOLIVIA": {"h": [R, Y, G]},
	"BOTSWANA": {"h": [L, L, W, K, W, L, L]},
	"BRAZIL": {"field": G, "diamond": [Y], "disc": [B, 0.22]},
	"BULGARIA": {"h": [W, G, R]},
	"BURKINA FASO": {"h": [R, G], "star": [Y, 0.5, 0.5, 0.2]},
	"CAMEROON": {"v": [G, R, Y], "star": [Y, 0.5, 0.5, 0.15]},
	"CANADA": {"v": [R, W, W, R], "star": [R, 0.5, 0.5, 0.2]},
	"CHAD": {"v": [B, Y, R]},
	"CHILE": {"h": [W, R], "canton": [B], "star": [W, 0.17, 0.25, 0.12]},
	"CHINA": {"field": R, "star": [Y, 0.18, 0.28, 0.2]},
	"COLOMBIA": {"h": [Y, Y, B, R]},
	"COSTA RICA": {"h": [B, W, R, R, W, B]},
	"CROATIA": {"h": [R, W, B]},
	"CUBA": {"h": [B, W, B, W, B], "tri": [R], "star": [W, 0.15, 0.5, 0.15]},
	"CYPRUS": {"field": W, "disc": [O, 0.22]},
	"CZECHIA": {"h": [W, R], "tri": [B]},
	"DENMARK": {"field": R, "nordic": [W]},
	"ECUADOR": {"h": [Y, Y, B, R]},
	"EGYPT": {"h": [R, W, K]},
	"EL SALVADOR": {"h": [B, W, B]},
	"ENGLAND": {"field": W, "cross": [R]},
	"EQUAT. GUINEA": {"h": [G, W, R], "tri": [B]},
	"ESTONIA": {"h": [B, K, W]},
	"ETHIOPIA": {"h": [G, Y, R], "disc": [B, 0.22]},
	"FAROE ISLES": {"field": W, "nordic": [B, R]},
	"FINLAND": {"field": W, "nordic": [B]},
	"FRANCE": {"v": [B, W, R]},
	"GABON": {"h": [G, Y, B]},
	"GAMBIA": {"h": [R, R, B, G, G]},
	"GEORGIA": {"field": W, "cross": [R]},
	"GERMANY": {"h": [K, R, Y]},
	"GHANA": {"h": [R, Y, G], "star": [K, 0.5, 0.5, 0.17]},
	"GIBRALTAR": {"h": [W, W, R]},
	"GREECE": {"h": [B, W, B, W, B, W, B, W, B], "canton": [B]},
	"GUATEMALA": {"v": [L, W, L]},
	"GUINEA": {"v": [R, Y, G]},
	"HAITI": {"h": [B, R]},
	"HOLLAND": {"h": [R, W, B]},
	"HONDURAS": {"h": [B, W, B]},
	"HONG KONG": {"field": R, "disc": [W, 0.2]},
	"HUNGARY": {"h": [R, W, G]},
	"ICELAND": {"field": B, "nordic": [W, R]},
	"INDIA": {"h": [O, W, G], "disc": [B, 0.1]},
	"INDONESIA": {"h": [R, W]},
	"IRAN": {"h": [G, W, R]},
	"IRAQ": {"h": [R, W, K]},
	"ISRAEL": {"h": [W, B, W, W, W, B, W], "star": [B, 0.5, 0.5, 0.15]},
	"ITALY": {"v": [G, W, R]},
	"IVORY COAST": {"v": [O, W, G]},
	"JAMAICA": {"field": G, "saltire": [Y]},
	"JAPAN": {"field": W, "disc": [R, 0.3]},
	"JORDAN": {"h": [K, W, G], "tri": [R]},
	"KAZAKHSTAN": {"field": L, "disc": [Y, 0.2]},
	"KENYA": {"h": [K, R, G]},
	"KOSOVO": {"field": B, "disc": [Y, 0.2]},
	"KUWAIT": {"h": [G, W, R], "tri": [K]},
	"KYRGYZSTAN": {"field": R, "disc": [Y, 0.25]},
	"LATVIA": {"h": [M, M, W, M, M]},
	"LEBANON": {"h": [R, W, W, R]},
	"LIBYA": {"h": [R, K, K, G]},
	"LIECHTENSTEIN": {"h": [B, R]},
	"LITHUANIA": {"h": [Y, G, R]},
	"LUXEMBOURG": {"h": [R, W, L]},
	"MALI": {"v": [G, Y, R]},
	"MALTA": {"v": [W, R]},
	"MEXICO": {"v": [G, W, R]},
	"MOLDOVA": {"v": [B, Y, R]},
	"MONTENEGRO": {"field": R, "disc": [Y, 0.2]},
	"MOROCCO": {"field": R, "star": [G, 0.5, 0.5, 0.25]},
	"NEW ZEALAND": {"field": B, "union": true, "star": [R, 0.75, 0.6, 0.15]},
	"NIGER": {"h": [O, W, G], "disc": [O, 0.12]},
	"NIGERIA": {"v": [G, W, G]},
	"NORTH MACEDONIA": {"field": R, "disc": [Y, 0.25]},
	"NORTHERN IRELAND": {"field": W, "cross": [R]},
	"NORWAY": {"field": R, "nordic": [W, B]},
	"PALESTINE": {"h": [K, W, G], "tri": [R]},
	"PANAMA": {"quarters": [W, R, B, W]},
	"PARAGUAY": {"h": [R, W, B]},
	"PERU": {"v": [R, W, R]},
	"PHILIPPINES": {"h": [B, R], "tri": [W]},
	"POLAND": {"h": [W, R]},
	"PORTUGAL": {"v": [G, G, R, R, R], "disc": [Y, 0.15]},
	"QATAR": {"v": [W, M, M, M]},
	"REPUBLIC IRELAND": {"v": [G, W, O]},
	"ROMANIA": {"v": [B, Y, R]},
	"RUSSIA": {"h": [W, B, R]},
	"SAN MARINO": {"h": [W, L]},
	"SAUDI ARABIA": {"field": G},
	"SCOTLAND": {"field": B, "saltire": [W]},
	"SENEGAL": {"v": [G, Y, R], "star": [G, 0.5, 0.5, 0.15]},
	"SERBIA": {"h": [R, B, W]},
	"SIERRA LEONE": {"h": [G, W, B]},
	"SINGAPORE": {"h": [R, W]},
	"SLOVAKIA": {"h": [W, B, R]},
	"SLOVENIA": {"h": [W, B, R]},
	"SOUTH KOREA": {"field": W, "disc": [R, 0.25]},
	"SPAIN": {"h": [R, Y, Y, R]},
	"SUDAN": {"h": [R, W, K], "tri": [G]},
	"SURINAM": {"h": [G, W, R, R, W, G], "star": [Y, 0.5, 0.5, 0.15]},
	"SWEDEN": {"field": B, "nordic": [Y]},
	"SWITZERLAND": {"field": R, "swiss": [W]},
	"SYRIA": {"h": [R, W, K]},
	"TAJIKISTAN": {"h": [R, W, G]},
	"THAILAND": {"h": [R, W, B, B, W, R]},
	"TUNISIA": {"field": R, "disc": [W, 0.28]},
	"TURKEY": {"field": R, "star": [W, 0.55, 0.5, 0.2], "crescent": [W]},
	"TURKMENISTAN": {"field": G},
	"UGANDA": {"h": [K, Y, R, K, Y, R]},
	"UKRAINE": {"h": [B, Y]},
	"UNITED ARAB EMIS": {"h": [G, W, K], "bar": [R]},
	"UNITED STATES": {"h": [R, W, R, W, R, W, R], "canton": [B]},
	"URUGUAY": {"h": [W, L, W, L, W, L, W, L, W], "canton": [W], "disc": [Y, 0.1, 0.15, 0.27]},
	"UZBEKISTAN": {"h": [L, W, G]},
	"VENEZUELA": {"h": [Y, B, R]},
	"VIETNAM": {"field": R, "star": [Y, 0.5, 0.5, 0.25]},
	"WALES": {"h": [W, G], "disc": [R, 0.2]},
	"YEMEN": {"h": [R, W, K]},
	"AFGHANISTAN": {"v": [K, R, G]},
	"BOSNIA-HERZ.": {"field": B, "wedge": [Y]},
	"BURUNDI": {"field": R, "saltire": [W], "disc": [W, 0.25]},
	"CAPE VERDE": {"h": [B, B, B, W, R, W, B, B]},
	"CENTRAL AFRICA": {"h": [B, W, G, Y], "stripe": [R]},
	"COMOROS": {"h": [Y, W, R, B], "tri": [G]},
	"CONGO": {"field": G, "diag": [Y, 0.35], "corner": [R]},
	"CURACAO": {"h": [B, B, B, Y, B]},
	"DOMINICAN REP.": {"quarters": [B, R, R, B], "cross": [W]},
	"DR CONGO": {"field": L, "diag": [R, 0.25], "star": [Y, 0.15, 0.25, 0.15]},
	"ERITREA": {"h": [G, L], "tri": [R]},
	"GUINEA-BISSAU": {"h": [Y, G], "bar": [R], "star": [K, 0.12, 0.5, 0.12]},
	"GUYANA": {"field": G, "tri": [Y]},
	"LIBERIA": {"h": [R, W, R, W, R, W, R, W, R, W, R], "canton": [B], "star": [W, 0.2, 0.27, 0.15]},
	"MADAGASCAR": {"h": [R, G], "bar": [W]},
	"MALAWI": {"h": [K, R, G]},
	"MALAYSIA": {"h": [R, W, R, W, R, W, R, W, R, W, R, W, R, W], "canton": [B], "star": [Y, 0.2, 0.25, 0.14]},
	"MAURITANIA": {"field": G, "star": [Y, 0.5, 0.55, 0.22]},
	"MAURITIUS": {"h": [R, B, Y, G]},
	"MONGOLIA": {"v": [R, B, R]},
	"MOZAMBIQUE": {"h": [G, K, Y], "tri": [R]},
	"NICARAGUA": {"h": [B, W, B]},
	"OMAN": {"h": [W, R, G], "bar": [R]},
	"PAKISTAN": {"field": G, "v": [W, G, G, G], "crescent": [W]},
	"PUERTO RICO": {"h": [R, W, R, W, R], "tri": [B]},
	"RWANDA": {"h": [L, L, Y, G]},
	"SOMALIA": {"field": L, "star": [W, 0.5, 0.5, 0.25]},
	"SOUTH AFRICA": {"h": [R, R, W, G, W, B, B], "tri": [K]},
	"TANZANIA": {"field": G, "corner": [L], "diag": [K, 0.3]},
	"TOGO": {"h": [G, Y, G, Y, G], "canton": [R], "star": [W, 0.2, 0.3, 0.14]},
	"TRINIDAD-TOBAGO": {"field": R, "diag": [K, 0.3]},
	"ZAMBIA": {"field": G, "v": [G, G, G, R, K, O]},
	"ZIMBABWE": {"h": [G, Y, R, K, R, Y, G], "tri": [W]},
}


## Draws the country's flag (or its tag) in rect: a thin dark edge round it.
static func draw_flag(ci: CanvasItem, rect: Rect2, name: String) -> void:
	if name == "":
		return
	var f: Dictionary = FLAGS.get(name, {})
	var w := rect.size.x
	var h := rect.size.y
	if f.is_empty():
		ci.draw_rect(rect, Color(0.25, 0.27, 0.3))
		var font := ThemeDB.fallback_font
		var px := int(h * 0.62)
		var tag := nice(name).substr(0, 3).to_upper()
		var tw := font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		ci.draw_string(font, Vector2(rect.position.x + (w - tw) / 2.0, rect.position.y + h * 0.5 + px * 0.36), tag,
			HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(0.9, 0.9, 0.9))
		ci.draw_rect(rect, Color(0, 0, 0, 0.6), false, 1.0)
		return
	var p := rect.position
	ci.draw_rect(rect, f.get("field", W))
	if f.has("h"):
		var c: Array = f.h
		for i in c.size():
			ci.draw_rect(Rect2(p.x, p.y + h * i / c.size(), w, h / c.size() + 0.5), c[i])
	elif f.has("v"):
		var c: Array = f.v
		for i in c.size():
			ci.draw_rect(Rect2(p.x + w * i / c.size(), p.y, w / c.size() + 0.5, h), c[i])
	if f.has("quarters"):
		var q: Array = f.quarters
		for i in 4:
			ci.draw_rect(Rect2(p.x + (w / 2.0) * (i % 2), p.y + (h / 2.0) * (i / 2), w / 2.0, h / 2.0), q[i])
	var t := maxf(h * 0.2, 1.5)   # a cross's width
	if f.has("nordic"):
		var cx := p.x + w * 0.36
		ci.draw_rect(Rect2(cx - t / 2.0, p.y, t, h), f.nordic[0])
		ci.draw_rect(Rect2(p.x, p.y + h / 2.0 - t / 2.0, w, t), f.nordic[0])
		if f.nordic.size() > 1:
			var s := t * 0.5
			ci.draw_rect(Rect2(cx - s / 2.0, p.y, s, h), f.nordic[1])
			ci.draw_rect(Rect2(p.x, p.y + h / 2.0 - s / 2.0, w, s), f.nordic[1])
	if f.has("cross"):
		ci.draw_rect(Rect2(p.x + w / 2.0 - t / 2.0, p.y, t, h), f.cross[0])
		ci.draw_rect(Rect2(p.x, p.y + h / 2.0 - t / 2.0, w, t), f.cross[0])
	if f.has("swiss"):
		var arm := h * 0.6
		ci.draw_rect(Rect2(p.x + w / 2.0 - t / 2.0, p.y + h / 2.0 - arm / 2.0, t, arm), f.swiss[0])
		ci.draw_rect(Rect2(p.x + w / 2.0 - arm / 2.0, p.y + h / 2.0 - t / 2.0, arm, t), f.swiss[0])
	if f.has("saltire"):
		_band(ci, rect, p, p + rect.size, t, f.saltire[0])
		_band(ci, rect, p + Vector2(0, h), p + Vector2(w, 0), t, f.saltire[0])
	if f.has("diamond"):
		var c := rect.get_center()
		ci.draw_colored_polygon(PackedVector2Array([c + Vector2(-w * 0.42, 0), c + Vector2(0, -h * 0.4),
			c + Vector2(w * 0.42, 0), c + Vector2(0, h * 0.4)]), f.diamond[0])
	if f.has("corner"):   # the bottom right half, below the diagonal
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(w, 0), p + rect.size, p + Vector2(0, h)]), f.corner[0])
	if f.has("diag"):   # a band from the bottom left to the top right
		_band(ci, rect, p + Vector2(0, h), p + Vector2(w, 0), h * float(f.diag[1]), f.diag[0])
	if f.has("wedge"):   # a triangle along the fly side's top (Bosnia)
		ci.draw_colored_polygon(PackedVector2Array([p + Vector2(w * 0.3, 0), p + Vector2(w * 0.8, 0), p + Vector2(w * 0.8, h)]), f.wedge[0])
	if f.has("stripe"):   # an upright stripe down the middle
		ci.draw_rect(Rect2(p.x + w * 0.42, p.y, w * 0.16, h), f.stripe[0])
	if f.has("canton"):
		ci.draw_rect(Rect2(p, Vector2(w * 0.4, h * (0.55 if f.has("h") and f.h.size() >= 7 else 0.5))), f.canton[0])
	if f.has("union"):
		_union(ci, Rect2(p, Vector2(w * 0.5, h * 0.5)))
	if f.has("tri"):
		ci.draw_colored_polygon(PackedVector2Array([p, p + Vector2(w * 0.4, h / 2.0), p + Vector2(0, h)]), f.tri[0])
	if f.has("bar"):
		ci.draw_rect(Rect2(p, Vector2(w * 0.25, h)), f.bar[0])
	if f.has("crescent"):
		var c := p + Vector2(w * 0.4, h * 0.5)
		ci.draw_circle(c, h * 0.28, f.crescent[0])
		ci.draw_circle(c + Vector2(h * 0.08, 0), h * 0.22, f.get("field", R))
	if f.has("disc"):
		var d: Array = f.disc
		var at := p + Vector2(w * float(d[2]), h * float(d[3])) if d.size() >= 4 else rect.get_center()
		ci.draw_circle(at, h * float(d[1]), d[0])
	if f.has("star"):
		var s: Array = f.star
		_star(ci, p + Vector2(w * float(s[1]), h * float(s[2])), h * float(s[3]), s[0])
	ci.draw_rect(rect, Color(0, 0, 0, 0.6), false, 1.0)


## A band of the given width from a to b, cut to the flag.
static func _band(ci: CanvasItem, rect: Rect2, a: Vector2, b: Vector2, width: float, colour: Color) -> void:
	var n := (b - a).normalized().orthogonal() * width / 2.0
	var d := (b - a).normalized() * width
	var band := PackedVector2Array([a - d + n, b + d + n, b + d - n, a - d - n])
	var box := PackedVector2Array([rect.position, rect.position + Vector2(rect.size.x, 0), rect.end, rect.position + Vector2(0, rect.size.y)])
	for poly in Geometry2D.intersect_polygons(band, box):
		ci.draw_colored_polygon(poly, colour)


static func _star(ci: CanvasItem, at: Vector2, r: float, colour: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		var a := -PI / 2.0 + i * PI / 5.0
		pts.append(at + Vector2(cos(a), sin(a)) * (r if i % 2 == 0 else r * 0.45))
	ci.draw_colored_polygon(pts, colour)


## A small Union Flag (for a canton): blue, white and red saltires, white and red crosses.
static func _union(ci: CanvasItem, r: Rect2) -> void:
	var p := r.position
	var w := r.size.x
	var h := r.size.y
	ci.draw_rect(r, B)
	var t := maxf(h * 0.2, 1.0)
	_band(ci, r, p, p + r.size, t, W)
	_band(ci, r, p + Vector2(0, h), p + Vector2(w, 0), t, W)
	_band(ci, r, p, p + r.size, t * 0.4, R)
	_band(ci, r, p + Vector2(0, h), p + Vector2(w, 0), t * 0.4, R)
	ci.draw_rect(Rect2(p.x + w / 2.0 - t * 0.6, p.y, t * 1.2, h), W)
	ci.draw_rect(Rect2(p.x, p.y + h / 2.0 - t * 0.6, w, t * 1.2), W)
	ci.draw_rect(Rect2(p.x + w / 2.0 - t * 0.35, p.y, t * 0.7, h), R)
	ci.draw_rect(Rect2(p.x, p.y + h / 2.0 - t * 0.35, w, t * 0.7), R)
