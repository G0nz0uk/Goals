extends Node
## A first run: no disks at the start, the real first scene and import screen, then a match in the same session.
func _ready() -> void:
	if get_parent() == get_tree().root and get_tree().current_scene == self:
		var t := Node.new()
		t.set_script(get_script())
		get_tree().root.add_child.call_deferred(t)
		get_tree().change_scene_to_file.call_deferred(ProjectSettings.get_setting("application/run/main_scene"))
		return
	print("START ready=", GameData.ready_to_play())
	await get_tree().create_timer(1.0).timeout
	print("IMPORTING from ", get_tree().current_scene.scene_file_path)
	get_tree().current_scene.get_child(0)._start(PackedStringArray([OS.get_environment("GOALSRC")]))
	await get_tree().create_timer(4.0).timeout
	print("AFTER IMPORT ready=", GameData.ready_to_play(), " scene=", get_tree().current_scene.scene_file_path, " payload=", load("res://scripts/import/original_binary.gd").payload().size())
	print("MATCH START")
	get_tree().change_scene_to_file("res://scenes/match.tscn")
