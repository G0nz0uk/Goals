extends "res://scripts/ui/trophy/stage.gd"
## Trophy prototypes not chosen (27 Dec), kept to look at: 1 the podium, 4 the lap of honour, 5 the open-top bus.

var which := 1


func length() -> float:
	return [0, 22, 20, 0, 18, 22][which]


func lift_at() -> float:
	return [0, 4.2, 6.0, 0, 1.0, 1.0][which]


func _draw() -> void:
	super()
	match which:
		1: _podium()
		4: _lap()
		5: _bus()


func _sky(top: Color, bottom: Color, to: float) -> void:
	for i in 24:
		draw_rect(Rect2(0, to * i / 24, W, to / 24 + 1), top.lerp(bottom, i / 23.0))


## ---- 1: the team on a stage in front of the stand; the captain brings the cup, lifts it, and it goes along the line.
func _podium() -> void:
	const LIFT := 4.2
	var joy := 0.25 + 0.75 * Cast.ease_in(t, LIFT - 0.3, LIFT)
	draw_rect(Rect2(0, 0, W, H), Color8(0x10, 0x12, 0x20))
	cast.crowd(self, t, Rect2(0, 30, W, 150), 12, joy)
	draw_rect(Rect2(0, 0, W, 34), Color8(0x0a, 0x0c, 0x16))        # the roof, and its lights
	for i in 12:
		draw_rect(Rect2(14 + i * 40, 28, 14, 3), Color(1, 1, 0.9))
	for side in [-1.0, 1.0]:           # beams that swing
		var a := sin(t * 0.8 + side) * 60.0
		draw_colored_polygon(PackedVector2Array([Vector2(237 + side * 203, 30), Vector2(243 + side * 203, 30), Vector2(240 + a + 45, 210), Vector2(240 + a - 45, 210)]), Color(1, 1, 0.85, 0.09))
	draw_rect(Rect2(0, 196, W, 74), Color8(0x2c, 0x7a, 0x34))      # the grass
	for i in 8:
		draw_rect(Rect2(i * 60, 196, 30, 74), Color8(0x34, 0x88, 0x3c))
	draw_rect(Rect2(60, 176, 360, 26), cast.accent.darkened(0.25))    # two steps
	draw_rect(Rect2(60, 176, 360, 2), Cast.GOLD)
	draw_rect(Rect2(40, 210, 400, 30), cast.accent.darkened(0.45))
	draw_rect(Rect2(40, 210, 400, 2), Cast.GOLD)
	_words(Rect2(40, 214, 400, 24), cup, 15)
	# Who has the cup: the captain first, then out along the front line and the back one.
	var order := [0, 6, 1, 2, 7, 3, 8, 9, 4, 5, 10]
	var turn: float = maxf(t - LIFT - 4.0, 0.0) / 1.1
	var has: int = order[mini(int(turn), 10)]
	var next: int = order[mini(int(turn) + 1, 10)]
	var pass_on := Cast.ease_in(fposmod(turn, 1.0), 0.7, 1.0) if turn > 0.0 and turn < 10.0 else 0.0
	var hands := {}
	for back in [true, false]:
		for i in 11:
			if (i > 4) != back:
				continue
			var x: float = 240.0 + ([0, 1, -1, 2, -2][i] * 66.0 if not back else (-2.5 + (i - 5)) * 62.0)
			var feet := Vector2(x, 177 if back else 211)
			if i == 0 and t < 3.0:         # the captain comes along the front with it
				feet.x = lerpf(-30, 240, clampf(t / 2.6, 0, 1))
			var up := absf(sin(t * (5.0 + Cast.h(i)) + i * 1.3))
			var cell := Cast.STAND
			if i == 0 and t < 2.6:
				cell = Cast.RUN + 16 + int(t * 10) % 8
			elif i == has and pass_on == 0.0 and (t > LIFT or i != 0):
				cell = Cast.LIFT
				feet.y -= up * 3
			elif i == 0 and t < LIFT:
				cell = Cast.HOLD
			elif t > LIFT:
				cell = [Cast.LIFT, Cast.ARMS_UP, Cast.JUMP, Cast.ONE_ARM][(i + int(t * 1.3 + i)) % 4]
				feet.y -= up * 9
			elif t > 2.6:                  # "ohhhh": all bending down before it goes up
				cell = Cast.HEAD_DOWN if i != 0 else Cast.HOLD
			hands[i] = cast.draw(self, i, cell, feet, 2.0)
	var at: Vector2 = hands[has]
	if t < 2.6:
		at += Vector2(13, 38)
	elif t < LIFT:
		at += Vector2(0, lerpf(41, 45, Cast.ease_in(t, 2.8, LIFT - 0.15)))
	else:
		at = (at + Vector2(0, 5)).lerp(hands[next] + Vector2(0, 5), pass_on) - Vector2(0, sin(pass_on * PI) * 16)
	Cast.draw_trophy(self, kind, at, 27, t)
	for i in 4:
		cast.paper(self, t - LIFT - i * 2.6, Vector2(-6 if i % 2 == 0 else 486, 250), Vector2(420 if i % 2 == 0 else -420, -560), 170, i)
	_flash(LIFT)
	_title(LIFT + 0.5, 34)
	if t > LIFT + 4.0:
		_words(Rect2(20, 246, W - 40, 18), cast.men[has].name, 12)


## ---- 4: along the front of the stand with it, the captain leading.
func _lap() -> void:
	var run := t * 95.0
	draw_rect(Rect2(0, 0, W, H), Color8(0x12, 0x14, 0x22))
	cast.crowd(self, t, Rect2(0, 8, W, 150), 12, 1.0, run * 0.8)
	for i in 5:                    # the winners' flags over their heads
		var x := fposmod(i * 131.0 - run * 0.8, 660.0) - 90.0
		_flag(Vector2(x, 24 + (i * 47) % 70), 46, t + i)
	draw_rect(Rect2(0, 162, W, 20), cast.accent.darkened(0.35))
	draw_rect(Rect2(0, 162, W, 1), Color.WHITE)
	for i in 5:
		_words(Rect2(fposmod(i * 170.0 - run, 850.0) - 180.0, 163, 170, 18), [cast.name, cup][i % 2], 11, [Color.WHITE, Cast.GOLD][i % 2])
	draw_rect(Rect2(0, 182, W, 88), Color8(0x2c, 0x7a, 0x34))
	for i in 11:
		var x := fposmod(i * 60.0 - run, 660.0) - 100.0
		draw_colored_polygon(PackedVector2Array([Vector2(x + 20, 182), Vector2(x + 50, 182), Vector2(x + 30, 270), Vector2(x, 270)]), Color8(0x34, 0x88, 0x3c))
	draw_rect(Rect2(0, 188, W, 2), Color(1, 1, 1, 0.8))
	var come := 1.0 - Cast.ease_in(t, 0.0, 2.2)
	for i in range(10, -1, -1):
		var feet := Vector2(392 - i * 34 - come * 460, 240 + (i % 3) * 9)
		var stride := absf(sin(t * 9 + i)) * 4
		if i > 0 and int(t * 0.6 + i * 1.7) % 4 == 0:   # now and then one jumps and waves
			cast.draw(self, i, [Cast.ONE_ARM, Cast.LIFT][i % 2], feet - Vector2(0, stride * 2.5), 2.0)
		else:
			var top: Vector2 = cast.draw(self, i, Cast.LIFT if i == 0 else Cast.RUN + 16 + int(t * 12 + i * 3) % 8, feet - Vector2(0, stride), 2.0)
			if i == 0:
				Cast.draw_trophy(self, kind, top + Vector2(0, 5), 28, t)
			elif i in [3, 7]:
				_flag(top + Vector2(-34, -4), 36, t * 1.6 + i)
	for i in 7:
		cast.paper(self, t - 1.0 - i * 2.2, Vector2(100 + (i * 173) % 380, 160), Vector2(-120, -260), 90, i)
	_title(1.6, 6)


func _flag(at: Vector2, w: float, s: float) -> void:
	var tex := NationFlags.texture(cast.name.capitalize(), [cast.main, cast.second])
	var parts := 12
	for i in parts:
		var y := sin(s * 5 - i * 0.7) * w * 0.05 * (0.3 + i / float(parts))
		var part := Rect2(tex.get_width() * i / float(parts), 0, tex.get_width() / float(parts), tex.get_height())
		draw_texture_rect_region(tex, Rect2(at + Vector2(w * i / parts, y), Vector2(w / parts + 0.5, w * 0.62)), part, Color.WHITE.darkened(0.15 + 0.15 * sin(s * 5 - i * 0.7)))


## ---- 5: home again, through the town on an open-top bus.
func _bus() -> void:
	var run := t * 42.0
	_sky(Color8(0x3a, 0x5a, 0xa8), Color8(0xf8, 0xc0, 0x88), 180)
	cast.fireworks(self, t - 6.0, Rect2(40, 20, 400, 60), 0.9)
	for layer in 2:
		for i in 16:
			var w := 46.0
			var n := i + layer * 40
			var x := fposmod(i * w - run * (0.25 + 0.35 * layer), 16 * w) - w
			var tall := (60.0 if layer == 0 else 80.0) + Cast.h(n) * (70.0 if layer == 0 else 50.0)
			var r := Rect2(x, 196 - tall, w - 1, tall)
			var c: Color = [Color8(0x6a, 0x5a, 0x80), [Color8(0xa8, 0x5a, 0x44), Color8(0xc8, 0xa8, 0x80), Color8(0x88, 0x6a, 0x60)][n % 3]][layer]
			draw_rect(r, c)
			for wy in int(tall / 14):
				for wx in 4:
					draw_rect(Rect2(x + 5 + wx * 10, r.position.y + 6 + wy * 14, 5, 7), Color8(0xff, 0xe0, 0x90) if Cast.h(n * 50 + wy * 5 + wx) < 0.4 else c.darkened(0.45))
	for i in 24:                   # bunting across the street
		var x := fposmod(i * 24.0 - run * 0.9, 576.0) - 40.0
		draw_colored_polygon(PackedVector2Array([Vector2(x, 60 + sin(i * 0.8) * 6), Vector2(x + 14, 60 + sin(i * 0.8) * 6), Vector2(x + 7, 74 + sin(i * 0.8) * 6)]), cast.paper_colour(i))
	cast.crowd(self, t, Rect2(0, 178, W, 24), 2, 1.0, run)
	draw_rect(Rect2(0, 200, W, 70), Color8(0x40, 0x42, 0x4c))
	for i in 7:
		draw_rect(Rect2(fposmod(i * 90.0 - run, 630.0) - 60.0, 238, 40, 3), Color8(0xd8, 0xd8, 0xd0))
	var bus := Vector2(lerpf(-330, 84, Cast.ease_in(t, 0.0, 3.5)), 128 + absf(sin(t * 7)) * 1.2)
	var turn := maxf(t - 4.0, 0.0) / 1.5
	var order := range(11)
	var has: int = order[int(turn) % 11]
	var hands := Vector2.ZERO
	for i in 11:                   # the team, from the waist up
		var feet := bus + Vector2(22 + i * 26.5, 18) - Vector2(0, absf(sin(t * 5 + i * 1.7)) * 5)
		var cell: int = Cast.LIFT if i == has else [Cast.LIFT, Cast.ONE_ARM, Cast.ARMS_UP, Cast.STAND][(i + int(t * 0.8 + i * 0.6)) % 4]
		var top: Vector2 = cast.draw(self, i, cell, feet, 2.0)
		if i == has:
			hands = top
	Cast.draw_trophy(self, kind, hands + Vector2(0, 5), 28, t)
	var c: Color = cast.accent
	draw_rect(Rect2(bus, Vector2(312, 84)), c)
	draw_rect(Rect2(bus, Vector2(312, 4)), Cast.GOLD)
	draw_rect(Rect2(bus + Vector2(0, 40), Vector2(312, 3)), Color.WHITE)
	_words(Rect2(bus + Vector2(6, 8), Vector2(300, 30)), cast.name + "  " + cup, 17)
	for i in 8:
		draw_rect(Rect2(bus + Vector2(10 + i * 37, 47), Vector2(30, 18)), Color8(0x28, 0x38, 0x50))
		draw_rect(Rect2(bus + Vector2(12 + i * 37, 49), Vector2(8, 3)), Color(1, 1, 1, 0.35))
	draw_rect(Rect2(bus + Vector2(306, 70), Vector2(6, 6)), Color8(0xff, 0xf0, 0xa0))
	for x in [56, 250]:
		draw_circle(bus + Vector2(x, 86), 14, Color8(0x18, 0x18, 0x1c))
		draw_circle(bus + Vector2(x, 86), 6, Color8(0xb0, 0xb0, 0xb8))
		var a := t * 5
		draw_line(bus + Vector2(x, 86) - Vector2(cos(a), sin(a)) * 6, bus + Vector2(x, 86) + Vector2(cos(a), sin(a)) * 6, Color8(0x50, 0x50, 0x58), 1.5)
	cast.crowd(self, t + 0.4, Rect2(0, 246, W, 30), 2, 1.0, run * 1.3)      # and in front of us
	for i in 8:
		cast.paper(self, t - 1.0 - i * 2.4, Vector2(60 + (i * 151) % 380, 190), Vector2(-60, -330), 90, i)
	_title(1.6, 6)
