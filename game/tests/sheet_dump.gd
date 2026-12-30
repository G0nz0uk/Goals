extends SceneTree
## Prints s1a.iff's palette indices for a few 16 x 24 cells (v2 touchline coats).
##   godot --headless --path game --script res://tests/sheet_dump.gd -- cell cell ...
func _initialize() -> void:
	var ilbm := Ilbm.decode(OriginalBinary.file("s1a.iff"))
	print("size ", ilbm.width, "x", ilbm.height)
	for a in OS.get_cmdline_user_args():
		var cell := int(a)
		var cols := ilbm.width / 16
		var x0 := (cell % cols) * 16
		var y0 := (cell / cols) * 24
		print("cell ", cell)
		for y in 24:
			var row := ""
			for x in 16:
				var i: int = ilbm.indices[(y0 + y) * ilbm.width + x0 + x]
				row += "." if i == 0 else str(i)
			print(row)
	quit()
