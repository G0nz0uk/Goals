class_name TeamCatalogue
extends RefCounted
## The team lists (Teams.match_files) arranged for the modern team picker: by country, each
## with its divisions, the parts of a list split for the original-style picker (C26Teams.MAX)
## joined again. England first, then Spain, Germany, Italy and France, then the other countries
## A-Z, then the national teams, then the disk's 1992 teams when Options "Disk teams" is on.
## v2 only (owner, 5 Dec).

const BIG := ["England", "Spain", "Germany", "Italy", "France"]


## [{country, divisions: [{title, files: [file]}]}]
static func countries(files: Array) -> Array:
	var by_country := {}
	var order := []
	for f in files:
		var file: String = f[0]
		var title := String(f[1])
		var country := ""
		var division := ""
		if not C26Teams.is_file(file):
			country = "1992 Teams"
			division = title.capitalize() if title == title.to_upper() else title
		elif not file.begins_with(C26Teams.PREFIX + "w_"):
			country = "England"
			division = title.get_slice(" 20", 0)          # "First Division 2026/27" -> "First Division"
		else:
			var base := _without_part(title)              # "Spain 2 (1/2)" -> "Spain 2"
			if base.ends_with(" Nations"):
				country = "National Teams"
				division = {"European Nations": "Europe", "African Nations": "Africa", "Asian Nations": "Asia",
					"North American Nations": "North and Central America", "South American Nations": "South America",
					"Oceania Nations": "Oceania"}.get(base, base)
			else:
				var last := base.get_slice(" ", base.get_slice_count(" ") - 1)
				if last.is_valid_int():
					country = base.trim_suffix(" " + last)
					division = "Top Division" if int(last) == 1 else "Division %s" % last
					if country == "Italy":   # Italy 1, B and one C, its three groups together; D isn't played (owner, 23 Dec)
						if int(last) > 5:
							continue
						division = ["Italy 1", "Italy 2", "Italy 3"][mini(int(last), 3) - 1]
				else:
					country = base
					division = "League"
		if not by_country.has(country):
			by_country[country] = {"country": country, "divisions": []}
			order.append(country)
		var divs: Array = by_country[country].divisions
		var found := false
		for d in divs:
			if d.title == division:
				d.files.append(file)
				found = true
		if not found:
			divs.append({"title": division, "files": [file]})
	order.sort_custom(func(a, b): return _rank(a) < _rank(b) or (_rank(a) == _rank(b) and a < b))
	return order.map(func(c): return by_country[c])


static func _rank(country: String) -> int:
	if country in BIG:
		return BIG.find(country)
	if country == "National Teams":
		return 100
	if country == "1992 Teams":
		return 101
	return 50


static func _without_part(title: String) -> String:
	var i := title.rfind(" (")
	return title.substr(0, i) if i > 0 and title.ends_with(")") else title


## A team's strength for the picker, 0-100: its starting eleven's skills (keepers by keeping,
## others by the mean of the seven outfield skills), halved from the 0-200 scale. v2 only.
## The rating; with the 2026/27 spec ("file:name") and the reference on, from the same skills,
## spread wider (ClubStrength.display).
static func rating(t: TeamFile.Team, spec := "") -> int:
	if t.small_club != "" and PlayerRating.team_overall(t) < 50:   # tiers 6 and 7 (19 Dec): their overall, not spread (which made the 40s 30s)
		return PlayerRating.team_overall(t)
	if ClubStrength.enabled() and spec.begins_with(C26Teams.PREFIX):
		return ClubStrength.display(t)   # from its players, spread (ClubStrength)
	return skills_rating(t)


## The starting eleven's skills (keepers' keeping, the others' mean) / 2.
static func skills_rating(t: TeamFile.Team) -> int:
	var total := 0.0
	var n := 0
	for p in t.players:
		if p.shirt < 1 or p.shirt > 11 or p.skills.size() < 8:
			continue
		if p.position == 0:
			total += p.skills[7]
		else:
			var s := 0
			for k in 7:
				s += p.skills[k]
			total += s / 7.0
		n += 1
	return clampi(roundi(total / maxf(n, 1) / 2.0), 0, 100)


## Every team's spec in these files.
static func specs(files: Array) -> Array:
	var out := []
	for f in files:
		for t in Teams.original(f):
			out.append("%s:%s" % [f, t.name])
	return out


## The teams to draw from at random (28 Dec, the owner: "a random team option", and "just for that country and all its leagues
## too"): a country's, all its divisions; with "" every country's.
static func pool(countries_list: Array, country := "") -> Array:
	var out := []
	for c in countries_list:
		if country == "" or c.country == country:
			for d in c.divisions:
				out += specs(d.files)
	return out


static var _home := {}   # file -> [country, division]
## A team's country, for its flag (NationFlags), and its league: ["San Marino", "League"], ["", ""] for the disk's own teams.
## A national team is its own country.
static func home_of(spec: String) -> Array:
	var file := spec.get_slice(":", 0)
	if not _home.has(file):
		_home[file] = ["", ""]
		for c in countries(Teams.match_files()):
			for d in c.divisions:
				for f in d.files:
					if c.country != "1992 Teams":
						_home[f] = [String(c.country), String(d.title)]
		if _home[file][0] == "" and file.begins_with(C26Teams.PREFIX + "w_italy"):
			_home[file] = ["Italy", "Italy 4"]   # only in the original-style picker's lists
	if _home[file][0] == "National Teams":
		return [spec.get_slice(":", 1), ""]
	return _home[file]


const FLAG_NAMES := {"Bosnia and Herzegovina": "Bosnia-Herzegovina", "Republic of Ireland": "Rep. of Ireland"}
## Its flag, or null where v2 has none.
static func flag(country: String) -> Texture2D:
	var n: String = FLAG_NAMES.get(country, country)
	return NationFlags.texture(n) if NationFlags.has_design(n) else null


## "England · First Division" for a team spec, or "" when its list isn't in `countries`.
static func competition(spec: String, countries_list: Array) -> String:
	var file := spec.get_slice(":", 0)
	for c in countries_list:
		for d in c.divisions:
			if file in d.files:
				return "%s · %s" % [c.country, d.title]
	return ""
