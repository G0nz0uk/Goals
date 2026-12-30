extends SceneTree
## Loads every script under res://scripts so parse/compile errors surface.

func _init() -> void:
	var bad := 0
	var n := 0
	var dirs := ["res://scripts"]
	while dirs.size() > 0:
		var d: String = dirs.pop_back()
		var da := DirAccess.open(d)
		for sub in da.get_directories():
			dirs.append(d.path_join(sub))
		for f in da.get_files():
			if f.ends_with(".gd"):
				n += 1
				var s: Script = load(d.path_join(f))
				if s == null or not s.can_instantiate():
					bad += 1
					print("BROKEN ", d.path_join(f))
	print("%d scripts, %d broken" % [n, bad])
	quit(1 if bad else 0)
