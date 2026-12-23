extends SceneTree
## Sharing saved goals (ReplayStore; the owner, 21 Dec): the teams in the file, nothing from the disks in it, files from someone
## else checked, dropped files. Run: --script res://tests/replay_share_probe.gd
const HERE := "user://replay_share_test"
var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("  FAIL ", what)


func _clear(dir: String) -> void:
	for f in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute(dir.path_join(f))
	DirAccess.remove_absolute(dir)


func _history() -> Array:
	var out := []
	for k in 5:
		out.append({"camera": Vector2(k, 0), "frame": k, "list": {
			7: {"raw": 3, "side": "s1", "anchor": Vector2(8, 21), "at": Vector2(100, 100 + k), "marker": false, "who": Vector2i(0, 1), "kit": Vector2i(0, 9)},
			"ball": {"tex": "ball", "src": Rect2(0, 0, 16, 16), "layer": 1, "at": Vector2(50, 50), "off": Vector2(-8, -8), "spin": Quaternion.IDENTITY}}})
	return out


func _same(a: TeamFile.Team, b: TeamFile.Team) -> bool:
	if a.name != b.name or a.kit != b.kit or a.default_tactic != b.default_tactic or a.players.size() != b.players.size():
		return false
	for i in a.players.size():
		var p := a.players[i]
		var q := b.players[i]
		if p.name != q.name or p.shirt != q.shirt or p.skills != q.skills or p.overall != q.overall:
			return false
	return true


func _init() -> void:
	ReplayStore.DIR = HERE + "/mine"
	_clear(HERE + "/mine")
	_clear(HERE + "/theirs")
	DirAccess.make_dir_recursive_absolute(HERE + "/theirs")
	# A career match: a club with a squad of its own against a stand-in (its players from the disks).
	var spurs: TeamFile.Team = Teams.find("english.tms:Arsenal")   # any eleven will do for a squad
	var club := OriginalAssets._copy_team(spurs)
	club.name = "MY CAREER CLUB"
	club.manager = "SECRET NAME"
	club.kit = PackedByteArray([3, 5, 1, 7, 2, 0])
	for p in club.players:
		p.name = "OWN " + str(p.shirt)
		p.look = {"skin": 1}
	var stand := C26Squads.team_for("little_town", "LITTLE TOWN", {})
	check(stand.stand_in == "little_town" and OriginalAssets._copy_team(stand).stand_in == "little_town", "a stand-in is marked, its copy too")
	var teams := [ReplayStore.team_data("c26:my_club", club), ReplayStore.team_data("c26:little_town", stand)]
	check(teams[1] == {"name": "LITTLE TOWN", "stand_in": "little_town"}, "a stand-in's players stay out")
	check(ReplayStore.team_data("english.tms:Arsenal", spurs).is_empty(), "a disk team stays out")
	check(not "SECRET NAME" in str(teams), "the manager's name stays out")
	var path := ReplayStore.save(_history(), "c26:my_club", "c26:little_town", "wet", [2, 1],
		{"teams": teams, "swapped": true, "home_side": 1, "country": "England"})
	check("Little_Town_v_My_Career_Club" in path, "the file has the clubs' names, the home side first: %s" % path.get_file())
	# The staff clapping after the goal (V2Cheer), as the match view writes them, and as it did before 1.3.24. (22 Dec: since 1.3.24
	# no goal with them in it opened again.)
	for cheer in [preload("res://scripts/match/v2_cheer.gd").clap(3, 40), preload("res://scripts/match/v2_cheer.gd").clap(1, 7), {"arms": 1}]:
		var with_staff := _history()
		for h in with_staff:
			h.list["staff00"] = {"raw": 0, "side": "manager", "anchor": Vector2(8, 21), "at": Vector2(-20, 600), "touchline": true, "cheer": cheer, "sleeve": Color.RED, "look": Vector4i.ZERO}
			if cheer is Dictionary:
				h.list["staff00"]["lift"] = 2.0
		var again := ReplayStore.save(with_staff, "c26:my_club", "c26:little_town", "norm", [1, 0], {"teams": teams})
		var back := ReplayStore.load_file(again)
		check(not back.is_empty() and back.history.size() == 5 and (back.history[0].list["staff00"].get("cheer", 0.0) is float), "a goal with the staff clapping opens again (%s)" % str(cheer))
		DirAccess.remove_absolute(again)
	var raw := FileAccess.open_compressed(path, FileAccess.READ, FileAccess.COMPRESSION_ZSTD)
	var text := str(raw.get_var())
	raw.close()
	for p in stand.players:
		if p.name.length() > 3 and p.name in text:
			check(false, "%s, from the disks, is in the file" % p.name)
			break
	var d := ReplayStore.load_file(path)
	check(not d.is_empty() and d.swapped == true and d.score == [2, 1], "it loads back")
	OriginalAssets.c26_country = ""
	ReplayStore.select(d)
	check(_same(OriginalAssets.side_team(0), club), "the career club as it was: name, kit, players")
	check(_same(OriginalAssets.side_team(1), stand), "the stand-in made again from the disks")
	check(OriginalAssets.home_side() == 1 and OriginalAssets.c26_country == "England" and OriginalAssets.pitch_surface == "wet", "who was at home, the country, the pitch")
	# Before 1.3.18: no teams in the file.
	d = ReplayStore.load_file(ReplayStore.save(_history(), "english.tms:Arsenal", "english.tms:Chelsea", "norm", [0, 0]))
	ReplayStore.select(d)
	check(OriginalAssets.side_team(0).name == Teams.find("english.tms:Arsenal").name and OriginalAssets.home_side() == 0, "an older file still opens")
	if not C26Teams.files().is_empty():
		var f: String = C26Teams.files()[0][0]
		var t: TeamFile.Team = Teams.load_file(f)[0]
		ReplayStore.select({"home": "c26:" + t.name.to_lower().replace(" ", "_"), "away": "english.tms:Arsenal", "pitch": "norm"})
		check(OriginalAssets.side_team(0).name == t.name, "an older career goal finds its club: %s" % t.name)
	# Dropped files.
	_clear(HERE + "/mine")
	var from := HERE + "/theirs/A goal (from Sam).replay"
	var made := ReplayStore.save(_history(), "c26:my_club", "c26:little_town", "wet", [2, 1], {"teams": teams})
	DirAccess.rename_absolute(made, from)
	check(ReplayStore.list().is_empty(), "nothing in the folder")
	check(ReplayStore.open_dropped([from]) == "" and not ReplayStore.pending.is_empty() and ReplayStore.offered == from, "one dropped: to be watched, not kept yet")
	check(ReplayStore.list().is_empty(), "watching doesn't keep it")
	var there := ReplayStore.keep(from)
	check(ReplayStore.list().size() == 1 and FileAccess.get_sha256(there) == FileAccess.get_sha256(from), "kept")
	check(ReplayStore.keep(from) == there and ReplayStore.list().size() == 1, "not kept twice")
	ReplayStore.pending = {}
	ReplayStore.open_dropped([from])
	check(ReplayStore.offered == "" and not ReplayStore.pending.is_empty(), "one already kept isn't offered again")
	ReplayStore.pending = {}
	var second := ReplayStore.save(_history(), "english.tms:Arsenal", "english.tms:Chelsea", "norm", [5, 0])
	DirAccess.rename_absolute(second, HERE + "/theirs/A goal.replay")
	DirAccess.copy_absolute(HERE + "/theirs/A goal.replay", HERE + "/theirs/c.replay")
	check(ReplayStore.open_dropped([from, HERE + "/theirs/c.replay"]) == "2 of 2 saved goals added" and ReplayStore.pending.is_empty() and ReplayStore.list().size() == 2, "several: all added")
	check(ReplayStore.open_dropped(["C:/x/picture.png"]) == "", "other files are left alone")
	# Another file of the same name isn't written over.
	DirAccess.rename_absolute(HERE + "/theirs/c.replay", from)
	ReplayStore.save(_history(), "english.tms:Arsenal", "english.tms:Leeds", "norm", [9, 0])
	var n := ReplayStore.list().size()
	DirAccess.copy_absolute(ReplayStore.list()[0], from)
	for f in ReplayStore.list():
		if FileAccess.get_sha256(f) == FileAccess.get_sha256(from):
			DirAccess.remove_absolute(f)
	check("(2)" in ReplayStore.keep(from) and ReplayStore.list().size() == n, "same name, another goal: both there")
	# Spoilt ones.
	var bad := HERE + "/theirs/bad.replay"
	var r := RandomNumberGenerator.new()
	r.seed = 3
	var good := FileAccess.get_file_as_bytes(from)
	for k in 40:
		var bytes := PackedByteArray() if k == 0 else good.duplicate()
		for i in (0 if k == 0 else 12):
			bytes[r.randi() % bytes.size()] = r.randi() % 256
		if k > 30:
			bytes.resize(r.randi() % bytes.size())
		var f := FileAccess.open(bad, FileAccess.WRITE)
		f.store_buffer(bytes)
		f.close()
		var got := ReplayStore.load_file(bad)
		check(got.is_empty() or ReplayStore.valid(got), "a spoilt file")
	var base := {"format": ReplayStore.FORMAT, "home": "a", "away": "b", "pitch": "norm", "score": [0, 0], "history": _history()}
	check(ReplayStore.valid(base), "the plain one is right")
	var worse := {"pitch": "../../x", "score": [1], "history": [], "teams": [{"name": "X"}, {}], "home": 4, "format": 9, "swapped": 3}
	for k in worse:
		check(not ReplayStore.valid(base.merged({k: worse[k]}, true)), "%s wrong is refused" % k)
	for change in [["side", "x"], ["at", Vector2(NAN, 0)], ["raw", "3"], ["kit", Vector2i(5, 1)], ["arms", []], ["cheer", {}], ["look", 4]]:
		var one: Dictionary = base.duplicate(true)
		one.history[2].list[7][change[0]] = change[1]
		check(not ReplayStore.valid(one), "a player's %s wrong is refused" % change[0])
	_clear(HERE + "/mine")
	_clear(HERE + "/theirs")
	DirAccess.remove_absolute(HERE)
	print("REPLAY SHARE: %d checks, %d failures" % [checks, failures])
	quit()
