extends Node3D
## Trophy prototype 6: a camera flown in over the town, over the roof, down along the stand and up to the captain. The ground is a solid one,
## made here: tiers of seats with moving supporters, a roof, lights, boards, screens; big, middling or small (`ground` 0-2).

const Cast = preload("res://scripts/ui/trophy/cast.gd")
const LIFT := 23.5
const BIG := 2.0              # the players' size against life, to be seen from the stand
var t := 0.0
var cast
var losers
var kind := "world"
var cup := "WORLD CHAMPIONS"
var ground := 0
var _cam: Camera3D
var _men: Array = []
var _cup: MeshInstance3D
var _crowd: ShaderMaterial
var _paper: MultiMesh
var _sparks: MultiMesh
var _beams: Array = []
var _words: Label3D
var _boards: ShaderMaterial
var _light: OmniLight3D

## Each ground: tiers [from the front, height there, to, height there], the roof [outer, inner, height] or none, and whether the corners are filled.
const GROUNDS := [
	{"tiers": [[0, 1.4, 21, 12], [19, 16, 37, 29], [35, 33, 52, 49]], "roof": [56, 16, 56], "corners": true},
	{"tiers": [[0, 1.4, 18, 11], [16, 15, 30, 25]], "roof": [33, 6, 33], "corners": true},
	{"tiers": [[0, 1.2, 10, 6]], "roof": [12, 2, 11], "corners": false}]
const HALF := Vector2(59, 41)   # the front of the stand from the middle
const ROUND := 13.0
## The camera: [time, where it is, what it looks at], for the big ground; the others' heights and distances are scaled.
const PATH := [
	[0.0, Vector3(-430, 120, 400), Vector3(0, 25, 0)],
	[4.5, Vector3(-230, 95, 230), Vector3(0, 20, 0)],
	[8.0, Vector3(-95, 82, 95), Vector3(20, 0, -15)],
	[10.5, Vector3(-38, 52, 36), Vector3(45, 4, -28)],
	[13.0, Vector3(20, 13, -12), Vector3(58, 9, -40)],
	[15.0, Vector3(40, 7, -31), Vector3(10, 11, -48)],
	[17.5, Vector3(-28, 6, -32), Vector3(-60, 13, -34)],
	[19.7, Vector3(-38, 6, 6), Vector3(-10, 4, 0)],
	[21.8, Vector3(-14, 4.5, 17), Vector3(0, 4.6, 0)],
	[23.5, Vector3(0, 4.4, 14), Vector3(0, 5.4, 0)],
	[27.0, Vector3(6, 5.4, 16), Vector3(0, 5.2, 0)],
	[31.0, Vector3(24, 16, 26), Vector3(0, 6, 0)],
	[34.5, Vector3(12, 72, 34), Vector3(0, 4, 0)],
	[38.0, Vector3(-40, 112, 120), Vector3(0, 12, 0)],
	[43.0, Vector3(-150, 125, 230), Vector3(0, 35, 0)]]


func length() -> float:
	return 43.0


func lift_at() -> float:
	return LIFT


func _scale() -> float:
	return [1.0, 0.72, 0.42][ground]


func _ready() -> void:
	_sky()
	_town()
	_field()
	_stands()
	_stage()
	_cam = Camera3D.new()
	_cam.fov = 62
	_cam.far = 2500
	_cam.near = 0.3
	add_child(_cam)
	_cam.make_current()
	_paper = _bits(1100, 0.16, false)
	_sparks = _bits(900, 1.5, true)
	_process(0.0)


## ---- making it

func _plain(c: Color, glow := 0.0, two := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.9
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	if two:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _box(at: Vector3, size: Vector3, m: Material) -> MeshInstance3D:
	var b := MeshInstance3D.new()
	b.mesh = BoxMesh.new()
	b.mesh.size = size
	b.material_override = m
	b.position = at
	add_child(b)
	return b


func _shader(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	return m


func _sky() -> void:
	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	sky.sky_material = _shader("""shader_type sky;
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5);}
void sky(){float y=EYEDIR.y;vec3 c=mix(vec3(.30,.17,.26),vec3(.05,.07,.18),smoothstep(0.,.35,y));c=mix(c,vec3(.02,.025,.07),smoothstep(.3,.9,y));
vec2 g=vec2(atan(EYEDIR.x,EYEDIR.z)*60.,y*90.);vec2 f=fract(g)-.5;c+=step(.965,h(floor(g)))*smoothstep(.16,.02,length(f))*step(.08,y)*.8;
float m=distance(EYEDIR,normalize(vec3(.55,.42,-.7)));c+=vec3(.95,.93,.8)*smoothstep(.045,.04,m)+vec3(.2,.2,.25)*smoothstep(.3,.0,m);COLOR=c;}""")
	e.sky = sky
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.66, 0.8)
	e.ambient_light_energy = 0.75
	e.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	e.glow_enabled = true
	e.glow_intensity = 0.5
	e.glow_bloom = 0.05
	env.environment = e
	add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, 30, 0)
	sun.light_energy = 0.7
	add_child(sun)


func _town() -> void:
	_box(Vector3(0, -0.6, 0), Vector3(3000, 1, 3000), _plain(Color8(0x16, 0x1c, 0x20)))
	var glow := _plain(Color8(0xff, 0xb8, 0x60), 0.9)
	for i in 9:                    # streets
		_box(Vector3(-800 + i * 200, -0.05, 0), Vector3(3, 0.1, 1800), glow)
		_box(Vector3(0, -0.05, -800 + i * 200), Vector3(1800, 0.1, 3), glow)
	_box(Vector3(0, 0.0, 0), Vector3(320, 0.3, 280), _plain(Color8(0x30, 0x34, 0x3c)))
	var town := MultiMesh.new()
	town.transform_format = MultiMesh.TRANSFORM_3D
	town.use_custom_data = true
	town.mesh = BoxMesh.new()
	town.instance_count = 700
	for i in 700:
		var a := Cast.h(i) * TAU
		var d := 215.0 + pow(Cast.h(i + 9000), 0.8) * 620.0
		var size := Vector3(14 + 16 * Cast.h(i + 1), 8 + 26 * Cast.h(i + 2) + (90 * Cast.h(i + 4) if Cast.h(i + 3) > 0.88 else 0.0), 14 + 16 * Cast.h(i + 5))
		town.set_instance_transform(i, Transform3D(Basis.from_scale(size), Vector3(cos(a) * d, size.y / 2, sin(a) * d)))
		town.set_instance_custom_data(i, Color(size.x, size.y, size.z, Cast.h(i + 6)))
	var m := MultiMeshInstance3D.new()
	m.multimesh = town
	m.material_override = _shader("""shader_type spatial; varying vec3 p; varying vec3 n; varying flat vec4 k;
float h(vec2 v){return fract(sin(dot(v,vec2(41.3,289.1)))*43758.5);}
void vertex(){k=INSTANCE_CUSTOM;p=VERTEX*k.xyz;n=NORMAL;}
void fragment(){vec3 c=mix(vec3(.10,.11,.15),vec3(.20,.15,.14),k.w);ALBEDO=c;
if(abs(n.y)<.5){vec2 u=vec2(abs(n.x)>.5?p.z:p.x,p.y)/vec2(3.,3.4);vec2 f=fract(u);float on=step(.55,h(floor(u)+k.w*90.));
float w=step(.25,f.x)*step(f.x,.75)*step(.3,f.y)*step(f.y,.75);float far=smoothstep(.5,1.4,fwidth(u.x)+fwidth(u.y));
EMISSION=mix(vec3(1.,.75,.4)*on*w*.9,vec3(1.,.75,.4)*.10,far);}}""")
	m.custom_aabb = AABB(Vector3(-900, 0, -900), Vector3(1800, 150, 1800))
	add_child(m)
	var cars := MultiMesh.new()
	cars.transform_format = MultiMesh.TRANSFORM_3D
	cars.use_colors = true
	cars.mesh = BoxMesh.new()
	cars.mesh.size = Vector3(1.9, 1.4, 4.2)
	cars.instance_count = 480
	for i in 480:
		cars.set_instance_transform(i, Transform3D(Basis(), Vector3(-150 + (i % 60) * 5.0, 0.9, (125 if i < 240 else -139) + (i / 60 % 4) * 6.0 - (12 if i < 240 else 0))))
		cars.set_instance_color(i, Color.from_hsv(Cast.h(i), 0.55 * Cast.h(i + 1), 0.25 + 0.6 * Cast.h(i + 2)))
	var cm := MultiMeshInstance3D.new()
	cm.multimesh = cars
	var paint := _plain(Color.WHITE)
	paint.vertex_color_use_as_albedo = true
	cm.material_override = paint
	add_child(cm)


func _field() -> void:
	var img := Image.create(1180, 820, false, Image.FORMAT_RGB8)      # ten pixels a metre
	for i in 22:
		img.fill_rect(Rect2i(i * 55 - 5, 0, 55, 820), Color8(0x2f, 0x86, 0x36) if i % 2 else Color8(0x38, 0x98, 0x40))
	var o := Vector2(65, 70)
	var line := func(x: float, y: float, w: float, h: float) -> void: img.fill_rect(Rect2i(Vector2i(o + Vector2(x, y) * 10), Vector2i(maxi(int(w * 10), 2), maxi(int(h * 10), 2))), Color.WHITE)
	var frame := func(x: float, y: float, w: float, h: float) -> void:
		line.call(x, y, w, 0.2)
		line.call(x, y + h, w + 0.2, 0.2)
		line.call(x, y, 0.2, h)
		line.call(x + w, y, 0.2, h)
	frame.call(0, 0, 105, 68)
	line.call(52.4, 0, 0.2, 68)
	for side in 2:
		frame.call(0 if side == 0 else 88.5, 13.85, 16.5, 40.3)
		frame.call(0 if side == 0 else 99.5, 24.85, 5.5, 18.3)
	for i in 900:
		var p := Vector2(52.5, 34) + Vector2.from_angle(TAU * i / 900) * 9.15
		line.call(p.x, p.y, 0.2, 0.2)
		for side in 2:
			p = Vector2(11 if side == 0 else 94, 34) + Vector2.from_angle(TAU * i / 900) * 9.15
			if (side == 0 and p.x > 16.5) or (side == 1 and p.x < 88.5):
				line.call(p.x, p.y, 0.2, 0.2)
	img.generate_mipmaps()
	var grass := StandardMaterial3D.new()
	grass.albedo_texture = ImageTexture.create_from_image(img)
	grass.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	grass.roughness = 1.0
	grass.emission_enabled = true            # under the lights
	grass.emission_texture = grass.albedo_texture
	grass.emission_energy_multiplier = 0.25
	var plane := MeshInstance3D.new()
	plane.mesh = PlaneMesh.new()
	plane.mesh.size = Vector2(118, 82)
	plane.material_override = grass
	plane.position.y = 0.2
	add_child(plane)
	var white := _plain(Color.WHITE, 0.4)
	for side in [-1, 1]:
		var x: float = side * 52.5
		for z in [-3.66, 3.66]:
			_box(Vector3(x, 1.42, z), Vector3(0.14, 2.44, 0.14), white)
			_box(Vector3(x + side * 2, 0.9, z), Vector3(0.06, 1.6, 0.06), white)
		_box(Vector3(x, 2.64, 0), Vector3(0.14, 0.14, 7.5), white)
		var net := _plain(Color(1, 1, 1, 0.28), 0.0, true)
		net.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		var n := _box(Vector3(x + side * 1.1, 1.4, 0), Vector3(3.2, 0.03, 7.3), net)
		n.rotation.z = side * -0.85


## The line round the ground at a distance `off` behind the front row: [place, along the ground, corner].
func _ring(off: float) -> Array:
	var out := []
	var flat := HALF - Vector2(ROUND, ROUND)
	var s := 0.0
	var last := Vector2.INF
	for side in 4:
		var turn := side * PI / 2
		var n := Vector2.RIGHT.rotated(turn)
		var along := n.orthogonal() * -1
		var across: float = flat.y if side % 2 == 0 else flat.x
		var out_to: float = HALF.x if side % 2 == 0 else HALF.y
		for i in 13:
			var p := n * (out_to + off) + along * lerpf(-across, across, i / 12.0)
			s += p.distance_to(last) if last != Vector2.INF else 0.0
			last = p
			out.append([p, s, false])
		var c := n * (out_to - ROUND) + along * across
		for i in range(1, 12):
			var p := c + n.rotated(i / 12.0 * PI / 2) * (ROUND + off)
			s += p.distance_to(last)
			last = p
			out.append([p, s, true])
	out.append([out[0][0], s + (out[0][0] as Vector2).distance_to(last), true])
	return out


## A band round the ground between two rings. uv: metres along and up.
func _band(from: float, y0: float, to: float, y1: float, m: Material, corners := true) -> void:
	var a := _ring(from)
	var b := _ring(to)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var up := Vector2(to - from, y1 - y0).length()
	for i in a.size() - 1:
		if not corners and (a[i][2] or a[i + 1][2]):
			continue
		var v := []
		for e in [[a[i], y0, 0.0], [a[i + 1], y0, 0.0], [b[i + 1], y1, up], [b[i], y1, up]]:
			var k: int = i + (1 if v.size() in [1, 2] else 0)
			v.append([Vector3(e[0][0].x, e[1], e[0][0].y), Vector2((a[k][1] + b[k][1]) / 2, e[2])])
		var n: Vector3 = (v[2][0] - v[0][0]).cross(v[1][0] - v[0][0]).normalized()
		for k in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n if n.y >= 0 else -n)
			st.set_uv(v[k][1])
			st.add_vertex(v[k][0])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	add_child(mi)


func _stands() -> void:
	var g: Dictionary = GROUNDS[ground]
	_crowd = _shader("""shader_type spatial; render_mode cull_disabled, unshaded;
uniform vec3 a1; uniform vec3 a2; uniform vec3 b1; uniform vec3 b2; uniform float t; uniform float joy; uniform float lit=.8; varying vec3 w;
float h(vec2 p){p=fract(p*vec2(.1031,.1030));p+=dot(p,p.yx+33.33);return fract((p.x+p.y)*p.x*43.);}
void vertex(){w=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
void fragment(){vec2 g=UV/vec2(.62,.86);vec2 id=floor(g);vec2 f=fract(g);float r=h(id);float q=h(id+77.);
bool lost=w.x>38.;vec3 m=lost?b1:a1;vec3 s=lost?b2:a2;float here=lost?.93-.6*joy:.98;float mood=lost?0.:.25+.75*joy;
float j=abs(sin(t*(4.2+q*2.)+r*40.))*.30*mood*step(.25,q);
vec3 shirt=r<.44?m:(r<.72?s:(r<.86?vec3(.9):vec3(.13,.15,.22)));vec3 skin=q<.72?vec3(.93,.72,.56):vec3(.42,.27,.18);
vec3 c=vec3(.10,.11,.16)+.05*step(f.y,.15);
if(h(id+13.)<here){float bx=abs(f.x-.5);if(bx<.36&&f.y<.46+j)c=shirt*(.75+.3*f.y);
 if(q>.45&&mood>.5&&bx>.33&&bx<.45&&f.y<.80+j&&f.y>.35)c=skin;
 if(length((f-vec2(.5,.60+j))*vec2(1.,1.2))<.2)c=skin*(f.y>.68+j?.3:1.);}
if(mod(id.x,42.)<2.)c=vec3(.34,.35,.38)*(f.y<.5?1.:.8);
vec3 avg=mix(vec3(.1),(m*.46+s*.28+vec3(.22)),here*.72);float far=smoothstep(.45,1.3,max(fwidth(g.x),fwidth(g.y)));
vec2 big=floor(g/3.);avg*=mix(.75+.5*h(big),1.,smoothstep(1.,3.,max(fwidth(g.x),fwidth(g.y))));c=mix(c,avg,far);
c*=lit*(.72+.28*smoothstep(0.,14.,UV.y+6.));float fl=step(.9988-.0012*joy,h(id+floor(t*9.)));ALBEDO=c+vec3(1.)*fl*1.6;}""")
	for k in [["a1", cast.main], ["a2", cast.accent], ["b1", losers.main], ["b2", losers.accent]]:
		_crowd.set_shader_parameter(k[0], Vector3(k[1].r, k[1].g, k[1].b))
	var wall := _plain(Color8(0x6a, 0x70, 0x7c), 0.0, true)
	var last: Array = []
	for tier in g.tiers:
		_band(tier[0], tier[1], tier[2], tier[3], _crowd, g.corners)
		if not last.is_empty():
			_band(tier[0], tier[1] - 2.6, tier[0], tier[1] + 0.6, _boards_material(), g.corners)    # a ribbon board on each tier's front
			_band(last[2], last[3], last[2], tier[1] - 1.0, wall, g.corners)
		else:
			_band(-0.2, 0.0, -0.2, tier[1] + 0.2, wall, g.corners)
		last = tier
	_band(-2.4, 0.2, -2.4, 1.3, _boards_material(), g.corners)
	var roof: Array = g.roof
	_band(roof[0], 0, roof[0], roof[2] - 1.5, _shader("""shader_type spatial; render_mode cull_disabled; uniform vec3 c; uniform float t;
void fragment(){float rib=step(.5,fract(UV.x/6.));float lv=step(.86,fract(UV.y/7.));ALBEDO=mix(vec3(.16,.18,.23),vec3(.30,.32,.38),rib);
float run=.5+.5*sin(UV.x*.05-t*1.6);EMISSION=c*(1.-rib)*.75*run+vec3(1.,.85,.6)*lv*.45;}"""), g.corners)
	var skin: ShaderMaterial = (get_child(get_child_count() - 1) as MeshInstance3D).material_override
	var tint: Color = cast.accent
	skin.set_shader_parameter("c", Vector3(tint.r, tint.g, tint.b))
	_beams.append(skin)
	_band(roof[0], roof[2] - 1.5, roof[1], roof[2] + 1.5, _shader("""shader_type spatial; render_mode cull_disabled;
void fragment(){float rib=smoothstep(.06,.03,abs(fract(UV.x/9.)-.5));ALBEDO=mix(vec3(.62,.66,.74),vec3(.35,.38,.45),rib);
if(!FRONT_FACING){NORMAL=-NORMAL;}EMISSION=vec3(.10,.11,.14);}"""), g.corners)
	_band(roof[1], roof[2] - 0.2, roof[1], roof[2] + 1.6, _plain(Color(1, 0.98, 0.88), 2.2, true), g.corners)      # the lights round its edge
	for x in [-1, 1]:                  # a screen at each end
		if ground < 2:
			var at := Vector3(x * (HALF.x + roof[1] + 1.5), roof[2] - 6.0, 0)
			_box(at, Vector3(0.8, 9, 18), _plain(Color8(0x08, 0x0c, 0x20)))
			var l := _label("%s\n%s" % [cast.name, cup], at - Vector3(x * 0.6, 0, 0), 0.03)
			l.rotation.y = -x * PI / 2
	if ground == 2:                    # a small ground has pylons
		for x in [-1, 1]:
			for z in [-1, 1]:
				_box(Vector3(x * 66, 14, z * 50), Vector3(0.8, 28, 0.8), _plain(Color8(0x90, 0x94, 0x9c)))
				_box(Vector3(x * 66, 29, z * 50), Vector3(5, 3, 5), _plain(Color(1, 0.98, 0.88), 2.0))
	for i in 4:                        # searchlights
		var beam := MeshInstance3D.new()
		var cone := CylinderMesh.new()
		cone.top_radius = 11
		cone.bottom_radius = 0.6
		cone.height = 260
		cone.cap_top = false
		cone.cap_bottom = false
		beam.mesh = cone
		var bm := _plain(Color(0.8, 0.88, 1.0, 0.07), 0.0, true)
		bm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		bm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		bm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		beam.material_override = bm
		beam.position.y = 130
		var foot := Node3D.new()
		foot.position = Vector3([-1, 1, -1, 1][i] * (HALF.x + roof[1]) * 0.85, roof[2], [-1, -1, 1, 1][i] * (HALF.y + roof[1]) * 0.85)
		foot.add_child(beam)
		add_child(foot)
		_beams.append(foot)


func _boards_material() -> ShaderMaterial:
	if _boards == null:
		_boards = _shader("""shader_type spatial; render_mode cull_disabled, unshaded; uniform vec3 a; uniform vec3 b; uniform float t;
void fragment(){float x=UV.x*.09-t*.35;float k=step(.5,fract(x+UV.y*.12));ALBEDO=mix(a,b,k)*(1.05+.2*sin(t*3.));}""")
		_boards.set_shader_parameter("a", Vector3(cast.accent.r, cast.accent.g, cast.accent.b))
		_boards.set_shader_parameter("b", Vector3(0.95, 0.74, 0.2))
	return _boards


func _label(s: String, at: Vector3, px: float) -> Label3D:
	var l := Label3D.new()
	l.text = s
	l.font_size = 96
	l.outline_size = 20
	l.pixel_size = px
	l.position = at
	l.modulate = Color(1, 0.95, 0.75)
	add_child(l)
	return l


func _stage() -> void:
	var tint: Color = cast.accent.darkened(0.2)
	_box(Vector3(0, 0.6, 0), Vector3(24, 1.0, 9), _plain(tint, 0.15))
	_box(Vector3(0, 1.4, -1.8), Vector3(20, 1.4, 4), _plain(tint.darkened(0.2), 0.15))
	for e in [[1.12, 4.5, 24.0], [2.12, 0.2, 20.0]]:
		_box(Vector3(0, e[0], e[1]), Vector3(e[2], 0.12, 0.14), _plain(Cast.GOLD, 1.0))
	for x in [-1, 1]:
		_box(Vector3(x * 13, 5, -3.5), Vector3(0.7, 10, 0.7), _plain(Cast.GOLD, 0.5))
	_box(Vector3(0, 10.3, -3.5), Vector3(28, 2.6, 0.8), _plain(Color8(0x0c, 0x10, 0x24)))
	_words = _label(cup, Vector3(0, 10.3, -3.0), 0.02)
	_label(cup, Vector3(0, 10.3, -4.0), 0.02).rotation.y = PI
	for i in 11:
		var s := Sprite3D.new()
		s.pixel_size = 0.0875 * BIG
		s.centered = false
		s.region_enabled = true
		s.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		s.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		s.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		add_child(s)
		_men.append(s)
	_cup = MeshInstance3D.new()
	_cup.mesh = Cast.mesh(kind)
	var m := Cast.metal()
	m.metallic = 0.35             # the night sky gives it little to mirror
	m.emission_enabled = true
	m.emission = (Cast.GOLD if kind == "world" else Cast.SILVER).darkened(0.62)
	_cup.material_override = m
	_cup.scale = Vector3.ONE * 1.9
	add_child(_cup)
	_light = OmniLight3D.new()
	_light.position = Vector3(3, 9, 8)
	_light.omni_range = 26
	_light.light_energy = 2.5
	add_child(_light)


func _bits(count: int, size: float, bright: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	mm.mesh = q
	mm.instance_count = count
	var m := _plain(Color.WHITE, 0.0, true)
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if bright:
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.material_override = m
	i.custom_aabb = AABB(Vector3(-300, -5, -300), Vector3(600, 400, 600))
	add_child(i)
	return mm


## ---- every frame, from t alone

func _on_path(at: float, col: int) -> Vector3:
	var i := 0
	while i < PATH.size() - 2 and at > float(PATH[i + 1][0]):
		i += 1
	var a: Array = PATH[i]
	var b: Array = PATH[i + 1]
	var before: Array = PATH[maxi(i - 1, 0)]
	var after: Array = PATH[mini(i + 2, PATH.size() - 1)]
	var k: float = clampf((at - a[0]) / (b[0] - a[0]), 0, 1)
	var p: Vector3 = (a[col] as Vector3).cubic_interpolate_in_time(b[col], before[col], after[col], k, b[0] - a[0], before[0] - a[0], after[0] - a[0])
	if col == 1:                  # a lower ground: come over its roof lower
		var high := smoothstep(14.0, 60.0, p.y)
		p.y = lerpf(p.y, p.y * _scale(), high)
	return p


func _process(_d: float) -> void:
	var joy := Cast.ease_in(t, LIFT - 0.1, LIFT + 0.3)
	_cam.position = _on_path(t, 1)
	_cam.look_at(_on_path(t, 2))
	_crowd.set_shader_parameter("t", t)
	_crowd.set_shader_parameter("joy", joy)
	_boards.set_shader_parameter("t", t)
	for i in _beams.size():
		if _beams[i] is ShaderMaterial:
			_beams[i].set_shader_parameter("t", t)
		else:
			_beams[i].rotation = Vector3(0.5 * sin(t * 0.5 + i * 1.7), 0, 0.5 * cos(t * 0.43 + i * 2.1))
	var behind := _cam.position.z < 0.0
	for i in 11:
		var back := i > 4
		var feet := Vector3([0, 1, -1, 2, -2][i] * 4.0 if not back else (-2.5 + (i - 5)) * 3.4, 2.1 if back else 1.1, -2.0 if back else 2.6)
		var up := absf(sin(t * (5 + Cast.h(i)) + i * 1.3))
		var cell: int = Cast.AWAY if behind else Cast.STAND
		if joy > 0.0:
			cell = Cast.ARMS_UP_AWAY if behind else (Cast.LIFT if i == 0 else [Cast.LIFT, Cast.ARMS_UP, Cast.JUMP, Cast.ONE_ARM][(i + int(t * 1.3 + i)) % 4])
			feet.y += up * (0.9 if i > 0 else 0.25)
		elif i == 0 and not behind:
			cell = Cast.HOLD
		elif t > LIFT - 1.6 and not behind and i > 0:
			cell = Cast.HEAD_DOWN
		var f: Array = cast.frame(i, cell)
		var s: Sprite3D = _men[i]
		s.texture = f[0]
		s.region_rect = f[1]
		s.offset = Vector2(-f[1].size.x / 2, 0)
		s.position = feet
		if i == 0:
			var top: float = f[1].size.y * s.pixel_size
			_cup.position = feet + Vector3(0, lerpf(0.35, top - 0.3, joy), 0.45)
	_cup.rotation.y = t * 0.9
	_light.light_energy = 2.0 + 5.0 * maxf(0.0, 1.0 - absf(t - LIFT) * 2.0)
	for i in _paper.instance_count:
		var gun := i % 4
		var age := t - LIFT - Cast.h(i) * 1.0 - (i % 3) * 3.4
		if age <= 0.0:
			_paper.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
			continue
		var k := 1.3 + Cast.h(i + 5)
		var from := Vector3([-13, 13, -13, 13][gun], 1.2, [-5, -5, 5, 5][gun])
		var v := Vector3((-from.x) * 0.9 + (Cast.h(i + 1) - 0.5) * 22, 20 + 24 * Cast.h(i + 2), (-from.z) * 1.0 + (Cast.h(i + 3) - 0.5) * 22)
		var p := from + v * (1 - exp(-k * age)) / k + Vector3(sin(age * 2 + i) * 0.5, -1.7 * age, cos(age * 1.7 + i) * 0.5)
		p.y = maxf(p.y, 0.25)
		var spin := age * (3 + 4 * Cast.h(i + 6)) if p.y > 0.25 else 0.0
		_paper.set_instance_transform(i, Transform3D(Basis.from_euler(Vector3(spin + (PI / 2 if p.y <= 0.25 else 0.0), spin * 0.7, i)), p))
		_paper.set_instance_color(i, cast.paper_colour(i))
	var each := 60
	for b in _sparks.instance_count / each:
		var every := 1.1
		var bursts := _sparks.instance_count / each
		var since := t - LIFT - 0.4 - b * every
		var turn := int(since / (every * bursts)) if since > 0 else 0
		var s := since - turn * every * bursts
		if t < 6.0:                        # some before kick-off, as the camera comes in
			s = t - b * 0.5
			turn = 99
		var n := b * 71 + turn * 13
		var a := Cast.h(n) * TAU
		var roof: float = GROUNDS[ground].roof[2]
		var at := Vector3(cos(a) * 95, roof + 28 + 40 * Cast.h(n + 1), sin(a) * 75)
		var c: Color = [Cast.GOLD, cast.accent.lightened(0.3), Color(1, 0.4, 0.35), Color(0.5, 0.9, 1)][n % 4]
		for i in each:
			var id := b * each + i
			if s <= 0.0 or s > 2.6:
				_sparks.set_instance_transform(id, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
				continue
			var y := 1.0 - 2.0 * (i + 0.5) / each
			var ang := i * 2.39996
			var way := Vector3(cos(ang) * sqrt(1 - y * y), y, sin(ang) * sqrt(1 - y * y))
			_sparks.set_instance_transform(id, Transform3D(Basis(), at + way * 34 * (1 - exp(-1.9 * s)) - Vector3(0, 3.0 * s * s, 0)))
			_sparks.set_instance_color(id, Color(c, clampf(2.0 - s * 0.85, 0, 1)))
