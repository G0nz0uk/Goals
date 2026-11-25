extends SceneTree
## Times GoalImporter.search_common() (the "Find my Goal! files" button).
func _init() -> void:
	var t := Time.get_ticks_msec()
	var imp := GoalImporter.new()
	imp.search_common()
	print("search_common: found disks %s in %d ms" % [imp.found.keys(), Time.get_ticks_msec() - t])
	for m in imp.messages.slice(0, 4):
		print("  ", m)
	quit()
