extends SceneTree
## No real player's or manager's name goes out with the game (the owner, 30 Dec: AlteredNames, tools/alter_names.py): every name in the
## data that builds carry is looked at, before the player's own edits. tools/export.ps1 runs it too and makes no build if it fails.
## Prints "NAMES: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL " + what)


## Those of `names` that are a real one.
func real(names: Array) -> Array:
	return names.filter(func(n): return AlteredNames.of(String(n)) != String(n).to_upper())


func _init() -> void:
	check(AlteredNames.of("ANY SMITH") != "ANY SMITH" and AlteredNames.of("Any Smith Junior") == AlteredNames.of("ANY SMITH") + " JUNIOR"
		and AlteredNames.of(AlteredNames.of("ANY SMITH")) == AlteredNames.of("ANY SMITH"), "a real surname is altered, once")
	check(AlteredNames.of("NOBODY ATALLXQ") == "NOBODY ATALLXQ" and AlteredNames.of("") == "" and AlteredNames.of("L..") == "L..", "a name not known stays")
	var players := 0
	for z in C26Bundled.zips():
		var zip := ZIPReader.new()
		if zip.open(ProjectSettings.globalize_path(z)) != OK:
			check(false, "%s can be read" % z)
			continue
		for f in zip.get_files():
			if f.get_extension() in ["csv", "txt"] or f.ends_with("mod.json"):
				continue
			check(f.contains("teams/") and f.ends_with(".json"), "nothing but the team files is in it: %s" % f)
			if not f.ends_with(".json"):
				continue
			var d: Dictionary = JSON.parse_string(zip.read_file(f).get_string_from_utf8())
			var names := []
			for t in d.teams:
				names.append(String(t.team.get("coach_name", "")).substr(0, 19))
				for p in t.players + t.get("extra_players", []):
					names.append(C26Squads.short_name(String(p.player_name)))
			players += names.size()
			check(real(names).is_empty(), "%s: real names %s" % [f.get_file(), real(names).slice(0, 5)])
		zip.close()
	var base := TeamBase._load()
	var set_names := []
	for k in base:
		set_names.append(String(base[k].get("manager", "")))
		for i in base[k].get("players", {}):
			set_names.append(String(base[k].players[i].get("name", "")))
	check(real(set_names).is_empty(), "the teams that come with the game: %s" % [real(set_names).slice(0, 5)])
	var ages: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PlayerAges.FILE)).born
	var aged := real(ages.keys().map(func(k): return String(k).get_slice("|", 0)))
	check(aged.is_empty() and ages.size() > 10000, "the birth years: %d real names, %s" % [aged.size(), aged.slice(0, 5)])
	var captains := real(JSON.parse_string(FileAccess.get_file_as_string(Captains.FILE)).captains.values().filter(func(n): return String(n).length() <= 15))
	check(captains.is_empty(), "the captains: %s" % [captains.slice(0, 5)])
	var ref: Dictionary = ClubStrength.refs()
	var listed: Array = (ref.players + ref.player_ratings.players + ref.fastest.players).map(func(p): return p.name)
	check(real(listed).is_empty(), "the ratings: %s" % [real(listed).slice(0, 5)])
	print("NAMES: %d checks, %d failures (%d names)" % [checks, failures, players])
	quit(0 if failures == 0 else 1)
