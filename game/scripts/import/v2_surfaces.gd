class_name V2Surfaces
extends RefCounted
## v2 pitch surfaces (owner's presentation list: "more pitch surfaces"). The original has four
## (normal, wet, muddy, Wembley), each a picture and a header of bounce and roll (.pit, $9c82).
## v2's play on one of those four's physics, unchanged; only the picture is new, made from that
## pitch's picture at load time by recolouring its grass (nothing new is drawn):
##   snow     on the muddy pitch's physics (a slow, heavy ball), the normal pitch's picture made
##            white (the muddy one's brown patches would show through), the lines still showing;
##   dry      on Wembley's: a summer pitch burnt yellow-brown;
##   plastic  on the normal pitch's: an artificial pitch, even bright green with crisp stripes.
## Which physics each uses and the colours are v2's choices.

##   thaw     snow on a heated pitch (24 Dec): the wet pitch's play, the normal picture as it is.
const BASE := {"thaw": "wet", "snow": "muddy", "dry": "wembl", "plastic": "norm"}
const NAMES := {"thaw": "SNOW", "snow": "SNOW", "dry": "DRY", "plastic": "ARTIFICIAL"}
## The disk pitch whose picture is recoloured (where it isn't the physics one).
const PICTURE := {"thaw": "norm", "snow": "norm", "dry": "wembl", "plastic": "norm"}


static func is_v2(surface: String) -> bool:
	return BASE.has(surface)


## The disk surface whose bounce and roll a surface uses.
static func base(surface: String) -> String:
	return BASE.get(surface, surface)


## The disk surface whose picture a surface is drawn from.
static func picture(surface: String) -> String:
	return PICTURE.get(surface, surface)


## The base pitch's picture recoloured: only grass pixels (green well above red and blue)
## change; lines, boards, stands and crowd stay. Each grass pixel keeps its brightness against
## the grass's average (texture and mowing stripes carry over, a little stronger).
static func recolour(img: Image, surface: String) -> Image:
	if img == null or not BASE.has(surface) or surface == "thaw":
		return img
	var out := img.duplicate() as Image
	var w := out.get_width()
	var h := out.get_height()
	var total := 0.0
	var count := 0
	for y in range(0, h, 3):
		for x in range(0, w, 3):
			var c := out.get_pixel(x, y)
			if _grass(c):
				total += c.get_luminance()
				count += 1
	var mean := total / maxf(count, 1)
	var target: Color = {"snow": Color(0.86, 0.89, 0.94), "dry": Color(0.62, 0.56, 0.29), "plastic": Color(0.11, 0.58, 0.21)}[surface]
	var strength: float = {"snow": 0.6, "dry": 1.6, "plastic": 1.4}[surface]
	for y in h:
		for x in w:
			var c := out.get_pixel(x, y)
			if not _grass(c):
				continue
			var f := 1.0 + (c.get_luminance() / maxf(mean, 0.01) - 1.0) * strength
			var n := Color(target.r * f, target.g * f, target.b * f, c.a).clamp()
			out.set_pixel(x, y, n)
	return out


static func _grass(c: Color) -> bool:
	return c.a >= 0.5 and c.g > c.r + 0.06 and c.g > c.b + 0.06


## The ball on a snow pitch is orange, as real winter balls are (owner, 6 Dec: "ball should be
## orange on a snowy pitch"): the ball's light panels turn orange, keeping their shading; the
## dark panels and outline stay.
static func orange_ball(img: Image) -> Image:
	var out := img.duplicate() as Image
	out.convert(Image.FORMAT_RGBA8)
	for y in out.get_height():
		for x in out.get_width():
			var c := out.get_pixel(x, y)
			var lum := c.get_luminance()
			if c.a < 0.5 or lum < 0.35:
				continue
			out.set_pixel(x, y, Color(1.0, 0.55, 0.08, c.a) * clampf(lum * 1.1, 0.0, 1.0))
	return out


## The ball's shadow in a darker shade of the new surface (the original's is dark green, drawn
## for its green pitches).
static func shadow(img: Image, surface: String) -> Image:
	if surface == "thaw":
		return img
	var out := img.duplicate() as Image
	out.convert(Image.FORMAT_RGBA8)
	var c: Color = {"snow": Color(0.55, 0.60, 0.70), "dry": Color(0.36, 0.32, 0.15), "plastic": Color(0.04, 0.30, 0.10)}.get(surface, Color(0.1, 0.2, 0.1))
	for y in out.get_height():
		for x in out.get_width():
			var p := out.get_pixel(x, y)
			if p.a >= 0.5:
				out.set_pixel(x, y, Color(c, p.a))
	return out
