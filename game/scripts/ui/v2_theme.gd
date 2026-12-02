class_name V2Theme
extends RefCounted
## The look of v2's own pages (F10 extras, options, team select, team editor, replays, browser),
## after the original's menus (owner, 26 Nov: the black v2 menus were hard to read and messy):
## the original's fonts, its green panels and bevelled buttons (AmigaScreen's measured colours:
## light top/left, dark bottom/right), dark inset fields, and orange for headings and focus.
## Bevels are small nine-patch images so they stay sharp at any size.

const PANEL := Color8(0x44, 0x66, 0x44)        # the original's $464 menu panel
const FACE := Color8(0x44, 0x66, 0x55)         # $465 button face
const FACE_HOVER := Color8(0x55, 0x88, 0x66)
const LIGHT := Color8(0xaa, 0xdd, 0xdd)        # $ADD bevel highlight
const DARK := Color8(0x22, 0x33, 0x22)         # bevel shadow (darker than $333 on green)
const FIELD := Color8(0x11, 0x22, 0x18)        # inset fields and lists
const ORANGE := Color8(0xff, 0x99, 0x33)
const PAGE := Color8(0x0a, 0x12, 0x0e)         # behind the panels
const TEXT_DIM := Color(0.75, 0.82, 0.8)
const SCALE := 2                               # the 10-pixel font at 2x


static var _theme: Theme
static var _built_modern := false   # the menu style the cached themes were built in


static func get_theme() -> Theme:
	if _theme == null or _built_modern != AmigaScreen.modern():
		_built_modern = AmigaScreen.modern()
		_theme = _build()
		_data_theme = null
	return _theme


static var _data_theme: Theme


## The same panels and colours with Godot's own font, for dense pages (team editor tables,
## asset browser, import): the 10-pixel font is too wide for them.
static func get_data_theme() -> Theme:
	get_theme()  # rebuilds both if the menu style changed
	if _data_theme == null:
		_data_theme = _build()
		_data_theme.default_font = null
		_data_theme.default_font_size = 16
		for type in ["Heading", "Title"]:
			_data_theme.set_font_size("font_size", type, 22 if type == "Heading" else 30)
	return _data_theme


## A bevelled box: `hi` on the top and left edges, `lo` on the bottom and right, `w` pixels wide.
## In the modern menu style (AmigaScreen.modern()), a flat rounded box in the modern colours instead.
static func bevel(fill: Color, hi: Color, lo: Color, w := 2, pad := Vector4(10, 6, 10, 6)) -> StyleBox:
	if AmigaScreen.modern():
		var f := StyleBoxFlat.new()
		f.bg_color = Color8(0x0f, 0x22, 0x19) if fill == PANEL else AmigaScreen.modern_colour(fill).lightened(0.1 if hi.get_luminance() > lo.get_luminance() else 0.0)
		f.set_corner_radius_all(8)
		f.anti_aliasing = true
		f.border_color = Color(1, 1, 1, 0.1)
		f.set_border_width_all(1)
		f.content_margin_left = pad.x
		f.content_margin_top = pad.y
		f.content_margin_right = pad.z
		f.content_margin_bottom = pad.w
		return f
	var n := w * 2 + 2
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(fill)
	for i in n:
		for k in w:
			img.set_pixel(i, k, hi)                 # top
			img.set_pixel(k, i, hi)                 # left
			img.set_pixel(i, n - 1 - k, lo)         # bottom
			img.set_pixel(n - 1 - k, i, lo)         # right
	# Corners where light meets dark split on the diagonal, as the original's do.
	for k in w:
		for j in w - k:
			img.set_pixel(n - 1 - k, j, hi)
			img.set_pixel(j, n - 1 - k, hi)
	var s := StyleBoxTexture.new()
	s.texture = ImageTexture.create_from_image(img)
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		s.set_texture_margin(side, w)
	s.content_margin_left = pad.x
	s.content_margin_top = pad.y
	s.content_margin_right = pad.z
	s.content_margin_bottom = pad.w
	return s


static func _flat(fill: Color, border := Color(0, 0, 0, 0), w := 0, pad := 6.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fill
	s.border_color = border
	s.set_border_width_all(w)
	s.set_content_margin_all(pad)
	return s


static func _focus() -> StyleBoxFlat:
	var s := _flat(Color(0, 0, 0, 0), ORANGE, 2)
	s.draw_center = false
	s.expand_margin_left = 2
	s.expand_margin_right = 2
	s.expand_margin_top = 2
	s.expand_margin_bottom = 2
	return s


static func _check_icon(on: bool, radio := false) -> ImageTexture:
	var n := 16
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in n:
		for x in n:
			var edge := x < 2 or y < 2 or x >= n - 2 or y >= n - 2
			var c := FIELD
			if edge:
				c = DARK if (x < 2 or y < 2) else LIGHT   # inset: dark top/left
			img.set_pixel(x, y, c)
	if on:
		for y in range(5, n - 5):
			for x in range(5, n - 5):
				img.set_pixel(x, y, ORANGE)
	if radio:
		pass
	return ImageTexture.create_from_image(img)


static func _build() -> Theme:
	var t := Theme.new()
	t.default_font = GoalFont.get_font(GoalFont.Style.BIG_SILVER)
	t.default_font_size = 10 * SCALE
	if AmigaScreen.modern():  # the modern style: Godot's own font, sharp at any size
		t.default_font = ModernStyle.font()
		t.default_font_size = 20
	var raised := bevel(FACE, LIGHT, DARK)
	var hover := bevel(FACE_HOVER, LIGHT, DARK)
	var pressed := bevel(PANEL.darkened(0.2), DARK, LIGHT)
	var disabled := bevel(PANEL.darkened(0.35), PANEL, DARK)
	var inset := bevel(FIELD, DARK, LIGHT.darkened(0.4), 2, Vector4(8, 5, 8, 5))
	var panel := bevel(PANEL, LIGHT, DARK, 2, Vector4(16, 12, 16, 12))
	var focus := _focus()

	for type in ["Button", "OptionButton", "MenuButton", "CheckBox", "CheckButton"]:
		t.set_stylebox("normal", type, raised if type in ["Button", "OptionButton", "MenuButton"] else _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4))
		t.set_stylebox("hover", type, hover if type in ["Button", "OptionButton", "MenuButton"] else _flat(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 0, 4))
		t.set_stylebox("pressed", type, pressed if type in ["Button", "OptionButton", "MenuButton"] else _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0, 4))
		t.set_stylebox("hover_pressed", type, hover if type in ["Button", "OptionButton", "MenuButton"] else _flat(Color(1, 1, 1, 0.06), Color(0, 0, 0, 0), 0, 4))
		t.set_stylebox("disabled", type, disabled)
		t.set_stylebox("focus", type, focus)
		t.set_color("font_color", type, Color.WHITE)
		t.set_color("font_hover_color", type, Color(1, 0.95, 0.8))
		t.set_color("font_pressed_color", type, ORANGE)
		t.set_color("font_hover_pressed_color", type, ORANGE)
		t.set_color("font_focus_color", type, Color.WHITE)
		t.set_color("font_disabled_color", type, TEXT_DIM.darkened(0.3))
	for type in ["CheckBox", "CheckButton"]:
		t.set_icon("checked", type, _check_icon(true))
		t.set_icon("unchecked", type, _check_icon(false))
		t.set_icon("checked_disabled", type, _check_icon(true))
		t.set_icon("unchecked_disabled", type, _check_icon(false))
		t.set_constant("h_separation", type, 10)
	t.set_color("font_color", "Label", Color.WHITE)

	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	for type in ["LineEdit", "SpinBox"]:
		t.set_stylebox("normal", type, inset)
		t.set_stylebox("focus", type, focus)
		t.set_stylebox("read_only", type, inset)
		t.set_color("font_color", type, Color.WHITE)
		t.set_color("caret_color", type, ORANGE)
		t.set_color("selection_color", type, FACE_HOVER)

	t.set_stylebox("panel", "Tree", inset)
	t.set_stylebox("focus", "Tree", focus)
	t.set_stylebox("selected", "Tree", _flat(FACE_HOVER))
	t.set_stylebox("selected_focus", "Tree", _flat(FACE_HOVER, ORANGE, 1))
	t.set_stylebox("cursor", "Tree", _flat(Color(0, 0, 0, 0), ORANGE, 1))
	t.set_stylebox("cursor_unfocused", "Tree", _flat(Color(0, 0, 0, 0), LIGHT.darkened(0.3), 1))
	t.set_stylebox("title_button_normal", "Tree", bevel(PANEL, LIGHT, DARK, 2, Vector4(6, 3, 6, 3)))
	t.set_stylebox("title_button_hover", "Tree", bevel(FACE_HOVER, LIGHT, DARK, 2, Vector4(6, 3, 6, 3)))
	t.set_stylebox("title_button_pressed", "Tree", bevel(PANEL, DARK, LIGHT, 2, Vector4(6, 3, 6, 3)))
	t.set_color("font_color", "Tree", Color.WHITE)
	t.set_color("font_selected_color", "Tree", Color.WHITE)
	t.set_color("title_button_color", "Tree", ORANGE)
	t.set_color("guide_color", "Tree", Color(1, 1, 1, 0.08))
	t.set_color("relationship_line_color", "Tree", Color(1, 1, 1, 0.08))

	t.set_stylebox("panel", "ItemList", inset)
	t.set_stylebox("focus", "ItemList", focus)
	t.set_stylebox("selected", "ItemList", _flat(FACE_HOVER))
	t.set_stylebox("selected_focus", "ItemList", _flat(FACE_HOVER, ORANGE, 1))
	t.set_stylebox("hovered", "ItemList", _flat(Color(1, 1, 1, 0.06)))
	t.set_stylebox("cursor", "ItemList", _flat(Color(0, 0, 0, 0), ORANGE, 1))
	t.set_stylebox("cursor_unfocused", "ItemList", _flat(Color(0, 0, 0, 0), Color(0, 0, 0, 0), 0))
	t.set_color("font_color", "ItemList", Color.WHITE)
	t.set_color("font_selected_color", "ItemList", Color.WHITE)
	t.set_color("guide_color", "ItemList", Color(1, 1, 1, 0.06))

	t.set_stylebox("panel", "PopupMenu", bevel(PANEL, LIGHT, DARK, 2, Vector4(4, 4, 4, 4)))
	t.set_stylebox("hover", "PopupMenu", _flat(FACE_HOVER))
	t.set_color("font_color", "PopupMenu", Color.WHITE)
	t.set_color("font_hover_color", "PopupMenu", ORANGE)
	t.set_icon("radio_checked", "PopupMenu", _check_icon(true))
	t.set_icon("radio_unchecked", "PopupMenu", _check_icon(false))
	t.set_constant("v_separation", "PopupMenu", 6)

	for type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", type, _flat(FIELD, Color(0, 0, 0, 0), 0, 0))
		t.set_stylebox("grabber", type, bevel(FACE, LIGHT, DARK, 2, Vector4(6, 6, 6, 6)))
		t.set_stylebox("grabber_highlight", type, bevel(FACE_HOVER, LIGHT, DARK, 2, Vector4(6, 6, 6, 6)))
		t.set_stylebox("grabber_pressed", type, bevel(FACE_HOVER, DARK, LIGHT, 2, Vector4(6, 6, 6, 6)))

	t.set_stylebox("slider", "HSlider", _flat(FIELD, DARK, 2, 3))
	t.set_stylebox("grabber_area", "HSlider", _flat(ORANGE.darkened(0.3), Color(0, 0, 0, 0), 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", _flat(ORANGE, Color(0, 0, 0, 0), 0, 3))

	t.set_stylebox("panel", "TooltipPanel", bevel(PANEL, LIGHT, DARK, 2, Vector4(8, 6, 8, 6)))

	# Headings: the original's orange font (Label.theme_type_variation = "Heading").
	t.add_type("Heading")
	t.set_type_variation("Heading", "Label")
	t.set_font("font", "Heading", GoalFont.get_font(GoalFont.Style.BIG_ORANGE))
	t.set_font_size("font_size", "Heading", 10 * SCALE)
	t.add_type("Title")
	t.set_type_variation("Title", "Label")
	t.set_font("font", "Title", GoalFont.get_font(GoalFont.Style.BIG_ORANGE))
	t.set_font_size("font_size", "Title", 10 * SCALE * 3 / 2)
	# Notes under an option: the small silver font, a little dimmer.
	t.add_type("Note")
	t.set_type_variation("Note", "Label")
	t.set_font("font", "Note", GoalFont.get_font(GoalFont.Style.SMALL_SILVER))
	t.set_font_size("font_size", "Note", 8 * SCALE)
	t.set_color("font_color", "Note", TEXT_DIM)
	if AmigaScreen.modern():  # the modern style: one sharp font, sizes and colours instead
		for type in ["Heading", "Title", "Note"]:
			t.set_font("font", type, ModernStyle.font())
		t.set_font_size("font_size", "Heading", 24)
		t.set_color("font_color", "Heading", ModernStyle.ACCENT)
		t.set_font_size("font_size", "Title", 38)
		t.set_color("font_color", "Title", ModernStyle.TEXT)
		t.set_font_size("font_size", "Note", 15)
		t.set_color("font_color", "Note", ModernStyle.DIM)
	return t
