class_name OptionsList
extends RefCounted
## Every option there is, once (the owner, 30 Dec: "go through all the games options area and tidy it all up and remove any
## duplication and make it all easy to read"): the groups down the left of the Options page, the headings in each, and each
## option's name, choices and explanation. options_screen.gd draws the page from it. tests/options_probe.gd checks that
## every setting is here once and that the choices are ones the game knows.
##
## An option: {name, at: "section/key" (Settings), help, values, words} - no values: on or off. "only": [another option's
## "section/key", the values it must have, what to say]: greyed while that isn't so, as it does nothing then.
## A row that isn't a plain setting: {row: its name in options_screen.gd, name, help}.
##
## Words: "Original" is what the Amiga game did; "Goals!" this port's own way.


static func _on(name: String, at: String, help: String, only := []) -> Dictionary:
	return {"name": name, "at": _path(at), "help": help, "only": only}


static func _pick(name: String, at: String, choices: Array, help: String, only := []) -> Dictionary:
	return {"name": name, "at": _path(at), "help": help, "only": only, "values": choices.map(func(c): return c[0]), "words": choices.map(func(c): return c[1])}


static func _path(at: String) -> String:
	return at if at.contains("/") else "match/" + at


## [[group, [[heading, [option, ...]], ...]], ...]
static func groups() -> Array:
	return [
		["Match", _match()], ["Rules and fitness", _rules() + _fitness()], ["On the ball", _ball()], ["Set pieces", _set_pieces()], ["Team play", _team_play()],
		["Match screen", _screen()], ["Before and after", _around()], ["Players and pitch", _looks()], ["Grounds and crowd", _grounds()], ["Teams and results", _teams()], ["Career", _career()],
		["Sound", _sound()], ["Display and menus", _display()]]


static func _match() -> Array:
	var lengths := []
	for i in MatchFlow.LENGTH_NAMES.size():
		lengths.append([i, String(MatchFlow.LENGTH_NAMES[i]).replace("*", " x ") + " minutes"])
	var referees := [[-1, "Random"]]
	var known := Referees.decode(OriginalBinary.file("master.dex"))
	for i in known.size():
		referees.append([i, String(known[i].name).capitalize()])
	var hard := [[2, "Easy"], [1, "Medium"], [0, "Hard"]]
	return [
		["The match", [
			_pick("Match length", "length", lengths, "Two halves of this many minutes."),
			_pick("If a single match ends level", "single_match", [["normal", "It's a draw"], ["extra_time", "Extra time"], ["penalties", "Extra time, then penalties"]],
				"Single matches only. Leagues, cups and careers have their own rules."),
			_pick("Pitch", "pitch", [["norm", "Normal"], ["wet", "Wet"], ["muddy", "Muddy"], ["wembl", "Wembley"], ["snow", "Snow"], ["dry", "Dry"], ["plastic", "Artificial"], ["random", "Random"]],
				"The pitch a single match starts with. You can change it before kick-off too."),
			_on("Wind", "wind", "Each match has a wind, from a random direction."),
			_pick("Referee", "referee", referees, "The sixteen referees differ in how strict they are."),
			_on("Referee and wind affect play", "conditions_in_play", "Off: no wind, and every referee is alike."),
			_on("Choose them in competitions too", "choose_in_competitions", "The referee, pitch and wind of league, cup and career matches are yours to choose. Off: the competition sets them.")]],
		["Difficulty", [
			_pick("Computer teams", "computer_level", hard, "How good the computer's players are in single matches, and in a league or cup with no level of its own."),
			_pick("Goalkeepers", "keeper_level", hard, "How good both goalkeepers are in those matches."),
			_pick("Career matches", "career_level", [[0, "Novice"], [1, "Amateur"], [2, "Semi-Pro"], [3, "Pro"], [4, "Ace"]], "The level both sides play at in a career's matches. How good the computer is in yours is on the Career 2026/27 menu."),
			_pick("What a level changes", "levels", [["v2", "Skill (Goals!)"], ["original", "Speed (original)"]],
				"Skill: at a higher level the computer passes, chases and decides better, at much the same speed. Speed: the whole match gets faster, and Ace is very fast.")]]]


static func _rules() -> Array:
	return [
		["Cards and fouls", [
			_pick("Cards", "cards", [["fewer", "Fewer (Goals!)"], ["original", "Original"]], "Fewer: 1 foul in 8 is a yellow card and 1 in 35 a red. Original: 1 in 5 and 1 in 4."),
			_on("Rough play", "rough_play", "Tired players, and some teams well behind, foul more."),
			_on("Derbies", "derbies", "When old rivals meet, the crowd is louder and there are often more fouls.")]],
		["Goals", [
			_on("Off the bar is no goal", "bar_rebound", "Nor is a ball the goalkeeper catches on the line. Off: both are goals, as in the original."),
			_on("Deflected goals go to the shooter", "keeper_touch_scorer", "A shot that goes in off the goalkeeper or a defender is his. Off: an own goal, as in the original.")]],
		["Restarts", [
			_on("Bad throw-ins are taken again", "throw_retake", "A throw that doesn't come onto the pitch is retaken. Off: the ball stays out of play, as in the original."),
			_on("No second touch for the taker", "no_double_touch", "After a throw-in, free kick, corner, goal kick or kick-off, somebody else must touch the ball first. Off: he can run on to it himself."),
			_on("Ten yards at free kicks", "free_kick_distance", "The other side stands back, and your free kick waits with the taker at the ball. Off: play goes on at once."),
			_pick("Free-kick wall", "wall_distance", [["ten_yards", "10 yards (Goals!)"], ["original", "14 yards (original)"]], "How far from the ball the wall stands.")]],
		["Players and time", [
			_pick("Substitutions", "substitutions", [["on", "On"], ["off", "Off"]], "Up to 3 from a bench of 5. In a match: U, or press the left stick, when play stops."),
			_on("Added time on the clock", "added_time", "The clock runs through stoppages, and the time comes back as 45+1, 45+2. Off: the clock stops, as in the original. The half is as long either way.")]]]


static func _ball() -> Array:
	return [
		["Your player", [
			_pick("Which player you control", "control", [["nearest", "The nearest to the ball"], ["original", "Original"]], "Original: you keep the same man while he is anywhere near the ball."),
			_on("Star players dribble better", "star_control", "Players rated 85 and over keep the ball closer and turn with it more easily, on both sides. Off: the same touch for everybody, as in the original."),
			_on("Your goalkeeper rolls the ball out", "keeper_roll", "While he holds it, fire rolls it to the team-mate you point at. Off: he kicks it, as in the original.")]],
		["Shooting", [
			_on("Early shots count", "tap_buffer", "Fire pressed just before the ball reaches your man still shoots. Off: only with the ball at his feet."),
			_on("Curl your shots", "shot_bend", "Hold the stick to one side after a shot and it curls in an arc. Off: the original's short push sideways."),
			_on("Bicycle kick button", "bicycle_button", "Y, or I on the keyboard, a little before a high ball reaches him. The stick aims it; let go and he shoots at goal. The replay is then on R3, and on Y when play has stopped. One player only.")]],
		["Passing", [
			_pick("Chip button (B, or L)", "lob", [["hold", "Hold for height (Goals!)"], ["original", "Original"]], "Hold for height: a tap is a chip, and the longer you hold the higher it goes. Original: the stick one way, then the other."),
			_pick("Through ball (X, or J)", "through_ball", [["off", "Off"], ["one", "One player"], ["all", "Everybody (experimental)"]],
				"Hold to send a team-mate running, let go to play it ahead of him. It takes a passer of 90 or more to be spot on. Everybody: player 2, LAN and the computer's teams too.")]]]


static func _set_pieces() -> Array:
	var dots := ["match/free_kick_aim", ["dots"], "the original's free-kick aim"]
	return [
		["Free kicks and penalties", [
			_pick("Aiming a free kick at goal", "free_kick_aim", [["target", "Mark and power bar"], ["dots", "Original"]],
				"Mark: put a mark in the goal and press fire as the line crosses the green; the stick curls it, and B or L crosses instead. Original: the dots set its angle, height and power."),
			_on("More bend on free kicks", "free_kick_aftertouch", "The stick bends and dips them twice as much, for longer.", dots),
			_on("Wait for the whistle at penalties", "penalty_pause", "Off: the kick is taken half a second after it is given, as in the original."),
			_on("Goalkeepers guess at penalties", "penalty_guess", "The computer's goalkeeper picks a side, or the middle, as the kick is struck. Off: he waits and follows the ball, as in the original.")]],
		["Corners", [
			_on("Coloured aim", "corner_aim_colours", "The dots are green when the cross drops into the box, white when it's short and red when it's too long."),
			_on("Players walk to their places", "corner_walk", "Off: they are put there at once."),
			_on("The taker runs up", "corner_runup", "He walks back and runs up, as in the original. Off: he stands at the ball.")]],
		["Kick-off", [
			_on("The aim stays put", "kickoff_aim_held", "It stays where you last pointed. Off: it goes back to a long ball forward when you let go, as in the original."),
			_on("A short kick-off finds a team-mate", "kickoff_pass", "It goes to the man beside you. Off: it's tapped square and loose, as in the original.")]]]


static func _team_play() -> Array:
	return [
		["Both sides", [
			_pick("Match balance", "tuning", [["v2", "Goals!"], ["original", "Original"]], "Goals!: goalkeepers reach further and passes can go astray, for fewer goals and more throw-ins."),
			_on("Skills count for more", "skill_effects", "Poor passers misplace passes, and the best shooters hit it harder. Off: every pass is exact, as in the original."),
			_on("Best eleven", "best_eleven", "Each side starts with its best players in its best formation. Off: the first eleven in the team's file, as in the original."),
			_on("Quicker defenders", "quicker_defenders", "The slowest defenders in the 2026/27 squads get more pace. Off: as in the squads."),
			_on("More off the woodwork", "more_woodwork", "More shots and saves hit the bar and posts, and come back into play or go out. Off: only by chance, as in the original.")]],
		["Your team-mates", [
			_on("They step out to tackle", "mates_close_down", "One of them meets the man on the ball while you play another. Off: they hold their places, as in the original."),
			_on("They go for loose balls", "mates_loose_ball", "The nearest one does while your player is sliding. Off: nobody does until he's up, as in the original."),
			_on("You can pass back to your goalkeeper", "pass_to_keeper", "He kicks it straight up the pitch. Off: passes only go to outfield players, as in the original."),
			_on("More tactics to choose from", "new_tactics", "A sweeper, wide wingers, and wingers up with the forwards. Off: only the original's four."),
			_on("Assistant", "assistant", "He advises you on tactics before the match and at half time. In a career, he reports on your players each month.")]],
		["Computer teams", [
			_on("Their defenders close you down", "close_down", "They step out to meet you. Off: only the player nearest the ball chases it, as in the original."),
			_on("They steady themselves to shoot", "computer_shot_delay", "A fifth of a second on the ball first. Off: they shoot at once, as in the original."),
			_on("They change tactics", "computer_tactics", "From half time they push forward when behind and drop back to hold a lead. Off: one tactic all match, as in the original.")]],
		["Goalkeepers", [
			_on("They come out", "keeper_rush", "They run out to meet a man running at goal, better ones sooner. Off: they wait until the ball is in the box, as in the original."),
			_on("They gather loose balls", "keeper_gathers", "Coming out for a slow ball in the box, they hold it more often. Off: they often knock it back out, as in the original."),
			_on("They push loose balls wide", "keeper_wide", "A ball they can't hold goes to the side of the goal. Off: back where it came from, as in the original."),
			_on("They tip shots away", "keeper_tips", "Hard shots are sometimes tipped round the post or over the bar. Off: caught or knocked back out, as in the original.")]]]


static func _fitness() -> Array:
	var tiring := ["match/tiring", ["stronger"], "stronger tiring"]
	return [
		["Tiredness", [
			_pick("Tiring", "tiring", [["stronger", "Stronger (Goals!)"], ["original", "Original"]], "Stronger: players with little stamina slow down a lot by the end. Original: they barely tire."),
			_on("Very tired players make mistakes", "tired_effects", "They can also pull up injured.", tiring),
			_on("It lasts into the next career match", "career_tiredness", "A top club's players recover in 3 days, those of lower divisions take longer.", tiring)]],
		["Injuries", [
			_pick("Injuries from fouls", "injuries", [["fewer", "Fewer (Goals!)"], ["original", "Original"]], "Fewer: a sixth of the original's, which can hurt a man in three in a short match."),
			_on("Hurt players are replaced", "injury_subs", "They hobble off, while there are substitutes left. Off: only the badly injured are replaced, where they lie, as in the original.",
				["match/substitutions", ["on"], "substitutions on"])]]]


static func _screen() -> Array:
	return [
		["View", [
			_pick("The pitch runs", "view", [["vertical", "Up the screen (original)"], ["horizontal", "Across the screen"]], "H changes it in a match."),
			_pick("Zoom", "zoom", [[0.5, "0.5x: furthest away"], [0.75, "0.75x"], [1.0, "1x"], [1.25, "1.25x"], [1.5, "1.5x"], [2.0, "2x: nearest"]], "How near the view is. - and = change it in a match."),
			_on("Zoom out for goal kicks and penalties", "auto_zoom", "Then back again, as the original did on its Auto scale."),
			_pick("Movement", "original_look", [[false, "Smooth"], [true, "Original"]], "Original: whole pixels, 50 times a second, without most of the port's extra pictures and effects.")]],
		["Score and clock", [
			_pick("Score", "hud", [["floating", "On its own"], ["bar", "On a bar (original)"]], "The score, clock and names over the pitch, or on the original's bar along the bottom."),
			_pick("The bar", "bar_alpha", [[1.0, "Solid (original)"], [0.75, "Dark"], [0.5, "See-through"], [0.3, "Light"]], "How much of the pitch shows through it.", ["match/hud", ["bar"], "the score on a bar"]),
			_pick("Clock", "clock", [["match", "Minutes played, 0 to 90"], ["original", "Time left (original)"]], "What the clock shows."),
			_on("Name both teams' players", "both_names", "The last player on the ball from each side is named at the top. Off: only one of them."),
			_on("Team names in messages", "team_names", "THROW-IN TO GRANITE CITY RED. Off: PLAYER 1 and COMPUTER, as in the original."),
			_pick("Behind half and full time", "overlay_alpha", [[1.0, "Black (original)"], [0.8, "Dark"], [0.6, "See-through"], [0.4, "Light"]], "How much of the pitch shows behind those pages.")]],
		["Marks on players", [
			_on("Your player's number under him", "player_marker", "His shirt number, under his feet."),
			_on("Injured and tired players", "condition_marks", "A red cross over an injured player, a bar over a tired one.")]],
		["Radar", [
			_pick("Radar", "scanner", [["auto", "On, moves out of the way"], ["fixed", "On, stays in its corner"], ["off", "Off"]], "The small map of the pitch. It can move away from the ball at corners and throw-ins."),
			_pick("Radar size", "radar_size", [[1.0, "1x (original)"], [1.5, "1.5x"], [2.0, "2x"], [2.5, "2.5x"]], "R changes it in a match.", ["match/scanner", ["auto", "fixed"], "the radar on"])]]]


static func _around() -> Array:
	return [
		["Before kick-off", [
			_on("Both line-ups", "team_sheet", "The two teams side by side."),
			_on("Each team on a pitch", "lineup_pages", "With its manager, last results and substitutes."),
			_on("Walk-out", "walk_out", "The teams walk out and line up before each half, as in the original.")]],
		["After a goal", [
			_pick("Celebration", "celebration", [["fans", "To the fans (Goals!)"], ["original", "Original"]], "To the fans: the scorer and a few team-mates run to their own supporters. Original: he celebrates where he is."),
			_on("Longer celebrations", "long_celebration", "Three seconds more before the scorer's name and the replay."),
			_on("Zoom in on the scorer", "goal_zoom", "And on the fans."),
			_pick("Replay of each goal", "replays", [["auto", "Show it"], ["auto_save", "Show it and save it"], ["off", "Off"]], "Saved goals are kept under Action Replays on the main menu.")]],
		["At the end", [
			_on("Highlights", "highlights", "Every goal again in slow motion. Enter: the next, H or B: the other view, Esc: skip them."),
			_pick("Highlights are seen", "highlights_view", [["same", "As the match was played"], ["other", "From the other view"], ["both", "Both, one after the other"]], "Up the screen, or across it.",
				["match/highlights", [true], "highlights on"]),
			_on("Shots off the bar and posts", "highlights_woodwork", "With the goals, in the order they happened.", ["match/highlights", [true], "highlights on"]),
			_on("Lifting the trophy", "trophy_scene", "Your squad lifts it when you win a tournament, or a cup or league in a career.")]]]


static func _looks() -> Array:
	return [
		["Players and referee", [
			_on("Players look different", "varied_looks", "Skin, hair and eyes, and they blink. Off: all alike, as in the original."),
			_on("Shaded kits", "kit_shading", "A light side and a dark side. Off: flat, as in the original."),
			_on("Numbers on their backs", "kit_details", "When the view is near enough, up the screen."),
			_on("Numbers by position", "position_numbers", "Defenders from 2, then midfielders, and forwards up to 11. Off: the numbers in the team's file."),
			_pick("Goalkeepers' kits", "keeper_kits", [["varied", "Varied (Goals!)"], ["original", "Green (original)"]], "Varied: colours that don't clash with either team."),
			_on("Goalkeepers' gloves", "keeper_gloves", "White ones."),
			_on("Referee on the pitch", "referee_on_pitch", "He keeps up with play. Off: he isn't seen, as in the original."),
			_on("The referee holds up his cards", "referee_cards", "Yellow or red.")]],
		["Ball and pitch", [
			_on("Rolling ball", "rolling_ball", "It turns as it travels. Off: it doesn't, as in the original."),
			_on("The ball feels the pitch", "pitch_effects", "It skids on wet grass, runs on hard bare patches and slows in mud. Off: the same everywhere, as in the original. Not over LAN."),
			_on("Marks on the grass", "pitch_marks", "Mud where players slide and goalkeepers dive, for the rest of the match."),
			_on("The ball stops at the boards", "ball_stops_at_stand", "Off: it runs on through them, as in the original."),
			_on("Heated pitches at top grounds", "heated_pitches", "Snow lies on the roofs there, but not on the grass."),
			_on("Career pitches by season", "career_pitches", "Wet, muddy and windy in winter, dry in summer, and snow in colder countries.")]],
		["Your own graphics", [{"row": "graphics_pack", "name": "Graphics pack", "help": "Other players, goalkeepers, ball or pitches: PNG files in your packs folder. Its README explains them."},
			{"row": "make_pack", "name": "Make a graphics pack", "help": "Writes your disks' pictures into a new folder for you to draw over. They stay on this computer."}]]]


static func _grounds() -> Array:
	var weather := ["match/weather", [true], "rain and snow on"]
	return [
		["Weather and light", [
			_on("Rain and snow", "weather", "Rain falls on a wet pitch and snow on a snowy one."),
			_on("It changes during a match", "weather_changes", "Showers come and go, and the grass gets wetter or dries.", weather),
			_on("The ball changes with it", "weather_pitch", "Quicker on soaked grass, as normal once it has dried. Not over LAN.", ["match/weather_changes", [true], "changing weather"]),
			_on("The stand's shadow", "stadium_shadow", "It falls across the pitch on a dry day."),
			_pick("Evening matches", "evening", [["off", "Off"], ["sometimes", "One in four"], ["always", "Always"]], "Experimental: floodlights and dark stands."),
			_pick("Time of year", "season", [["random", "Random"], ["calendar", "Today's date"], ["spring", "Spring"], ["summer", "Summer"], ["autumn", "Autumn"], ["winter", "Winter"]],
				"The trees and fields round the smaller grounds. A career goes by its own date, and snow is always winter.")]],
		["Grounds", [
			_pick("Grounds", "ground", [["by_club", "To suit the club (Goals!)"], ["no_track", "All big"], ["original", "Original"]], "To suit the club: smaller clubs have smaller, emptier grounds. Original: a running track round every pitch."),
			_pick("LED advertising boards", "led_boards", [[false, "Off"], [true, "At the biggest grounds"], ["all", "Everywhere"]], "Moving adverts, the score, and GOAL! when there is one."),
			_on("Printed adverts", "ground_adverts", "Made-up shops and firms, at the grounds without LED boards.", ["match/led_boards", [false, true], "some grounds without LED boards"]),
			_on("Dugouts", "dugouts", "The managers, coaches and substitutes by the touchline."),
			_on("Police and stewards", "touchline_people", "They stand by the crowd.")]],
		["Crowd", [
			_on("Moving crowd", "animated_crowd", "It moves, in lots of colours, and goes wild after a goal."),
			_pick("Size of the people", "crowd_size", [[0.85, "Smallest"], [1.0, "Small"], [1.2, "Bigger"], [1.4, "As big as the players"]], "The people in the stands, against the players."),
			_on("Paper thrown after a goal", "pitch_fans", "From the stand.")]]]


static func _teams() -> Array:
	return [
		["Teams", [
			_on("The disks' 1992 teams", "teams/disk_teams", "Listed beside the 2026/27 teams in Single Match, the League and Edit Teams."),
			_on("Russia in tournaments", "teams/russia", "Off: left out, as in real competitions at present. A tournament already started keeps its teams.")]],
		["Ratings", [
			_on("Club strengths by prediction", "teams/club_strengths", "The 2026/27 teams are as strong as in predicted tables and rankings, and their players' skills are set to match. Off: the squads as they came."),
			_on("Your own ratings file", "teams/player_file", "If you've imported one (Extras > Import and export). Off: the ratings that come with the game.")]],
		["Results of matches nobody plays", [
			_pick("League and Cup", "teams/quick_results", _results(), "Goals!: by the teams' ratings, with a home advantage and fewer shocks. Original: no home advantage, and many upsets."),
			_pick("International", "teams/intl_results", _results(), "Goals!: a much better side nearly always wins. Original: many upsets."),
			_pick("Career", "teams/career_results", _results(), "Goals!: by the clubs' strengths, with a home advantage. Original: from every player's skills, with no home advantage.")]]]


static func _results() -> Array:
	return [["v2", "Goals!"], ["original", "Original"]]


static func _career() -> Array:
	var nations := ["teams/internationals", [true], "summer tournaments on"]
	return [
		["You and your board", [
			_on("The board", "teams/board", "They decide how much you may spend on players and the ground. Off: spend all the money as you like."),
			_on("Job offers and the sack", "teams/jobs", "Bigger clubs may want you, and a long bad run or relegation can cost you your job. Off: you stay at your club."),
			_on("Wages", "teams/wages", "Every club pays its players each week. Off: wages are only shown."),
			_on("Your owners take money out", "teams/owners", "Each summer: a fifth of the profit, and most of what's left lying idle.", ["teams/wages", [true], "wages on"])]],
		["Transfers", [
			_on("Other clubs bid for your players", "teams/computer_bids", "You accept or turn them down."),
			_on("Transfer talks", "teams/negotiation", "Clubs answer your bids a day later and name their price, and bid for the players you list. Off: deals are done at once."),
			_on("Other clubs buy and sell", "teams/computer_transfers", "Among themselves, in the transfer windows."),
			_on("Rivals don't deal", "teams/rivals", "Derby rivals hardly ever sell or lend each other players, and a player won't join his old club's rivals for a few seasons."),
			_on("Transfers abroad", "teams/abroad", "You and the computer's clubs can buy from and sell to clubs in other countries.")]],
		["Players and clubs", [
			_on("Players age and retire", "teams/ageing", "Each summer they get better or worse, the old ones retire and young ones take their places."),
			_on("Players train all week", "teams/training", "Those who don't play lose less, young regulars can improve in January, and players get better at particular skills.", ["teams/ageing", [true], "players age and retire on"]),
			_on("The other clubs' boards act", "teams/other_boards", "They build, sell players to pay the wages, and sack managers. One may ask you to take over."),
			_on("A new manager's lift", "teams/manager_lift", "A club that changes its manager plays a little better for five matches.", ["teams/other_boards", [true], "the other clubs' boards on"])]],
		["Internationals", [
			_on("Summer tournaments", "teams/internationals", "The World Finals, the European Finals and the African Finals, for you to follow."),
			_on("Nations Series and qualifying", "teams/nations_league", "Played in the international breaks. Your players are called up, and one may come back hurt.", nations),
			_on("African Finals in January", "teams/winter_africa", "From 2028. The players picked miss their clubs' matches until their country is out. Off: in the summer.", nations)]],
		["Only for careers you start from now on", [
			_on("Your edited squads", "teams/career_edits", "Start with the changes you've made in Edit Teams."),
			_on("Non-league football", "teams/non_league", "In England, the Non-League Premier and its North and South. In France, Germany, Italy, the Netherlands and Spain, down to the fourth level."),
			_on("Contracts", "teams/contracts", "Players sign for one to five years, and leave for nothing when that runs out.")]]]


static func _sound() -> Array:
	var crowd := ["match/crowd", [true], "crowd sound on"]
	var out := [
		["Everything", [{"row": "slider", "at": "sound/volume", "name": "Volume", "help": "Everything you hear."},
			_pick("Stereo", "sound/stereo", [[100, "Wide, as an Amiga"], [70, "Easier on headphones"], [40, "Narrow"], [0, "Mono"]], "How far apart the left and the right are.")]],
		["Crowd", [
			_on("Crowd sound", "crowd", "In matches."),
			_pick("Kind of crowd", "crowd_style", [["stadium", "Stadium"], ["original", "Original"], ["v2", "The port's first one"]], "Stadium: singing and cheering that rises as a team attacks. Original: a murmur that builds near the goals.", crowd)]],
		["Menu music", [_on("Menu music", "sound/menu_music", "The game's own tune, or your songs in a random order once you add any."),
			{"row": "slider", "at": "sound/music_volume", "name": "Music volume", "help": "The menu music only. Volume, above, changes it too.", "only": ["sound/menu_music", [true], "menu music on"]},
			{"row": "songs", "name": "Your songs", "help": "Add .wav, .ogg or .mp3 files. Each is copied, so you can move the original. Only on this computer."}]]]
	if preload("res://scripts/audio/recorded_crowd.gd").new_there():   # only where the clips are (the owner's copy)
		out[1][1].append(_pick("Crowd recordings", "crowd_recordings", [["mixed", "All"], ["current", "The earlier ones only"]], "From the next match on.", ["match/crowd_style", ["stadium"], "the Stadium crowd"]))
	return out


static func _display() -> Array:
	var pictures := [["mix", "All, one after another"], ["stadium", "By the time of day"], ["random", "A new one each time"], ["pitch", "A pitch"]]
	for n in StadiumPage.all():
		pictures.append([n, String(n).capitalize()])
	return [
		["Screen", [
			_on("Full screen", "display/fullscreen", "Off: in a window."),
			_on("V-sync", "display/vsync", "Smooth movement at the screen's own rate. Off: more frames a second are possible."),
			_pick("Most frames a second", "display/max_fps", Settings.FPS_CHOICES.map(func(f): return [f, "No limit" if f == 0 else str(f)]), "A lower limit saves power."),
			_on("Show frames a second", "show_fps", "In matches.")]],
		["Menus", [
			_pick("Menu style", "display/menu_style", [["modern", "Modern"], ["original", "Original"]], "Original: the Amiga's screens. To come back, choose MODERN at the bottom of its OPTIONS."),
			_pick("Background", "display/menu_background", pictures, "The picture behind the modern menus. All, and By the time of day, change every 45 seconds. A new one each time: each time you start the game."),
			_on("Moving menus", "display/menu_animation", "The screens, the buttons and the logo of the modern menus."),
			_on("Moving backgrounds", "display/moving_backgrounds", "The pictures behind the menus: players, crowds, the sea, the weather."),
			_pick("Size of these pages", "display/menu_size", [["large", "Large"], ["medium", "Medium"], ["small", "Small"]], "This one, Edit Teams and a few more."),
			_pick("Money", "display/currency", [["gbp", "Pounds (£)"], ["eur", "Euros (€)"], ["usd", "Dollars ($)"]], "Kept in pounds and shown at fixed rates: €1.17 or $1.27 to the pound.")]]]
