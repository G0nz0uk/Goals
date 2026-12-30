extends Control
## Trophy prototype 3, the simplest: the cup turning in the light, and the eleven who won it.

const Cast = preload("res://scripts/ui/trophy/cast.gd")
var t := 0.0
var cast
var losers
var kind := "world"
var cup := "WORLD CHAMPIONS"
var _solid: MeshInstance3D
var _view: SubViewport


func length() -> float:
	return 14.0


func lift_at() -> float:
	return 1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.size = Vector2i(900, 1100)
	_view.msaa_3d = Viewport.MSAA_4X
	add_child(_view)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var sky := Sky.new()
	var m := ProceduralSkyMaterial.new()
	m.sky_top_color = Color(1, 0.97, 0.9)
	m.sky_horizon_color = Color(0.25, 0.25, 0.3)
	m.ground_horizon_color = Color(0.7, 0.65, 0.6)
	m.ground_bottom_color = Color(0.12, 0.1, 0.1)
	sky.sky_material = m
	env.environment.sky = sky
	_view.add_child(env)
	for d in [Vector3(-40, 35, 0), Vector3(-15, -60, 0)]:
		var sun := DirectionalLight3D.new()
		sun.rotation_degrees = d
		sun.light_energy = 1.1
		_view.add_child(sun)
	_solid = MeshInstance3D.new()
	_solid.mesh = Cast.mesh(kind)
	_solid.material_override = Cast.metal()
	_view.add_child(_solid)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.62, 1.75)
	cam.fov = 42
	_view.add_child(cam)
	cam.look_at(Vector3(0, 0.5, 0))


func _process(_d: float) -> void:
	_solid.rotation = Vector3(0.06 * sin(t), t * 1.4, 0)


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if size.y < 50:   # not laid out yet
		return
	var u := size.y / 720.0
	var mid := size * Vector2(0.5, 0.52)
	var dark: Color = cast.accent.darkened(0.72)
	draw_rect(Rect2(Vector2.ZERO, size), dark)
	for i in 14:
		var a := TAU * i / 14.0 + t * 0.12
		draw_colored_polygon(PackedVector2Array([mid, mid + Vector2.from_angle(a) * size.x, mid + Vector2.from_angle(a + 0.22) * size.x]), Color(Cast.GOLD, 0.10))
	var s := Cast.ease_in(t, 0.0, 1.0)
	var h := 620 * u * s
	if h > 1:
		draw_texture_rect(_view.get_texture(), Rect2(mid - Vector2(h * 9 / 11, h) / 2, Vector2(h * 9 / 11, h)), false)
	for i in 11:               # five a side, and the keeper under the cup
		var a := Cast.ease_in(t, 1.4 + i * 0.35, 1.8 + i * 0.35)
		if a <= 0.0:
			continue
		var man: Dictionary = cast.men[i]
		var left := i % 2 == 0
		var r := Rect2(Vector2(40 * u if left else size.x - 370 * u, (150 + (i / 2) * 104) * u), Vector2(330, 88) * u)
		if i == 10:
			r.position = Vector2(size.x / 2 - 165 * u, 622 * u)
		r.position.x += (1.0 - a) * 420 * u * (-1 if left else 1) if i < 10 else 0.0
		ModernStyle.box(self, r, Color(0, 0, 0, 0.45 * a), 10 * u, Color(Cast.GOLD, 0.6 * a), 2 * u)
		var head: Texture2D = PlayerFaces.head(man.player, man.shirt, man.team)
		if head:
			draw_texture_rect(head, Rect2(r.position + Vector2(8, 5) * u, Vector2(16, 13) * 6 * u), false, Color(1, 1, 1, a))
		ModernStyle.text(self, Rect2(r.position + Vector2(112, 0) * u, r.size - Vector2(122, 0) * u), man.name, 24 * u, Color(1, 1, 1, a))
	for i in 3:
		cast.paper(self, (t - 1.0 - i * 3.0), Vector2([0.0, size.x, size.x / 2][i], size.y * [1.0, 1.0, 0.0][i]), Vector2([650, -650, 60][i], [-1500, -1500, 60][i]) * u, 160, i, 8 * u)
	ModernStyle.text(self, Rect2(0, 24 * u, size.x, 60 * u), cast.name, 54 * u, Color.WHITE, 1)
	ModernStyle.text(self, Rect2(0, 86 * u, size.x, 34 * u), cup, 26 * u, Cast.GOLD, 1)
