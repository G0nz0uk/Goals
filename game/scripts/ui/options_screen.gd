extends Control
## Options: display, match defaults, sound and controls. Changes apply and save immediately.

signal back

const KEY_ACTIONS := [["up", "Up"], ["down", "Down"], ["left", "Left"], ["right", "Right"], ["fire", "Fire"]]

var _waiting_key := ""          # action waiting for a key press
var _waiting_pad := false       # waiting for a pad button
var _key_buttons := {}
var _pad_label: Label
var _status: Label


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var scroll := ScrollContainer.new()
	scroll.follow_focus = true  # pad / keys: the page scrolls to the focused option
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED  # never sideways
	scroll.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 16)
	add_child(scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = SIZE_SHRINK_CENTER | SIZE_EXPAND
	root.custom_minimum_size = Vector2(COLUMN, 0)
	root.add_theme_constant_override("separation", 14)
	scroll.add_child(root)
	var title := Label.new()
	title.text = "Options"
	title.theme_type_variation = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(title)

	var display := _section(root, "Display")
	_check(display, "Fullscreen", "display", "fullscreen")
	_check(display, "V-sync (smooth frame pacing; off allows frame rates above the monitor's)", "display", "vsync")
	var fps_names := PackedStringArray()
	for f in Settings.FPS_CHOICES:
		fps_names.append("Unlimited" if f == 0 else "%d fps" % f)
	_choice(display, "Frame-rate cap", fps_names, Settings.FPS_CHOICES.find(int(Settings.get_value("display", "max_fps"))),
		func(i): Settings.set_value("display", "max_fps", Settings.FPS_CHOICES[i]); Settings.apply())
	var menu_sizes := ["large", "medium", "small"]
	_choice(display, "Menu size (v2's own pages, such as this one and Choose Teams; the original's screens and the match keep their size)", PackedStringArray(["Large", "Medium", "Small"]),
		maxi(0, menu_sizes.find(str(Settings.get_value("display", "menu_size")))),
		func(i): Settings.set_value("display", "menu_size", menu_sizes[i]); get_window().content_scale_factor = Settings.menu_scale())
	var styles := ["modern", "original"]
	_choice(display, "Menu style (modern: v2's high-resolution menus; original: the Amiga screens as the original drew them)", PackedStringArray(["Modern", "Original"]),
		maxi(0, styles.find(str(Settings.get_value("display", "menu_style")))),
		func(i): Settings.set_value("display", "menu_style", styles[i]))
	var currencies := ["gbp", "eur", "usd"]
	_choice(display, "Money (values, wages, budgets and fees; kept in pounds and converted at fixed rates: €1.17, $1.27 to the pound)", PackedStringArray(["Pounds (£)", "Euros (€)", "Dollars ($)"]),
		maxi(0, currencies.find(str(Settings.get_value("display", "currency")))),
		func(i): Settings.set_value("display", "currency", currencies[i]))

	var team_lists := _section(root, "Teams")
	_check(team_lists, "Disk teams (the original's 1992 teams in Single Match, the League and Edit Teams, beside the 2026/27 teams)", "teams", "disk_teams")
	_player_file(team_lists)
	_check(team_lists, "Club strengths from the reference (v2: data/club_reference.json, predicted 2026/27 tables, ClubElo, top speeds and player values: the players' skills are set to match; off: the squads as imported. New 2026/27 careers, ratings, skills and values)", "teams", "club_strengths")
	var results := ["v2", "original"]
	_choice(team_lists, "2026/27 career results for matches you don't play (v2: club strengths with a home advantage; original: the original's computer-match formula from every player's skills, no home advantage)", PackedStringArray(["v2", "Original"]),
		maxi(0, results.find(str(Settings.get_value("teams", "career_results")))),
		func(i): Settings.set_value("teams", "career_results", results[i]))
	var quick := ["original", "v2"]
	_choice(team_lists, "League and Cup results for matches nobody plays (original: the original's computer-match formula, no home advantage, frequent upsets; v2: the same team ratings with a home advantage, a wider gap between strong and weak teams and fewer freak scores)", PackedStringArray(["Original", "v2"]),
		maxi(0, quick.find(str(Settings.get_value("teams", "quick_results")))),
		func(i): Settings.set_value("teams", "quick_results", quick[i]))
	var intl := ["v2", "original"]
	_choice(team_lists, "International results for matches nobody plays (v2: from the two teams' overall ratings, so a much better side nearly always wins; original: the original's computer-match formula, with frequent upsets)", PackedStringArray(["v2", "Original"]),
		maxi(0, intl.find(str(Settings.get_value("teams", "intl_results")))),
		func(i): Settings.set_value("teams", "intl_results", intl[i]))
	_check(team_lists, "Russia in International tournaments (off: left out, as in real competitions at present; tournaments already started keep their teams)", "teams", "russia")
	_check(team_lists, "Edited squads in the career (new 2026/27 careers start with your team editor and CSV changes to the 2026/27 teams; careers already started keep theirs)", "teams", "career_edits")
	_check(team_lists, "Computer transfers (v2: in the 2026/27 career's transfer windows the other clubs buy and sell among themselves)", "teams", "computer_transfers")
	_check(team_lists, "Offers for your players (v2: in the transfer windows other clubs bid for your players; you accept or turn them down)", "teams", "computer_bids")

	var rules := _section(root, "Match")
	var lengths := PackedStringArray()
	for n in MatchFlow.LENGTH_NAMES:
		lengths.append(n + " min")
	_choice(rules, "Match length", lengths, int(Settings.get_value("match", "length")),
		func(i): Settings.set_value("match", "length", i))
	_choice(rules, "Player selection (nearest: control goes to the man nearest the ball; original: keeps your man within 60 px)", PackedStringArray(["Nearest (v2)", "Original"]),
		1 if Settings.get_value("match", "control") == "original" else 0,
		func(i): Settings.set_value("match", "control", "original" if i == 1 else "nearest"))
	_check(rules, "Wind (each match starts with a random wind, as the original's Wind On)", "match", "wind")
	_check(rules, "Referee and wind affect play (original; off: no wind, fixed foul threshold)", "match", "conditions_in_play")
	_check(rules, "Walk-out (teams walk out and line up before each half, as the original)", "match", "walk_out")

	var screen := _section(root, "Match screen")
	_choice(screen, "View", PackedStringArray(["Vertical (original)", "Horizontal"]),
		1 if Settings.get_value("match", "view") == "horizontal" else 0,
		func(i): Settings.set_value("match", "view", "horizontal" if i == 1 else "vertical"))
	var zooms := [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]
	var zoom_names := PackedStringArray()
	for z in zooms:
		zoom_names.append("%sx" % str(z))
	_choice(screen, "Default zoom", zoom_names, maxi(0, zooms.find(float(Settings.get_value("match", "zoom")))),
		func(i): Settings.set_value("match", "zoom", zooms[i]))
	_check(screen, "Auto zoom (zoom out for goal kicks and penalties: the original's Scale: Auto)", "match", "auto_zoom")
	_choice(screen, "Look (smooth: interpolated, sub-pixel; original: whole pixels at 50 Hz)", PackedStringArray(["Smooth", "Original"]),
		1 if Settings.get_value("match", "original_look") else 0,
		func(i): Settings.set_value("match", "original_look", i == 1))
	_choice(screen, "Clock", PackedStringArray(["Match time (0-90)", "Original (time left)"]),
		1 if Settings.get_value("match", "clock") == "original" else 0,
		func(i): Settings.set_value("match", "clock", "original" if i == 1 else "match"))
	_choice(screen, "Score display (floating: no bar, like the Mega Drive version)", PackedStringArray(["Floating", "Bar (original)"]),
		1 if Settings.get_value("match", "hud") == "bar" else 0,
		func(i): Settings.set_value("match", "hud", "bar" if i == 1 else "floating"))
	var bars := [1.0, 0.75, 0.5, 0.3]
	_choice(screen, "Score bar", PackedStringArray(["Solid (original)", "Dark", "See-through", "Light"]),
		maxi(0, bars.find(snappedf(float(Settings.get_value("match", "bar_alpha")), 0.01))),
		func(i): Settings.set_value("match", "bar_alpha", bars[i]))
	var radar_sizes := [1.0, 1.5, 2.0, 2.5]
	_choice(screen, "Radar size (in a match: R or right-stick click)", PackedStringArray(["1x (original)", "1.5x", "2x", "2.5x"]),
		maxi(0, radar_sizes.find(float(Settings.get_value("match", "radar_size")))),
		func(i): Settings.set_value("match", "radar_size", radar_sizes[i]))
	var alphas := [1.0, 0.8, 0.6, 0.4]
	_choice(screen, "Half/full-time backdrop", PackedStringArray(["Black (original)", "Dark", "See-through", "Light"]),
		maxi(0, alphas.find(snappedf(float(Settings.get_value("match", "overlay_alpha")), 0.01))),
		func(i): Settings.set_value("match", "overlay_alpha", alphas[i]))
	_check(screen, "Team names in the messages (THROW-IN TO ABERDEEN; the original says PLAYER 1 and COMPUTER)", "match", "team_names")
	_check(screen, "Shirt number under your player (v2, after the Mega Drive version)", "match", "player_marker")
	_check(screen, "Show frames per second", "match", "show_fps")

	var looks := _section(root, "Players and ball (v2)")
	_check(looks, "Varied looks (skin, hair and eye colours, and blinking; the original's players all look alike)", "match", "varied_looks")
	_check(looks, "Keeper gloves (keepers wear white gloves)", "match", "keeper_gloves")
	var keeper_kits := ["original", "varied"]
	_choice(looks, "Keepers' kits (varied: each keeper in a colour that doesn't clash with either team or the other keeper)", PackedStringArray(["Green (original)", "Varied"]),
		maxi(0, keeper_kits.find(str(Settings.get_value("match", "keeper_kits")))),
		func(i): Settings.set_value("match", "keeper_kits", keeper_kits[i]))
	_check(looks, "Shirt numbers on the back (off by default from 1.2.5)", "match", "kit_details")
	_check(looks, "Shaded kits (a light side and a dark side, as the Mega Drive version; the original's are flat)", "match", "kit_shading")
	_check(looks, "Rolling ball (the ball turns as it travels; the original's doesn't)", "match", "rolling_ball")
	_check(looks, "Pitch marks (a little mud where keepers dive and players slide, for the rest of the match)", "match", "pitch_marks")
	var crowd_sizes := [0.85, 1.0, 1.2, 1.4]
	_choice(looks, "Crowd size against the players", PackedStringArray(["Smaller", "Small (before 1.2.10)", "Bigger", "As big as the players (default)"]),
		maxi(0, crowd_sizes.find(snappedf(float(Settings.get_value("match", "crowd_size")), 0.01))),
		func(i): Settings.set_value("match", "crowd_size", crowd_sizes[i]))
	_check(looks, "Police and stewards by the crowd", "match", "touchline_people")
	_check(looks, "Dugouts (the managers, coaches and substitutes by the touchline)", "match", "dugouts")
	# LED advertising boards: off, at the big clubs' grounds, or at every ground (andre, 14 Dec).
	var led_now = Settings.get_value("match", "led_boards")
	_choice(looks, "LED advertising boards (animated adverts, the score, GOAL!)",
		PackedStringArray(["Off (printed boards)", "Big clubs' grounds", "Every ground"]),
		2 if (led_now is String and led_now == "all") else (1 if (led_now is bool and led_now) else 0),
		func(i): Settings.set_value("match", "led_boards", [false, true, "all"][i]))
	_check(looks, "Printed adverts at the other grounds (made-up shops and firms; worn or blank boards at really small grounds)", "match", "ground_adverts")
	_check(looks, "The referee holds up his yellow and red cards", "match", "referee_cards")
	var evenings := ["off", "sometimes", "always"]
	_choice(looks, "Evening matches (experimental: floodlights, dark stands and roofs)", PackedStringArray(["Off", "Now and then (one in four)", "Always"]),
		maxi(0, evenings.find(str(Settings.get_value("match", "evening")))),
		func(i): Settings.set_value("match", "evening", evenings[i]))
	_check(looks, "Referee on the pitch (keeps up with play; the original's referee isn't seen)", "match", "referee_on_pitch")
	_check(looks, "Weather (rain falls on a wet pitch, snow on a snow pitch)", "match", "weather")
	_check(looks, "Stadium shadow (on a dry day the main stand shades one side of the pitch)", "match", "stadium_shadow")
	_check(looks, "Weather changes during a match (a passing shower, rain or snow stopping; the pitch plays as it started)", "match", "weather_changes")
	_check(looks, "Animated crowd (the crowd moves, in lots of colours, and goes wild after a goal)", "match", "animated_crowd")
	_graphics_pack(looks)
	var grounds := ["by_club", "no_track", "original"]
	_choice(rules, "Grounds (v2: stands up to the pitch, no running track; by club: smaller clubs have smaller, emptier grounds)", PackedStringArray(["By club", "No track", "Original (running track)"]),
		maxi(0, grounds.find(str(Settings.get_value("match", "ground")))),
		func(i): Settings.set_value("match", "ground", grounds[i]))
	var subs_choices := ["on", "off"]
	_choice(rules, "Substitutions (v2: up to 3 from a bench of 5; U or left-stick click at a stoppage; injured players are replaced)", PackedStringArray(["On", "Off"]),
		maxi(0, subs_choices.find(str(Settings.get_value("match", "substitutions")))),
		func(i): Settings.set_value("match", "substitutions", subs_choices[i]))
	var tiring := ["stronger", "original"]
	_choice(rules, "Tiring (original: players barely tire; v2: low-stamina players slow down a lot by the end)", PackedStringArray(["Stronger (v2)", "Original"]),
		maxi(0, tiring.find(str(Settings.get_value("match", "tiring")))),
		func(i): Settings.set_value("match", "tiring", tiring[i]))
	var walls := ["original", "ten_yards"]
	_choice(rules, "Free-kick walls (original: about 14 yards from the ball; v2: 10 yards)", PackedStringArray(["Original", "10 yards (v2)"]),
		maxi(0, walls.find(str(Settings.get_value("match", "wall_distance")))),
		func(i): Settings.set_value("match", "wall_distance", walls[i]))
	var celebrations := ["fans", "original"]
	_choice(rules, "Goal celebrations (v2: the scorer and a few team-mates run to their own fans; original: the scorer celebrates where he is)", PackedStringArray(["To the fans (v2)", "Original"]),
		maxi(0, celebrations.find(str(Settings.get_value("match", "celebration")))),
		func(i): Settings.set_value("match", "celebration", celebrations[i]))
	_check(rules, "Career pitches and wind by season (wet, muddy and windy in winter, snow in colder countries, dry in summer)", "match", "career_pitches")
	var tunings := ["v2", "original"]
	_choice(rules, "Match balance (v2: keepers reach further for saves and passes can go astray, for fewer goals and more throw-ins; original: as the original plays)", PackedStringArray(["v2", "Original"]),
		maxi(0, tunings.find(str(Settings.get_value("match", "tuning")))),
		func(i): Settings.set_value("match", "tuning", tunings[i]))
	var card_modes := ["fewer", "original"]
	_choice(rules, "Cards (original: about 1 foul in 5 is a yellow card and 1 in 4 a red; fewer: 1 in 8 a yellow and 1 in 35 a red)", PackedStringArray(["Fewer (v2)", "Original"]),
		maxi(0, card_modes.find(str(Settings.get_value("match", "cards")))),
		func(i): Settings.set_value("match", "cards", card_modes[i]))
	_check(rules, "A fire tap just before the ball reaches the player still shoots (off: only with the ball at his feet, as the original seems to)", "match", "tap_buffer")
	var lob_modes := ["hold", "original"]
	_choice(rules, "Chip button, B or L (hold: a tap is the original chip, hold it for a higher, longer lob; original: the stick one way then the other)", PackedStringArray(["Hold for height (v2)", "Original chip"]),
		maxi(0, lob_modes.find(str(Settings.get_value("match", "lob")))),
		func(i): Settings.set_value("match", "lob", lob_modes[i]))
	_check(rules, "Choose the referee, pitch and wind in league, cup and career matches (off: the competition sets them)", "match", "choose_in_competitions")
	_check(rules, "Marks over players: a red cross when injured, a bar when tired", "match", "condition_marks")
	_check(rules, "Very tired players make mistakes and can pull up injured (stronger tiring)", "match", "tired_effects")
	_check(rules, "Rough play: tired players, and some teams well behind, foul more", "match", "rough_play")
	_check(rules, "A shot that goes in off the keeper or a defender is the shooter's goal (the original's: an own goal)", "match", "keeper_touch_scorer")
	_check(rules, "Players walk to their places at corners (off: they are put there at once)", "match", "corner_walk")
	_check(rules, "Corner taker walks back and runs up to the ball (the original's; off: he stands at the ball)", "match", "corner_runup")
	_check(rules, "Skills count for more: passes stray with the passer's passing, shooting skill matters more and the best shooters hit it harder (off: the original, where every pass is exact)", "match", "skill_effects")
	var level_styles := ["v2", "original"]
	_choice(rules, "Levels: v2's (speeds kept close and slower; a higher level makes the computer pass, chase and decide better) or the original's (the level is the match speed: ACE is very fast)", PackedStringArray(["v2", "Original"]),
		maxi(0, level_styles.find(str(Settings.get_value("match", "levels")))),
		func(i): Settings.set_value("match", "levels", level_styles[i]))
	_choice(rules, "Career level: the level of your career matches, for both sides", PackedStringArray(["Novice", "Amateur", "Semi-Pro", "Pro", "Ace"]),
		clampi(int(Settings.get_value("match", "career_level")), 0, 4),
		func(i): Settings.set_value("match", "career_level", i))
	_check(rules, "Star players (rated 85 and over) keep the ball closer when they dribble and turn with it more easily (off: the original's touch for everyone)", "match", "star_control")
	_check(rules, "Off the bar: a ball that hits the crossbar and bounces back out is no goal, nor is one the keeper catches on the line (the original gives both)", "match", "bar_rebound")
	_check(rules, "Best eleven: each side plays its best players in its best formation (the original plays the team file's first eleven in its own tactic)", "match", "best_eleven")
	_check(rules, "Keepers come out: a keeper runs off his line to meet a man running at goal, better keepers sooner (the original's stays on his line until the ball is in his box)", "match", "keeper_rush")
	_check(looks, "Shirt numbers by position (defenders from 2, then midfielders, forwards up to 11, and team lists in that order; off: the team file's shirts)", "match", "position_numbers")
	_check(rules, "Curl shots: hold the stick to one side after a shot and it curls in a smooth arc, as a free kick does (up to about 20 degrees), in place of the original's short sideways push", "match", "shot_bend")
	_check(rules, "Keeper rolls it out (while your keeper holds the ball, fire rolls it to the team-mate you point at; v2, not in the original)", "match", "keeper_roll")
	_check(rules, "Highlights: every goal again in slow motion at full time (Enter: next goal, Esc: skip them)", "match", "highlights")
	var hl_views := ["same", "other", "both"]
	_choice(rules, "Highlights' view", PackedStringArray(["As the match was played", "The other view (up the screen or across it)", "Both, one after the other"]),
		maxi(0, hl_views.find(str(Settings.get_value("match", "highlights_view")))),
		func(i): Settings.set_value("match", "highlights_view", hl_views[i]))
	_check(rules, "Bumpy pitches at small grounds (v2: you can't see the bumps; a pass along the ground may bobble up. Not in LAN matches)", "match", "small_ground_bumps")
	_check(rules, "Throw-ins: a throw that doesn't come onto the pitch is taken again (off: the original, the ball stays out of play)", "match", "throw_retake")
	_check(rules, "Penalty keepers guess: the computer's keeper picks left, right or the middle as the kick is struck, better keepers right a little more often (the original's waits and follows the ball)", "match", "penalty_guess")
	_check(rules, "Corner aim colours: the aim dots at your corners turn green when the cross drops into the box, white if short, red if too long", "match", "corner_aim_colours")
	_choice(rules, "Free kicks at goal, yours and the computer's (mark: put a mark in the goal, hold fire for the power bar, curl it with the stick, B or L to cross instead; original: the angle, loft and power by the dots)", PackedStringArray(["Mark and power bar (v2)", "Original aim"]),
		0 if Settings.get_value("match", "free_kick_aim") == "target" else 1,
		func(i): Settings.set_value("match", "free_kick_aim", ["target", "dots"][i]))
	_check(rules, "Free-kick bend and dip (original aim): the stick bends and dips your free kicks twice as much, for longer (the original's aftertouch otherwise)", "match", "free_kick_aftertouch")
	_check(rules, "Free kicks: the other side stands 10 yards back, and your free kick waits a moment with the taker at the ball (off: v2 1.2.9, play on at once)", "match", "free_kick_distance")
	_check(rules, "Penalties: the taker waits at the spot for the referee's whistle (off: the original, taken half a second after it's given)", "match", "penalty_pause")
	_check(rules, "Longer goal celebrations (3 s more before the scorer's name and the replay; off: the original's timing)", "match", "long_celebration")
	_check(rules, "Keepers sometimes tip hard shots round the post, over the bar or onto the woodwork (the original's keepers catch them or knock them back out)", "match", "keeper_tips")
	_check(rules, "Defenders step out to meet the man on the ball (in the original only the player nearest the ball chases it)", "match", "close_down")
	_check(rules, "Injured players hobble off and are replaced, hurt ones too, while there are substitutes (the original replaces only the badly injured, where he lies)", "match", "injury_subs")
	_check(rules, "Kick-off aim stays where you last pointed (the original's goes back to a long ball forward when the stick is let go)", "match", "kickoff_aim_held")
	_check(rules, "Added time on the clock (v2: the clock runs on through stoppages and the time comes back as 45+1, 45+2 ...; the half lasts as long; off: the clock stops, as the original's does)", "match", "added_time")
	_check(rules, "Short kick-off passes to the team-mate beside you (the original taps it square, loose, and keeps you on the taker)", "match", "kickoff_pass")
	_check(rules, "Ball stops at the boards and stands once it's out (the original's runs on through them)", "match", "ball_stops_at_stand")
	_check(rules, "Line-ups before kick-off (both teams side by side, after Sensible World of Soccer)", "match", "team_sheet")

	var sound := _section(root, "Sound")
	var vol_row := _row(sound, "Volume", "")
	var vol := HSlider.new()
	vol.min_value = 0
	vol.max_value = 1
	vol.step = 0.05
	vol.value = float(Settings.get_value("sound", "volume"))
	vol.custom_minimum_size = Vector2(CONTROL_WIDTH, 24)
	vol.size_flags_vertical = SIZE_SHRINK_CENTER
	vol.value_changed.connect(func(v): Settings.set_value("sound", "volume", v); Settings.apply())
	vol_row.add_child(vol)
	var seps := [100, 70, 40, 0]
	_choice(sound, "Stereo: the Amiga plays channels 0 and 3 on the left and 1 and 2 on the right. 100%: as an Amiga; 70%: as WinUAE by default, easier on headphones; 0%: mono", PackedStringArray(["100%", "70%", "40%", "Mono"]),
		maxi(0, seps.find(int(Settings.get_value("sound", "stereo")))),
		func(i): Settings.set_value("sound", "stereo", seps[i]))
	_check(sound, "Menu music (plays music/menu.wav from the save folder, when there is one)", "sound", "menu_music")
	_check(sound, "Crowd sound (the original's CROWD FX)", "match", "crowd")
	var crowd_styles := ["stadium", "original", "v2"]
	_choice(sound, "Crowd: Stadium (the original's crowd with singing and cheering that rises as a team attacks, and big reactions to saves, the post and goals), the original's own (a murmur that builds near the goals, gasps at saves and near misses) or v2's earlier one", PackedStringArray(["Stadium", "Original", "v2"]),
		maxi(0, crowd_styles.find(str(Settings.get_value("match", "crowd_style")))),
		func(i): Settings.set_value("match", "crowd_style", crowd_styles[i]))

	var controls := _section(root, "Controls")
	var info := Label.new()
	info.text = "Built in: WASD or arrows to move, K or Space for fire. Add your own keys below: choose one, then press a key (Backspace clears)."
	info.theme_type_variation = "Note"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	controls.add_child(info)
	for a in KEY_ACTIONS:
		var row := _row(controls, a[1], "")
		var b := Button.new()
		b.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
		b.pressed.connect(func(): _waiting_key = a[0]; _waiting_pad = false; _refresh())
		row.add_child(b)
		_key_buttons[a[0]] = b
	var pad_row := HBoxContainer.new()
	pad_row.add_theme_constant_override("separation", 16)
	controls.add_child(pad_row)
	_pad_label = Label.new()
	_pad_label.size_flags_horizontal = SIZE_EXPAND_FILL
	_pad_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pad_row.add_child(_pad_label)
	var pad_button := Button.new()
	pad_button.text = "Set pad fire"
	pad_button.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	pad_button.size_flags_vertical = SIZE_SHRINK_BEGIN
	pad_button.pressed.connect(func(): _waiting_pad = true; _waiting_key = ""; _refresh())
	pad_row.add_child(pad_button)

	_status = Label.new()
	_status.theme_type_variation = "Note"
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(_status)
	var back_button := Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(240, 0)
	back_button.size_flags_horizontal = SIZE_SHRINK_CENTER
	back_button.pressed.connect(func(): back.emit())
	root.add_child(back_button)
	Input.joy_connection_changed.connect(_on_joy_changed)
	tree_exiting.connect(func() -> void:
		if Input.joy_connection_changed.is_connected(_on_joy_changed):
			Input.joy_connection_changed.disconnect(_on_joy_changed))
	_refresh()


const COLUMN := 900             # the page's width: readable lines; the scroll never goes sideways
const CONTROL_WIDTH := 330      # every control in one column on the right


func _on_joy_changed(_device: int, _connected: bool) -> void:
	_refresh()


## A green bevelled panel with an orange heading; returns the box its rows go in.
func _section(parent: Node, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var h := Label.new()
	h.text = heading
	h.theme_type_variation = "Heading"
	box.add_child(h)
	return box


## "Name (explanation)" or "Name: explanation" -> [name, explanation].
func _split(text: String) -> PackedStringArray:
	var paren := text.find(" (")
	var colon := text.find(": ")
	if paren >= 0 and (colon < 0 or paren < colon) and text.ends_with(")"):
		return PackedStringArray([text.left(paren), text.substr(paren + 2, text.length() - paren - 3)])
	if colon >= 0:
		return PackedStringArray([text.left(colon), text.substr(colon + 2)])
	return PackedStringArray([text, ""])


## A row: the name, with a note under it in the small font, on the left; the caller adds the
## control on the right.
func _row(parent: Node, name_text: String, note: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	var l := Label.new()
	l.text = name_text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_child(l)
	if note != "":
		var n := Label.new()
		n.text = note
		n.theme_type_variation = "Note"
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		words.add_child(n)
	return row


## Graphics pack (GraphicsPack): None or a folder in user://packs/graphics; MAKE A TEMPLATE writes
## the disk's images into a new folder to draw over, and OPEN FOLDER shows it.
func _graphics_pack(parent: Node) -> void:
	var packs := [""] + GraphicsPack.names()
	var labels := PackedStringArray(packs.map(func(n): return "None (the disk's)" if n == "" else String(n)))
	_choice(parent, "Graphics pack (replacement players, keepers, ball or pitches: PNG files in your packs folder, see its README)", labels,
		maxi(0, packs.find(str(Settings.get_value("display", "graphics_pack")))),
		func(i): Settings.set_value("display", "graphics_pack", packs[i]); OriginalAssets.clear_images())
	var row := _row(parent, "Make a graphics pack", "Writes your disks' players, keepers, ball and pitches into a new pack folder to draw over (they stay on this computer)")
	var buttons := HBoxContainer.new()
	buttons.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	buttons.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(buttons)
	var make := Button.new()
	make.text = "Make a template"
	make.size_flags_horizontal = SIZE_EXPAND_FILL
	make.pressed.connect(func():
		var n := GraphicsPack.make_template()
		make.text = ("Made: " + n) if n != "" else "No disks imported"
		if n != "":
			OS.shell_open(ProjectSettings.globalize_path(GraphicsPack.root.path_join(n))))
	buttons.add_child(make)
	var open := Button.new()
	open.text = "Open folder"
	open.pressed.connect(func():
		DirAccess.make_dir_recursive_absolute(GraphicsPack.root)
		OS.shell_open(ProjectSettings.globalize_path(GraphicsPack.root)))
	buttons.add_child(open)


## andre's player file (PlayerFile): import a CSV, and use it or not.
func _player_file(parent: Node) -> void:
	_check(parent, "Your player file (v2: players' skills from your own CSV, only the attributes Goal! has: sprint speed, stamina, strength, aggression, passing, finishing, tackling, keeping; off: the squads' own)", "teams", "player_file")
	var n := PlayerFile.count()
	var row := _row(parent, "Import a player file", "A CSV with a row a player (first_name, last_name, club, attributes 0-99). Kept on this computer only")
	var b := Button.new()
	b.text = ("%d players imported: import again" % n) if n > 0 else "Choose a CSV file"
	b.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	b.size_flags_vertical = SIZE_SHRINK_BEGIN
	b.pressed.connect(func():
		var dlg := FileDialog.new()
		dlg.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		dlg.access = FileDialog.ACCESS_FILESYSTEM
		dlg.filters = PackedStringArray(["*.csv ; Player files"])
		dlg.use_native_dialog = not Settings.is_steam_deck()   # the Deck's own (portal) dialog misbehaved in Game Mode (andre, 7 Dec)
		dlg.file_selected.connect(func(path: String):
			b.text = "Reading..."
			var r := PlayerFile.import(path)
			b.text = ("%d players imported: import again" % int(r.players)) if r.ok else String(r.error))
		add_child(dlg)
		dlg.popup_centered_ratio(0.7))
	row.add_child(b)


func _check(parent: Node, text: String, section: String, key: String) -> void:
	var parts := _split(text)
	var row := _row(parent, parts[0], parts[1])
	var c := CheckBox.new()
	var on := bool(Settings.get_value(section, key))
	c.text = "On" if on else "Off"
	c.button_pressed = on
	c.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	c.size_flags_vertical = SIZE_SHRINK_BEGIN
	c.toggled.connect(func(now): c.text = "On" if now else "Off"; Settings.set_value(section, key, now); Settings.apply())
	row.add_child(c)


func _choice(parent: Node, text: String, items: PackedStringArray, selected: int, on_pick: Callable) -> void:
	var parts := _split(text)
	var row := _row(parent, parts[0], parts[1])
	var o := OptionButton.new()
	for it in items:
		o.add_item(it)
	o.select(clampi(selected, 0, items.size() - 1))
	o.fit_to_longest_item = false
	o.clip_text = true
	o.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	o.size_flags_vertical = SIZE_SHRINK_BEGIN
	o.item_selected.connect(on_pick)
	row.add_child(o)


func _refresh() -> void:
	for a in KEY_ACTIONS:
		var keys: Array = Settings.get_value("keys", a[0])
		var names := PackedStringArray()
		for k in keys:
			names.append(OS.get_keycode_string(int(k)))
		var b: Button = _key_buttons[a[0]]
		b.text = "Press a key…" if _waiting_key == a[0] else (", ".join(names) if not names.is_empty() else "(built-in only)")
	var pads := Input.get_connected_joypads()
	if pads.is_empty():
		_pad_label.text = "No gamepad connected."
	else:
		_pad_label.text = "Gamepad: %s, fire = button %d" % [Input.get_joy_name(pads[0]).left(40), Settings.pad_fire(pads[0]) + 1]
	if _waiting_pad:
		_pad_label.text = "Press the gamepad button to use as fire…"


func _input(event: InputEvent) -> void:
	if _waiting_key != "" and event is InputEventKey and event.pressed and not event.echo:
		var keys: Array = Settings.get_value("keys", _waiting_key).duplicate()
		if event.physical_keycode == KEY_BACKSPACE:
			keys.clear()
		elif event.physical_keycode != KEY_ESCAPE and not keys.has(event.physical_keycode):
			keys.append(event.physical_keycode)
		Settings.set_value("keys", _waiting_key, keys)
		_waiting_key = ""
		_refresh()
		get_viewport().set_input_as_handled()
	elif _waiting_pad and event is InputEventJoypadButton and event.pressed:
		Settings.set_pad_fire(event.device, event.button_index)
		_waiting_pad = false
		_status.text = "Fire set to button %d. Saved in %s (shared with the v1 lab)." % [event.button_index + 1, Settings.JOYSTICK]
		_refresh()
		get_viewport().set_input_as_handled()
