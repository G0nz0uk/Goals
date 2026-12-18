class_name StadiumPage
extends RefCounted
## v2 (andre, 18 Dec: "maybe look into some pixel style stadium backgrounds"): an optional background
## for the modern menus (Options > Menu background; off unless chosen): an evening ground in pixel
## art, drawn by v2 from blocks and dots, no picture from the game's disks or anywhere else. Kept dark
## and low in contrast so the text over it stays easy to read. Made once, at W x H, and kept.

const W := 320
const H := 180
static var _tex: ImageTexture = null


static func texture() -> ImageTexture:
	if _tex != null:
		return _tex
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		img.fill_rect(Rect2i(0, y, W, 1), Color8(0x0a, 0x12, 0x2a).lerp(Color8(0x1c, 0x2a, 0x44), clampf(y / 70.0, 0.0, 1.0)))
	for i in 46:   # stars
		img.set_pixel(_h(i, 1) % W, _h(i, 2) % 40, Color8(0x6a, 0x78, 0x98))
	# The far stand: roof, crowd in rows, a band of adverts.
	img.fill_rect(Rect2i(18, 44, W - 36, 5), Color8(0x30, 0x38, 0x4a))
	img.fill_rect(Rect2i(18, 49, W - 36, 2), Color8(0x14, 0x18, 0x24))
	for x in range(30, W - 30, 26):
		img.fill_rect(Rect2i(x, 51, 1, 34), Color8(0x2c, 0x34, 0x46))
	var tops := [Color8(0x6a, 0x22, 0x26), Color8(0x50, 0x50, 0x5c), Color8(0x24, 0x36, 0x66), Color8(0x6a, 0x5c, 0x2a), Color8(0x3a, 0x3a, 0x46)]
	for row in 11:
		var y := 52 + row * 3
		for x in range(20 + row % 2, W - 20, 2):
			var r := _h(x, row)
			if r % 9 == 0:
				continue
			img.set_pixel(x, y, Color8(0x7a, 0x58, 0x46).darkened(0.1 * (r % 4)))
			img.set_pixel(x, y + 1, tops[(r >> 5) % tops.size()])
	for x in range(18, W - 18):
		img.fill_rect(Rect2i(x, 86, 1, 5), [Color8(0x7a, 0x3a, 0x18), Color8(0x1c, 0x4a, 0x70), Color8(0x6a, 0x5a, 0x1c), Color8(0x1e, 0x58, 0x34)][(x / 38) % 4])
	# The floodlights, with a soft glow.
	for side in 2:
		var fx := 12 if side == 0 else W - 13
		img.fill_rect(Rect2i(fx, 24, 2, 64), Color8(0x3a, 0x42, 0x54))
		for y in range(0, 60):
			for x in range(maxi(fx - 46, 0), mini(fx + 47, W)):
				var d := Vector2(x - fx, y - 18).length()
				if d < 46.0:
					img.set_pixel(x, y, img.get_pixel(x, y).lerp(Color8(0xd8, 0xe4, 0xff), 0.30 * pow(1.0 - d / 46.0, 2.0)))
		for ly in 3:
			for lx in 4:
				img.fill_rect(Rect2i(fx - 5 + lx * 3, 13 + ly * 3, 2, 2), Color8(0xe8, 0xee, 0xff))
	# The pitch: mown stripes widening towards us, the box and the goal at the far end.
	for y in range(91, H):
		var t := float(y - 91) / (H - 91)
		for x in W:
			var lane := int(floorf((x - W / 2.0) / (22.0 + 46.0 * t)))
			var c := Color8(0x1c, 0x52, 0x28) if posmod(lane, 2) == 0 else Color8(0x18, 0x48, 0x23)
			if _h(x, y) % 5 == 0:
				c = c.lightened(0.04)
			img.set_pixel(x, y, c.darkened(0.25 * t))
	var line := Color8(0x8a, 0xa4, 0x92)
	img.fill_rect(Rect2i(30, 96, W - 60, 1), line)
	for y in range(96, 118):
		var out := int((y - 96) * 0.9)
		img.set_pixel(96 - out, y, line)
		img.set_pixel(W - 97 + out, y, line)
	img.fill_rect(Rect2i(76, 117, W - 152, 1), line)
	img.fill_rect(Rect2i(138, 82, 1, 15), Color8(0xc8, 0xd0, 0xd8))
	img.fill_rect(Rect2i(181, 82, 1, 15), Color8(0xc8, 0xd0, 0xd8))
	img.fill_rect(Rect2i(138, 82, 44, 1), Color8(0xc8, 0xd0, 0xd8))
	# Darker overall, for the text.
	for y in H:
		for x in W:
			img.set_pixel(x, y, img.get_pixel(x, y).darkened(0.34))
	img.resize(W * 4, H * 4, Image.INTERPOLATE_NEAREST)   # sharp pixels whatever the menu's filter
	_tex = ImageTexture.create_from_image(img)
	return _tex


static func _h(a: int, b: int) -> int:
	return hash(a * 73856093 + b * 19349663) & 0x7fffffff
