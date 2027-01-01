class_name Settings
extends RefCounted
## Player options, saved in user://settings.cfg. Everything has a default, so a missing or
## partial file is fine.

## Overridable so tests never touch the player's settings.
static var PATH := "user://settings.cfg"
## v1's GoalPlayerInput reads pad fire buttons from here (per pad GUID, key "fire_button").
const JOYSTICK := "user://joystick.cfg"

const DEFAULTS := {
	"display": {"fullscreen": false, "vsync": true, "max_fps": 0, "menu_size": "large", "menu_style": "modern",
		# v2 (owner, 6 Dec): the modern menus' animation (ModernAnimator).
		"menu_animation": true, "moving_backgrounds": true,   # the menus themselves; the pictures behind them
		# v2 (owner, 18 Dec): the modern menus' background: "random" (one each time the game starts), "pitch", "mix" (all in turn), "stadium" (by the clock) or one picture's name (StadiumPage).
		"menu_background": "mix",   # the default since 30 Dec (owner); "random" before, and "pitch" before 19 Dec
		# v2 (owner, 7 Dec): money shown in pounds ("gbp"), euros ("eur") or dollars ("usd").
		"currency": "gbp",
		# v2 graphics pack (GraphicsPack): a folder in user://packs/graphics, "" for none.
		"graphics_pack": ""},
	"match": {"speeds": [2, 2], "clock": "match", "view": "vertical", "zoom": 1.0, "original_look": false, "interpolation": true, "pitch": "norm", "pitch_evening": false, "length": 1,
		# Options Wind (the original's default is Off, $e65e); referee and wind in play (owner, 25 Nov).
		"wind": false, "conditions_in_play": true,
		# v2 practice (owner, 14 Dec: "on penalties practise be able to choose what goal to shoot
		# at"): "top" or "bottom", the end of the screen the practice's goal is drawn at.
		"practice_goal": "top",
		# The original's Scale: Auto (zoom out for goal kicks and penalties, from the footage).
		"auto_zoom": true,
		# The original's walk-out and line-up before each half.
		"walk_out": true,
		# The original Options screen's other rows (options_menu.gd). Referee -1 = RANDOM;
		# keeper/computer level 0 hard, 1 medium, 2 easy, used in play (GoalSimulation.set_levels).
		# single_match (MatchFlow.extra) and replays (goal replays, AUTO+SAVE saves them) are used
		# too. crowd (CROWD FX) turns
		# v2's crowd atmosphere on and off.
		"keeper_level": 1, "computer_level": 1, "single_match": "normal", "replays": "auto",
		"scanner": "auto", "crowd": true, "referee": -1,
		# Radar size in the match (R / right-stick click cycles 1x, 1.5x, 2x, 2.5x).
		"radar_size": 1.0,
		# v2 presentation (owner, 25 Nov): screens over a match let it show through (1.0 = the
		# original's black); keepers' white gloves; varied skin and hair; an fps readout.
		"overlay_alpha": 0.6,
		# The score bar's see-through level over the pitch (1.0 = the original's solid bar).
		"bar_alpha": 0.5,
		# The score display: "floating" (v2, like the Mega Drive version; owner, 26 Nov) or "bar"
		# (the original's bottom bar).
		"hud": "floating",
		# Player selection: "nearest" (v2, owner 26 Nov) or "original" ($1be92).
		"control": "nearest", "keeper_gloves": true, "varied_looks": true, "show_fps": false, "player_marker": false, "rolling_ball": true, "animated_crowd": true, "team_sheet": true, "pitch_wear": false, "ball_stops_at_stand": true, "kit_details": false, "long_celebration": true, "skill_effects": true, "penalty_pause": true, "throw_retake": true, "bar_rebound": true, "best_eleven": true, "position_numbers": true, "keeper_rush": true, "pitch_effects": true, "highlights": true, "star_control": true, "free_kick_distance": true, "free_kick_aftertouch": true, "free_kick_aim": "target", "corner_aim_colours": true, "led_boards": true, "ground_adverts": true, "referee_cards": true, "evening": "off", "highlights_view": "same", "highlights_woodwork": true, "keeper_roll": true, "shot_bend": true, "weather_changes": true, "penalty_guess": true, "levels": "v2", "career_level": 2, "touchline_people": true, "derbies": true, "pitch_fans": true, "dugouts": true, "pitch_marks": true, "crowd_size": 1.4, "team_names": true, "substitutions": "on",
		# v2 (owner, 12 Dec): each team's tactic and line-up last chosen on PICK/VIEW TEAMS, by
		# team spec (OriginalAssets.save_lineup); the Single Match screen's J/C for each side.
		"lineups": {}, "controllers": ["J", "C"],
		# v2 (owner, 29 Nov: couldn't turn to pass at the kick-off): the kick-off aim stays where the
		# stick last pointed; the original's snaps back to the long ball forward when it's let go.
		"kickoff_aim_held": true,
		"kickoff_pass": true,
		"added_time": true,    # v2: the clock shown runs through stoppages, the time back as 45+n (display only); off from 18 Dec, on again from 26 Dec (the owner)   # v2 (owner, 6 Dec): a short kick-off is a pass to the man beside the taker
		# v2 keeper kits (owner, 29 Nov): "original" (one green) or "varied" (V2KeeperKits).
		"keeper_kits": "varied",
		# v2 (owner, 29 Nov, "as a test"): keepers now and then tip hard, wide shots round the
		# post for a corner (OriginalKeeperActor.tip_chance). Off: the original's saves.
		"keeper_tips": true,   # on by default from 8 Dec (owner)
		"more_woodwork": true,   # v2 (26 Dec, the owner): more shots and tips onto the bar and posts (V2Woodwork)
		"injury_subs": true,   # v2 (12 Dec, the owner): injured players hobble off and are replaced
		"close_down": true,    # v2 (12 Dec, the owner): a goal-side defender steps out to the man on the ball
		"keeper_wide": true,   # v2 (22 Dec, the owner): a loose ball he cannot hold he pushes to the side
		"goal_zoom": true,   # v2 (22 Dec, the owner): the view moves in on the scorer and the fans after a goal
		"keeper_gathers": true,   # v2 (22 Dec, the owner): a keeper coming out for a loose ball in his box holds it more often
		"computer_shot_delay": true,   # v2 (22 Dec, the owner): a computer player has the ball a fifth of a second before he shoots
		"mates_close_down": true,    # v2 (22 Dec, the owner): so does one of a person's own team-mates
		"mates_loose_ball": true,    # v2 (22 Dec, the owner): a team-mate goes for a loose ball while the player slides
		"pass_to_keeper": true,      # v2 (22 Dec, the owner): a pass back to the keeper, who kicks it up the pitch at once
		"quicker_defenders": true,   # v2 (22 Dec, the owner): the 2026/27 squads' slow defenders are quicker (DefenderPace)
		# The corner taker walks back, waits and runs up (the original's taker, $1ca78); off:
		# v2's earlier corner, the taker standing at the ball (MatchFlow.corner_runup).
		"corner_runup": true,
		"tiring": "stronger",
		"tired_effects": true,
		"career_tiredness": true,   # v2 (22 Dec): a career match's tiredness lasts into the next (C26Fitness)
		"rough_play": true,   # v2 (owner, 13 Dec): tired players, and some sides well behind, slide in more (V2AiSlide._rough_slides)   # v2 (owner, 13 Dec): very tired players stray, can pull up injured; the computer subs them (MatchFlow.tired_effects)
		"heated_pitches": true, "weather_pitch": true,   # v2 (24 Dec): Stadiums.heated; MatchView._wet_now
		"career_pitches": true,   # v2 (7 Dec): career pitches by month and country (C26Career.pitch_for)   # v2 (7 Dec): "original" or "stronger" (MatchFlow.fatigue_rate)
		"condition_marks": true,
		"keeper_touch_scorer": true,   # v2 (7 Dec): a shot that goes in off the keeper is the shooter's goal (MatchFlow.shooter_credit)   # v2 (7 Dec): injured cross and tired bar above players
		"tuning": "v2",   # v2 (owner, 7 Dec): "v2" (GoalSimulation.v2_tuning: better keepers, passes can go astray) or "original"
		"no_double_touch": true,   # v2 (owner, 18 Dec): the taker of a throw-in, free kick, corner, goal kick or kick-off can't play it again until someone else has (MatchFlow.no_double_touch)
		"tap_buffer": true,   # v2 (owner, 8 Dec): a fire tap just before the ball is in reach still kicks (GoalSimulation.v2_tap_wait)
		"crowd_style": "stadium", "crowd_recordings": "mixed",   # v2 (owner, 8 Dec): "original" (the original's traced crowd, crowd_atmosphere.gd), "v2" (v2's own crowd before 8 Dec) or "stadium" (10 Dec, the default: the original's with singing and cheering over it)
		"lob": "hold",   # v2 (owner, 8 Dec): "hold" (hold the chip button for a higher lob, GoalSimulation.v2_lob) or "original" (the original's chip gesture)
		"through_ball": "off",   # v2 (28 Dec, the owner): X or J plays a through ball, as good as the passer (V2ThroughBall); "one" player, or "all" (experimental)
		"bicycle_button": false,   # v2 (29 Dec, the owner): Y or I does a bicycle kick (V2BicycleKick), one player only
		"both_names": true,    # v2 (28 Dec, the owner): each side's last man on the ball named at the top of a match, not only one
		"injuries": "fewer",   # v2 (owner, 22 Dec): "fewer" (MatchFlow.FEWER_INJURIES) or "original"
		"new_tactics": true,   # v2 (owner, 22 Dec): v2's own tactics offered beside the original's four (TacticList)
		"lineup_pages": true,   # v2 (27 Dec, the owner): each side's eleven on a pitch before kick-off (LineupScreen)
		"trophy_scene": true,   # v2 (27 Dec, the owner): the cup lifted after a tournament's final is won (TrophyScreen)
		"computer_tactics": true,   # v2 (27 Dec, the owner): computer teams change tactic by the score (MatchFlow.tactic_for)
		"assistant": true,   # v2 (owner, 22 Dec): the assistant's advice on tactics before the match and at half time (Assistant)
		"cards": "fewer",   # v2 (owner, 7 Dec): "fewer" (MatchFlow.FEWER_CARDS) or "original"
		"choose_in_competitions": false,   # v2 (owner, 7 Dec): referee, pitch and wind can be changed in league, cup and career matches
		"corner_walk": true,    # v2 (7 Dec): players walk to their corner places (MatchFlow.corner_walk)
		# v2 (owner, 7 Dec): after a goal the scorer and a few team-mates run to their own fans
		# ("fans", MatchFlow.celebrate_to_fans); "original": the original's celebration only.
		"celebration": "fans",
		# v2: a referee on the pitch keeping up with play (presentation only, v2_referee.gd).
		"referee_on_pitch": true,
		# v2 weather and light (v2_weather.gd): rain on a wet pitch, snow on a snow pitch; the
		# main stand's shadow over the pitch on a dry day.
		"weather": true,
		"stadium_shadow": true,
		"season": "random",   # v2 (28 Dec, the owner: "the four seasons for each"): spring/summer/autumn/winter, "random", or "calendar" (today's); a career goes by its date
		# v2 kit shading (owner, 1 Dec, after the Mega Drive version): shirts and shorts shaded.
		"kit_shading": true,
		# Grounds: "by_club" (v2: no running track; smaller clubs, smaller emptier grounds),
		# "no_track" (every club: stands up to the pitch, full) or "original".
		"ground": "by_club",
		# Free-kick walls (owner, 5 Dec): "original" (about 14 yards) or "ten_yards" (MatchFlow.wall_depth).
		"wall_distance": "original",
		"home": "european.tms:Aberdeen", "away": "english.tms:Arsenal"},
	# Team lists (owner, 5 Dec: "forget the old teams"): Single Match, the League, practice and
	# the team editor list the 2026/27 teams only; disk_teams brings the disk's 1992 teams back.
	# club_strengths (owner, 5 Dec: "you can just ask AI for answers and use to build"): the
	# reference tables' strengths (ClubStrength) for the 2026/27 career, ratings and values.
	# career_results (owner, 6 Dec, an option to try first): the 2026/27 career's quick results by
	# "v2" (strengths, Poisson goals) or "original" (OriginalQuickResult, the original's formula
	# from every player's skills).
	# player_file (owner, 6 Dec): players' skills from the owner's own player file (PlayerFile), once
	# imported.
	# quick_results (owner, 6 Dec: "do it for the v2"): the League's, the Cup's and International
	# results for matches nobody plays: "original" (OriginalQuickResult, the default) or "v2"
	# (League.v2_means: a home advantage, a wider gap between strong and weak, Poisson goals).
	"teams": {"disk_teams": false, "club_strengths": true, "player_file": true, "career_results": "v2", "quick_results": "original",
		# intl_results (owner, 18 Dec: "smaller teams were beating higher ranked teams by quite a lot
		# of goals"): International's quick results: "v2" (Tournament.means, from the two teams'
		# overall ratings) or "original" (as quick_results).
		"intl_results": "v2",
		# russia (owner, 18 Dec): Russia in International tournaments (Tournament.eligible). Off by
		# default, as it is banned from real competitions at present; its clubs stay in the lists.
		"russia": false,
		# computer_transfers (owner's list, 5 Dec): computer clubs trade among themselves in the
		# 2026/27 career's windows (C26Market.computer_deals).
		"computer_transfers": true,
		# computer_bids (v2, 7 Dec): computer clubs bid for the player's own players (C26Market.make_offer).
		"computer_bids": true,
		# rivals (owner, 20 Dec): derby rivals hardly ever deal, and a player won't join a club's rivals soon after leaving it
		# (C26Moves.rival_sale, old_rival).
		"rivals": true,
		# negotiation (owner, 20 Dec): your players go on a list and clubs bid over the window; your bids are answered (C26Deals).
		"negotiation": true,
		# board (owner, 18 Dec): the career club's board agree to what you spend (C26Board).
		"board": true,
		# wages, ageing (owner, 19 Dec): the career's clubs pay their wages (C26Money); its players grow
		# older, better or worse, and retire (C26Ages). training (owner, 1 Jan 2027): C26Training.
		"wages": true, "owners": true, "other_boards": true, "manager_lift": true, "ageing": true, "training": true, "abroad": true,
		# non_league, contracts (owner, 19 Dec, for 1.3.8; new careers only): the Non-League Premier, North and South are played
		# (C26Pyramid); players are under contract for 1 to 5 years and can leave free when it ends (C26Contracts).
		"non_league": true, "contracts": true,
		# jobs, internationals (owner, 19 Dec): other clubs may want you, yours may sack you (C26Jobs); the World Finals and
		# the European Finals between seasons (C26Summers).
		"jobs": true, "internationals": true,
		# winter_africa (owner, 23 Dec): from 2028 the African Finals is in January and its players miss club matches (C26Winter).
		"winter_africa": true,
		# nations_league (owner, 23 Dec): the Nations Series through every other season, your players called up (C26Nations).
		"nations_league": true,
		# career_edits (owner's list, 5 Dec): new 2026/27 careers start from the squads as edited
		# in the team editor or a CSV (C26Squads.with_edits); off: the imported squads.
		"career_edits": true},
	"sound": {"volume": 0.8, "stereo": 70, "menu_music": true, "music_volume": 0.6},
	"net": {"lan_address": "", "friends": []},   # v2 LAN friendly: the last host address typed; saved friends (LanFind)
	# Extra keys on top of v1's built-in WASD / arrows and K / Space.
	"keys": {"up": [], "down": [], "left": [], "right": [], "fire": []},
}
const FPS_CHOICES := [0, 60, 120, 144, 240]

static var _cfg: ConfigFile


## Not called reload: Godot's own Script.reload() would run instead and put the static variables
## back to their defaults, so a test's PATH went back to the player's own file (18 Dec).
static func reread() -> void:
	_cfg = null


static func cfg() -> ConfigFile:
	if _cfg == null:
		_cfg = ConfigFile.new()
		if FileAccess.file_exists(PATH):
			_cfg.load(PATH)
	return _cfg


static func get_value(section: String, key: String) -> Variant:
	var fallback: Variant = DEFAULTS[section][key]
	if section == "display" and key == "fullscreen" and is_steam_deck():
		fallback = true  # the Deck runs games fullscreen unless the player chooses otherwise
	return cfg().get_value(section, key, fallback)


## Steam sets SteamDeck=1 on the Deck (and in its Game Mode); --steam-deck simulates it.
static func is_steam_deck() -> bool:
	return OS.get_environment("SteamDeck") == "1" or "--steam-deck" in OS.get_cmdline_user_args()


static func set_value(section: String, key: String, value: Variant) -> void:
	cfg().set_value(section, key, value)
	cfg().save(PATH)


## Applies display and sound settings to the running game.
## v2 pages' size (owner, 27 Nov: the font too large on big screens). The project lays out
## for 1280x720 and stretches to the window, so v2's pages grow with it (1.5x at 1080p, 2x at
## 1440p); this scales them down on top: "large" (as before), "medium" 3/4, "small" 0.6.
## The original's screens and the match aren't affected (main.gd sets it per page).
const MENU_SIZES := {"large": 1.0, "medium": 0.75, "small": 0.6}
static func menu_scale() -> float:
	var size := str(get_value("display", "menu_size"))
	for a in OS.get_cmdline_user_args():  # screenshots: --menu-size=medium, without saving it
		if a.begins_with("--menu-size="): size = a.get_slice("=", 1)
	return float(MENU_SIZES.get(size, 1.0))


static func apply() -> void:
	var fullscreen: bool = get_value("display", "fullscreen")
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if get_value("display", "vsync") else DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = int(get_value("display", "max_fps"))
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(float(get_value("sound", "volume")), 0.0001)))


## Direction and fire from the player's extra key bindings.
static func extra_keys() -> Dictionary:
	var pressed := func(name: String) -> bool:
		for k in get_value("keys", name):
			if Input.is_physical_key_pressed(int(k)):
				return true
		return false
	return {"direction": Vector2(int(pressed.call("right")) - int(pressed.call("left")),
		int(pressed.call("down")) - int(pressed.call("up"))), "fire": pressed.call("fire")}


## Stores a pad's fire button in v1's joystick.cfg format.
static func set_pad_fire(device: int, button: int) -> void:
	var c := ConfigFile.new()
	if FileAccess.file_exists(JOYSTICK):
		c.load(JOYSTICK)
	c.set_value(Input.get_joy_guid(device), "fire_button", button)
	c.save(JOYSTICK)


## Godot 4.7's built-in ui_accept and ui_cancel have no pad buttons, so menus moved with the
## d-pad or stick but A and B did nothing. Pads: A (and each pad's chosen fire button) accepts,
## B cancels. Matches read pad buttons themselves, so this only affects menus.
static func add_pad_menu_buttons() -> void:
	var add := func(action: String, button: int, device: int) -> void:
		var e := InputEventJoypadButton.new()
		e.button_index = button as JoyButton
		e.device = device
		for old in InputMap.action_get_events(action):
			if old is InputEventJoypadButton and old.button_index == button and old.device == device:
				return
		InputMap.action_add_event(action, e)
	add.call("ui_accept", JOY_BUTTON_A, -1)
	add.call("ui_cancel", JOY_BUTTON_B, -1)
	for pad in Input.get_connected_joypads():
		var fire := pad_fire(pad)
		if fire != JOY_BUTTON_A and fire != JOY_BUTTON_B:
			add.call("ui_accept", fire, pad)


static func pad_fire(device: int) -> int:
	var c := ConfigFile.new()
	if FileAccess.file_exists(JOYSTICK):
		c.load(JOYSTICK)
	return int(c.get_value(Input.get_joy_guid(device), "fire_button", JOY_BUTTON_A))
