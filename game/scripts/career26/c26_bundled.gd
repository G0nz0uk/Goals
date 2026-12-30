class_name C26Bundled
extends RefCounted
## The owner's own builds carry the 2026/27 pack and the OpenSWOS squads (owner, 2 Dec: "bake into
## my build"): zips put in game/data/football/ (git-ignored, never committed) are exported with
## the game (export_presets.cfg include_filter) and imported on the first visit to the 2026/27
## menu, as if chosen with PACK and SQUADS. Each zip is imported again only when it changes.
## Which zip is which is found from its contents (Teams.csv: the pack; else squads).

const DIR := "res://data/football"
const STAMP := "user://packs/bundled.json"
const FORMAT := "8"   # 8: players' nationalities (Nations); 7: every continent's national teams; 2: Europe's teams, Goal!-style short player names; 3: player prices; 4: today's country names; 5: Paris Blue; 6: faces (skin and hair)


## The zips bundled with the game.
static func zips() -> Array:
	var out := []
	var d := DirAccess.open(DIR)
	if d == null:
		return out
	for f in d.get_files():
		if f.to_lower().ends_with(".zip"):
			out.append(DIR.path_join(f))
	out.sort()
	return out


## Imports any bundled zip not imported yet (or changed). Returns lines saying what happened.
static func import_if_needed() -> Array:
	var lines := []
	var list := zips()
	if list.is_empty():
		return lines
	var done := {}
	if FileAccess.file_exists(STAMP):
		var d = JSON.parse_string(FileAccess.get_file_as_string(STAMP))
		if d is Dictionary:
			done = d
	# Copied to user:// first: ZIPReader reads plain files.
	DirAccess.make_dir_recursive_absolute("user://packs/_bundled")
	var copies := {}
	for z in list:
		var bytes := FileAccess.get_file_as_bytes(z)
		var copy: String = "user://packs/_bundled".path_join(String(z).get_file())
		var f := FileAccess.open(copy, FileAccess.WRITE)
		if f == null:
			continue
		f.store_buffer(bytes)
		f.close()
		# FORMAT: bumped when the conversion changes, so the zips are imported again.
		copies[z] = [ProjectSettings.globalize_path(copy), str(hash(bytes)) + ":" + str(bytes.size()) + ":" + FORMAT]
	# The pack first (the squads need it).
	var pack := {}
	var pack_changed := false
	var rest := []
	for z in copies:
		var p := C26Pack.read(copies[z][0])
		if p.ok:
			if done.get(z, "") != copies[z][1] or C26Pack.load_pack(p.id).is_empty():
				pack = C26Pack.import(copies[z][0])
				pack_changed = true
				lines.append("Pack imported from the build: %d clubs" % pack.teams.size())
			else:
				pack = C26Pack.load_pack(p.id)
			done[z] = copies[z][1]
		else:
			rest.append(z)
	for z in rest:
		if pack.is_empty():
			break
		if done.get(z, "") == copies[z][1] and not pack_changed and not C26Squads.load_squads(String(pack.id)).is_empty() \
				and FileAccess.file_exists(C26Teams.WORLD):
			continue
		var r := C26Squads.import(copies[z][0], pack, Kits.palette(OriginalBinary.file("master.dex")))
		if r.ok:
			done[z] = copies[z][1]
			lines.append("Squads imported from the build: %d clubs" % r.matched)
			var w := C26Teams.import_world(copies[z][0], Kits.palette(OriginalBinary.file("master.dex")))
			if w.ok:
				lines.append("European teams imported: %d teams in %d lists" % [w.teams, w.lists])
	var out := FileAccess.open(STAMP, FileAccess.WRITE)
	if out:
		out.store_string(JSON.stringify(done))
	return lines
