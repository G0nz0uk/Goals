extends SceneTree
## Plays the 2026/27 First Division many times with the career's quick results (C26Season.quick)
## and prints the average final table, for three measures of a club's strength:
##   skills: the career's today (C26Squads.strength of the eleven, as C26Career.start);
##   value:  the eleven's market value (C26Market.value, the OpenSWOS price index);
##   blend:  the two multiplied (geometric mean).
## Each measure m becomes strength 100 x (m / median) ^ p, with p searched so the average
## champion gets about TARGET_TOP points (real First Division seasons: mid 80s to 90s).
##   godot --headless --path game --script res://tests/season_sim.gd -- ["First Division" | "Spain 1" ...] [seasons]

const TARGET_TOP := 86.0

var ids: Array = []
var names := {}
var measures := {}   # model -> id -> m


## Reference tables to fit to (owner, 5 Dec: another AI's predicted 2026/27 tables, pasted as
## a starting point; points by club as each list names it). Not data: opinions to correct.
const TARGETS := {
	"First Division": {"North London Red": 86, "Manchester Blue": 83, "Merseyside Red": 75, "West London Blue": 69, "Sussex Blue": 65,
		"Tyneside": 61, "North London White": 59, "Dorset Red": 57, "West London Bees": 55, "Birmingham Claret": 53,
		"Yorkshire White": 50, "Merseyside Blue": 46, "Humber Tigers": 44, "Manchester Red": 42, "Nottingham Red": 40, "West London White": 38,
		"Coventry Sky": 36, "Suffolk Blue": 32, "South London Eagles": 30, "Wearside": 28},
	"Spain 1": {"Catalonia Blue": 96, "Madrid White": 90, "Madrid Red": 82, "Seville Green": 67, "Bilbao Red": 62, "Basteston Yellow": 58,
		"San Sebastian Blue": 55, "Seville Red": 53, "Cantabria Green": 49, "Vilania Blue": 46, "Catalonia White": 45, "Pamplona Red": 43, "Vigo Sky": 42,
		"Madrid Sash": 41, "Valencia White": 39, "Galicia Blue": 37, "South Madrid Blue": 36, "Valencia Blue": 33, "Alicante Green": 30, "Costa Blue": 21},
	"France 1": {"Paris Blue": 86, "Provence White": 68, "Riviera Red": 64, "Flanders Red": 61, "Paris Navy": 59, "Rhone White": 57, "Riviera Black": 54,
		"Brittany White": 52, "Artois Gold": 50, "Brittany Red": 47, "Garonne Violet": 44, "Alsace Blue": 42, "Brittany Orange": 39, "Sarthe Red": 35, "Burgundy White": 33,
		"Champagne Blue": 30, "Anjou Black": 25, "Normandy Sky": 15},
	"Italy 1": {"Milano Blue": 87, "Rome Sky": 84, "Rome Red": 81, "Milano Red": 78, "Lake Blue": 69, "Turin White": 66, "Naples Blue": 63, "Bergamo Blue": 59,
		"Emilia Red": 56, "Ciociaria Yellow": 51, "Turin Maroon": 46, "Liguria Red": 44, "Florence Violet": 42, "Sardinia Red": 40, "Brianza Red": 37, "Friuli White": 35,
		"Salento Yellow": 34, "Emilia Green": 32, "Emilia Yellow": 29, "Lagoon Orange": 25},
}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var league := args[0] if not args.is_empty() else "First Division"
	var seasons := int(args[1]) if args.size() > 1 else 400
	var squads := {}
	if league == "First Division":
		var pids := C26Pack.installed().keys()
		pids.sort()
		var pack := C26Pack.load_pack(pids[0])
		var all := C26Squads.load_squads(pids[0])
		for t in pack.teams:
			if t.division == league and all.has(t.id):
				squads[t.id] = all[t.id]
				names[t.id] = String(t.name)
	else:
		for l in JSON.parse_string(FileAccess.get_file_as_string(C26Teams.WORLD)):
			if String(l.title) == league:
				for sq in l.squads:
					squads[String(sq.name)] = sq
					names[String(sq.name)] = String(sq.name)
	ids = squads.keys()
	measures = {"skills": {}, "value": {}}
	for id in ids:
		var sq: Dictionary = squads[id]
		var v := 0.0
		for p in sq.players:
			if int(p.shirt) >= 1 and int(p.shirt) <= 11:
				v += C26Market.value(p)
		measures.skills[id] = C26Squads.strength(sq)
		measures.value[id] = v
	print("%s, %d clubs, %d seasons each" % [league, ids.size(), seasons])
	print("
=== today's career strength (skills ^ 3.8) ===")
	_table(_run(_strengths("skills", 3.8), seasons, 1), seasons)
	var p := _calibrate("value")
	print("
=== value: the eleven's market value ^ %.2f ===" % p)
	_table(_run(_strengths("value", p), seasons, 1), seasons)
	if TARGETS.has(league):
		var fitted := _fit(_strengths("value", p), TARGETS[league])
		print("
=== fitted to the reference table (strength, then the reference's points) ===")
		_table(_run(fitted, seasons, 2), seasons, fitted, TARGETS[league])
	quit()


## Strengths moved until each club's average points match the target's.
func _fit(start: Dictionary, target: Dictionary) -> Dictionary:
	var s := start.duplicate()
	for round in 25:
		var r := _run(s, 80, 100 + round)
		for id in ids:
			var want := float(target.get(names[id], r.pts[id] / 80.0))
			var got := maxf(r.pts[id] / 80.0, 1.0)
			s[id] = s[id] * pow(want / got, 0.7)
	return s


func _strengths(model: String, p: float) -> Dictionary:
	var vals: Array = ids.map(func(id): return float(measures[model][id]))
	vals.sort()
	var median: float = vals[vals.size() / 2]
	var out := {}
	for id in ids:
		out[id] = 100.0 * pow(float(measures[model][id]) / median, p)
	return out


func _calibrate(model: String) -> float:
	var lo := 0.0
	var hi := 12.0 if model == "skills" else 1.5
	for i in 12:
		var mid := (lo + hi) / 2.0
		var r := _run(_strengths(model, mid), 60, 3)
		if float(r.top_pts) < TARGET_TOP:
			lo = mid
		else:
			hi = mid
	return (lo + hi) / 2.0


## Plays `n` seasons: {pts: id -> total, pos: id -> total, titles, down, top_pts, bottom_pts}.
func _run(strength: Dictionary, n: int, seed: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed
	var pts := {}
	var pos := {}
	var titles := {}
	var down := {}
	for id in ids:
		pts[id] = 0.0
		pos[id] = 0.0
		titles[id] = 0
		down[id] = 0
	var top := 0.0
	var bottom := 0.0
	for s in n:
		var season := {}
		var gd := {}
		for id in ids:
			season[id] = 0
			gd[id] = 0
		for h in ids:
			for a in ids:
				if h == a:
					continue
				var r := C26Season.quick(strength[h], strength[a], rng, "", false)
				gd[h] += r.hg - r.ag
				gd[a] += r.ag - r.hg
				if r.hg > r.ag:
					season[h] += 3
				elif r.hg < r.ag:
					season[a] += 3
				else:
					season[h] += 1
					season[a] += 1
		var order := ids.duplicate()
		order.sort_custom(func(x, y): return season[x] > season[y] or (season[x] == season[y] and gd[x] > gd[y]))
		for i in order.size():
			pts[order[i]] += season[order[i]]
			pos[order[i]] += i + 1
		titles[order[0]] += 1
		for i in range(ids.size() - 3, ids.size()):
			down[order[i]] += 1
		top += season[order[0]]
		bottom += season[order[ids.size() - 1]]
	return {"pts": pts, "pos": pos, "titles": titles, "down": down, "top_pts": top / n, "bottom_pts": bottom / n, "n": n}


func _summary(r: Dictionary) -> String:
	return "champions %.0f pts, bottom %.0f" % [r.top_pts, r.bottom_pts]


func _table(r: Dictionary, n: int, strength := {}, target := {}) -> void:
	var order := ids.duplicate()
	order.sort_custom(func(x, y): return r.pts[x] > r.pts[y])
	print("     %-24s %5s %8s %7s %7s%s" % ["club", "pts", "avg pos", "title", "down", "  strength  ref" if not strength.is_empty() else ""])
	for i in order.size():
		var id = order[i]
		var extra := "  %8.0f %4d" % [strength[id], int(target.get(names[id], 0))] if not strength.is_empty() else ""
		print("%3d  %-24s %5.0f %8.1f %6.0f%% %6.0f%%%s" % [i + 1, names[id], r.pts[id] / n, r.pos[id] / n, 100.0 * r.titles[id] / n, 100.0 * r.down[id] / n, extra])
	print("     average champions %.0f pts, average bottom club %.0f pts" % [r.top_pts, r.bottom_pts])
