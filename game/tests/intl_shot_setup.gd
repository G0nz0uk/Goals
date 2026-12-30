extends SceneTree
## Screenshots: a World Finals with England as the human team, part played, in a test file.
func _init() -> void:
	var arg := OS.get_cmdline_user_args()
	Tournament.CURRENT = arg[0]
	var t := Tournament.create("world", Tournament.nations().filter(func(n): return n.name == "England")[0].spec, 9)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2
	for k in int(arg[1]):
		var i := t.next_index()
		if i < 0:
			break
		var r := t.quick(i, rng)
		t.record(i, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
	t.save()
	print("saved ", t.next_index())
	quit()
