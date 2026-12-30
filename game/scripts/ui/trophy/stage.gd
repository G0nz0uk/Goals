extends Node2D
## A trophy scene seen flat, on a 480 x 270 picture: what the scenes share (the owner, 27 Dec).

const Cast = preload("res://scripts/ui/trophy/cast.gd")
const W := 480.0
const H := 270.0
var t := 0.0
var cast
var losers
var kind := "world"
var cup := "WORLD CHAMPIONS"
var _s := 1.0
var _o := Vector2.ZERO


func _draw() -> void:
	var size := get_viewport_rect().size
	_s = maxf(size.x / W, size.y / H)
	_o = (size - Vector2(W, H) * _s) / 2
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(_o, 0, Vector2(_s, _s))


## Words, drawn at the window's own size so they stay sharp.
func _words(r: Rect2, s: String, px: float, c := Color.WHITE, align := 1) -> void:
	draw_set_transform(Vector2.ZERO)
	var at := Rect2(_o + r.position * _s, r.size * _s)
	ModernStyle.text(self, Rect2(at.position + Vector2(1, 1) * _s, at.size), s, px * _s, Color(0, 0, 0, 0.7 * c.a), align)
	ModernStyle.text(self, at, s, px * _s, c, align)
	draw_set_transform(_o, 0, Vector2(_s, _s))


func _title(from: float, y := 12.0) -> void:
	var a := Cast.ease_in(t, from, from + 0.6)
	if a > 0.0:
		_words(Rect2(20, y - 14 * (1 - a), W - 40, 26), cast.name, 24, Color(1, 1, 1, a))
		_words(Rect2(20, y + 25, W - 40, 14), cup, 12, Color(Cast.GOLD, a))


func _flash(at: float) -> void:
	var f := t - at
	if f >= 0.0 and f < 0.5:
		draw_rect(Rect2(0, 0, W, H), Color(1, 1, 1, 0.75 * (1.0 - f / 0.5)))
