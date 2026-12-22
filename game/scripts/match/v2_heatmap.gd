extends RefCounted
## v2 heatmap (owner, 19 Dec: "show a heatmap of where both teams have been playing"): where each side's outfield
## players have been in open play, the man on the ball counting BALL times over. Squares of CELL px, sampled every
## EVERY updates; MatchFlow keeps it. picture() smooths it into a small coloured picture, the side attacking up.
## Counting only: nothing here touches the simulation. v2's own measure.

const CELL := 48
const W := 19
const H := 29
const EVERY := 5
const BALL := 8.0
## Where each side has had the ball in the other's half: [left, middle, right] thirds of the pitch's width, updates (Assistant).
var attacks := [[0.0, 0.0, 0.0], [0.0, 0.0, 0.0]]
var squares := [PackedFloat32Array(), PackedFloat32Array()]


func _init() -> void:
	for side in 2:
		squares[side].resize(W * H)


func add(side: int, at: Vector2, on_ball: bool) -> void:
	if at.x < 0.0 or at.y < 0.0 or at.x >= 912.0 or at.y >= 1392.0:
		return
	squares[side][int(at.y / CELL) * W + int(at.x / CELL)] += BALL if on_ball else 1.0


## The share of it in each third, [own, middle, attacking], 0 to 1. Side 0 attacks the top (y 0) all match.
func thirds(side: int) -> Array:
	var t := [0.0, 0.0, 0.0]
	for y in H:
		for x in W:
			var up := y if side == 0 else H - 1 - y
			t[2 - clampi(up * 3 / H, 0, 2)] += squares[side][y * W + x]
	var all: float = t[0] + t[1] + t[2]
	return t.map(func(v): return v / all if all > 0.0 else 0.0)


const RAMP := [[0.0, Color(0.1, 0.2, 0.9, 0.0)], [0.15, Color(0.1, 0.3, 0.95, 0.45)], [0.35, Color(0.05, 0.75, 0.75, 0.65)],
	[0.55, Color(0.35, 0.9, 0.2, 0.75)], [0.75, Color(1.0, 0.9, 0.1, 0.85)], [1.0, Color(1.0, 0.15, 0.05, 0.92)]]


static func colour(v: float) -> Color:
	for i in range(1, RAMP.size()):
		if v <= RAMP[i][0]:
			return (RAMP[i - 1][1] as Color).lerp(RAMP[i][1], (v - RAMP[i - 1][0]) / (RAMP[i][0] - RAMP[i - 1][0]))
	return RAMP[-1][1]


func picture(side: int) -> Image:
	var s: PackedFloat32Array = squares[side].duplicate()
	for pass_ in 2:
		var b := s.duplicate()
		for y in H:
			for x in W:
				var sum := 0.0
				var n := 0.0
				for d in [[0, 0, 4.0], [1, 0, 2.0], [-1, 0, 2.0], [0, 1, 2.0], [0, -1, 2.0], [1, 1, 1.0], [-1, 1, 1.0], [1, -1, 1.0], [-1, -1, 1.0]]:
					var u: int = x + int(d[0])
					var v: int = y + int(d[1])
					if u >= 0 and v >= 0 and u < W and v < H:
						sum += s[v * W + u] * float(d[2])
						n += float(d[2])
				b[y * W + x] = sum / n
		s = b
	var top := 0.0
	for v in s:
		top = maxf(top, v)
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var i := y * W + x if side == 0 else (H - 1 - y) * W + (W - 1 - x)
			img.set_pixel(x, y, colour(pow(s[i] / top, 0.7) if top > 0.0 else 0.0))
	return img
