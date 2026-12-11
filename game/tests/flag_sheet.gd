extends SceneTree
## Draws every NationFlags recipe on one sheet (16 across, the name's first letters under each)
## for checking by eye: godot --headless --path game --script res://tests/flag_sheet.gd -- <png>
func _init() -> void:
	var out := "user://flags.png"
	for a in OS.get_cmdline_user_args():
		out = a
	var names: Array = NationFlags.DESIGNS.keys()
	names.sort()
	var cols := 16
	var cw := NationFlags.W / 2 + 8
	var ch := NationFlags.H / 2 + 8
	var t0 := Time.get_ticks_msec()
	var sheet := Image.create_empty(cols * cw, ceili(names.size() / float(cols)) * ch, false, Image.FORMAT_RGBA8)
	sheet.fill(Color(0.3, 0.3, 0.3))
	var missing := []
	for i in names.size():
		var img := NationFlags.draw(NationFlags.DESIGNS[names[i]])
		img.resize(NationFlags.W / 2, NationFlags.H / 2, Image.INTERPOLATE_CUBIC)
		sheet.blend_rect(img, Rect2i(0, 0, img.get_width(), img.get_height()), Vector2i((i % cols) * cw + 4, (i / cols) * ch + 4))
	var ms := Time.get_ticks_msec() - t0
	for n in Tournament.nations():
		if not NationFlags.has_design(n.name):
			missing.append(n.name)
	sheet.save_png(out)
	print("flags: %.1f ms each" % (ms / float(names.size())))
	print("flags: %d drawn; nations without one: %s" % [names.size(), ", ".join(missing)])
	print("order: ", ", ".join(names))
	quit()
