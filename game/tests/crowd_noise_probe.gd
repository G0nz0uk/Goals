extends SceneTree
## The Stadium crowd generator (crowd_noise.gd): how long a second of it takes to make, and its
## loudness at a quiet and an excited level, with and without a cheer.
##   godot --headless --path game --script res://tests/crowd_noise_probe.gd
func _init() -> void:
	var n = load("res://scripts/audio/crowd_noise.gd").new()
	n._sources = {}
	for name in ["cheersv2", "nearclap", "chant10"]:
		var raw := OriginalBinary.file(name + ".abs")
		var f := PackedFloat32Array()
		f.resize(raw.size())
		for i in raw.size():
			var v := int(raw[i])
			f[i] = float(v - 256 if v > 127 else v) / 128.0
		n._sources[name] = f
	for setting in [[0.3, false], [1.0, false], [0.3, true]]:
		n.level = setting[0]
		n._level = setting[0]
		if setting[1]:
			n.cheer(0.8, 2.0, 2.0)
		var t0 := Time.get_ticks_usec()
		var sum := 0.0
		var count := 0
		for b in 125:   # 2 s at 16000 Hz, 256 a block
			n._block(256)
			if b >= 25:
				for v in n.last_block:
					sum += v.x * v.x
					count += 1
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		print("level %.1f cheer %s: RMS %.3f, %.0f ms for 2 s of sound (%.1f%% of a core)" % [setting[0], setting[1], sqrt(sum / count), ms, ms / 20.0])
	n.free()
	quit()
