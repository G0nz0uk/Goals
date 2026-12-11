extends SceneTree
## Writes a tournament part-played, for screenshots of the International screens:
## godot --headless --path game --script res://tests/intl_demo.gd -- <file> <world|euro> <matches to play, -1 all>
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var path: String = args[0]
	var kind: String = args[1] if args.size() > 1 else "world"
	var upto := int(args[2]) if args.size() > 2 else 90
	C26Bundled.import_if_needed()
	var mine := ""
	for n in Tournament.default_field(kind):
		if n.name == "England":
			mine = n.spec
	var t := Tournament.create(kind, mine, 7)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var played := 0
	while (upto < 0 or played < upto) and t.next_index() >= 0:
		var a := t.next_index()
		var r := t.quick(a, rng)
		t.record(a, int(r.hg), int(r.ag), bool(r.et), r.pens, {}, r.ft)
		played += 1
	print("intl demo: %d played, saved %s" % [played, t.save(path)])
	quit()
