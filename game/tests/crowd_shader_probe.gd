extends SceneTree
## The crowd shader's quick check (reaches()) passes by fans who can't be at a dot. The pictures with and without it
## must be the same, dot for dot. Needs a graphics card, so it isn't in run_tests.ps1:
##   godot --path game --resolution 320x200 --script res://tests/crowd_shader_probe.gd
const V2Crowd := preload("res://scripts/match/v2_crowd.gd")

func _initialize() -> void:
	if DisplayServer.get_name() == "headless":
		print("crowd shader: needs a graphics card, skipped")
		quit()
		return
	var moods := {
		"quiet": {}, "ball near": {"level": 0.55}, "a chance": {"level": 0.75}, "all up": {"level": 1.0},
		"singing": {"chant": 1.0}, "song fading": {"chant": 0.4}, "applause": {"applause": Vector2(0.85, 0.3)},
		"clapped off": {"applaud": Vector2(0.5, 0.9)}, "going home": {"leave": Vector2(0.5, 0.2)},
		"goal": {"joy": Vector2(1, 0), "joy_age": Vector2(3, 100), "level": 1.0}}
	var failures := 0
	var pictures := 0
	for view in 4:
		for style in 3:              # straight, round, angled
			for snow in [false, true]:
				if snow and style != 1: continue
				V2Crowd.winter = snow
				V2Crowd.scarves = ["Wolverhampton Wanderers", "Middlesbrough"]   # a long name and a short one
				V2Crowd.flags = 6
				var side: bool = view >= 2
				var size := Vector2i(110, 300) if side else Vector2i(300, 110)
				var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
				img.fill(Color8(40, 40, 60))
				var crowd := PackedInt32Array(range(size.x * size.y))
				var curve := V2Crowd.STRAIGHT if style == 0 else Vector3(100, 1e6, 170 if view in [0, 2] else -60)
				var band: Dictionary = V2Crowd.band(img, crowd, view, [Color.RED, Color.WHITE], [Color.BLUE, Color.YELLOW], Color8(180, 60, 30),
					0.93, 5 + view, Vector2(0.6, 1.0), Rect2i(), PackedInt32Array(), curve, style == 2)
				root.add_child(band.viewport)
				var mat: ShaderMaterial = band.material
				var base := {"level": 0.3, "joy": Vector2.ZERO, "joy_age": Vector2(100, 100), "chant": 0.0, "applaud": Vector2.ZERO, "applause": Vector2.ZERO, "leave": Vector2.ZERO}
				for mood in moods:
					for p in base:
						mat.set_shader_parameter(p, moods[mood].get(p, base[p]))
					for t in [3.0, 10.37, 17.9, 31.21]:
						mat.set_shader_parameter("time", t)
						var two := []
						for quick in [true, false]:
							mat.set_shader_parameter("quick", quick)
							await process_frame
							await RenderingServer.frame_post_draw
							two.append((band.viewport as SubViewport).get_texture().get_image())
						pictures += 1
						if two[0].get_data() != two[1].get_data():
							failures += 1
							var n := 0
							var at := Vector2i(-1, -1)
							for y in two[0].get_height():
								for x in two[0].get_width():
									if two[0].get_pixel(x, y) != two[1].get_pixel(x, y):
										n += 1
										at = Vector2i(x, y)
							if failures <= 12:
								print("  FAIL view %d style %d snow %s, %s at %.2f s: %d dots differ, one at %s" % [view, style, snow, mood, t, n, at])
						elif pictures == 1 and two[0].get_pixel(150, 100).a == 0.0:
							print("  (empty picture?)")
				band.viewport.queue_free()
	print("crowd shader: %d pictures, %d failures" % [pictures, failures])
	quit(1 if failures > 0 else 0)
