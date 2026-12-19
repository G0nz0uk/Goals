extends Control
## The game's first scene. The original's tables are read from the player's disks when the match
## scripts first load (OriginalBinary, static initialisers), so on a first run nothing that uses
## them may load until the disks are in: main.tscn loads them all, so the import comes first here.
## (19 Dec: until then every table stayed empty after a first import, until the game was restarted.)

const MAIN := "res://scenes/main.tscn"


func _ready() -> void:
	if GameData.ready_to_play():
		_go.call_deferred()
		return
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var importer: Control = load("res://scripts/ui/import_screen.gd").new()
	importer.imported.connect(_go, CONNECT_DEFERRED)
	add_child(importer)


func _go() -> void:
	get_tree().change_scene_to_file(MAIN)
