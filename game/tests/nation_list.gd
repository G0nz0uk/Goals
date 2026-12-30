extends SceneTree
## Prints every nation the World Finals and the European Finals can use (Tournament.nations()), with its
## confederation and rating (v2 flags list).
func _init() -> void:
	C26Bundled.import_if_needed()
	var names := []
	for n in Tournament.nations():
		names.append("%s|%s" % [n.name, n.conf])
	print("NATIONS ", ";".join(names))
	quit()
