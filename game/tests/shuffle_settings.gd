extends RefCounted
## Options as somebody else might have them, for the long tests (soak_probe, monkey, play_through; 21 Dec): each switch changed one
## time in three, each choice picked at random. Never for the player's own settings: only a test's file or folder.

const CHOICES := {"match": {"view": ["vertical", "horizontal"], "hud": ["floating", "bar"], "control": ["nearest", "original"], "clock": ["match", "original"],
	"tiring": ["stronger", "original"], "levels": ["v2", "original"], "tuning": ["v2", "original"], "lob": ["hold", "original"], "ground": ["by_club", "no_track", "original"],
	"celebration": ["fans", "original"], "wall_distance": ["original", "ten_yards"], "cards": ["fewer", "original"], "substitutions": ["on", "off"],
	"free_kick_aim": ["target", "dots"], "keeper_kits": ["original", "varied"], "crowd_style": ["stadium", "original", "v2"], "single_match": ["normal", "extra_time", "penalties"],
	"pitch": ["norm", "wet", "random"], "keeper_level": [0, 1, 2], "computer_level": [0, 1, 2], "career_level": [0, 1, 2, 3, 4], "scanner": ["auto"]},
	"teams": {"career_results": ["v2", "original"], "intl_results": ["v2", "original"]},
	"display": {"menu_style": ["modern", "modern", "original"], "currency": ["gbp", "eur", "usd"], "menu_background": ["pitch", "mix", "stadium", "random"]}}


## Returns what was changed from the defaults, in words.
static func shuffle(r: RandomNumberGenerator) -> String:
	var said := []
	for section in ["match", "teams", "display"]:
		for k in Settings.DEFAULTS[section]:
			var was = Settings.DEFAULTS[section][k]
			var now = was
			if CHOICES[section].has(k):
				now = CHOICES[section][k][r.randi() % CHOICES[section][k].size()]
			elif was is bool and not k in ["fullscreen", "vsync"] and r.randf() < 0.33:
				now = not was
			else:
				continue
			Settings.set_value(section, k, now)
			if now != was:
				said.append("%s=%s" % [k, now])
	return ", ".join(said)
