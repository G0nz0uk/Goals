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
	var root := _frame()
	# The groups, in the order of the list on the left.
	var rules := _section(root, "Match")
	var laws := _section(root, "Rules and cards")
	var keepers := _section(root, "Keepers")
	var set_pieces := _section(root, "Set pieces")
	var feel := _section(root, "On the ball")
	var show := _section(root, "Before, after, replays")
	var screen := _section(root, "Match screen")
	var looks := _section(root, "Players and referee")
	var grounds_box := _section(root, "Grounds and crowd")
	var team_lists := _section(root, "Teams and career")
	var sound := _section(root, "Sound")
	var display := _section(root, "Display and menus")
	var controls := _section(root, "Keys and pad")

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


	_check(team_lists, "Disk teams (the original's 1992 teams in Single Match, the League and Edit Teams, beside the 2026/27 teams)", "teams", "disk_teams")
	_player_file(team_lists)
	_check(team_lists, "Club strengths from the reference (v2: data/club_reference.json, predicted 2026/27 tables, ClubElo, top speeds and player values: the players' skills are set to match; off: the squads as imported. New 2026/27 careers, ratings, skills and values)", "teams", "club_strengths")
	var results := ["v2", "original"]
	_choice(team_lists, "Career results (for matches you don't play. v2: club strengths with a home advantage. Original: worked out from every player's skills, no home advantage)", PackedStringArray(["v2", "Original"]),
		maxi(0, results.find(str(Settings.get_value("teams", "career_results")))),
		func(i): Settings.set_value("teams", "career_results", results[i]))
	var quick := ["original", "v2"]
	_choice(team_lists, "League and Cup results (for matches nobody plays. v2: team ratings with a home advantage, fewer shocks. Original: no home advantage, frequent upsets)", PackedStringArray(["Original", "v2"]),
		maxi(0, quick.find(str(Settings.get_value("teams", "quick_results")))),
		func(i): Settings.set_value("teams", "quick_results", quick[i]))
	var intl := ["v2", "original"]
	_choice(team_lists, "International results (for matches nobody plays. v2: a much better side nearly always wins. Original: frequent upsets)", PackedStringArray(["v2", "Original"]),
		maxi(0, intl.find(str(Settings.get_value("teams", "intl_results")))),
		func(i): Settings.set_value("teams", "intl_results", intl[i]))
	_check(team_lists, "Russia in International tournaments (off: left out, as in real competitions at present; tournaments already started keep their teams)", "teams", "russia")
	_check(team_lists, "Edited squads in the career (new 2026/27 careers start with your team editor and CSV changes to the 2026/27 teams; careers already started keep theirs)", "teams", "career_edits")
	_check(team_lists, "Computer transfers (v2: in the 2026/27 career's transfer windows the other clubs buy and sell among themselves)", "teams", "computer_transfers")
	_check(team_lists, "Offers for your players (v2: in the transfer windows other clubs bid for your players; you accept or turn them down)", "teams", "computer_bids")
	_check(team_lists, "Rivals (v2: in the 2026/27 career derby rivals hardly ever sell or lend each other players, and a player who leaves a club won't join its rivals for a few seasons)", "teams", "rivals")
	_check(team_lists, "Transfer talks (v2: in the 2026/27 career you list players for sale or loan and clubs bid over the window, and clubs answer your bids a day later, naming their price; off: deals happen at once)", "teams", "negotiation")
	_check(team_lists, "The board (v2: in the 2026/27 career your club's board decide how much you may spend on players and the ground, and may want players sold first; off: spend the whole budget as you like)", "teams", "board")
	_check(team_lists, "Job offers and the sack (v2: in the 2026/27 career your results make your reputation: bigger clubs may ask you to manage them, and a long bad run or relegation can cost you your job; off: you stay at your club)", "teams", "jobs")
	_check(team_lists, "Summer tournaments (v2: the World Cup, the Euros and the Africa Cup are played between the 2026/27 career's seasons, for you to follow)", "teams", "internationals")
	_check(team_lists, "Africa Cup in the winter (v2: from 2028 the 2026/27 career's Africa Cup is played in January, and the players picked for it, yours too, miss their clubs' matches until their country is out; off: in the summer, nobody misses a match)", "teams", "winter_africa")
	_check(team_lists, "Nations League and qualifying (v2: on the 2026/27 career's international breaks the Nations League, and qualifying for the Euros and the World Cup, are played and your players are called up: they miss no club matches, but one may come back hurt; off: none)", "teams", "nations_league")
	_check(team_lists, "Wages (v2: in the 2026/27 career every club pays its players each week; prize money then only counts your place and the cups; off: wages are only shown)", "teams", "wages")
	_check(team_lists, "Your owners take money out (v2: in the 2026/27 career, each summer: a fifth of the season's profit, and three quarters of what is over a quarter of the squad's value. They leave enough for the wages. Needs Wages)", "teams", "owners")
	_check(team_lists, "The other clubs' boards act (v2: in the 2026/27 career they build on their grounds, sell players when they can't pay the wages, and sack managers; one may ask you to take over)", "teams", "other_boards")
	_check(team_lists, "A new manager's lift (v2: a club that changes its manager during the season plays a little better for its next five matches; needs The other clubs' boards act)", "teams", "manager_lift")
	_check(team_lists, "Players age and retire (v2: each summer the career's players get a year older, better or worse, and the old ones retire; young players take their places. Those who hardly play lose rating and value)", "teams", "ageing")
	_check(team_lists, "Transfers abroad (v2: in the 2026/27 career you and the computer clubs can buy from and sell to clubs in the strongest leagues abroad, ten more countries, and the second divisions of Spain, Germany, Italy and France)", "teams", "abroad")
	_check(team_lists, "Non-league football (v2: new careers in England also play the National League and the National League North and South, and those in France, Germany, Italy, the Netherlands and Spain their divisions down to the fourth level: start there and climb; careers already started stay as they are)", "teams", "non_league")
	_check(team_lists, "Contracts (v2: in new careers players are signed for one to five years: more years left cost more, and a player whose contract runs out leaves for nothing; careers already started stay as they are)", "teams", "contracts")

	var lengths := PackedStringArray()
	for n in MatchFlow.LENGTH_NAMES:
		lengths.append(n + " min")
	_choice(rules, "Match length", lengths, int(Settings.get_value("match", "length")),
		func(i): Settings.set_value("match", "length", i))
	_choice(rules, "Career level (for both sides in your career matches)", PackedStringArray(["Novice", "Amateur", "Semi-Pro", "Pro", "Ace"]),
		clampi(int(Settings.get_value("match", "career_level")), 0, 4),
		func(i): Settings.set_value("match", "career_level", i))
	_choice(feel, "Which player you control (Nearest: the man nearest the ball. Original: you keep your man while he is within 60 px)", PackedStringArray(["Nearest (v2)", "Original"]),
		1 if Settings.get_value("match", "control") == "original" else 0,
		func(i): Settings.set_value("match", "control", "original" if i == 1 else "nearest"))
	_check(rules, "Wind (each match starts with a random wind, as the original's Wind On)", "match", "wind")
	_check(rules, "Referee and wind affect play (off: no wind, and every referee alike)", "match", "conditions_in_play")
	_check(show, "Walk-out (teams walk out and line up before each half, as the original)", "match", "walk_out")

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
	_check(screen, "Team names in messages (THROW-IN TO ABERDEEN; the original says PLAYER 1 and COMPUTER)", "match", "team_names")
	_check(screen, "Shirt number under your player (v2, after the Mega Drive version)", "match", "player_marker")
	_check(screen, "Show frames per second", "match", "show_fps")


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
	_choice(grounds_box, "Crowd size against the players", PackedStringArray(["Smaller", "Small (before 1.2.10)", "Bigger", "As big as the players (default)"]),
		maxi(0, crowd_sizes.find(snappedf(float(Settings.get_value("match", "crowd_size")), 0.01))),
		func(i): Settings.set_value("match", "crowd_size", crowd_sizes[i]))
	_check(grounds_box, "Police and stewards by the crowd", "match", "touchline_people")
	_check(grounds_box, "Paper is thrown from the stand after a goal", "match", "pitch_fans")
	_check(grounds_box, "Dugouts (the managers, coaches and substitutes by the touchline)", "match", "dugouts")
	# LED advertising boards: off, at the big clubs' grounds, or at every ground (owner, 14 Dec).
	var led_now = Settings.get_value("match", "led_boards")
	_choice(grounds_box, "LED advertising boards (animated adverts, the score, GOAL!)",
		PackedStringArray(["Off (printed boards)", "Big grounds and the top divisions", "Every ground"]),
		2 if (led_now is String and led_now == "all") else (1 if (led_now is bool and led_now) else 0),
		func(i): Settings.set_value("match", "led_boards", [false, true, "all"][i]))
	_check(grounds_box, "Printed adverts (at the grounds without LED boards: made-up shops and firms)", "match", "ground_adverts")
	_check(looks, "Referee shows his cards: he holds up the yellow or red", "match", "referee_cards")
	var evenings := ["off", "sometimes", "always"]
	_choice(grounds_box, "Evening matches (experimental: floodlights, dark stands and roofs)", PackedStringArray(["Off", "Now and then (one in four)", "Always"]),
		maxi(0, evenings.find(str(Settings.get_value("match", "evening")))),
		func(i): Settings.set_value("match", "evening", evenings[i]))
	_check(looks, "Referee on the pitch (keeps up with play; the original's referee isn't seen)", "match", "referee_on_pitch")
	_check(grounds_box, "Weather (rain falls on a wet pitch, snow on a snow pitch)", "match", "weather")
	_check(grounds_box, "Stadium shadow (on a dry day the main stand shades one side of the pitch)", "match", "stadium_shadow")
	_check(grounds_box, "Weather changes during a match (a passing shower, rain or snow stopping; the grass gets wetter or dries)", "match", "weather_changes")
	_check(grounds_box, "And the ball goes with it: quicker once the rain has soaked the pitch, as normal once it has dried (not over LAN)", "match", "weather_pitch")
	_check(grounds_box, "Heated pitches at the top grounds: snow falls and lies on the stand roofs, but not on the grass", "match", "heated_pitches")
	_check(grounds_box, "Animated crowd (the crowd moves, in lots of colours, and goes wild after a goal)", "match", "animated_crowd")
	_graphics_pack(looks)
	var grounds := ["by_club", "no_track", "original"]
	_choice(grounds_box, "Grounds (v2: stands up to the pitch, no running track; by club: smaller clubs have smaller, emptier grounds)", PackedStringArray(["By club", "No track", "Original (running track)"]),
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
	_choice(set_pieces, "Free-kick wall (how far back it stands: about 14 yards in the original, or 10)", PackedStringArray(["Original", "10 yards (v2)"]),
		maxi(0, walls.find(str(Settings.get_value("match", "wall_distance")))),
		func(i): Settings.set_value("match", "wall_distance", walls[i]))
	var celebrations := ["fans", "original"]
	_choice(show, "Goal celebrations (v2: the scorer and a few team-mates run to their own fans; original: the scorer celebrates where he is)", PackedStringArray(["To the fans (v2)", "Original"]),
		maxi(0, celebrations.find(str(Settings.get_value("match", "celebration")))),
		func(i): Settings.set_value("match", "celebration", celebrations[i]))
	_check(grounds_box, "Career pitches by season (wet, muddy and windy in winter, snow in colder countries, dry in summer)", "match", "career_pitches")
	var tunings := ["v2", "original"]
	_choice(rules, "Match balance (v2: keepers reach further for saves and passes can go astray, for fewer goals and more throw-ins; original: as the original plays)", PackedStringArray(["v2", "Original"]),
		maxi(0, tunings.find(str(Settings.get_value("match", "tuning")))),
		func(i): Settings.set_value("match", "tuning", tunings[i]))
	var card_modes := ["fewer", "original"]
	_choice(laws, "Cards (Original: about 1 foul in 5 is a yellow and 1 in 4 a red. Fewer: 1 in 8 a yellow and 1 in 35 a red)", PackedStringArray(["Fewer (v2)", "Original"]),
		maxi(0, card_modes.find(str(Settings.get_value("match", "cards")))),
		func(i): Settings.set_value("match", "cards", card_modes[i]))
	_check(feel, "Early shots count: fire tapped just before the ball reaches your man still shoots. Off: only with the ball at his feet", "match", "tap_buffer")
	var lob_modes := ["hold", "original"]
	_choice(feel, "Chip button, B or L (Hold for height: a tap is the original chip, held it is a higher, longer lob. Original: the stick one way then the other)", PackedStringArray(["Hold for height (v2)", "Original chip"]),
		maxi(0, lob_modes.find(str(Settings.get_value("match", "lob")))),
		func(i): Settings.set_value("match", "lob", lob_modes[i]))
	_check(rules, "Choose conditions in competitions: the referee, pitch and wind in league, cup and career matches. Off: the competition sets them", "match", "choose_in_competitions")
	_check(screen, "Injury and tiredness marks: a red cross over injured players, a bar over tired ones", "match", "condition_marks")
	_check(rules, "Very tired players make mistakes: they can also pull up injured. With stronger tiring", "match", "tired_effects")
	_check(rules, "Tiredness lasts into the next career match: a top club's players recover in 3 days, lower divisions' take longer. With stronger tiring", "match", "career_tiredness")
	_check(laws, "Rough play: tired players, and some teams well behind, foul more", "match", "rough_play")
	_check(laws, "Derbies: a louder crowd, and often more fouls, when old rivals meet", "match", "derbies")
	_check(laws, "Deflected goals count for the shooter: a shot in off the keeper or a defender. Off: an own goal, as in the original", "match", "keeper_touch_scorer")
	_check(set_pieces, "Walk to places at corners: off, the players are put there at once", "match", "corner_walk")
	_check(set_pieces, "Run-up at corners: the taker walks back and runs up, as in the original. Off: he stands at the ball", "match", "corner_runup")
	_check(rules, "Skills count for more: passes stray with the passer's passing, and the best shooters hit it harder. Off: every pass is exact, as in the original", "match", "skill_effects")
	var level_styles := ["v2", "original"]
	_choice(rules, "Level style (v2: speeds kept close, and a higher level makes the computer pass, chase and decide better. Original: the level is the match speed, and ACE is very fast)", PackedStringArray(["v2", "Original"]),
		maxi(0, level_styles.find(str(Settings.get_value("match", "levels")))),
		func(i): Settings.set_value("match", "levels", level_styles[i]))
	_check(feel, "Stars keep the ball at their feet: players rated 85 and over (closer still at 87 and 90) dribble and turn with it more easily, for both players. Off: the same touch for everyone, as in the original", "match", "star_control")
	_check(laws, "Off the bar is no goal: nor is one the keeper catches on the line. Off: both are given, as in the original", "match", "bar_rebound")
	_check(rules, "Best eleven: each side plays its best players in its best formation. Off: the team file's first eleven in its own tactic, as in the original", "match", "best_eleven")
	_check(keepers, "Keepers come out: a keeper runs off his line to meet a man running at goal, better keepers sooner and further. Off: he stays on his line until the ball is in his box, as in the original", "match", "keeper_rush")
	_check(looks, "Shirt numbers by position (defenders from 2, then midfielders, forwards up to 11, and team lists in that order; off: the team file's shirts)", "match", "position_numbers")
	_check(feel, "Curl your shots: hold the stick to one side after a shot and it curls in a smooth arc, up to about 20 degrees. Off: the original's short sideways push", "match", "shot_bend")
	_check(keepers, "Your keeper rolls the ball out: while he holds the ball, fire rolls it to the team-mate you point at. Off: he kicks it, as in the original", "match", "keeper_roll")
	_check(show, "Highlights at full time: every goal again in slow motion. Enter: next goal, H or B: the other view, Esc: skip them", "match", "highlights")
	var hl_views := ["same", "other", "both"]
	_choice(show, "Highlights' view", PackedStringArray(["As the match was played", "The other view (up the screen or across it)", "Both, one after the other"]),
		maxi(0, hl_views.find(str(Settings.get_value("match", "highlights_view")))),
		func(i): Settings.set_value("match", "highlights_view", hl_views[i]))
	_check(grounds_box, "The ball feels the weather and the mud: it skids on a wet pitch, and bare patches at non-league grounds are hard and quick on a dry day, slow mud on a wet one. Off: rain changes nothing, as in the original. Not in LAN matches", "match", "pitch_effects")
	_check(set_pieces, "Bad throw-ins taken again: a throw that doesn't come onto the pitch is retaken. Off: the ball stays out of play, as in the original", "match", "throw_retake")
	_check(set_pieces, "No second touch for the taker: after a throw-in, free kick, corner, goal kick or kick-off another player has to touch the ball first, for both sides. Off: the taker can run on to it himself", "match", "no_double_touch")
	_check(keepers, "Keepers guess at penalties: the computer's keeper picks left, right or the middle as the kick is struck, better keepers right a little more often. Off: he waits and follows the ball, as in the original", "match", "penalty_guess")
	_check(set_pieces, "Coloured aim at corners: the aim dots turn green when the cross drops into the box, white if short, red if too long", "match", "corner_aim_colours")
	_choice(set_pieces, "Free kicks at goal (Mark: put a mark in the goal, press fire as the line crosses the green, curl it with the stick; B or L to cross instead. Original: the angle, loft and power by the dots. For you and the computer)", PackedStringArray(["Mark and power bar (v2)", "Original aim"]),
		0 if Settings.get_value("match", "free_kick_aim") == "target" else 1,
		func(i): Settings.set_value("match", "free_kick_aim", ["target", "dots"][i]))
	_check(set_pieces, "More bend on free kicks: with the original's aim, the stick bends and dips them twice as much, for longer", "match", "free_kick_aftertouch")
	_check(set_pieces, "Ten yards at free kicks: the other side stands back, and your free kick waits a moment with the taker at the ball. Off: play on at once", "match", "free_kick_distance")
	_check(set_pieces, "Wait for the whistle at penalties: off, the kick is taken half a second after it is given, as in the original", "match", "penalty_pause")
	_check(show, "Longer goal celebrations: 3 seconds more before the scorer's name and the replay", "match", "long_celebration")
	_check(show, "Zoom in on the scorer and the fans after a goal", "match", "goal_zoom")
	_check(keepers, "Keepers gather loose balls: coming out for a slow ball in his box he holds it more often, better keepers more so. Off: he often knocks it back out, as in the original", "match", "keeper_gathers")
	_check(keepers, "Keepers push loose balls wide: one he comes out for and can't hold goes to the side of the goal. Off: back where it came from, as in the original", "match", "keeper_wide")
	_check(keepers, "Keepers tip shots away: hard shots are sometimes tipped round the post, over the bar or onto the woodwork. Off: caught or knocked back out, as in the original", "match", "keeper_tips")
	_check(rules, "Defenders close you down: they step out to meet the man on the ball. Off: only the player nearest the ball chases it, as in the original", "match", "close_down")
	_check(rules, "Computer players steady themselves: a fifth of a second on the ball before they shoot. Off: at once, as in the original", "match", "computer_shot_delay")
	_check(rules, "Your defenders step out too: one of your own team-mates meets the man on the ball while you play another. Off: they hold their places, as in the original", "match", "mates_close_down")
	_check(rules, "Team-mates go for loose balls: the nearest one does while your player is sliding. Off: nobody does until he is up, as in the original", "match", "mates_loose_ball")
	_check(rules, "Pass back to your keeper: he kicks it straight up the pitch. Off: passes only go to outfield players, as in the original", "match", "pass_to_keeper")
	_check(rules, "Quicker defenders: the slowest defenders in the 2026/27 squads get up to 30 more pace, less from the age of 30. Off: as in the squads", "match", "quicker_defenders")
	_check(rules, "Injured players hobble off and are replaced, hurt ones too, while there are substitutes (the original replaces only the badly injured, where he lies)", "match", "injury_subs")
	var hurt_styles := ["fewer", "original"]
	_choice(rules, "Injuries from fouls (Fewer: a sixth of the original's, and seldom two in one side. The original's hurts up to one man in three in short matches)", PackedStringArray(["Fewer", "Original"]),
		maxi(0, hurt_styles.find(str(Settings.get_value("match", "injuries")))),
		func(i): Settings.set_value("match", "injuries", hurt_styles[i]))
	_check(rules, "New tactics: a sweeper, wide wingers, and wingers up with the forwards, beside the original's four. Off: only the original's", "match", "new_tactics")
	_check(rules, "Assistant: he advises on tactics before the match and at half time", "match", "assistant")
	_check(set_pieces, "Kick-off aim stays put: it stays where you last pointed. Off: it goes back to a long ball forward when you let go, as in the original", "match", "kickoff_aim_held")
	_check(laws, "Added time on the clock: the clock runs through stoppages and the time comes back as 45+1, 45+2. The half lasts as long either way. Off: the clock stops, as in the original", "match", "added_time")
	_check(set_pieces, "Short kick-off finds a team-mate: it is passed to the man beside you. Off: tapped square and loose, as in the original", "match", "kickoff_pass")
	_check(grounds_box, "Ball stops at the boards: off, it runs on through them and the stands, as in the original", "match", "ball_stops_at_stand")
	_check(show, "Line-ups before kick-off (both teams side by side, after Sensible World of Soccer)", "match", "team_sheet")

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
	_choice(sound, "Stereo (100%: as an Amiga. 70%: easier on headphones. Mono: the same both sides)", PackedStringArray(["100%", "70%", "40%", "Mono"]),
		maxi(0, seps.find(int(Settings.get_value("sound", "stereo")))),
		func(i): Settings.set_value("sound", "stereo", seps[i]))
	_check(sound, "Menu music (your own songs, added below, in a random order)", "sound", "menu_music")
	_menu_songs(sound)
	_check(sound, "Crowd sound (the original's CROWD FX)", "match", "crowd")
	var crowd_styles := ["stadium", "original", "v2"]
	_choice(sound, "Crowd style (Stadium: the original's with singing and cheering that rises as a team attacks. Original: a murmur that builds near the goals. v2: the earlier one)", PackedStringArray(["Stadium", "Original", "v2"]),
		maxi(0, crowd_styles.find(str(Settings.get_value("match", "crowd_style")))),
		func(i): Settings.set_value("match", "crowd_style", crowd_styles[i]))
	if preload("res://scripts/audio/recorded_crowd.gd").new_there():   # only where the clips are (the owner's copy)
		var recordings := ["mixed", "current"]
		_choice(sound, "Crowd recordings (with the Stadium crowd. All: the new ones mixed with the ones before. Takes effect at the next match)", PackedStringArray(["All", "Before only"]),
			maxi(0, recordings.find(str(Settings.get_value("match", "crowd_recordings")))),
			func(i): Settings.set_value("match", "crowd_recordings", recordings[i]))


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

	Input.joy_connection_changed.connect(_on_joy_changed)
	tree_exiting.connect(func() -> void:
		if Input.joy_connection_changed.is_connected(_on_joy_changed):
			Input.joy_connection_changed.disconnect(_on_joy_changed))
	_refresh()
	_open(_last_group)
	(_tabs.get_child(_last_group) as Button).grab_focus.call_deferred()


const COLUMN := 760             # the options' width; the scroll never goes sideways
const TABS := 250               # the groups' list
const CONTROL_WIDTH := 290      # every control in one column on the right


func _on_joy_changed(_device: int, _connected: bool) -> void:
	_refresh()


## The page (owner, 18 Dec: "the more option section is hard to read and find anything"; it was one scroll of
## some 110 options with their explanations): the groups down the left, one shown at a time; a search box
## over every group; a line of words for each option, and the explanation of the one in hand below.
var _tabs: VBoxContainer
var _sections: Array = []     # [{panel, box, name, rows: [{row, words}]}]
var _search: LineEdit
var _scroll: ScrollContainer
var _help: Label
var _none: Label
static var _last_group := 0   # come back to where you were

func _frame() -> VBoxContainer:
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	add_child(margin)
	var page := VBoxContainer.new()
	page.size_flags_horizontal = SIZE_SHRINK_CENTER
	page.custom_minimum_size = Vector2(TABS + COLUMN + 20, 0)
	page.add_theme_constant_override("separation", 12)
	margin.add_child(page)
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 20)
	page.add_child(top)
	var title := Label.new()
	title.text = "Options"
	title.theme_type_variation = "Title"
	title.custom_minimum_size = Vector2(TABS, 0)
	top.add_child(title)
	_search = LineEdit.new()
	_search.placeholder_text = "Search every option, such as keeper, wind or crowd"
	_search.clear_button_enabled = true
	_search.size_flags_horizontal = SIZE_EXPAND_FILL
	_search.size_flags_vertical = SIZE_SHRINK_CENTER
	_search.text_changed.connect(func(_t): _filter())
	top.add_child(_search)
	var middle := HBoxContainer.new()
	middle.size_flags_vertical = SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation", 20)
	page.add_child(middle)
	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(TABS, 0)
	middle.add_child(left)
	_tabs = VBoxContainer.new()
	_tabs.size_flags_vertical = SIZE_EXPAND_FILL
	_tabs.add_theme_constant_override("separation", 4)
	left.add_child(_tabs)
	var back_button := Button.new()
	back_button.text = "Back"
	back_button.pressed.connect(func(): back.emit())
	left.add_child(back_button)
	_scroll = ScrollContainer.new()
	_scroll.follow_focus = true  # pad / keys: the page scrolls to the focused option
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED  # never sideways
	_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = SIZE_EXPAND_FILL
	var right := VBoxContainer.new()
	right.size_flags_horizontal = SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 12)
	middle.add_child(right)
	right.add_child(_scroll)
	var root := VBoxContainer.new()
	root.size_flags_horizontal = SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 14)
	_scroll.add_child(root)
	_none = Label.new()
	_none.text = "Nothing found. Try another word."
	_none.visible = false
	root.add_child(_none)
	var foot := PanelContainer.new()
	right.add_child(foot)
	_help = Label.new()
	_help.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_help.custom_minimum_size = Vector2(0, 74)   # three lines: the page doesn't jump about
	_help.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_help.text = HINT
	foot.add_child(_help)
	_status = _help
	return root


const HINT := "Choose a group on the left, or search. What an option does is explained here. L1 / R1 on a pad: the group before or after."


## One group's options, the others put away.
func _open(i: int) -> void:
	_last_group = clampi(i, 0, _sections.size() - 1)
	if _search.text != "":
		_search.text = ""
	_filter()
	_help.text = HINT
	_scroll.scroll_vertical = 0


func _filter() -> void:
	var words := _search.text.strip_edges().to_lower().split(" ", false)
	var any := false
	for k in _sections.size():
		var sec: Dictionary = _sections[k]
		var shown := words.is_empty() and k == _last_group
		for r in sec.rows:
			var fits := words.is_empty() or Array(words).all(func(w): return String(r.words).contains(w))
			(r.row as Control).visible = fits
			shown = shown or (fits and not words.is_empty())
		(sec.panel as Control).visible = shown
		any = any or shown
		(_tabs.get_child(k) as Button).set_pressed_no_signal(words.is_empty() and k == _last_group)
	_none.visible = not any
	# Pad and arrow keys: right from a group, or down from the search, to the first option showing; left
	# from an option back to its group. (Left to itself Godot found no way from a group lower down.)
	var first: Control = null
	for k in _sections.size():
		var tab: Control = _tabs.get_child(k)
		for c in (_sections[k].panel as Control).find_children("*", "Control", true, false):
			if not (c is BaseButton or c is Slider):
				continue
			c.focus_neighbor_left = c.get_path_to(tab)
			if first == null and c.is_visible_in_tree():
				first = c
	for from in _tabs.get_children() + [_search]:
		var path: NodePath = from.get_path_to(first) if first != null else NodePath()
		if from == _search:
			from.focus_neighbor_bottom = path
		else:
			from.focus_neighbor_right = path


## A group: its button on the left, and the panel its rows go in.
func _section(parent: Node, heading: String) -> VBoxContainer:
	var panel := PanelContainer.new()
	parent.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var h := Label.new()
	h.text = heading
	h.theme_type_variation = "Heading"
	box.add_child(h)
	var i := _sections.size()
	_sections.append({"panel": panel, "box": box, "name": heading, "rows": []})
	var tab := Button.new()
	tab.text = heading
	tab.toggle_mode = true
	tab.alignment = HORIZONTAL_ALIGNMENT_LEFT
	tab.focus_entered.connect(func(): if _search.text == "": _open(i))
	tab.pressed.connect(func(): _open(i))
	_tabs.add_child(tab)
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


## A row: the option's name on the left; the caller adds the control on the right. Its explanation shows at
## the foot of the page while the row is under the mouse or its control is chosen.
func _row(parent: Node, name_text: String, note: String) -> HBoxContainer:
	var holder := PanelContainer.new()
	parent.add_child(holder)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	holder.add_child(row)
	var l := Label.new()
	l.text = name_text
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	l.size_flags_vertical = SIZE_SHRINK_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	row.add_child(l)
	var group := ""
	for sec in _sections:
		if sec.box == parent:
			group = sec.name
			sec.rows.append({"row": holder, "words": (name_text + " " + note + " " + group).to_lower()})
			_paint(holder, false, sec.rows.size() % 2 == 0)
	var even: bool = holder.get_meta("even", false)
	var words := note.left(1).to_upper() + note.substr(1) if note != "" else ""
	var say := func(on: bool):
		_paint(holder, on, even)
		if on:
			_help.text = name_text + (". " + words + ("" if words.ends_with(".") else ".") if words != "" else ".")
	holder.mouse_filter = Control.MOUSE_FILTER_PASS
	holder.mouse_entered.connect(say.bind(true))
	holder.mouse_exited.connect(say.bind(false))
	row.child_entered_tree.connect(func(c):
		for control in [c] + c.find_children("*", "Control", true, false):
			if control is Control and control.focus_mode != Control.FOCUS_NONE:
				control.focus_entered.connect(say.bind(true))
				control.focus_exited.connect(say.bind(false))
				control.mouse_entered.connect(say.bind(true)))
	return row


func _paint(holder: PanelContainer, on: bool, even: bool) -> void:
	holder.set_meta("even", even)
	var flat := StyleBoxFlat.new()
	flat.bg_color = Color(1, 1, 1, 0.14) if on else Color(1, 1, 1, 0.05 if even else 0.0)
	flat.set_corner_radius_all(4)
	flat.content_margin_left = 10
	flat.content_margin_right = 6
	flat.content_margin_top = 4
	flat.content_margin_bottom = 4
	if on:
		flat.border_color = Color8(0xf2, 0xa5, 0x31)
		flat.border_width_left = 3
	holder.add_theme_stylebox_override("panel", flat)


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


## The player's own menu music (MenuMusic): ADD A SONG copies a file into the music folder; each song there with REMOVE.
var _songs: VBoxContainer
func _menu_songs(parent: Node) -> void:
	var row := _row(parent, "Your own menu music", "Add .wav, .ogg or .mp3 files: each is copied, so the original can be moved. Only on this computer")
	var buttons := HBoxContainer.new()
	buttons.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	buttons.size_flags_vertical = SIZE_SHRINK_BEGIN
	row.add_child(buttons)
	var add := Button.new()
	add.text = "Add a song"
	add.size_flags_horizontal = SIZE_EXPAND_FILL
	add.pressed.connect(_pick_songs)
	buttons.add_child(add)
	if not Settings.is_steam_deck():
		var open := Button.new()
		open.text = "Open folder"
		open.pressed.connect(func():
			DirAccess.make_dir_recursive_absolute(MenuMusic.folder)
			OS.shell_open(ProjectSettings.globalize_path(MenuMusic.folder)))
		buttons.add_child(open)
	_songs = VBoxContainer.new()
	_songs.add_theme_constant_override("separation", 0)
	parent.add_child(_songs)
	for sec in _sections:
		if sec.box == parent:
			sec.rows.append({"row": _songs, "words": "your own menu music songs sound"})
	_list_songs()


func _list_songs() -> void:
	for c in _songs.get_children():
		_songs.remove_child(c)
		c.queue_free()
	for name in MenuMusic.songs():
		var row := _row(_songs, "      " + String(name).get_basename(), "Remove takes it out of the game's music folder; your own file stays where it was")
		_paint(row.get_parent(), false, false)
		var b := Button.new()
		b.text = "Remove"
		b.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
		b.pressed.connect(func():
			MenuMusic.remove(name)
			_list_songs()
			_filter())
		row.add_child(b)


func _pick_songs() -> void:
	var d := FileDialog.new()
	d.title = "Choose your menu music"
	d.file_mode = FileDialog.FILE_MODE_OPEN_FILES
	d.access = FileDialog.ACCESS_FILESYSTEM
	d.use_native_dialog = not Settings.is_steam_deck()
	d.filters = PackedStringArray(["*.wav,*.ogg,*.mp3 ; Music"])
	var music := OS.get_system_dir(OS.SYSTEM_DIR_MUSIC)
	if music != "" and DirAccess.dir_exists_absolute(music):
		d.current_dir = music
	d.files_selected.connect(func(paths: PackedStringArray):
		d.queue_free()
		add_songs(paths))
	d.canceled.connect(d.queue_free)
	add_child(d)
	d.popup_centered_ratio(0.7)


func add_songs(paths: PackedStringArray) -> void:
	var wrong := []
	for p in paths:
		var said := MenuMusic.add(p)
		if said != "":
			wrong.append(said)
	_list_songs()
	_filter()
	_help.text = ". ".join(wrong) + "." if not wrong.is_empty() else ("Added: it plays now if Menu music is on." if paths.size() == 1 else "%d songs added." % paths.size())


## The ratings file (PlayerFile), used or not; it is imported on Extras > Import and export.
func _player_file(parent: Node) -> void:
	_check(parent, "Your own player ratings file (one you have imported on Extras > Import and export; off: the ratings that come with the game)", "teams", "player_file")


func _check(parent: Node, text: String, section: String, key: String) -> void:
	var parts := _split(text)
	var row := _row(parent, parts[0], parts[1])
	var c := CheckBox.new()
	var on := bool(Settings.get_value(section, key))
	c.text = "On" if on else "Off"
	c.button_pressed = on
	c.custom_minimum_size = Vector2(CONTROL_WIDTH, 0)
	c.size_flags_vertical = SIZE_SHRINK_CENTER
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
	o.size_flags_vertical = SIZE_SHRINK_CENTER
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
	if not _waiting_pad and event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_LEFT_SHOULDER, JOY_BUTTON_RIGHT_SHOULDER]:
		var i := posmod(_last_group + (1 if event.button_index == JOY_BUTTON_RIGHT_SHOULDER else -1), _sections.size())
		_open(i)
		(_tabs.get_child(i) as Button).grab_focus()
		get_viewport().set_input_as_handled()
		return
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
