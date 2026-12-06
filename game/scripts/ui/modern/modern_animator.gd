class_name ModernAnimator
extends Node
## v2 menu animation (owner, 6 Dec: "the menus could do with some animation"); modern style only,
## Options > Menu animation turns it off. Added by main.gd to each modern screen: the screen fades
## and rises into place, and while it's open it's redrawn each frame (about 30 a second) so the
## page's light sweep and the screen's own touches (ModernStyle.enter, glide) move. Presentation
## only: nothing here touches the game.

const ENTER_TIME := 0.24     # seconds for a screen to fade and rise in
const RISE := 18.0           # pixels it rises
const FRAME := 1.0 / 30.0    # redraws a second: smooth enough, easy on the Deck's battery

var _wait := 0.0


func _ready() -> void:
	var c := get_parent() as Control
	if c == null or not ModernStyle.animated():
		set_process(false)
		return
	if ModernStyle.calm:
		return   # the same screen again: no entrance
	c.modulate.a = 0.0
	var t := c.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_property(c, "modulate:a", 1.0, ENTER_TIME)
	var home := c.position
	c.position = home + Vector2(0, RISE)
	t.tween_property(c, "position", home, ENTER_TIME)


func _process(delta: float) -> void:
	_wait += delta
	if _wait < FRAME:
		return
	_wait = 0.0
	var c := get_parent() as CanvasItem
	if c:
		c.queue_redraw()
