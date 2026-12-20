extends RefCounted
## v2 people round the pitch: police officers and stewards by the crowd, watching it (owner,
## 6 Dec: "the odd steward and police officer by the crowd, watching it"). Not in the original.
## Presentation only: nothing here touches the simulation, and it runs on its own random
## numbers. Option match/touchline_people.
##
## They stand spread along each side between the advertising boards and the stand (LANE px
## outside the touchline), facing the crowd, and now and then one takes a few steps along and
## stops again. Police wear a hi-vis yellow coat, dark trousers and a helmet (MatchView draws the
## helmet), stewards a hi-vis orange coat over dark trousers (coat_sheet()).
##
## History: 28 Nov, a policeman walking the length of each side and substitutes jogging by the
## boards; the substitutes taken out on 29 Nov; 7 Dec, the walking police taken out too (owner:
## "remove the players wandering about warming up (by the pitch)": the police strolling up and
## down looked like players) for these, who mostly stand. 11 Dec (owner: "odd people near the
## stands watching the crowd, they look like players. These should be police or stewards in high
## viz coats slowly walking around looking for trouble in the crowds"): they were the player
## sprite in a shirt colour, so short sleeves, shorts and socks; now coat_sheet() gives them
## long sleeves, a reflective band and full-length trousers, and they walk their stretch slowly
## more than they stand. Numbers, places, colours and speeds are v2's choices.

const LANE := 75                # px outside the touchline: behind the advertising boards (47-61 out on the screen, measured 7 Dec)
const SPEED := 0.3              # px an update: a slow patrol (players jog at about 1-2)
const ROAM := 110.0             # px either way from his place that he patrols
const FIELD := Vector2(912, 1392)
const MARGIN := 60.0            # px from the corners kept clear

var people: Array = []          # {kind, at, heading (+1 down, -1 up), walk (px left to walk), wait, step, lane}
var _rng := RandomNumberGenerator.new()


## big_ground: a full stadium, a few more of them.
func setup(big_ground: bool, seed: int, _v2_ground := false) -> void:
	_rng.seed = seed
	people.clear()
	for side in 2:
		var lane: float = -LANE if side == 0 else FIELD.x + LANE
		var kinds := ["police", "steward", "steward"] + (["police", "steward"] if big_ground else [])
		# Spread along the side: each in his own stretch, somewhere in it.
		var stretch := (FIELD.y - 2.0 * MARGIN) / kinds.size()
		for i in kinds.size():
			var y: float = MARGIN + stretch * (i + _rng.randf_range(0.2, 0.8))
			people.append({"kind": kinds[(i + side) % kinds.size()], "at": Vector2(lane, y), "home": y,
				"heading": 1.0, "walk": 0.0, "wait": _rng.randi_range(50, 400), "step": _rng.randi_range(0, 63), "lane": lane})


## One update. away: unused (they stay at their posts through the breaks).
func tick(_away := false) -> void:
	for p in people:
		p.hidden = false
		if p.has("busy"):
			continue   # standing after a goal, facing the crowd (v2_pitch_fans.gd)
		if float(p.walk) > 0.0:
			p.at.y += float(p.heading) * SPEED
			p.walk = float(p.walk) - SPEED
			p.step = int(p.step) + 1
			continue
		p.wait = int(p.wait) - 1
		if int(p.wait) > 0:
			continue
		# On along his stretch, turning back at its ends; then a pause, facing the crowd.
		var off: float = float(p.at.y) - float(p.home)
		if absf(off) > ROAM * 0.5:
			p.heading = -signf(off)
		elif _rng.randi() % 3 == 0:
			p.heading = -float(p.heading)
		p.walk = _rng.randf_range(30.0, ROAM)
		p.wait = _rng.randi_range(150, 600)


## The sprite cell: walking (8 + facing * 8 + frame) while he walks, else standing facing the
## crowd (left side 6, right side 2). Facing 0 is up the screen, 4 down.
static func cell(p: Dictionary) -> int:
	if p.has("busy"):
		return preload("res://scripts/match/v2_pitch_fans.gd").cell(p.get("way", Vector2.ZERO), int(p.step), 6 if float(p.lane) < 0.0 else 2)
	if float(p.walk) > 0.0:
		var facing := 4 if float(p.heading) > 0.0 else 0
		return 8 + facing * 8 + (int(p.step) / 6) % 8
	return 6 if float(p.lane) < 0.0 else 2


## The player sheet (s1a.iff, from the player's disks) made into a coat and trousers. The sheet's
## indices (Kits): 1 black (hair, boots), 3 skin, 4 shirt and socks, 5 shorts and trim, 7
## shadow. In each 16 x 24 pose the shorts end at the last row with three or more of index 5;
## below it skin, socks and shorts become trousers. Above it everything but the face (skin within
## the hair's columns in the top rows) is coat, so the arms are sleeves; one row of the coat
## a few rows above the waist is a reflective band. v2's rule, checked by eye on the standing and
## walking poses (11 Dec). fan: a supporter, not on duty: short sleeves and no band (20 Dec, the owner: "stewards in games
## should not celebrate goals": it was fans at the boards, in the same coat and band as the stewards).
static func coat_sheet(sheet_iff: PackedByteArray, coat: Color, trousers: Color, band := Color8(0xd8, 0xd8, 0xd0), shadow := Color(0, 0, 0, 0.35), fan := false) -> Image:
	var ilbm := Ilbm.decode(sheet_iff)
	if not ilbm.ok():
		return null
	var w: int = ilbm.width
	var lut: Array[Color] = []
	for i in 256:
		if i < ilbm.palette.size():
			var pb := ilbm.palette_bytes
			lut.append(Color8((pb[i * 3] >> 4) * 17, (pb[i * 3 + 1] >> 4) * 17, (pb[i * 3 + 2] >> 4) * 17))
		else:
			lut.append(Color.MAGENTA)
	lut[0] = Color(0, 0, 0, 0)
	lut[Kits.SHEET_MAIN] = coat
	lut[Kits.SHEET_SECOND] = coat
	lut[Kits.SHEET_SHADOW] = shadow
	var img := Image.create_empty(w, ilbm.height, false, Image.FORMAT_RGBA8)
	for y in ilbm.height:
		for x in w:
			img.set_pixel(x, y, lut[ilbm.indices[y * w + x]])
	for cy in ilbm.height / 24:
		for cx in w / 16:
			var x0: int = cx * 16
			var y0: int = cy * 24
			var top := -1
			var waist := -1
			var hair_lo := 16
			var hair_hi := -1
			for r in 24:
				var fives := 0
				for c in 16:
					var i: int = ilbm.indices[(y0 + r) * w + x0 + c]
					if i != 0 and i != Kits.SHEET_SHADOW and top < 0:
						top = r
					if i == Kits.SHEET_SECOND:
						fives += 1
					if i == 1 and top >= 0 and r <= top + 4:
						hair_lo = mini(hair_lo, c)
						hair_hi = maxi(hair_hi, c)
				if fives >= 3:
					waist = r
			if top < 0 or waist < 0:
				continue
			for r in range(top, 24):
				for c in 16:
					var i: int = ilbm.indices[(y0 + r) * w + x0 + c]
					if r > waist:
						if i in [3, Kits.SHEET_MAIN, Kits.SHEET_SECOND]:
							img.set_pixel(x0 + c, y0 + r, trousers)
					elif fan:
						pass
					elif i == 3 and not (r <= top + 5 and c >= hair_lo - 1 and c <= hair_hi + 1):
						img.set_pixel(x0 + c, y0 + r, coat)
					elif r == waist - 3 and i in [Kits.SHEET_MAIN, Kits.SHEET_SECOND]:
						img.set_pixel(x0 + c, y0 + r, band)
	return img
