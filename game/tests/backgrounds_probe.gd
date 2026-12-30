extends SceneTree
## The menus' backgrounds (StadiumPage, StadiumMotion; 30 Dec, the owner: "this one does nothing. the boat isn't even moving or sea"): in every
## picture, at several moments, plenty of what is drawn has moved a second later, none of it is far too much to draw, and the
## sea, boats and beam are among it where they should be.
## godot --headless --path game --script res://tests/backgrounds_probe.gd

var checks := 0
var failures := 0


func check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		print("FAIL ", what)


## Everything drawn over a picture at a moment, as text to compare.
func _at(name: String, t: float) -> Dictionary:
	StadiumMotion.counted = []
	var m := StadiumMotion.new(null, name, 1.0, 0.8, t, Vector2.ZERO, 1.0)
	m.behind()
	m.before()
	var out := {}
	for one in StadiumMotion.counted:
		out[str(one)] = true
	out["pieces"] = StadiumMotion.counted.size()
	StadiumMotion.counted = null
	return out


func _new(a: Dictionary, b: Dictionary) -> int:
	return b.keys().filter(func(k): return not a.has(k)).size()


func _init() -> void:
	for name in StadiumPage.all():
		check(ResourceLoader.exists("res://art/menu/%s.png" % name), "%s has its picture" % name)
		check(not name in StadiumPage.FRONTS or ResourceLoader.exists("res://art/menu/front_%s.png" % name), "%s has its front" % name)
		var least := 99999
		var most := 0
		for t in [3.0, 17.3, 61.7, 240.2, 3605.9]:
			var a := _at(name, t)
			least = mini(least, _new(a, _at(name, t + 1.0)))
			most = maxi(most, int(a.pieces))
			check(_at(name, t) == a, "%s: the same moment is drawn the same" % name)
		check(least >= 40, "%s: things move (%d in a second)" % [name, least])
		check(most < 2600, "%s: not too much to draw (%d)" % [name, most])
	for name in StadiumMotion.SEAS:
		for part in ["_sea", "_boats"] + (["_beam"] if name == "seaside" else []):
			var seen := []
			for t in [10.0, 12.0]:
				StadiumMotion.counted = []
				StadiumMotion.new(null, name, 1.0, 0.8, t, Vector2.ZERO, 1.0).call(part)
				seen.append(str(StadiumMotion.counted))
				StadiumMotion.counted = null
			check(seen[0] != seen[1] and seen[0].length() > 100, "%s: %s moves" % [name, part])
	print("BACKGROUNDS: %d checks, %d failures" % [checks, failures])
	quit(1 if failures else 0)
