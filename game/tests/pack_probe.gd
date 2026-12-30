extends SceneTree
## Graphics packs (GraphicsPack, owner 6 Dec): a template made from the disks gives back exactly
## the disk's images (player sheets in each team's colours too); a pack's changed file is used;
## a file of the wrong size is ignored; no pack chosen means the disk's. Works in its own folder
## and settings file, removed at the end. Prints "PACK: n checks, m failures".

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	print(("PASS " if ok else "FAIL ") + what)
	if not ok:
		failures += 1


func _same(a: Image, b: Image) -> bool:
	return a != null and b != null and a.get_size() == b.get_size() and a.get_data() == b.get_data()


func _remove(path: String) -> void:
	var d := DirAccess.open(path)
	if d == null:
		return
	for f in d.get_files():
		d.remove(f)
	for sub in d.get_directories():
		_remove(path.path_join(sub))
	DirAccess.remove_absolute(path)


func _init() -> void:
	if OriginalBinary.file("master.dex").is_empty() or Teams.find("english.tms:Arsenal") == null:
		print("PACK: no disks imported, skipped")
		quit()
		return
	var real_settings := Settings.PATH
	Settings.PATH = "user://pack_probe_settings.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))   # left by a run that was stopped
	Settings.reread()
	GraphicsPack.root = "user://pack_probe/graphics"
	_remove("user://pack_probe")
	OriginalAssets.select_teams("english.tms:Arsenal", "english.tms:Liverpool")
	var disk := {}
	for rel in ["s1a.png", "s2b.png", "ball.png", "keeper/keeper.png", "pitches/vnorm1.png"]:
		disk[rel] = OriginalAssets.image_for("res://assets/original/" + rel)
	var name := GraphicsPack.make_template("test")
	check(name == "test" and GraphicsPack.names() == ["test"], "a template pack is made (%s)" % name)
	var dir := GraphicsPack.root.path_join(name)
	var files := 0
	for sub in ["players", "keeper", "pitches"]:
		files += DirAccess.get_files_at(dir.path_join(sub)).size()
	check(files >= 12 + 2 + 8 and FileAccess.file_exists(dir.path_join("ball.png")) and FileAccess.file_exists(dir.path_join("README.txt")),
		"it holds the player sheets, keepers, pitches, ball and a README (%d images)" % (files + 2))
	Settings.set_value("display", "graphics_pack", name)
	OriginalAssets.clear_images()
	var same := true
	for rel in disk:
		var now := OriginalAssets.image_for("res://assets/original/" + rel)
		if not _same(now, disk[rel]):
			same = false
			print("  differs: ", rel)
	check(same, "the unchanged template gives the disk's images, kits in each team's colours")
	# Change the ball and a pitch; spoil the keeper's size.
	var ball: Image = disk["ball.png"].duplicate()
	ball.fill(Color.RED)
	ball.save_png(dir.path_join("ball.png"))
	var pitch: Image = disk["pitches/vnorm1.png"].duplicate()
	pitch.set_pixel(10, 10, Color8(26, 51, 77))
	pitch.save_png(dir.path_join("pitches/vnorm1.png"))
	Image.create_empty(8, 8, false, Image.FORMAT_RGBA8).save_png(dir.path_join("keeper/keeper.png"))
	OriginalAssets.clear_images()
	var tex := OriginalAssets.texture("res://assets/original/ball.png").get_image()
	check(tex.get_pixel(0, 0).is_equal_approx(Color.RED), "the pack's ball is used")
	check(OriginalAssets.image_for("res://assets/original/pitches/vnorm1.png").get_pixel(10, 10).to_html(false) == Color8(26, 51, 77).to_html(false),
		"the pack's pitch is used")
	check(_same(OriginalAssets.image_for("res://assets/original/keeper/keeper.png"), disk["keeper/keeper.png"]), "a file of the wrong size is left out (the disk's keeper)")
	Settings.set_value("display", "graphics_pack", "")
	OriginalAssets.clear_images()
	check(_same(OriginalAssets.image_for("res://assets/original/ball.png"), disk["ball.png"]), "no pack chosen: the disk's ball")
	_remove("user://pack_probe")
	GraphicsPack.root = GraphicsPack.ROOT
	DirAccess.remove_absolute(ProjectSettings.globalize_path(Settings.PATH))
	Settings.PATH = real_settings
	Settings.reread()
	print("PACK: %d checks, %d failures" % [checks, failures])
	quit(1 if failures > 0 else 0)
