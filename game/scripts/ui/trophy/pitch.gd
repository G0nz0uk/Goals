extends "res://scripts/ui/trophy/stage.gd"
## The trophy scene the owner chose (27 Dec: "maybe run around, but some jumping not spinning and then all group together and taking
## turns holding the trophy and have the full squad too. then have some stats scrolling about the tournament"). In the game's own view:
## the squad runs to the cup, the captain lifts it, he leads them round the centre circle, then they stand together and hand it on while the
## tournament's figures roll by, the manager clapping at one side. Everyone's place comes from the time alone; how he runs from how his place changes.

const LIFT := 5.8
const RUN_FROM := 9.5
const RUN_TO := 20.5
const GROUP := 23.0           # all together
const EACH := 1.7             # with the cup each
const SPEED := 78.0           # px a second
const LINE := 13.0            # px between them in the line
const ROUND := Vector2(108, 66)
const TOGETHER := Vector2(-98, 52)   # clear of the stand the cup was on
const HOP := 2.7              # the captain runs, then two jumps with the cup up, every so many seconds
const HOP_FROM := 1.6
const V2Cheer := preload("res://scripts/match/v2_cheer.gd")
const SUIT := Color8(0x22, 0x24, 0x2c)
const ROLL := 17.0            # the figures, a second
const CARD := 50.0

var cards: Array = []         # Stats.cards, each with its face added
var road := ""
var _grass: Texture2D
var _boss: Texture2D
var _claps: Array = []        # him clapping: hands together, a little apart, apart
var _seat := []               # man -> [column, row] in the group
var _left := -43.0            # the group's left end: the manager stands beside it
var _turns := []              # who has the cup, in order


func length() -> float:
	return GROUP + maxf(cast.men.size() * EACH, (cards.size() * CARD + H) / ROLL) + 1.0


func lift_at() -> float:
	return LIFT


func _ready() -> void:
	var suit := Kits.player_sheet(OriginalBinary.file("s1a.iff"), SUIT, SUIT, Color(0, 0, 0, 0))    # as MatchView's managers
	if suit:
		var plain := Kits.player_sheet(OriginalBinary.file("s1a.iff"), Color8(0x20, 0x40, 0xf0), Color8(0xf0, 0x20, 0xf0))
		var eyes := Looks.eye_mask(plain)
		var look := Looks.look_for(cast.manager)
		var skin: Color = Looks.SKINS[look.x]
		var sheet: Image = Looks.planned(Looks.plan(suit, Looks.hair_mask(plain, eyes), eyes), skin, Looks.hair_colour(look), Looks.EYES[look.z])
		_boss = ImageTexture.create_from_image(sheet)
		_claps = V2Cheer.poses(sheet, SUIT, skin)
	_grass = OriginalAssets.texture("res://assets/original/pitches/vnorm1.png")
	# Three rows; the captain in the middle of the front one. The cup goes from him to the right, back along the second row, along the third,
	# and home by the left of the front.
	var n: int = cast.men.size()
	var rows := [n - 2 * (n / 3), n / 3, n / 3]
	var seats := []
	for r in 3:
		for c in rows[r]:
			seats.append(Vector2((c - (rows[r] - 1) / 2.0) * 14.5, -r * 15.0))
	var mid: int = rows[0] / 2
	var order := []
	for k in range(mid, rows[0]):
		order.append(k)
	for k in range(rows[0] + rows[1] - 1, rows[0] - 1, -1):
		order.append(k)
	for k in range(rows[0] + rows[1], n):
		order.append(k)
	for k in mid:
		order.append(k)
	_seat.resize(n)
	for i in n:                   # man i is the i-th to have it
		_seat[i] = seats[order[i]]
		_left = minf(_left, _seat[i].x)


## The manager: from the dugout to the side of the ring, clear of the run, then beside the group.
func _boss_at(at: float) -> Vector2:
	var p := Vector2(-300, 30).lerp(Vector2(-92, 34), clampf((at - 1.0) / 4.5, 0, 1))
	p = p.lerp(Vector2(-140, 6), Cast.ease_in(at, RUN_FROM - 1.2, RUN_FROM + 0.8))
	return p.lerp(TOGETHER + Vector2(_left - 15, 2), Cast.ease_in(at, RUN_TO, GROUP))


## The captain on the run: how high he is off the ground (0-1), and how far up he has the cup (0 in his arms, 1 overhead).
func _hop(at: float) -> Vector2:
	if at < RUN_FROM + 0.8:
		return Vector2(0, 1.0 - Cast.ease_in(at, RUN_FROM + 0.4, RUN_FROM + 0.8))
	if at > RUN_TO:
		return Vector2(0, Cast.ease_in(at, GROUP - 0.6, GROUP - 0.2))
	var s := fposmod(at - RUN_FROM - 0.8, HOP)
	if s < HOP_FROM:
		return Vector2(0, 1.0 - smoothstep(0.0, 0.15, s) if at > RUN_FROM + 0.8 + HOP else 0.0)
	var k := fposmod((s - HOP_FROM) / (HOP - HOP_FROM) * 2.0, 1.0)
	return Vector2(4.0 * k * (1.0 - k), smoothstep(0.0, 0.2, s - HOP_FROM))


func _where(i: int, at: float) -> Vector2:
	var n: int = cast.men.size()
	var p: Vector2
	if i == 0:
		p = Vector2(-250, 130).lerp(Vector2(0, 7), clampf(at / 3.4, 0, 1))
	else:
		# The eleven from all over the pitch to the inner ring, the rest of the squad from the bench to the outer one.
		var first := i < 11
		var a := TAU * i / 10.0 if first else TAU * (i - 11) / maxf(n - 11, 1) + 0.2
		var ring := Vector2.from_angle(a) * (Vector2(38, 26) if first else Vector2(64, 46))
		var from := Vector2.from_angle(a * 1.7) * Vector2(300, 190) if first else Vector2(-310 - (i % 3) * 14, (i - 18) * 9)
		p = from.lerp(ring, clampf((at - Cast.h(i) * 1.1) / 3.5, 0, 1))
	if at > RUN_FROM:             # in a line behind the captain, two and two
		var s := (at - RUN_FROM) * SPEED - i * LINE
		var a := PI * 0.5 + s / ((ROUND.x + ROUND.y) / 2)
		var out := 1.0 + (0.07 if i % 2 else -0.07)
		p = p.lerp(Vector2(cos(a), sin(a)) * ROUND * out, Cast.ease_in(at, RUN_FROM, RUN_FROM + 2.4))
	if at > RUN_TO:
		p = p.lerp(TOGETHER + _seat[i], Cast.ease_in(at, RUN_TO, GROUP - 0.2))
	return p


func _draw() -> void:
	super()
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(_o, 0, Vector2(_s, _s))
	var roll := Cast.ease_in(t, GROUP - 1.0, GROUP)
	var zoom := lerpf(1.0, 1.75, Cast.ease_in(t, 2.5, 5.2))
	zoom = lerpf(zoom, 1.32, Cast.ease_in(t, RUN_FROM - 0.5, RUN_FROM + 1.5))
	zoom = lerpf(zoom, 2.05 if _left > -46.0 else 1.9, Cast.ease_in(t, RUN_TO, GROUP))
	var look := Vector2.ZERO.lerp(TOGETHER + Vector2(0 if _left > -46.0 else -5, -18) + Vector2(92, 0) / zoom, Cast.ease_in(t, RUN_TO, GROUP))
	var mid := Vector2(W, H) / 2 - look * zoom
	draw_set_transform(_o + mid * _s, 0, Vector2(_s, _s) * zoom)
	if _grass:
		draw_texture(_grass, -_grass.get_size() / 2)
	draw_circle(Vector2(0, 0), 13, Color8(0x18, 0x1c, 0x30))
	draw_circle(Vector2(0, -2), 13, cast.accent)
	draw_circle(Vector2(0, -2), 10, Color.WHITE)
	var turn := maxf(t - GROUP, 0.0) / EACH
	var n: int = cast.men.size()
	var has := int(turn) % n
	var pass_on := Cast.ease_in(fposmod(turn, 1.0), 0.8, 1.0)
	var carried := 0.0            # the cup: 0 over his head, 1 in his arms as he runs
	var facing := Vector2.ZERO
	var things := []              # [feet, man, cell, beaten, height]
	for i in n:
		var p := _where(i, t)
		var way := (_where(i, t + 0.03) - _where(i, t - 0.03)) / 0.06
		var cell := Cast.STAND
		var up := 0.0
		var beat := absf(sin(t * (5.0 + Cast.h(i)) + i * 1.3))
		var to := posmod(roundi((way.angle() + PI / 2) / (PI / 4)), 8)
		if way.length() > 14.0:
			cell = Cast.RUN + 8 * to + int(t * 12 + i * 3) % 8
			if t > RUN_FROM and t < RUN_TO + 1.0 and i > 0 and sin(t * 1.9 + i * 2.4) > 0.45:    # hopping along, arms up
				cell = Cast.ARMS_UP_AWAY if to in [7, 0, 1] else [Cast.LIFT, Cast.ARMS_UP, Cast.ONE_ARM][i % 3]
				up = beat * 7.0
		elif i > 0 and t < LIFT:
			cell = Cast.AWAY if p.y > 12.0 else Cast.STAND
		elif t < RUN_FROM + 1.0 and i > 0:
			cell = Cast.ARMS_UP_AWAY if p.y > 12.0 else [Cast.LIFT, Cast.ARMS_UP][i % 2]
			up = beat * 7.0
		elif t > RUN_TO and i > 0:
			var mood := (i * 7 + int(t * 0.7 + i * 0.37)) % 5
			cell = [Cast.STAND, Cast.ONE_ARM, Cast.LIFT, Cast.STAND, Cast.ARMS_UP][mood]
			up = beat * 5.0 if mood in [2, 4] else 0.0
		if i == 0:
			if t > LIFT:
				if way.length() > 14.0:     # running with it, and now and then a jump
					var hop := _hop(t)
					if hop.y > 0.5:
						cell = Cast.ARMS_UP_AWAY if to in [7, 0, 1] else Cast.LIFT
					up = hop.x * 12.0
					carried = 1.0 - hop.y
					facing = way.normalized()
				else:
					cell = Cast.LIFT
					up = beat
				if t >= GROUP and has != 0:
					cell = Cast.ARMS_UP
			elif t >= 3.5:
				cell = Cast.AWAY if t < 4.2 else Cast.HOLD
		if t >= GROUP and i == has:
			cell = Cast.LIFT
			up = beat * 3.0
		things.append([p, i, cell, false, up])
	for i in losers.men.size():    # the beaten side: a look, then off down the tunnel
		var p := Vector2(-150 - Cast.h(i + 50) * 24, -58 + i * 11.5)
		var gone := maxf(t - 7.5 - Cast.h(i + 80) * 3.0, 0.0) * 24.0
		p.x -= gone
		things.append([p, i, Cast.RUN + 48 + int(t * 6 + i) % 8 if gone > 0.0 else [Cast.STAND, Cast.HEAD_DOWN, Cast.AWAY, Cast.HEAD_DOWN][i % 4], true, 0.0])
	if _boss:
		things.append([_boss_at(t), -1, 0, false, 0.0])
	things.sort_custom(func(x, y): return x[0].y < y[0].y or (x[0].y == y[0].y and x[1] < y[1]))
	for m in things:
		draw_set_transform(_o + (mid + m[0] * zoom) * _s, 0, Vector2(1, 0.45) * zoom * _s)
		draw_circle(Vector2(2, 0), 6, Color(0, 0, 0, 0.3))
	draw_set_transform(_o + mid * _s, 0, Vector2(_s, _s) * zoom)
	var hands := {}
	var held := t > 4.2
	var behind := carried > 0.5 and facing.y < -0.4      # running away from us: his back hides it
	for m in things:
		if m[1] < 0:
			_manager(m[0])
			continue
		if behind and m[1] == 0 and not m[3]:
			Cast.draw_trophy(self, kind, m[0] + Vector2(facing.x * 6, -8 - m[4]), 14, t)
		var top: Vector2 = (losers if m[3] else cast).draw(self, m[1], m[2], m[0] - Vector2(0, m[4]))
		if not m[3]:
			hands[m[1]] = top + Vector2(0, 3)
			if m[1] == 0 and carried > 0.0:
				hands[0] = (hands[0] as Vector2).lerp(m[0] + Vector2(facing.x * 7, -4 - m[4]), carried)
			if m[1] == 0 and t < LIFT:
				Cast.draw_trophy(self, kind, top + Vector2(0, lerpf(21, 3, Cast.ease_in(t, LIFT - 0.25, LIFT))) if held else Vector2(0, -4), 14, t)
	if t >= LIFT and not behind:   # over everyone, or the row in front hides it
		var next := (has + 1) % n
		Cast.draw_trophy(self, kind, (hands[has] as Vector2).lerp(hands[next], pass_on) - Vector2(0, sin(pass_on * PI) * 7), 14, t)
	draw_set_transform(_o, 0, Vector2(_s, _s))
	for i in 5:
		cast.paper(self, t - LIFT - i * 1.7, Vector2([-6, 486][i % 2], 280), Vector2([330, -330][i % 2], -520), 130, i)
	for i in 14:                   # and some more, less often, while the figures roll
		cast.paper(self, t - GROUP - i * 4.5, Vector2(-6, 280), Vector2(300, -500), 70, 10 + i)
	if t > GROUP and fmod(t, 2.3) < 0.09:       # the photographers
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, 0.22))
	_flash(LIFT)
	if roll <= 0.0:
		_title(LIFT + 0.6, 224)
		return
	_figures(roll)
	_words(Rect2(6, 4, 278, 24), cast.name, 22, Color(1, 1, 1, roll))
	_words(Rect2(6, 27, 278, 14), cup, 12, Color(Cast.GOLD, roll))
	if t > GROUP:
		var who := (has + 1) % n if pass_on > 0.5 else has
		_words(Rect2(6, 226, 278, 18), cast.men[who].name, 14)


func _manager(feet: Vector2) -> void:
	var way := (_boss_at(t + 0.03) - _boss_at(t - 0.03)) / 0.06
	var at := Rect2(feet - Vector2(8, 21), Vector2(16, 24))
	if way.length() > 10.0:
		var cell: int = Cast.RUN + 8 * posmod(roundi((way.angle() + PI / 2) / (PI / 4)), 8) + int(t * 10) % 8
		draw_texture_rect_region(_boss, at, Rect2((cell % 20) * 16, (cell / 20) * 24, 16, 24))
	else:
		draw_texture_rect(_claps[[2, 1, 0, 0, 1][int(t * 15.0) % 5]], at, false)


## The figures rolling up the right, and the way to the final along the bottom.
func _figures(a: float) -> void:
	var x := 292.0 + 190.0 * (1.0 - a)
	draw_rect(Rect2(x, 0, W - x + 200, H), Color(0.02, 0.04, 0.08, 0.8))
	draw_rect(Rect2(x, 0, 1.5, H), Cast.GOLD)
	for i in cards.size():
		var y := H - 60.0 + i * CARD - (t - GROUP) * ROLL
		if y < -CARD or y > H:
			continue
		var c: Array = cards[i]
		var left := x + 8
		if c[4] != null:
			draw_texture_rect(c[4], Rect2(x + 7, y + 13, 32, 26), false)
			left = x + 45
		_words(Rect2(x + 8, y, 174, 12), c[0], 8.5, Cast.GOLD, 0)
		_words(Rect2(left, y + 13, W - left - 5, 14), c[1], 11.5, Color.WHITE, 0)
		_words(Rect2(left, y + 27, W - left - 5, 11), c[2], 8, Color(0.8, 0.86, 0.95), 0)
	draw_rect(Rect2(0, 254, W, 16), Color(cast.accent.darkened(0.45), a))
	draw_rect(Rect2(0, 254, W, 1), Color(Cast.GOLD, a))
	if road != "" and t > GROUP:
		var wide := ModernStyle.font().get_string_size(road, HORIZONTAL_ALIGNMENT_LEFT, -1, int(9 * _s)).x / _s + 60.0
		_words(Rect2(W - fposmod((t - GROUP) * 42.0, wide + W), 255, wide, 15), road, 9, Color.WHITE, 0)
