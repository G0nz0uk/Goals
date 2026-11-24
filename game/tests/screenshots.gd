extends SceneTree
## Renders the asset browser with a few files selected and saves PNGs.
##   godot --path game --script res://tests/screenshots.gd -- <out_dir> file1 file2 ...

var _out := ""
var _names: Array = []
var _main: Control
var _frame := 0


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	_names = args.slice(1)
	_main = load("res://scenes/main.tscn").instantiate()
	root.add_child(_main)


func _process(_delta: float) -> bool:
	_frame += 1
	if _frame > 600:
		print("screenshot timeout")
		return true
	if _frame % 6 != 3:
		return false
	var step := _frame / 6 - 1
	if step >= 0 and step <= _names.size():
		if step > 0:
			root.get_texture().get_image().save_png(_out.path_join("shot_%s.png" % str(_names[step - 1]).replace(".", "_").replace(":", "_")))
		if step == _names.size():
			return true
		_select(_names[step])
	return false


func _select(name: String) -> void:
	var tree := _find_tree(_main)
	if tree == null:
		return
	var group := tree.get_root().get_first_child()
	while group:
		var child := group.get_first_child()
		while child:
			if child.get_metadata(0) == name:
				child.select(0)
			child = child.get_next()
		group = group.get_next()


func _find_tree(n: Node) -> Tree:
	if n is Tree:
		return n
	for c in n.get_children():
		var t := _find_tree(c)
		if t:
			return t
	return null
