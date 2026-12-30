extends SceneTree
## Saves the pad's picture (PadPicture, as on the CONTROLS page) for the README:
##   godot --path game --script res://tests/make_pad_picture.gd   writes docs/images/controller.png

func _initialize() -> void:
	var view := SubViewport.new()
	view.size = Vector2i(1600, 780)
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.msaa_2d = Viewport.MSAA_4X
	root.add_child(view)
	var page := Control.new()
	page.size = view.size
	page.draw.connect(func():
		page.draw_rect(Rect2(Vector2.ZERO, page.size), Color8(0x0c, 0x1e, 0x16))
		PadPicture.draw(page, Rect2(Vector2(30, 30), page.size - Vector2(60, 60))))
	view.add_child(page)
	for i in 5:
		await process_frame
	var dir := ProjectSettings.globalize_path("res://").path_join("../docs/images")
	DirAccess.make_dir_recursive_absolute(dir)
	print("saved ", view.get_texture().get_image().save_png(dir.path_join("controller.png")))
	quit()
