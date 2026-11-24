extends Node
## Launches v1's research scenes in v2. They are laid out for the Amiga's 320x256
## display, so the window shows that area scaled up with the original aspect until v2's
## own widescreen renderer replaces them. Command-line user args pass through to lab.gd.

func _ready() -> void:
	var root := get_tree().root
	root.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	root.content_scale_size = Vector2i(320, 256)
	get_tree().change_scene_to_file.call_deferred("res://v1/lab.tscn")
