extends SceneTree
## Lists the sound samples (.abs) on the player's disks with their sizes (v2 sound checks).
func _init() -> void:
	for n in [1, 2]:
		var d := OriginalBinary.disk(n)
		if d == null:
			continue
		for f in d.order:
			if String(f).ends_with(".abs"):
				print("disk %d  %-14s %6d bytes" % [n, f, d.read(f).size()])
	quit()
