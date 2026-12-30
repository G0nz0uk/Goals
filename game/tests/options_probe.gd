extends SceneTree
## The Options page's list (OptionsList; 30 Dec): every setting on it once, each with a name, choices the game's own default is
## among, and an explanation. A new setting that isn't on the page, or is there twice, fails here.
## godot --headless --path game --script res://tests/options_probe.gd

var checks := 0
var failures := 0

## Settings chosen elsewhere: in a match, on the match or practice page, with the teams, on the Controls page; pitch_wear is no longer used.
const ELSEWHERE := ["match/speeds", "match/interpolation", "match/pitch_evening", "match/practice_goal", "match/lineups", "match/controllers", "match/home",
	"match/away", "match/pitch_wear", "net/lan_address", "net/friends", "keys/up", "keys/down", "keys/left", "keys/right", "keys/fire"]
## Rows of their own on the page, and the crowd recordings, only offered where they are.
const ROWS := {"graphics_pack": "display/graphics_pack"}


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


func _init() -> void:
	var seen := {}
	var parents := []
	var rows := 0
	for g in OptionsList.groups():
		var names := {}
		var in_group := 0
		for part in g[1]:
			check(String(part[0]) != "" and not part[1].is_empty(), "%s: a heading with options under it" % g[0])
			for o in part[1]:
				in_group += 1
				var where := "%s > %s > %s" % [g[0], part[0], o.name]
				check(not names.has(o.name), "%s: its name is once in the group" % where)
				names[o.name] = true
				check(String(o.name).length() <= 42, "%s: a short name (%d)" % [where, String(o.name).length()])
				check(String(o.help).length() > 4 and String(o.help).length() <= 240 and String(o.help).ends_with("."), "%s: an explanation that fits (%d)" % [where, String(o.help).length()])
				check(not (o.name + o.help).contains("v2"), "%s: no v2, which players don't know" % where)
				var at: String = ROWS.get(o.get("row", ""), o.get("at", ""))
				if at == "":
					continue
				check(not seen.has(at), "%s: %s is on the page once (%s)" % [where, at, seen.get(at, "")])
				seen[at] = where
				var section := at.get_slice("/", 0)
				var key := at.get_slice("/", 1)
				check(Settings.DEFAULTS.has(section) and Settings.DEFAULTS[section].has(key), "%s: %s is a setting" % [where, at])
				if o.has("row") or not Settings.DEFAULTS.get(section, {}).has(key):
					continue
				var usual = Settings.DEFAULTS[section][key]
				if o.has("values"):
					check(usual in o.values, "%s: its default %s is a choice of %s" % [where, usual, o.values])
					check(o.values.size() == o.words.size() and o.words.all(func(w): return String(w) != "" and not String(w).contains("v2")), "%s: words for each choice" % where)
				else:
					check(usual is bool, "%s: on or off" % where)
				if not o.only.is_empty():
					parents.append([where, o.only])
		rows += in_group
	for p in parents:
		check(seen.has(p[1][0]), "%s: what it needs, %s, is on the page" % [p[0], p[1][0]])
	for section in Settings.DEFAULTS:
		for key in Settings.DEFAULTS[section]:
			var at := "%s/%s" % [section, key]
			if at == "match/crowd_recordings" and not seen.has(at):
				continue
			check(seen.has(at) != (at in ELSEWHERE), "%s is on the page or known to be elsewhere, not both" % at)
	var O := load("res://scripts/ui/options_screen.gd")
	check(O.nearest([0.5, 1.0, 2.0], 1.7) == 2 and O.nearest([0.5, 1.0, 2.0], 1.0) == 1 and O.nearest(["a"], "b") == -1, "a zoom between two choices shows the nearer")
	print("OPTIONS: %d checks, %d failures (%d options)" % [checks, failures, rows])
	quit()
