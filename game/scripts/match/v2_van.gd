extends RefCounted
## In the car parks of the non-league grounds (the owner, 28 Dec: "in the car park add the odd burger or ice cream van and
## toilets and bins"): our own small drawings, from above with their fronts towards the bottom, as the buildings are.

static func rect(img: Image, x: int, y: int, wide: int, high: int, c: int) -> void:
	img.fill_rect(Rect2i(x, y, wide, high), Color8(c >> 16, (c >> 8) & 255, c & 255))


## Its shadow, to the bottom right as everything else's.
static func _start(wide: int, high: int) -> Image:
	var img := Image.create_empty(wide + 5, high + 4, false, Image.FORMAT_RGBA8)
	img.fill_rect(Rect2i(5, 8, wide, high - 4), Color(0, 0, 0, 0.35))
	return img


static func picture(what: String, luck: int, snow: bool) -> Image:
	match what:
		"burger": return _burger(luck, snow)
		"ice cream": return _ice_cream(snow)
		"toilets": return _toilets(luck, snow)
	return _bins(luck, snow)


static func _burger(luck: int, snow: bool) -> Image:
	var img := _start(46, 32)
	var body: int = [0xc23a2c, 0xe0a828, 0x2f6a4a][luck % 3]
	rect(img, 0, 0, 46, 28, 0x2a2420)
	rect(img, 1, 1, 44, 14, 0xf0f4f8 if snow else 0xe6e0d2)      # the roof
	rect(img, 1, 1, 44, 1, 0xffffff)
	rect(img, 36, 4, 6, 6, 0x8c9094)                              # its vent
	rect(img, 37, 5, 4, 4, 0x4c5054)
	rect(img, 11, 3, 14, 3, 0xd08c3c)                             # the burger on top: bun, lettuce, meat, cheese, bun
	rect(img, 12, 2, 12, 1, 0xe4a854)
	rect(img, 10, 6, 16, 1, 0x58a83c)
	rect(img, 11, 7, 14, 2, 0x6a3418)
	rect(img, 11, 9, 14, 1, 0xf4cc3c)
	rect(img, 11, 10, 14, 2, 0xc88434)
	rect(img, 28, 5, 6, 7, 0xffffff)                              # and a mug of coffee or hot chocolate, steaming
	rect(img, 34, 6, 1, 4, 0xc8ccd0)
	rect(img, 29, 5, 4, 2, 0x5a3018 if (luck >> 4) % 2 else 0x7a4424)
	rect(img, 28, 11, 6, 1, 0xc8ccd0)
	rect(img, 29, 3, 1, 1, 0xa8b0b8)
	rect(img, 30, 2, 1, 1, 0xa8b0b8)
	rect(img, 32, 3, 1, 1, 0xa8b0b8)
	rect(img, 1, 15, 44, 12, body)
	rect(img, 6, 18, 28, 6, 0xf8dc90)                             # the hatch, lit, and who serves
	rect(img, 6, 18, 28, 1, 0x7a5428)
	rect(img, 5, 24, 30, 1, 0xf0f0ec)                             # the counter
	rect(img, 8, 23, 1, 1, 0xd02820)                              # sauces
	rect(img, 10, 23, 1, 1, 0xf0c820)
	for i in 8:                                                   # the awning
		rect(img, 4 + i * 4, 14, 4, 4, 0xf4f4f0 if i % 2 else 0xc82c24)
	rect(img, 37, 17, 6, 8, 0x24282c)                             # the prices
	for i in 3:
		rect(img, 38, 18 + i * 2, 4, 1, 0xe8e8e0)
	for x in [8, 32]:
		rect(img, x, 27, 6, 3, 0x18181a)
		rect(img, x + 2, 28, 2, 1, 0x9a9ca0)
	return img


static func _ice_cream(snow: bool) -> Image:
	var img := _start(46, 31)
	rect(img, 0, 0, 46, 27, 0x4c3440)
	rect(img, 1, 1, 44, 13, 0xf2f6fa if snow else 0xfbf2dc)       # the roof, and the windscreen at the front end
	rect(img, 1, 14, 44, 6, 0xfbf2dc)
	rect(img, 1, 20, 44, 6, 0xf08cb0)
	rect(img, 1, 19, 44, 1, 0x6cc4dc)
	rect(img, 1, 3, 3, 10, 0x22303e)
	rect(img, 3, 15, 6, 4, 0x2a3a48)
	rect(img, 14, 15, 20, 7, 0x3c4a58)                            # the window, and who serves
	rect(img, 13, 22, 22, 1, 0xffffff)
	for i in 6:
		rect(img, 13 + i * 4, 13, 4, 3, 0xffffff if i % 2 else 0xf08cb0)
	for i in 3:                                                   # what there is
		rect(img, 37 + i * 2, 15, 1, 3, [0xd03838, 0x48a848, 0xf0a020][i])
	for i in 6:                                                   # the big cornet lying on the roof
		rect(img, 26 + i * 2, 3 + i / 2, 2, 7 - i / 2 * 2, 0xd89c4c if i % 2 else 0xc08438)
	rect(img, 19, 3, 7, 7, 0xffffff)
	rect(img, 17, 4, 2, 5, 0xffffff)
	rect(img, 19, 8, 7, 2, 0xe4dcd0)
	rect(img, 15, 5, 3, 3, 0xd02838)
	rect(img, 20, 1, 2, 3, 0x6a3c1c)
	for x in [6, 34]:
		rect(img, x, 26, 6, 3, 0x18181a)
		rect(img, x + 2, 27, 2, 1, 0xc0c4c8)
	return img


static func _toilets(luck: int, snow: bool) -> Image:
	var img := _start(41, 27)
	var c: int = [0x2c62a8, 0x2e7c5c, 0x4a7cb8][luck % 3]
	for i in 3:
		var x := i * 14
		rect(img, x, 0, 13, 27, 0x18283c)
		rect(img, x + 1, 1, 11, 8, 0xf0f4f8 if snow else 0xdce2e6)
		rect(img, x + 1, 7, 11, 2, 0xc4d0dc if snow else 0xb0b8c0)
		rect(img, x + 9, 2, 2, 2, 0x50565c)                         # the pipe
		rect(img, x + 1, 9, 11, 17, c)
		rect(img, x + 2, 11, 9, 14, mixed(c, 0xffffff, 0.16))
		rect(img, x + 4, 12, 5, 1, 0x1c2c40)                        # slots for air
		rect(img, x + 5, 15, 3, 4, 0xf4f4f0)                        # the sign on the door
		rect(img, x + 6, 16, 1, 2, 0x2848a0 if i != 1 else 0xc03468)
		rect(img, x + 9, 19, 1, 2, 0x30b050 if (luck >> (3 + i)) % 2 else 0xd03028)      # free or not
	return img


static func _bins(luck: int, snow: bool) -> Image:
	var img := _start(21, 13)
	for i in 2:
		var x := i * 10
		var c: int = [0x2c6a3c, 0x3a3e44, 0x2c4c8c, 0x7a4a2c][(luck >> (i * 3)) % 4]
		rect(img, x, 0, 9, 13, 0x16181a)
		rect(img, x + 1, 1, 7, 4, 0xf0f4f8 if snow else mixed(c, 0xffffff, 0.28))
		rect(img, x + 1, 5, 7, 1, mixed(c, 0, 0.5))
		rect(img, x + 1, 6, 7, 6, c)
		rect(img, x + 3, 8, 3, 2, 0xe8e8e4)
	if (luck >> 9) % 3 == 0:      # one that is too full
		rect(img, 3, 0, 4, 3, 0x202226)
		rect(img, 7, 1, 2, 2, 0xe8d8b0)
	return img


## Who serves, drawn over the van in play (MatchView._draw_vans; the owner, 28 Dec: "animate burger van man by a little"):
## [picture, where on the van's picture]. He goes up and down behind the counter, turns to the hotplate and hands something
## over. t: seconds; n: a number of the van's own, so that no two keep time.
static var _kept := {}
static func server(what: String, t: float, n: int) -> Array:
	var burger := what == "burger"
	var clock := t + n % 97
	var turn := int(clock / 2.6)
	var rng := func(k: int) -> int: return absi(hash([n, k])) % 1000
	# Every 2.6 seconds he is somewhere else, and walks there in the first half second.
	var to: int = rng.call(turn) % 13
	var was: int = rng.call(turn - 1) % 13
	var gone := fmod(clock, 2.6)
	var x := roundi(lerpf(was, to, clampf(gone / 0.6, 0.0, 1.0)))
	var doing: int = rng.call(turn + 5000) % 4 if gone > 0.7 else 3      # 0 at the hotplate, 1 hands it over, 2 nods, 3 stands
	var lift := int(doing == 0 and fmod(gone, 0.5) < 0.25 or doing == 2 and gone < 1.2 and fmod(gone, 0.6) < 0.3)
	var key := [burger, doing, lift, n % 3]
	if not _kept.has(key):
		var img := Image.create_empty(9, 9, false, Image.FORMAT_RGBA8)
		var skin: int = [0xf0bc94, 0xa86c44, 0xe0a47c][n % 3]
		rect(img, 2, 1 + lift, 4, 3, skin)
		rect(img, 2, lift, 4, 1, 0xffffff)                          # his hat
		rect(img, 1, 4 + lift, 6, 2 - lift, 0xffffff)
		if doing == 0:                                             # turning them over
			rect(img, 7, 4 - lift, 1, 1, skin)
			rect(img, 7, 3 - lift, 2, 1, 0x6a3418 if burger else 0xffffff)
		elif doing == 1:                                           # there you are
			rect(img, 0, 5, 1, 2, skin)
			rect(img, 0, 7, 3, 1, 0xc88434 if burger else 0xd89c4c)
			rect(img, 0, 6, 3, 1, 0xe4a854 if burger else 0xffffff)
		_kept[key] = ImageTexture.create_from_image(img)
	return [_kept[key], Vector2(8 + x, 18) if burger else Vector2(15 + mini(x, 11), 15)]


static func mixed(a: int, b: int, t: float) -> int:
	var o := 0
	for s in [16, 8, 0]:
		o |= int(lerpf((a >> s) & 255, (b >> s) & 255, t)) << s
	return o
