extends SceneTree
## Lists the original's sound effect records (SoundBank) with their samples' sizes.
func _init() -> void:
	var b := SoundBank.new()
	b._effects = SoundBank.effects()
	for i in b._effects.size():
		var e: Dictionary = b._effects[i]
		var s: AudioStreamWAV = b.stream_for(int(e.get("sample", -1))) if not e.is_empty() else null
		print(b.describe(i), "  bytes ", s.data.size() if s else -1)
	b.free()
	quit()
