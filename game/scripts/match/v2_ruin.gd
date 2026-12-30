extends RefCounted
## A derelict house in some of the woods round the small grounds (the owner, 28 Dec: "add the very faint look of a derolict house
## in there, you can hardly see it though"): our own small drawing, its front towards the bottom as the clubhouses'. V2Stands
## lays it over the treetops so thinly that it only just shows.

const WIDE := 74
const HIGH := 58
static func picture(luck: int, snow: bool) -> Image:
	var img := Image.create_empty(WIDE, HIGH, false, Image.FORMAT_RGBA8)
	var ridge := 13
	var eaves := 31
	for y in HIGH:
		for x in WIDE:
			var n := _noise(x, y, luck)
			var c := -1
			if y < eaves:                     # the roof, sagging, its tiles slipped and a hole through to the rafters
				var sag := int(sin(x / 73.0 * PI) * 3.0)
				if y < sag or x < 2 and n % 3: continue
				c = 0x4a4048 if y - sag > ridge else 0x5c5058
				if (y - sag) % 4 == 3: c = 0x382f38
				if n % 9 == 0: c = 0x6e6068
				if snow and n % 5: c = 0xc8d0dc
				var hole := Vector2((x - 48 + luck % 9) / 11.0, (y - 16) / 8.0).length() + (n % 100) / 260.0
				if hole < 1.0:
					c = 0x0c0a10 if (x + y / 3) % 6 else 0x544438
			elif y < HIGH - 1 and x > 4 and x < WIDE - 5:      # the front: stained plaster, bare brick, two storeys of windows
				c = 0x8a8478 if n % 7 else 0x6c665c
				if _noise(x / 7, y / 5, luck + 3) % 4 == 0: c = 0x74483c if (x + y / 2 * 3) % 5 else 0x54342c
				if y == eaves: c = 0x241e24
				for w in [12, 52]:
					if x >= w and x < w + 10 and y >= eaves + 5 and y < eaves + 16:
						c = 0x08080c
						if x == w or x == w + 9 or y == eaves + 5: c = 0xa8a294
						elif w == 52 and absi((x - w) - (y - eaves - 5)) < 2: c = 0x6a5238      # boarded across
						elif w == 12 and x == w + 5 and y < eaves + 11: c = 0x9a9486
				if x >= 32 and x < 42 and y >= eaves + 9:      # the door, hanging open
					c = 0x060608 if x < 38 else 0x3e4a38
			if y < 12 and x >= 10 and x < 19:      # the chimney, half fallen
				c = 0x5e3a30 if (x + y) % 4 else 0x402820
				if y < 3 and x > 14: c = -1
			if c >= 0:
				img.set_pixel(x, y, Color8(c >> 16, (c >> 8) & 255, c & 255))
	return img


static func _noise(x: int, y: int, luck: int) -> int:
	return absi(hash(Vector3i(x, y, luck % 1009))) % 10007
