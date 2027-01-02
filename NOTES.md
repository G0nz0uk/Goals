# Notes

## To do
**The owner**
- [ ] Provide a .wav for the menu music. It goes in as `game/audio/music/menu.wav` (kept out of git until its licence is known; MenuMusic plays it when it is there). Needed with it: who made it and
  whether it may be shared, for the credits and before it goes in a public build.
- [ ] Look at the trophy scene: `powershell -File tools/trophy_try.ps1` (it opens on it), or win a final. Check the captains of teams you know. And play a match or two against teams that change tactics.
- [ ] Watch the menu backgrounds on the Deck: do they all move enough, and do the menus still feel quick?
- [ ] Listen to the menu music go round (the join is at 54 s, then every 54 s): right place, and the right volume to begin with (60%)?
- [ ] Look at the new Options page (one page now) and a new season's predictions: is anything hard to find, badly worded, or in the wrong group? Do the odds look right?
- [ ] The Deck: start Goals! twice (Desktop Mode is easiest): does the second say it is already open? Does "no cup in progress" ever come back?
- [ ] Look at the path at a small ground (walkers, two talking, the bike), the rail at a club house ground, and the pipe in winter.
- [ ] Try the through ball (Options > On the ball; then hold X or J in a match): does it go far enough in front of him (or too far), are the chips right, is the timing right, and is 90 the right passing to need?
  Then "Everybody (experimental)": do the computer's teams use it too much or too little? And over LAN between two machines (only tried on one).
- [ ] Try the bicycle kick button (Options > On the ball; then Y or I under a cross): easy or hard enough, too many goals, and do you miss the replay on Y while the ball is in play?
- [ ] Try a country's league and cup (League and Cup menus), a custom cup with RANDOM, COUNTRY, and the page of the chosen teams.
- [ ] Play at a non-league ground by a wood (Non-League North and South and below): enough trees, are the leaves and birds right, and is one ground in three about right? And the corner trees at Colchester or Wycombe.
- [ ] Look at a penalty (the keeper faces the taker now) and the two names at the top of a match: clear enough, or in the way?
- [ ] Play 1.3.45 on the PC and the Steam Deck and check:
  - [ ] The results page on the Deck: is the smaller text big enough, and is anything missing from the panel? Tactics with Start while the ball is in play. The bookmakers' score: believable?
  - [ ] Off the woodwork (Options > Team play): too much, too little, enough goals? Do keepers look right on the pitch?
  - [ ] Weather: does it change often enough, can you see the grass get wetter or drier, and is the ball right when it does?
  - [ ] A career's STADIUM page at a small club: the prices, what each job earns, LED boards on one side in a match.
  - [ ] Snow at a top ground (single match, pitch SNOW, home side North London Red): green pitch, white roofs. At a small one: white pitch.
  - [ ] An Italian career: Italy 1, B and C. Grounds that still look the wrong size (game/data/grounds.json; "guess" are the unsure ones).
  - [ ] Qualifying for the European Finals or World Finals in a career, ASK HIS CLUB, scorers abroad, and MOVE PLAYERS with one shape.
  - [ ] Both: the career's new pages (SQUAD, TEAM & TACTICS, TRANSFERS > YOUR SQUAD, FIXTURES), and good keepers coming out earlier: too early?
  - [ ] Both: CONTINUE at full time, after the match report too; injuries (too many still?); MOVE PLAYERS (your own tactics) with the pad and in a match.
  - [ ] A career's January 2028: is about a month without the players at the Africa Cup right?
  - [ ] Both: the other side's corners are seen kicked, goal kicks leave the spot, and a goal saved since 1.3.24 opens again.
  - [ ] Both: goals a match (too few or too many?), the computer's shooting, keepers, passing back to the keeper, first-time shots, free kicks.
  - [ ] Both: an evening match (four shadows, phone flashes, LED boards, the curved dark at the corners); on the Deck, does it run smoothly?
  - [ ] Both: the referee's figures before a match, his arm with a card, and a few career matches (tired players, substitutes).
  - [ ] Both: dribbling with a player rated 85 or over (too easy now?), and the shaded stand on a sunny day.
  - [ ] PC against Deck over LAN: any lag, or the ball stuck to a player's feet? (Not tried between two machines since 1.3.19.)

## 2 January 2027: results page, half-time buttons, a predicted score, tactics at any time (in 1.3.45)

- The owner: the results page is "a horrible long list". Now one competition at a time from a drop-down (C26View.result_groups; your own division first, "All competitions" is the old list),
  13 lines on a screen (ModernList.compact), and a panel about the highlighted one (ModernList.details): scorers, cards, man of the match, crowd. "Crowd ascendancy" was read as the
  attendance. Each result now keeps its crowd (C26Stadium.crowd, the same sums as a played match's); one from before shows what the clubs would draw now. Original style: a button goes to the next
  league, and cards and crowd are a line of their own. About 1 ms more for each result.
- "Same font size at the bottom of menus": the half-time row uses ModernStyle.row; the career page's EXIT, PLAY ... use ModernStyle.same. The other pages' rows were measured: their words fit at full size.
- Then "can you check this on all pages": menu_flow now measures every button drawn on every page it opens, in four window shapes (ModernStyle.watched), and the original style's lists.
  Uneven were: PICK PLAYERS and OK on the squad page in a 4:3 window; rows in a nearly square window (ModernStyle.row gave up too soon); the player and career pages, where the upper row was a
  size smaller than the lower. In the original style each button squeezed its own words (the career page's TRANSFERS to a quarter of its width): C26List now has one size for a page's buttons, and a
  crowded row goes over two lines. Half time there too. The pages rebuilt from the original game keep its lettering.
- "Have a bookies predicted scores before you play": C26Tips.for_match, on the match screen (every match but practice) and the career page. A career's goes by the quick results' expected
  goals, injuries counted; others by the teams' overalls (Tournament.means). The score is the expected goals to the nearest whole one. Shown only: changes no result.
- "Be able to change tactics at any time in a game": Start or U in play opens the panel at once for the tactic and the match waits (MatchView._sub_live); it used to be booked for the next
  stoppage. A substitution still waits for one (stick up or down). The button that closes it doesn't play the ball. Not over LAN.
- Tests: menu_flow (_results_page), tips_probe (_one_match), full_time_probe way=play.
- With your own edited names in the save folder, two tests fail that pass on a clean one, as they look for the shipped names: run_tests.gd ("two of one name in a list's team")
  and abroad_probe ("Madrid White"; it then stops on an error and sits idle for minutes, which looks like a hang). The game itself is fine. To do: give run_tests.ps1 a save folder of its own.

## 1 January 2027, later: training and the assistant's report (in 1.3.45)

- The owner: "players will be training all week so won't drop too much, maybe they improve in some places and need to be in the 1st 11 recommended by the assistant". C26Training, option teams/training, on: half the
  loss for not playing; young regulars averaging 6.5 may gain a point in January, off their summer's rise; half of any rise goes to two skills (never pace). Squad > ASSISTANT: who should start, improved, need games,
  could go far; PUT THEM IN. Line in the news each month till read. All figures are ours. training_probe.gd, and _assistant_report in menu_flow.gd.
- Checked for the owner, no change needed: let go of the stick and a player runs on. $1163e slows him by (top speed - speed + 350) / 64 an update, as OriginalLocomotion has it: 0.44 s and 23 px at a top speed of 140, 0.66 s and 62 px
  at 235. Only pace counts, and quicker men run on further; everyone takes as long to reach his own top speed. He stops dead only when an opponent has the ball and he faces him ($1b0be).
  Offered, not asked for: better players stopping and turning quicker, as an option.
- Found by the tests, with a spreadsheet of the owner's own names imported: in a career small clubs had lost their village grounds, and some grounds were the wrong size. They were looked up by the player's name for the club. Now by
  C26Career.game_name(), rivals and the stadium pages' ground names too; clubs_probe renames every club and compares. The suite itself wants a user folder without packs/edits.json and names.json: some tests look for the
  game's own names, and abroad_probe.gd stops for good when it can't find one.
- The career page has a NEWS button by TRANSFERS (modern style; the owner had missed the panel's SEE ALL), and a row's words are all one size ("we need all the fonts to be the same size"): ModernStyle.row() gives each
  button the width its word needs, and smaller letters to the whole row only when that isn't enough. Used by the career page, the lists, the team picker; the tactics editor's one long button is wider.
  menu_flow checks the rows.

## 1 January 2027: news of the other divisions (in 1.3.45)

- "How do I see news and transfer news for the other divisions/leagues?": the career page's NEWS panel opens a page (C26News, _c26_news): clubs without a manager, club news, the latest 12 transfers, and who leads,
  scores and is in form, for all the divisions or one from the drop-down, leagues abroad too. DEALS has the same drop-down. Original style: a NEWS button by QUICK RESULT (not while a bid for a player waits with four buttons).
- Clubs abroad have transfers and figures only: their boards don't act. The career keeps the last 60 club stories of all divisions together (C26Boards.NEWS), so a division's oldest go by the spring.
- Tests: _news_page in menu_flow.gd, both styles. One random run (monkey.gd, seed 12) crashed in Godot as it closed, after its last line, without having opened NEWS; the same seed again didn't.

## 31 December 2026, later: the owner's first career with an imported spreadsheet (in 1.3.45)

- "Existing players you offer a new contract need to go away and think about your offer": C26Contracts.offer() now only asks. He answers 2 to 4 match days later (THINKS), on the career's
  page: signed at the wage he wanted, or no and why. After a no, ask again in the other half of the season (before 31 Dec the reasons held for a whole season). No days left: he answers at
  once. The Contracts page no longer gives away who would refuse. p.thinking, p.said_no, C26Career.thoughts; contracts_probe.
- "Pace bar looks odd": a career player's bars began at 124 for pace, so 110 was a dot. Now out of 200, in the colours of Player Statistics.
- "Can't select reserve players here in list": Team and Tactics lists the whole squad and scrolls (RES), both menu styles. A player's statistics from there have SWAP HIM (modern style).
- "Hard to read all these ... maybe a dropdown is better": one NEW CONTRACT drop-down for the years. The original style has two buttons: the year, and CONTRACT.
- The game's own club name on Team and Tactics, and in a career's matches (line-ups, messages, banners, boards, trophies, replays): AlteredClubs.team_name(). A team's `name` stays the game's,
  as grounds, derbies and faces are found by it. The career's squads have that name in capitals, which yours() didn't know. clubs_probe.

## 31 December 2026: fans, stripes, imports in a career, the woodwork in the highlights (in 1.3.45)

- "Fans facing wrong way at the bottom again": they were drawn from behind, but with their hands over their seat backs and a band of skin under the hair, so they seemed to face us; easiest seen with few fans in.
  crowd.gdshader: what a fan does in front of him is hidden by his back now, and only his neck shows. Every ground's bottom stand, both views.
- "Stripy pitches carry on outside the pitch": V2Stands.rough() is the pitch's grass without its stripes, past the rail of a non-league ground and in a league ground's corners with trees. tests/stands_probe.gd.
- "If I import then all works ... but not in the career mode even if I start a new one": the career itself did have the players, but the pages where a club is chosen showed the game's own names and players (C26Squads.at_start now).
  Also wrong: small clubs only in the English Cup had made-up players (C26NonLeague.edited), non-league clubs with names over 19 letters kept the game's name, and another country's lower divisions kept the old players until the game was
  restarted. Checked with the owner's CSV: all of a new English career's clubs. A career already started still keeps its players' names and skills. clubs_probe has checks.
- Highlights: shots off the bar and posts, in order with the goals (option "Shots off the bar and posts", match/highlights_woodwork, on). None if it goes in within about a second: the goal's clip shows it. "Highlights" itself was there, on.

## 30 December 2026, night: much longer testing (in 1.3.45)

- The owner: "can you do much longer thorough testing". Six careers of 25 seasons (England three times, Germany, Spain, Scotland), four seasons in each of 30 other countries, twelve careers from 1.3.7 to 1.3.43
  carried on for three seasons, 310 matches in the real engine and tests/soak_probe.gd's busy manager; half with the owner's CSV.
- Clubs abroad grew without end (players of 88 or more: 24, 207 after ten seasons, 2,241 after 22): they hardly buy or sell. C26Ages._keep_level holds each near its level in the world file.
- C26Stadium.overall and base picked every club's side for one ground (C26Market.all_squads): one_squad now. A day in the tenth season: 2.7 seconds before, 0.2 after. The clubs abroad's squads are worked out a few at
  a time on the career's page (C26Abroad.warm).
- A career opened again played on differently: strengths are to six places, the save keeps the order things are in, an under 21 called up counts in the wages at once, and C26Career.from_dict forgets what was known of the
  clubs abroad. Checked by playing the same season straight through and opened again every few days. tests/abroad_probe.gd has a check for each.
- Left as it is: in careers past about fifteen seasons the top division's players at home average some five points more than at the start. Saves grow to about 10 MB in 25 seasons.

## 30 December 2026, late: whole seasons and spreadsheets tried out (in 1.3.45)

- The owner: "do full league, cup and career testing", close to the real teams, and "someone exporting the csv ... if they edit the names and players". Eight careers at once, 36 seasons, half with the game's names and half
  with the owner's CSV; every country's league and cups; 40 of each tournament. All finished. First Division, 15 seasons each: Manchester Blue and North London Red win 13, their real selves 14.
- Found by comparing the two: C26Career.start gave every edited club its best eleven's strength against the listed eleven's (West London Blue +26%, any edit at all). Best against best now; clubs_probe checks it.
- TeamCsv.open and separator: semicolons, tabs, UTF-16 and Windows' own letters. Players' names may have 17 letters (Teams.PLAYER_NAME): six of the game's have more than 15, so an untouched export changed six teams.
- A league abroad's table in a career shows the player's own club names (it had the game's).
- CountryComps.going_up: second teams stay below the level C26Seconds.SIDES gives them, as in the career (Northern Dragons B had gone up).
- The owner: "redo the videos if they contain names". Both in build/video (git-ignored): the same moves filmed again with 1.3.37's code and only the names shown changed, scarves too; the pages from 1.3.45.

## 30 December 2026, night: names of the game's own, skills nudged (in 1.3.45)

- The owner, of the names in 1.3.43: "too close". tools/alter_names.py now changes two to four letters of each surname (Hiram Hano) and swaps the first name for another with the same initial and length,
  from the same countries as far as can be. AlteredNames does the same to a real name. Three of 48,168 can't be changed.
- The owner: "alter all of them by 1 or 2 ... but keeps the stats very close", then "players and teams overall scores should be almost exactly the same". tests/nudge_skills.gd, run once after
  alter_names.py: all 317,192 skills moved by 1 or 2 of 200, every player's and team's overall exactly as before.
- The owner's CSV still brings everything back. Two fixes for it: TeamCsv keeps a set overall when no skill moves by more than 2, and Teams.diff writes the overall along with new skills.
- The owner: "club and league and cup names need to change too", in the pictures as well, and "I just want 1.3.45" (1.3.44 was never released). tools/alter_clubs.py changes them in the data: the big
  clubs described ("Munich Red"), the others by a few letters, grounds the same, plain names for leagues and cups ("First Division"). tests/clubs_probe.gd checks them; tools/export.ps1 runs it.
- AlteredClubs turns a real club's name into the game's (fingerprints only, as for players), so the 1993 disks' teams, old edits, old careers and the owner's CSV still find their clubs, grounds and derbies.
- Names of the player's own: a club's from the CSV, in careers too now; leagues', cups' and grounds' from names.csv, put in as the text is drawn (AlteredClubs.shown).
- The project began again on GitHub with one commit (docs/GITHUB.md): the old one is Goals-old, private. tools/alter_clubs.py has the real leagues in it, so it is with the originals, not here.
- To make the data again: alter_names.py, alter_clubs.py, then nudge_skills.gd, once each, from the originals the owner keeps.
- Careers abroad and the clubs met in Europe use the player's edited squads too (they never did): with the owner's CSV every name is real again, tried in a German and an English career.
- A career, cup, league or line-up from before opens as it was: AlteredClubs.career and saved turn the clubs' ids abroad (made from their names) and the leagues' names into the new ones. Tried with a
  Scottish career made by 1.3.43 and played to the end of its season.
- Two older faults found on the way: a Second Division club in the cup final could have a play-off the same day (the first play-offs are on the Friday now), and errors in the log when an English career
  started with edited squads.
- Pictures for the front page: `--ground=by_club --printed-boards` with `--smoke`, or the ground is the original's with its real sponsors on the boards.
- The owner: "remove the release for now until we are happy", then "keep the main one saved on github but hidden". 1.3.45 is a draft release; the project itself is public again since 30 Dec.
- Still real: the 1993 teams read from the player's own disks, "Wembley" (the original's pitch), the clubs' ids inside the data ("grimsby_town"), never shown, and the titles of sources and recordings in the credits.
- Older notes have the new names in them too, quotations included.

## 30 December 2026, evening: names altered (in 1.3.43)

- The owner: "alter all the real names very slightly so we don't have licence issues". A letter or so of each surname, 37,700 players and managers, done to the data
  itself by tools/alter_names.py: the same man has the same name in his club and country, and no altered name is another player's in the data. The world zip now holds only the team files the game
  reads (its others had the names too). Birth years, captains and the reference ratings are altered with them.
- The real ones: a teams.csv and the original files, kept by the owner on their own computer, never for the public. Importing that CSV brings the real names back (tried: all but six of 39,649, which lose
  a letter of their "II"). AlteredNames.of turns a real name into the game's, so captains, ages, looks and ratings files still find him; its file holds fingerprints, not names.
- tests/names_probe.gd: no real name in the data. tools/export.ps1 runs it and makes no build if it fails.
- Unset skin, hair and eye shades are picked from the name, so many players look a little different.
- The front page's pictures: no real names in them now. The matches and the rest were retaken for 1.3.45.
- The old versions on GitHub and these notes were cleaned the same way (the owner asked; docs/GITHUB.md has how), so older notes and quotations have altered names in them too.
- Next (the owner, 30 Dec): altered club, league and cup names too, with everything real again from the owner's own CSV, and the GitHub page to match. The ratings are the owner's own work (from a player
  file of their own making); who plays where is still the World file's.

## 30 December 2026, evening: the logo's S (in 1.3.43)

- The top of the S in GOALS! was speckled dark where the other letters are white (the owner): it took each row's colours from the G's rim. Now from inside the letter (GoalsLogo._row_fills); menu_flow compares it with the L.

## 30 December 2026, later: the backgrounds' own switch (in 1.3.42)

- The owner's Deck, 1.3.41: "this background has zero animation". Its photo is the still picture exactly (players and stars where they are with Moving menus off), so that saved setting is off there. Not by
  default: a new Deck (SteamDeck=1, no settings) moves. Why it is off there isn't known. The owner switched it on and it works on the Deck.
- New option display/moving_backgrounds, on by default, apart from Moving menus: with that off, the backgrounds now move (tried as a Deck on the PC; not on the real one).
- The default background is now "mix", all 21 in turn, 45 s each (the owner: "make the default every 45 seconds"); it was a new one each start. The next picture is made ready on another thread 8 s early
  (StadiumPage._prepare): made as the fade began, it held a frame up for 39 ms on the PC (6 is usual, under 7 now).
- Night and fireworks: the grass is floodlit green, not dark blue (the owner: "a bit more lit up if the crowd are there").
- The two big players from the grass (night, sunset, noon, fireworks) are gone: "stop these running about, they look silly".

## 30 December 2026: every menu background moves (in 1.3.41)

- The owner, of the lighthouse picture on the Deck: "i thought you said all backgrounds are animated, this one does nothing. the boat isn't even moving or sea". True: the boats, players, balloons, smoke, rain,
  snow, fireworks and lightning were painted into the pictures, with only small things moving over them.
- Now none of that is in the pictures (tests/make_menu_art.gd); StadiumMotion draws it live. In every one a match goes on and the crowd bobs. The sea: waves, four sailing boats, a steamer, the lighthouse's
  beam going round. Also balloons, petals, leaves, chimney smoke, an aeroplane, fuller fireworks, a new bolt of lightning each time. Seaside, harbour and sunrise have a front_*.png, so boats and clouds go behind things.
- About 1 ms or less a picture on the PC, 30 times a second; not measured on the Deck. Moving menus off: the same pictures, still.
- tests/backgrounds_probe.gd (in the suite) fails if any picture stands still. `--menu-picture=seaside` with `--shot` photographs one.

## 30 December 2026: tidying GitHub

- The owner: "clean up the old tags and releases too and shorten the release notes". Only 1.3.40 and 1.3.39 are left, with their tags; every older version's commit is still on master.
- Release notes are now a few lines and links. The long list went to docs/KNOWN-ISSUES.md: keep it up to date with each release.

## 30 December 2026: menu music (in 1.3.40)

- The owner: "can you use this for the menu music ... allow for the volume to be changed in the options. make it loop nicely". The owner's goalv2.wav (58.6 s) becomes game/audio/music/menu.ogg with
  tools/make_menu_music.ps1: 9 dB louder, otherwise as it was. The song dies away for its last five seconds, so its opening comes in again at 54.0 s, under the last echoes, and play loops from there
  (loop_offset in menu.ogg.import). Measured from Godot's own output, three times round: the same as a new copy of the song every 54 s, no click, and the join no quieter than the song's own pauses.
- game/audio/music is still kept out of git and goes in the builds, like the crowd recordings. Keep goalv2.wav: the script needs it to make the file again.
- Option sound/music_volume (0.6; squared, so -9 dB, where the music was fixed at -10 dB before). The tune resumes where it was after a match (MenuMusic._resume). A player's own songs replace it, as before.

## 30 December 2026: predictions, what the board expect, and one Options page (in 1.3.39)

- The owner: "at the start of the season show predictions for the leagues and cups ... what the betting companies think". C26Tips (game/scripts/career26/c26_tips.gd): every division's order with odds to
  win it, go up and go down, and the cups' favourites. Shown once as a season begins, then from TABLES > PREDICTIONS with each club's place now. From the clubs' strengths on the first day, kept with
  the career ("tips"); its own random numbers, so no result changes. Not real firms' odds: those wouldn't match the game's squads. Fourth Division's agree with 300 seasons played to within 5 in 100.
- "Does the board really expect relegation? Poor Colchester": no. 20th of 24 is safe (23rd and 24th go down), but the page didn't say so. It does now (C26Board.wish). The place itself is as before: Colchester's
  eleven averages 62.5, 20th by strength in our Fourth Division. Not checked against real predictions.
- "Go through all the games options area and tidy it all up and remove any duplication": the modern menus had two pages, OPTIONS and MORE OPTIONS, with 14 of the same settings on both, and the keys on two.
  - One page now. What is on it is a list, OptionsList (game/scripts/ui/options_list.gd): 13 groups, headings in each, short names, plain explanations ("Original" and "Goals!", never "v2").
  - modern_options.gd is gone. The original style's OPTIONS is as it was. The keys and pad are only on the Controls page.
  - No setting was removed and no default changed. An option that does nothing as things are set is greyed.
  - A new setting must go in OptionsList: tests/options_probe.gd fails if one is missing or there twice.
- Tests: options_probe.gd and tips_probe.gd, both in the suite; menu_flow.gd changed for the one page.

## 29 December 2026: a bicycle kick button, Team Changes and the through ball (in 1.3.38)

- The owner: "can we have a option to have the bicycle kick as a button too? y maybe". Option match/bicycle_button, off by default. V2BicycleKick (game/scripts/match/v2_bicycle_kick.gd):
  Y or I pressed up to 25 updates early; he jumps when the ball, played out on a copy, will be 12-32 px up and near enough 6-18 updates on. The kick itself is the original's ($1b73e). The stick
  aims it; let go, at goal. He is carried up to 28 px to the ball. No jump at a ball he can't reach. Those figures are ours. The original's way (the stick reversed) still works.
- Y was the replay: with the option on it is that only when play has stopped, and R3 is the replay at any time (the owner: "is there another button replay could be on?"); the radar's size is then
  only on the R key and in Options. Enter always is the replay. Player 1 against the computer only: not with player 2, nor over LAN.
- Crosses within about 20 px of him, 24 tries each: met 24 times pressed 10, 20 or 30 updates early, 11 pressed as it arrives. Nobody near him in that test; not yet played by hand.
- Later the same day, the owner, from a half time with North London White: "it seems all the players number get swapped and it all goes wrong ... I should be able to highlight a player swap with another".
  - Numbers go by place in the tactic (18 Dec), so a new tactic renumbered everybody. In a match they are now those of the kick-off (BestLineup.keep_numbers). Before a match they still follow the tactic.
  - The page's picture put each man in his own slot's role, not the one the match gave him (Assistant.seated). It uses MatchFlow.seats now, and so do the list's order and MOVE PLAYERS.
  - Two men chosen one after the other change places (MatchFlow.swap_places), no substitution used. One put in another line stays in it when the tactic changes.
- "The through ball seems to activate the player it's aimed for too late": he is player 1's as it is played, not when he gets it (GoalSimulation._through_guide). He runs on by himself until the stick is moved
  another way. Player 2's and LAN's away side as before.
- "Pressing the through ball lots ... the player went 100 mph": most likely this. A man who slid with a pass on its way was run as a team-mate as well once control left him: up to twice his speed, and the
  slide, which also holds control where it is, never ended. Found by mashing the buttons in made-up matches (over 20 long slides, up to 8 seconds; none in the same matches since). Every match had it, not only with
  the through ball. tests/slide_ends_probe.gd.
  - Still there, and the original's own (OriginalCollision): a man run into by a slider takes on the slider's speed, which dies away in about a second.
- Tests: bicycle_probe.gd, bicycle_button_probe.tscn (the pad's Y in the match scene), both in the suite.

## 29 December 2026: one copy at a time, the pitch's stripes, and the path (in 1.3.37)

- The owner, on the Steam Deck: a new cup came back as "No cup in progress", and "I could hear a second game ... when I finished my game there was another
  computers vs player 1 game being played with different teams". Most likely one cause: the game open twice. Not seen on the Deck itself, but:
  - Godot gives the pad to a copy whose window is behind (ignore_joypad_on_unfocused_application is off), so both were being played.
  - Both write the same files: two copies saving and loading a cup at once lost it 23 times in 4,309, one alone never (5,794).
  - Starting a match twice in one copy does not leave two of them: tried.
  - Now game/scripts/ui/one_copy.gd: the first copy listens on 127.0.0.1:47619; a second one finds it and asks which to close (boot.gd). Tried with two
    real programs on Windows, not on Linux. Not for runs with arguments (the tests, two LAN copies on one PC). tests/one_copy_probe.gd.
  - Saving to a file beside it and renaming was tried and taken out: on Windows it lost more (107 in 1,673).
- "Pitch patterns don't line up when over the lines": grass drawn by v2_stands.gd was 16 px out of step with Wembley's and the dry pitch's stripes. Fixed at every ground (V2Stands.open).
- "Some of the fans behind the goal were facing the wrong way": the people at the rail of the club house grounds. In the view across, those behind the goals looked out at us, and
  those along the bottom too; in the upright view those at the sides did. They have a side-on drawing now (V2People.SIDE). The fans in the seats were right.
- The path (V2Country.walkers, now): people come on at one end, walk off at the other and don't come back; later somebody else does. Alone or two together, who stop to talk, with a dog or
  two; now and then an old man on his bike (not on snow). If a car park closes one end they turn round there.
  Later the same day (the owner: "the dog was walking sideways on the right side of the pitch"): dogs are seen from in front and behind on the ways up and down the screen (V2Country TOWARDS, AWAY).
- "The keeper on the ... left to right view doesn't have the right animation when diving up or down": the original only drew dives left and right, and they were left unturned in the view across.
  V2KeeperAcross (drawing only): the crouch, take-off and standing catches use the original's picture for the turned direction; in the air and on the grass its picture is turned a quarter in
  memory, with his shadow under him and the ball in his hands. Heights and shadow are v2's. Checks "across: ..." in run_tests.gd. Seen at the right-hand goal low and high, both ways, and low at the left-hand one, first half.
- "Odd placed bench and door" (three pictures): the bench stands on the grass by the path, facing it, with no bush over it (V2Country, _bench_side up the sides); the gate folds back
  against the fence on the post away from the path (V2Stands.gate hinge); and the path goes on from a car park to the gate, which had none. stands_probe checks the bench is clear.
- No bush or tree over a gate (V2Stands._clear_gates, checked by stands_probe). The club house's six umbrellas all stand on its paving: three rows of two in the view across, two of three in the other,
  where two stood on top of each other. Trees hang over them (V2Stands._overhang).
- The gate on the dog walkers' path is shut now ("maybe close this"). At about half the fenced grounds a few boards are gone and somebody stands in the hole watching for nothing
  (V2Stands._break_fence, peep_at).
- A private video of 1.3.37 for the owner: build/video (git-ignored). The newest, "Goals in a minute" and "Goals Short" (upright, for YouTube Shorts), are cut to the owner's own tune, name no version, and say the game is not finished; the earlier ones have 1.3.37 in their names. It shows the port, so the original's graphics too: kept out of the
  repository and the releases.
- A heating pipe on the club houses and social clubs (V2Stands._flue), steaming in winter (MatchView._draw_steam).
- Asked, nothing changed: Novice to Ace is still there (career: Options > More options > Rules, "Career level"); the season is in Options, and RANDOM pitch picks from the original's four.
- Computer level Hard against Medium, computer v computer, all else equal (144 matches, sides swapped, semi-pro): 2.26 to 1.72 goals (0.53 more, give or take 0.32), 13.1 to 9.5 shots, won 73, drew 28, lost 43.
  In the v2 level style NOVICE to ACE also moves the computer's waits, chasing and passing (LEVEL_DIFFICULTY), not only the speed. SEMI-PRO moves nothing. MatchRunner's `levels` never reach the home side (_tick_home_computer sets it again).

## 28 December 2026: round the small grounds, and passers who judge (in 1.3.36)

- The small grounds (V2Stands.outside; all of it the ground's own, by the club's name, and the same every time unless it says otherwise):
  - One car park (_one_car_park) and in it at most one van, burger or ice cream, in about three in four, and one set of toilets.
  - A way out for the cars (_way_out): two bays of the far row left clear, with a give-way line and an arrow; tracks through it in snow.
  - Dry tarmac: patches, cracks, worn places and the odd oil leak. Snow: tracks down the lane and into the bays (_driven_on).
  - The man in the van moves (Van.server), and the burger van has a hot drink on its roof too.
  - One building, now and then two, always beside the car park and never two of a kind (_buildings): clubhouse, social club with tables
    outside, old pavilion with a clock, groundsman's tin shed. Before, up to seven of one kind all round.
  - Training goals behind the building were tried and taken out again: the owner thought they looked bad.
  - The home and away changing rooms behind the tunnel (hut), and trees where bare tarmac was left over.
  - People (v2_people.gd) in the car park and at the van, a random few each match, as big and as varied as the crowd, scarves and coats too.
- Small grounds not in a wood (v2_country.gd; before, trees in rows all round): one side thick with trees, the others meadow with flowers,
  bushes in thickets (V2Country._bushes) and clumps of trees; a trodden path along the wood with a branch over a hill with a bench; one to three people walking dogs on it, by the clock.
  - Streaks of long grass and lines round the hill (sheep's tracks) were taken out again: the owner wasn't sure about them, "think of something else or just
    include more trees/bushes". The bushes are there instead, with more trees.
- The woods: a derelict house hardly to be seen in about two in five (v2_ruin.gd); in about two in five one tree struck by lightning
  (v2_dead_tree.gd), one branch still green, where a woodpecker hammers or a squirrel runs about a third of the time; in snow about a third of
  the leafy trees have lost some or most of their leaves (Forest.leafy).
- The through ball, "Everyone" only: the computer's passer now judges who would win the race to it (V2ThroughTeam._choice, V2ThroughBall.race_of)
  and keeps the ball when it isn't his man; the lower his passing the further out his eye; 90 and over also look either side of the way
  they face. Player 1's own through ball is as it was. AI_RACE, AI_BLUR, AI_FAR and AI_VISION are our own figures.
  - tests/through_judge.gd, 47 games: 68 in 100 reach their man (before 39) and 19 are lost (before 50); passing up to 85 64 in 100, 92 to 94 74.
    Most now go to feet: the long ones into space were mostly lost (63 in 100), whoever played them.
  - tests/compare_play.gd, the same 190 matches (Hard and Medium keepers), goals a match: through ball off 2.05, "Everyone" before 1.91, now 2.22.
    Now against off: goals +0.17 (give or take 0.24), shots +0.45 (0.58), so no certain difference. Five or six balls a match (before ten),
    and 15 in 100 lost (before 46).
- The club house ground (from the owner's photograph; look "club", about one small club in six, by its name): a long stand with the club house,
  changing rooms and cafe behind three rows of seats (V2Stands._club_house), its car park beside it, a little covered stand opposite, no stands
  behind the goals, and a few people watching at the rail (V2People.at_rail). Trimmed in the club's colours. Those clubs had one of the other two before.
- Paths come through the fence by a gate (V2Stands.gate: a gap, two posts, the gate open), where one used to stop on top of it.
- The scripted tests (--smoke) leave the through ball off whatever Options has: with the owner's "all" the lob test failed (without it: 78 px, as 1.3.35).
- The four seasons (v2_season.gd; the owner: "make sure there the four seasons for each"): trees, meadow, wood floor, shrubs and falling leaves at the
  small grounds, and the trees in smaller league grounds' corners. Blossom, daffodils and bluebells; poppies; turned and fallen leaves; bare branches.
  A career goes by the match's date; else Options > "Time of year" (match/season: random to begin with, today's date, or one of them). Snow is
  always winter; a saved replay keeps its own; over LAN both have the same if both have the same choice. No ice cream van in winter, and
  the crowd at a small ground is wrapped up. A wood's kind "autumn" is now green in spring and summer. tests/seasons_probe.gd.

## 28 December 2026: the keeper levels and the through ball compared (nothing in the game changed)

- The owner: "play a few careers and cups with the harder keeper setting and compare with normal ... also test the through ball and see if it causes issues or more/less goals".
- tests/compare_play.gd: 95 First Division fixtures, each six ways with the same seeds, computer v computer, length 2*3 (570 matches, all finished, no script errors). Goals a match:
  | Keepers | Through balls off | "Everyone" | Shots on goal saved (off / everyone) |
  |---|---|---|---|
  | Hard | 1.82 | 1.73 | 87% / 87% |
  | Medium | 2.27 | 2.09 | 83% / 83% |
  | Easy | 2.75 | 2.73 | 80% / 78% |
  - Hard against Medium: 0.41 fewer goals (95% sure of 0.18 to 0.64). Shots on goal about the same.
  - "Everyone" against off: 0.10 fewer goals, which may be chance (0.31 fewer to 0.11 more), but about one shot on goal fewer a match (1.09, give or take 0.46). About ten balls a match: 38% reach
    their man, 46% go to the other side; 54 goals in 285 matches came within 5 seconds of one. So the computer's teams give the ball away with it: they could try it less, or only when surer.
- soak_probe.gd with "Everyone" (three careers' seeds, cups, World Cups; the shortest matches): Hard 0.43 goals a match (96 matches), Medium 0.79 (110). 141,836 checks, 0 failures.
- play_through.gd, from the menus with the real keys, computer level Medium: 48 career, cup, league and World Finals matches, 0 failures. The scripted player is a poor one, so its goals say little:
  through ball off 17 for, 34 against; on 22 for, 28 against (24 matches each, 634 balls).
- MatchRunner now plays with match/through_ball when it is "all" (like_match), so the long tests cover it. New for the tests: play_through --levels= and --through, soak_probe --set=.
- youth_assistant_probe.gd failed on a computer whose player has a tactic of their own; it looks at none now.

## 28 December 2026: small grounds by a wood (in 1.3.36)

- The owner: "make some of the very small grounds with trees have grounds with many more trees and different types, colours and sizes too, like the ground is on the side of a forest".
  About one non-league ground in three (Stadiums.wood, by the club's name, always the same) has a wood round it: broad-leaved, mixed, pines or autumn. The others are as they were.
  game/scripts/match/v2_forest.gd: 13 kinds of tree in five sizes, 570 to 800 at a ground; car parks and clubhouses only by the changing hut and at one end. Snow lies on them.
  No slower to load than the other small grounds (about 1.6 seconds the first time). The small picture of the ground (StadiumPicture) has the trees too.
- "have odd leave falling down too": leaves sway down from the front of the wood on to the path and grass and lie a while (Forest.leaves, MatchView._draw_leaves), about three times as many in autumn.
- "have the odd bird land in the tree or fly out": crows, wood pigeons and small brown birds (Forest.birds, bird_picture) fly in along the wood, sit in a tree a while and leave; about ten about at
  once round the whole ground, none in an evening match. (The owner thought the birds of 13 December "look terrible": these are new.) Leaves and birds go by the clock and draw only: nothing reaches the simulation.
- "any stadiums higher up with tree improvements?": there were none. About half the smaller league grounds (V2Ground SMALL, about 6,000 to 20,000 seats) with an open corner now have trees there
  instead of tarmac (V2Stands.corner_trees, Stadiums.corner_wood). A corner stand built in a career takes their place. Bigger grounds have stands to the edge of the picture: nowhere for trees.
- "remember to keep a path for the fans to leave using and a small carpar can show on some, filled up": every closed side of a wood has a gravel way out through the trees, about six in ten with a full
  car park of two rows beside it; the trees in a league ground's corners have a path through too (V2Stands.outside "way" and "park", corner_trees).
- Hidden characters "in the stands for fun and random locations too" (v2_hidden.gd): a traveller in a red and white striped jumper, his friend, a rival in yellow and black, a wizard and a dog; in a
  seat of any stand at any ground (V2Crowd.hide, crowd.gdshader `special`), or on a path or in a car park. Somebody in about three matches in four. Our own small drawings and no names, as the
  repo is public and the books' characters are somebody else's. A chance of their own (not the simulation's). --hidden shows them all.
- Screenshots: --ground=half --village=little,grass,autumn (or broad, mixed, pines) with --look-at=800,150.
- Tests in stands_probe.gd: the number and kinds of trees, none over a seat or the pitch, and the same picture every time.
- "Yes on the snow": it lies on the car parks (V2Stands._tarmac, with wheel tracks down the lane) and on the cars' roofs, bonnets and boots, thinner on one car in four that came late.
- "In the car park add the odd burger or ice cream van and toilets and bins": v2_van.gd draws them, V2Stands._services places them, each in two bays of its own with two bins by it. About half the
  car parks have a van (three burger vans to two ice cream vans) and nearly half have toilets, at the small grounds with and without a wood.
- "You only ever get 1 of each at a time": so it was; stands_probe.gd checks it now. Somebody is about in about four matches in five (not three in four, as said above).

## 28 December 2026: levels chosen as a competition starts, and a through ball button (in 1.3.36)

- The owner: "when starting a career or cup/league competition add the option for the computer level and keeper level on that screen". MatchLevels (game/scripts/data/match_levels.gd):
  Options' COMPUTER LEVEL and KEEPER LEVEL, kept by each competition (`levels` in the saves of Cup, League, Tournament and C26Career). They start as Options has them; -1, as in every older
  save, follows Options. On Design Cup, Design League, the nation choice and the career's club page, in both menu styles. A career's can be changed on its menu too. The screens
  say "difficulty" (or "Computer") because Design League already has a COMPUTER LEVEL, NOVICE to ACE, which is something else (the teams' speed).
  The original-style Design League has seven rows now, so they are closer together than in the recording. Not in the 1992 career, which is off the menu.
- The owner: "as an off option maybe 1 of the buttons could be a timed through ball option, but depends on how good their passing is as they need to be very good". Option
  match/through_ball, off by default. V2ThroughBall (game/scripts/match/v2_through_ball.gd): hold X or J and the team-mate that way runs; let go and it is played to where he will be. All its
  figures are v2's. Passing 90 of 100 and over is exact (the 2026/27 First Division's outfield players have about 81 to 98).
  With no defenders in the way (tests/through_ball_probe.gd, 60 tries each) the runner gets it 60 times at 95 and at 90, 44 at 84, 27 at 77 and 9 at 65.
  For one person against the computer at first; the rest is below.
- Then the owner, having tried it: "the through ball is too powerful, normally a through ball is between players and for a player to run onto so it don't normally go straight to their feet
  either, it's a weight pass". A first go met him in his stride, and he said: "a weight pass still goes to their feet it needs to go ahead of them to run on to, it can also chip over a player".
  Now (V2ThroughBall._weigh) the ball goes by him, 18 to 45 px to one side, and gets about 40 px in front (24 at least in the tests); he holds back until it is past him, then sprints on to it as it
  slows. In the tests he has it about 280 px on from where he was, after about 117 updates (2.3 seconds). Up to 40 likely ways are played out on a copy of him when it is struck (13 ms at most on this PC).
  An opponent in the way: it is chipped over him (up to about 36, 60 or 88 px high) when that is better than going round. 20 tries with a man 60 to 100 px off: 15 chipped, 12 reached the runner.
  With nobody in the way the runner gets it as meant 60 times of 60 at 95 and at 90, 49 at 84, 35 at 77 and 25 at 65 (he often still gets the others by going after them; this replaces the
  figures above). With no room in front of him it is an ordinary pass to where he is. The computer's teams: 27 balls in the four matches, 14 reached their man.
- Tests: levels_probe.gd and through_ball_probe.gd (both in the suite), and the levels in menu_flow.gd.

## 28 December 2026: random teams, countries' own leagues and cups, flags, both names (in 1.3.36)

- The owner, on the through ball: "it would be good to try this too but keep as an experimental option". match/through_ball is now "off", "one" or "all" (a save with true reads as "one").
  "all": V2ThroughTeam (game/scripts/match/v2_through_team.gd) plays it for a side GoalOutfieldTeam runs: player 2, the other computer over LAN (bit 9 of each input) and the computer.
  The computer needs a passer of 84, a man free ahead and nobody in the way; at most one every five seconds a side. In four computer matches of three minutes: 31 balls, 12 reached their man.
  With the option off no random numbers are drawn, so matches come out as before.
- "During a penalty the keeper was facing the wrong way": he kept the direction and picture he last had. MatchFlow._start_penalty sets them now, at both goals and in shoot-outs.
- "Not have just the last player who touched the ball but the last on both sides": MatchFlow.last_man, MatchView._draw_both_names. Option match/both_names, on by default; never in the original look.
- "Put the country flag for each team here": on the match screen (TeamCatalogue.home_of, flag; OriginalAssets.side_home), and in a custom cup's list (modern style).
- "Add a random team option", and "just for that country and all its leagues too": random_press in both team pickers, a random nation (International) and a random club (career).
- "I can't see who got chosen ... what team I choose to play as": CompPages (game/scripts/ui/comp_pages.gd), the page between the choice of teams and the competition.
- "Add the countries default cups" and leagues "with promotion and relegation included but no career mode": CountryComps (game/scripts/data/country_comps.gd), with new fields in Cup (byes,
  first_round, country) and League (country, ladder, moves, season). v2's choices:
  - no play-offs: the clubs that would play them go up by place (England 3, 3, 4 and 2 between the five divisions; the others as in the career, C26World.EXCHANGE);
  - a division of 10 or fewer plays four times, 11 or 12 three times (Scotland's 12 really play 38, here 33);
  - the English Cup starts at the third round, with 20 clubs drawn from below the Second Division; the other cups have every club of the divisions played, without the small clubs a career adds;
  - the other divisions' results are v2's quick ones whatever Options says: the original's take a millisecond each, and there are 2,000.
- The original-style league table shows 13 rows, not 14: the last ran into the next match's line.
- LAN, two copies on this computer (--lan-play --lan-through): through balls played, 54 fingerprints the same, with the option off on the joining copy (the host's settings count).
- Found on the way, older than this work: a headless copy that quits in the middle of a LAN test often crashes as it closes (exit 139). The committed 1.3.35 does it too, but only in the
  working folder, never in a clean export of the repo, so something git ignores (game/audio, game/data/football or the import cache) is behind it. Not looked into further.
- Tests: through_all_probe.gd, penalty_keeper_probe.gd, country_comps_probe.gd (all in the suite), and _random_and_real in menu_flow.gd.

## 27 December 2026: computer teams change tactics, the cup lifted, line-up pages and captains (in 1.3.35)

- The owner chose it: computer teams "change tactics at half time or late on, depending on the score". Option match/computer_tactics, on by default (Options > Rules;
  MatchFlow.tactic_for). From half time, at stoppages: behind, 4-3-3 (4-2-4 from 63 minutes); one or two ahead from 68 minutes, 5-3-2; four or more behind, 5-3-2; level again, the
  tactic they began with. The aggregate counts in a second leg. "GERMANY GO 4-2-4" is shown. Only the original's four tactics; the figures are v2's. Not in practice, the original
  look, or for a side a person plays.
- Measured in 80 short computer matches each way (tests/computer_tactics_probe.gd): a change in 43, another result in 14, goals 72 without and 66 with. So no sign that the side
  behind comes back more often: it changes how a match looks, not who wins. The probe is in the test suite.
- **Trophy scenes** (the owner: "when i won the world cup and euros it would be fun see the team lift the trophy, can you come up with some prototypes?"): six, the ones not chosen in game/tests/trophy. `powershell -File tools/trophy_try.ps1`: 1 the podium, 2 on the pitch, 3 the cup and the eleven, 4 lap of honour, 5 open-top bus, 6 the 3D fly-by (G:
  three sizes of ground). The team's own players, kit and looks from the disks; the trophies are v2's own shapes. The captain is Captains' (below).
  **The owner chose 2** (27 Dec), with changes, made in pitch.gd and stats.gd: they run and jump, no cartwheels; the whole squad; then all together, each holding the cup in turn,
  while the tournament's figures roll by (player of the tournament, best of your team, scorers, cards, man of the match awards, best attack and defence) and the way to the final
  runs along the bottom. The figures are Tournament's own. No ratings are kept over a tournament, so the best player is by goals + 2 for each man of the match award (v2's rule).
  The try-out plays a tournament in quick results that England wins, unless your own finished one is there. 
- **In the game** (27 Dec): TrophyScreen (game/scripts/ui/trophy: pitch.gd, stage.gd, cast.gd, stats.gd) opens when the player's nation wins the final of a World Finals, European Finals, Africa Cup or
  Nations Series, then goes to the tournament's page, where TROPHY shows it again. Any button, a click, ENTER, SPACE or ESC skips it. Option match/trophy_scene, on by default (Options).
  Not after a final skipped with quick results: TROPHY on the page shows it then. The owner's changes: the captain runs with the cup in his arms and jumps twice with it overhead every
  2.7 seconds (it "looks silly" held up while he ran), and the manager claps at one side.
- **In a career** (the owner: "a version for career mode if you win a cup or leaague"): C26Trophies. A cup, a league or its play-offs won with the club's latest match: the same scene on the way
  back to the career, once (season.s.lifted), also after a quick result. Leagues have a trophy shape of their own, the season's real best players by match rating, the club's record and the
  top of the table; cups the way to the final. TROPHY on the cups' and tables' pages shows it again while that season lasts. Same option. Not for the CUP and LEAGUE menus' own competitions.
- **Clapping** (the owner: "he has 2 pairs of arms", then "use that on the pitch for celebrations"): V2Cheer.poses makes the pictures from the standing sprite: its hanging arms taken off,
  bent ones put on. In a match the scorers' substitutes, coaches and manager turn to face us and clap so; made one a frame before they are needed. A manager looks the same by his dugout, in the line-ups and with the cup.
- **Line-up pages** (the owner, with a television picture: "after that screen can you show something like this too for each team? we can skip it if we press fire"): LineupScreen and
  modern_lineup.gd, after the two line-ups side by side, the home side first: the eleven on a pitch in the tactic's lines, the captain's plate gold, stars for 85 and over; the manager, the last
  five results (career, tournament or league; none in a single match or the CUP menu) and the substitutes. Fire goes on; each goes on by itself after 10 seconds. Option match/lineup_pages, on.
- **Captains** (the owner: "in all the teams you can show the captain with a (c) next to the player for example England is Hano, but usually it's one of the oldest experience player"):
  Captains (game/scripts/data/captains.gd), "(C)" on the squad, team sheet, half-time team changes and the career's squad lists, in both menu styles. The real captain if he is in the
  eleven: game/data/captains.json, 301 clubs and nations in 2026/27, looked up on 27 Dec (First Division and Germany 1 from the leagues' own sites, nations from Khel Now's World Finals list,
  the others from Wikipedia; not checked against a second source). Else the oldest, up to 34, with 0.3 of a year for each point of overall and 3 years off a goalkeeper (v2's figures). The
  1993 teams have no birth years: ability, leaning to defenders and midfielders, not their real captains. Shown only: a match doesn't use it.
- Tests: tests/trophy_probe.gd (in the suite) goes from a won final in the match scene to the cup, skips it, shows it again in both menu styles, and checks the captains. tests/career_trophy_probe.gd: the line-up pages in both styles, then a season with
  every match won: each cup and the league lifted once.

## 26 December 2026: a hat-trick is the man of the match (in 1.3.34)

- The owner: "players who score 3 or more in a match get motm". Now they do, in played matches and quick results, in a win or a draw but "not if you lose" (MatchRating.motm). Two
  hat-tricks: the most goals, then the better rating. A loser can still get it as before, rated a point or more above the winners' best. The ratings themselves are unchanged. Matches already played keep the award they had.

## 26 December 2026: added time on the clock, and fewer "ooohs" for wide shots (in 1.3.34)

- The owner: "Added time on the clock" (match/added_time) is on by default again (off since 18 December). Only the clock shown changes; a half lasts as long either way.
- The crowd's quieter "oooh" for a shot that goes wide: up to about 6 yards from the post, was 11 (MatchFlow.WIDE_OOH). The near miss (3 yards) and the height are as before.

## 26 December 2026: more off the woodwork (in 1.3.33)

- The owner agreed to more hits on the bar and posts, with a switch: match/more_woodwork, on by default (V2Woodwork, in scripts/match/v2_woodwork.gd; Options > Rules and cards).
  Keepers tip onto the bar (55 % of high tips, was 25) and post (55 % of low ones, was 25, over half of those out for a corner), aimed by trying the flight against the original's own
  frame. A shot that would just clear the bar dips onto it (85 %), one going in 24-27 px up in open play rises onto it (12 %), and half the shots onto the bar drop by the line and
  come back. With it on, the shooter's curl ends at a keeper's tip: it bent the ball past the post. Rolls are hashes of the ball, so no random number is drawn. All figures are v2's.
- Measured in 120 short computer matches each way (tests/woodwork_probe.gd), off and on: bar hits 77 and 122; down by the line and not in 15 and 27; out off a post 14 and 22; post hits
  58 and 64; goals 353 and 319 (perhaps partly chance: watch it). The first table given to the owner that day missed balls that went in or out at once off the frame.
- tests/more_woodwork_probe.gd is in the test suite.
- Joss Bellinskic has his brother's skin.

## 26 December 2026: keepers' skin, Bellinskic, and how often the woodwork is hit (in 1.3.33)

- The owner: Matong, Bellinskic and Eloy Room should be black, and "African team keepers should be black please check". Matong, Room and nearly every African keeper were right in the
  squad file: **every keeper was drawn on the pitch with the original's fair skin**. They have their own now (MatchView._keeper_look), whatever their country. Their hair stays black on the
  pitch: the rule that finds it takes the black shorts too in many poses, so Mickmard is blond in the menus only.
- Wrong in the squad file, put right in Looks.FACE_OF and BLACK_NATIONS: Bellinskic; South Sudan, Seychelles and ten Tanzanians, not keepers only; three keepers of clubs in Seychelles
  and Burundi. Keepers of Algeria, Egypt, Libya, Morocco and Tunisia are left as the file has them. Careers already begun have it too.

## 24 December 2026: hat-tricks in the ratings (in 1.3.32)

- The owner's Catalonia Blue 6-0 Turin White: Mardinha, four goals, 9.5; De Jand, two and an assist, 9.8 and the man of the match. A forward's goal counts 0.75 (a midfielder's 1.0), and
  every goal after the second counted 0.6 of that. The third and later goals now count in full (MatchRating.HAT_TRICK): Mardinha 10.0. One or two goals rate as before.
- The match is now a check in tests/run_tests.gd.

## 24 December 2026: faces and flags in the transfer search (in 1.3.32)

- The owner noticed the search shows neither what players look like nor their country. Transfers, free players, the wish list and the squads now show the face and flag, and a player's
  page has them larger with "From Scotland" (PlayerFaces.who, C26Squads.to_player). In the original-style menus: the lists, and the country in words on his page.
- The face is the one from matches (tested for 60 players in tests/menu_flow.gd, five new checks). Keepers are all in green in the lists; free players are in white.
- A country not known shows no flag; one with no drawing shows its first three letters.
- small_clubs_probe counted a one-match semi-final on neutral ground as a small club not being at home (France). The test was wrong, not the draw; corrected.

## 24 December 2026: who's interested in your players (in 1.3.32)

- The owner asked who the interest is from. The squad list only said INTEREST; it now names the club, and how many more ("Interest: Villestres +1"). C26Deals.watch_tag.
- A player opened from Squad says who's watching him too; before, only one opened from Transfers did. Three clubs are named, then "and 2 more".
- The Status column is wider, so the names can be read at 1280x800. Seen on screen on the PC, not on the Steam Deck.

## 24 December 2026: the other clubs' boards act (in 1.3.31)
- The owner said "carry on" to the next idea: C26Boards, option teams/other_boards (on, also in careers already begun). All figures v2's own.
- **Managers**: sacked when well below the squad's place and in a bad run, or after going down. The job is open 4 match days; somebody out of work, a smaller club's man or a made-up name
  gets it, or they ask you (C26Boards.ask_you). The owner wanted "a small lift": one rating point for five matches, in quick results and when you play them (LIFT, LIFTED;
  option teams/manager_lift), about 0.1 points a match against an equal side. Not for your club, nor after a summer's change. Unverified. Real coaches' names from the squad file move between clubs.
- **Money short**: a club more than 4 weeks' wages short for the season sells in the window, at 85% of value; its players cost you 15% less and none is refused as a key player.
- **Grounds**: C26Stadium's functions take another club's id; what they build is kept with the grounds of clubs you have left (c.jobs.grounds), so it is yours if you go there. In the match too.
- With the option off, careers in England and Germany came out the same as with the version before, in every part of the save.
- In the lower Dutch divisions many clubs are short each season (33 to 47 of them): their wages are more than their sponsors pay. That was so before; now it shows.
- **Tested** (the owner: "lots more career testing and other tournaments"): 79 runs, 526,644 checks. Careers in all 55 countries, six of them of six years through the European Finals, the World Finals, the
  Africa Cup and the Nations Series; seven busy managers with random options; 268 made-up cups, 178 made-up leagues, and tournaments one after another. The only failures were 19 from two slips in the new test.
  tests/run_tests.gd found one real mistake: a club without a squad was given half of one. Put right.
- [ ] The owner: do managers go too often (sackings: about 1 for every 3 clubs a season in England, 5 a season in the First Division)?

## 24 December 2026: your owners take money out (in 1.3.31)
- The owner: "owners should take money as they are doing it to earn a profit ... it's a business". Each summer at your club: a fifth of the profit, and three quarters of what is over a quarter of
  the squad's value (C26Money.PROFIT, SPARE; v2's own). They leave the wages' shortfall and the board's low line. Option teams/owners, on, also in careers already begun; needs Wages.
- Money made on transfers is no profit and is left for one summer: at first they took most of a star's fee before he could be replaced.
- Tested: 57 seasons in six countries, 106,208 checks, no failures. Paris ended six seasons with £235M (£838M without owners).
- [ ] The owner: do the sums feel right at a big club and at a small one?

## 24 December 2026: every club's finances (in 1.3.31)
- The owner: "each club in the game should have a finance page showing all their details and graphs". FINANCES on the career page, the board's page and every club's page; ALL CLUBS lists a division.
- **C26Books** writes down every payment by kind (C26Market.add_budget's last argument) and the boards' decisions; it changes nothing. Anything new that pays or charges a club must go through
  add_budget with a kind, or tests/finance_probe.gd fails ("money nobody explained"). ModernMoneyChart draws the three graphs.
- **C26Market.budget_of settles a club's money the first time it's asked**, from its squad that day: a page or a log that asks sooner changes the career. C26Books._money only looks.
  Found by playing the same careers with the old code and the new; one-season careers in England and Italy now end the same in every part of the save.
- Tested: 12 careers, 76 seasons, 7 countries, a manager who buys, sells, lends, builds and changes clubs: 148,601 checks, no failures. The accounts were 276 KB of a 5.7 MB save after 12 seasons.
- The owner's money notes and what to do next: docs/ROADMAP.md, "Club money in England".
- [ ] The owner: look at the page on the PC and the Deck. Not played by hand.

## 24 December 2026: weather changes less often (in 1.3.31)
- The owner: half the matches "is probably too frequent". Now 25 in 100 on a dry or muddy day and 30 on a wet or snowy one, about one match in four (was 45 and 50; before 1.3.30, 30 and 35).
  V2Weather.SHOWER, STOPS; v2's own figures. tests/grounds_probe.gd checks it.

## 24 December 2026: 1.3.30: every ground checked, Italy, building by sides, snow and weather
- **Every ground** (the owner: "this tiny club in spain, it has 70000 capcity!!"): a word of a bigger club's name used to be enough, so 23 clubs had a giant's ground (eight called Atletico).
  Now only the whole name counts. game/data/grounds.json has about 1,300 clubs and countries: most from Wikipedia's league pages and lists of stadiums, read on 23 December 2026; some from memory
  (unverified); "guess" is v2's own for about 180 small clubs with no figure. A club in no list gets 25,000 at most. tests/grounds_probe.gd checks every club.
- **Teams**: every club's division was compared with the 2026/27 league pages, and all were right. Players weren't touched, as the owner asked.
- **Italy** (the owner: "too many leagues"): Italy 1, B and one C, of the 20 strongest of the file's 60 clubs; three up and three down between B and C, nobody down from C. The other clubs are only in the
  Italian Cup. Careers already begun keep their divisions. C26Lower.ITALY, C26World.CALLED.
- **Building** (C26Stadium): under 35,000 seats a side or a corner at a time (SIDES, ONE_CORNER), little clubs every season (PACE); LED boards by the side and a heated pitch (extras, fit), at once.
  Everything earns; the page says how much. Prices and earnings go by the usual wages in the club's division (C26Stadium.local); all v2's own.
  Found by careers of several seasons: at the first prices the smallest clubs never built, and then a bigger ground could earn less. Both put right.
- **Snow** (Stadiums.heated, surface "thaw"): on a heated pitch it falls and lies on the roofs, the grass stays green and plays wet. Option match/heated_pitches. Not over LAN.
- **Weather** (V2Weather): changes in about half the matches (was a third), muddy days too; the grass gets wetter or dries over some minutes, the sun comes out after rain, and the ball goes with it
  (MatchView._wet_now, option match/weather_pitch, not over LAN). tests/weather_play_probe.tscn.

- **How 1.3.30 was tested**: the whole suite on the finished code; 17 careers of 4 to 6 seasons in England, Spain, Germany, Italy, France and the Netherlands (4 of them on the finished code);
  6 long runs of a manager doing everything at random; 9 whole matches played by a script with the keys (single, career, league, cup, World Finals, Nations Series); about 7,000 random presses in the menus; a European Finals
  match by match, and a World Finals as far as the round of 32 (stopped by a time limit). Pictures seen: STADIUM, a shower, LED boards on one side, snow at North London Red. Not played by hand.
- [ ] Next, if the owner wants it: managing a country in a career (rare offers after many good seasons, small countries first; docs/ROADMAP.md).
- [ ] docs/images/move-players.png still shows the two pitches.

## 23 December 2026: the owner's list: grounds, LED boards, leagues abroad, asking a club, one shape (in 1.3.30)
- **Grounds**: none was over 100,000 seats (the biggest listed 87,000; building stops at 90,000). The board agree by size (C26Stadium.PACE): under 20,000 after 1 season then every 3, under 40,000
  2 and 5, bigger 6 and 10. The STADIUM page shows a job as it would look when done, before you agree, also when the board say no.
- **LED boards** at every ground in the top divisions of England, Spain, Germany, Italy and France (Stadiums.TELEVISED, televised), however small; elsewhere still by size. Kept in replays.
- **Leagues abroad** have scorers, form and ratings (C26Stats.abroad, in lg.stats: about 300 KB of a save by October; a save from before catches up). TOP SCORERS and IN FORM on every
  table; a player chosen there opens his page.
- **ASK HIS CLUB** (C26Approach): an answer 2 to 4 match days later, with the least they'd take; one in three who won't sell for a reason they can change will at 1.5 times the price. Figures are v2's.
- **MOVE PLAYERS** starts with one shape for both; ATTACK AND DEFENCE gives the two pitches. Tactics made before keep their two.
- tests/scout_probe.gd.
- [ ] The owner: is one in three too many who change their mind? Are the top clubs' waits right?

## 23 December 2026: qualifying (in 1.3.30)
- **Qualifying for the European Finals and World Finals in a career** (step 3 of docs/ROADMAP.md): C26Qualifying, played by C26Nations on the breaks after a Nations Series. UEFA's rules for Euro 2028: 12 groups
  (6 of five from March, 6 of four from September), pots by the Nations Series, its quarter-final winners in fours, a five has at most one team with a tie in March; 12 winners and 8 runners-up,
  up to 2 hosts, play-offs. The real draw (6 December 2026) isn't used: it rests on real results the career hasn't had.
- **v2's own**: World Cups after 2026 keep 2026's European rules (UEFA has announced others from 2030's qualifying); a European World Finals host who misses out takes a play-off place; the other
  continents have no matches, their 32 are drawn by strength; play-off places go down the Nations Series's whole order; hosts after 2034 aren't known.
- Found by the tests and fixed: an error the summer after the option was switched off, and an old European Finals' teams used again in later ones (C26Nations.this_season; tests/winter_probe.gd).
- Tests: eight careers of 6 to 12 seasons, no failures. The suite: 64 of 65 parts; in "run through" one Godot process crashed in Windows as it started (0xc06d007f in the event log);
  that match run again 7 times and the whole set once: passes.
- NATIONS opened on the wrong tournament when one being played was newer than the one just finished.

## 23 December 2026: 1.3.29, the Nations Series
- **International > Nations Series** (the owner: "give it a try"; step 1 of docs/ROADMAP.md): 54 nations in the real groups of 2026/27, the official order of matches (the Spanish federation's
  copy of the list), home and away; then play-offs and quarter-finals over two legs, semi-finals, third place, final: 184 matches. Tournament.NATIONS_GROUPS, zone, move_of; tests/intl_probe.gd.
- An away match there is at the other nation's ground, with their fans (OriginalAssets.intl_away). The other tournaments, and its finals, are as they were.
- **v2's own readings, not confirmed:** the higher league's team at home in a play-off's second leg, and who can meet whom (drawn at random, never from the same group); cards don't
  separate teams level on everything; home advantage in quick results is 2 rating points.
- The International cards say European Finals and Africa Cup, and five favourites, not six, now there are four of them.
- [ ] The owner to try: a Nations Series with a smaller nation, a two-legged tie to extra time.
- **In a career** (the owner: "see how the career plays for years with the nations league"): C26Nations, option teams/nations_league. Breaks before 30 Sept, 7 Oct, 18 Nov and
  31 March; call-ups by the Africa Cup's rules; nobody misses a club match; 1 in 100 comes back hurt (v2's figure). From 2028/29 Tournament.edition 1: three leagues of 18 in groups of six, six
  matches, one opponent twice (UEFA, 2026). **v2's own**: that edition's order of matches, who goes up, down and to the quarter-finals.
- **The board remember** (C26Board EASE): the place they expect was only the squad's strength that season, so a manager who let his squad rot was never in trouble (North London Red down four years
  running, no sack; his reputation even rose). Now at most 3 places lower than last season's, and the top third after going down.
- **Reputation by league** (the owner: winning with Glasgow Green every year shouldn't give 100; the major leagues are the top ones of England, Spain, Germany, Italy and France): C26Jobs.CEILINGS, 100
  there, 75 in their second divisions and every other country's top one, then 60, 50, 40, 30. European trophies go over it. Above it, it fades 4 a season (careers already going too). Clubs of the
  career's own country still see him by their own measure (at_home), so offers there are as they were. EXCELLENT now begins at 76. The figures below 100 are v2's.
- tests/career_years.gd: a career's years as a diary (tournaments, reputation, offers, sackings), with a sensible or an idle manager. soak_probe `--many`, `intl ... nations`; play_through nations_away, nations_leg2, nations_final.

## 23 December 2026: 1.3.28
- **Keeping the teams up to date together** (the owner: "the best way for all of us to keep the databases of teams and players up to date?"): one master teams.csv, kept by the owner; others
  send corrections. A form on GitHub (.github/ISSUE_TEMPLATE; docs/GITHUB.md says what to do with them), and Extras > Import and export > EXPORT ONLY MY CHANGES (TeamCsv.export_changes):
  my-changes.csv, a row for each player changed, "-" where nothing was. Importing it leaves other changes alone, and leaves out a row whose place has another player by now.
  1.3.27 and older can't read its dashes properly. tests/data_probe.gd.
- **The front page made short** (owner): README.md is what it is, one picture (Move players: nothing from the original in it; the shirts and other pictures of play are the original's), install, basic controls
  and links. The rest went to docs/HOW-TO-PLAY.md, CAREER.md, EDITING-TEAMS.md, INSTALL.md and DEVELOPERS.md. New features go there, not on the front page, unless they are among the best ones.
- **Pictures on the front page** (the owner): a Merseyside Red corner, Fourth Division (Grimsby), a village ground, a Munich Red career, Move players, Spain's World Finals. The owner allows a few screenshots
  with the original's graphics in them (CLAUDE.md). Radar at 1x in them.
- **Merseyside Red's ground** always has all four corners, curved (the owner; Stadiums.CURVED; its name's luck gave it none); Newcastle, Wearside, West London Blue, Leeds and Villa have straight ones (Stadiums.STRAIGHT). tests/stands_probe.gd.
- [ ] Next, if wanted: a tool to move a player to another club (a row is a fixed place in a squad), and "get the latest teams" in the game.

## 23 December 2026: 1.3.27 (committed, built and released as a pre-release, the owner asking)
- **Career pages** (the owner's list): SQUAD: a click on a player shows his skills, figures and seasons; TEAM & TACTICS there sets the eleven, the bench and the tactic
  (PICK/VIEW TEAMS' own page on the career's squad, main.gd _c26_team, C26Market.set_team; kept for every match). Selling, loans, prices, NOT FOR SALE and RELEASE are
  under TRANSFERS > YOUR SQUAD (c26_sell). New contracts are under CONTRACTS or there, not on SQUAD's player page (a second press would have signed him).
- **The career's front page**: left and right keep to the row and go round it (EXIT, PLAY MATCH, QUICK RESULT); a click on the table or the fixtures opens its page.
  FIXTURES (new, also from RESULTS): the whole season with scores, and cup rounds not drawn yet (C26View.cups_ahead). An offer's four buttons no longer go over EXIT.
- **Good keepers come out earlier** (owner; option keeper_rush as before): they set off for a man running at goal up to 195 px from the line at a keeping skill of 95, 220 at 96 (Mickmard), 270 at
  98 and over (Raou, Mannaramba); before, 170 to 220. Weaker ones as they were. North London Red v Manchester Blue, 116 short computer matches: out 880 times, not 615; goals 100, not 92
  (within chance: 0.07 a match more, give or take 0.09). v2's figures.
- **Van Helle** runs 5 faster (169 to 174; PlayerFixes.QUICKER, over the lift slow defenders get; rating and value as they were) and is blond; so is Mickmard (Looks.HAIR_OF).
  The modern PLAYER STATISTICS card shows the pace a defender runs with, as the other pages do.
- **"WALL: ... STICK LEFT/RIGHT ..."** at a free kick is gone (owner). The stick still sets the wall.
- **The Africa Cup in January, and players away at it** (the owner: "do players get picked ... so that could be missing from your team", "Africa Cup is winter in Europe"; agreed as an option, on:
  winter_africa): C26Winter. From 2028 it begins on the first Saturday from 5 January (match day 24). Each of its 24 nations picks 26, the best of the career's players and its own list's; they
  miss 2 to 4 match days, until their country is out, and the career's page says who goes two match days before. The result is shown when it is over. The squad pages say AFRICA CUP.
  2027's stays in the summer (19 June to 17 July, CAF). Unverified: January for 2028 and later (no dates known on 23 Dec 2026), 26 a squad, the days missed. The World Finals and European Finals take nobody:
  they are in the summer. In one test 251 players of 112 clubs were away on the first day. tests/winter_probe.gd.
- **CONTINUE at full time** (the owner, on the Deck: "the continue would not work"): two faults found, neither seen on the Deck itself. After MATCH REPORT or the heatmap the
  highlight stayed on that button, so each press opened it again; it goes back to CONTINUE now (MatchScreen.back_to_continue, at half time too). And the screen stood still
  while the result was kept (0.6 s of work on the PC, plus the menus loading); the button says SAVING... at once and a second press does nothing (MatchView._finish).
  tests/full_time_probe.gd plays a career match in the real scene to full time and presses the pad's buttons.
- **Fewer injuries** (the owner: "too many injuries, we had 2"): a sixth of the original's odds, not a third (FEWER_INJURIES), and a fifth of that for a side that already has
  a man hurt (FEWER_SECOND). The second draw had followed from the first (the original's generator only shifts its last word along): it is mixed now (OriginalFoulEvent).
  15 matches with a scripted player, about 13 fouls each: 6 injuries, never 2 in one; before, 6 in 8 matches, one of them with 2. Option as before; ORIGINAL is untouched.
- **Your own tactics** (the owner: "move players where we want to be during defence or attack"): MOVE PLAYERS on PICK/VIEW TEAMS, the career's TEAM & TACTICS and TEAM CHANGES at half
  time (ui/modern/tactic_editor.gd). Two pitches, with the ball and without it; drag a man, or pick him up with fire. Four are kept (user://tactics.json, MY TACTIC 1 to 4) and
  offered after the others. Each man keeps as far from the base tactic's place wherever the ball is; restarts are the base's (TacticList.MINE, moved()). Over LAN the host's go
  with the set-up. The assistant doesn't suggest them. tests/custom_tactics_probe.gd.
- **Corners into the keeper's arms, goal kicks "spinning on the spot"** (the owner, 22 Dec): a keeper could gather the ball as it went out and went on holding it, so a corner
  jumped into his hands as it was kicked, and a goal kick's ball stayed frozen. He now lets go at every restart (MatchFlow._free_ball, OriginalKeeperActor.let_go) and
  walks back to his place while a corner is set up (walk_home). tests/restart_probe.gd; tests/soak_probe.gd now watches for a ball that lies still, is frozen or leaps.
- **Saved goals with the staff clapping open again**: none saved since 1.3.24 did, as the file check still expected the old jumping about (ReplayStore._TYPES).
  In goals saved before 1.3.24 the staff just stand (ReplayStore._older). tests/replay_share_probe.gd.
- **tests/cvc_probe.gd plays ten matches for its goals, not two**: two ended 0-0 by chance. North London Red v Merseyside Red, the original teams' own elevens, 40 matches: 41 goals and
  13 goalless before these fixes, 38 and 14 with them. That is about one a match, for the owner to judge.

## 22 December 2026: 1.3.26 (committed, built and released as a pre-release, the owner asking)
- **The stand's shadow over its own fans** (the owner: "on some stadiums ... the pitch has a shadow but not the crowd"): since 19 Dec it was cut off at the edge of the grass.
  V2Weather.crowd_polygons shades the seats of the side that casts it and round its corners (V2Stands.seats_shape), a little darker than the grass; the roofs stay
  in the sun and it's drawn before the LED boards. tests/grounds_probe.gd.
- **Stars keep the ball at their feet** (the owner: "keep the ball very close to them so you can dribble much better"; option star_control, on): v2_star_touch.gd. A star (85, 87, 90) touches
  the ball at every stride, not every few, and reaches it from 14 to 16 px, not 11. Mean 7.5, 6.9 and 5.3 px from him over straights and turns, never lost, at the same speed.
  Player 2 (LAN too) has it now; he never had. The computer's men don't. v2's figures. tests/star_touch_probe.gd.

## 22 December 2026: 1.3.25 (committed, built and released as a pre-release, the owner asking)
- **Evening: the dark round the pitch bends with the stands** (the owner's drawing: "right angle ... should be curve"): the right angle was the evening's dark
  rectangles, not the sun's shadow. MatchView._lit_shape, with a soft edge. By day, the dark strip along a side stand's front goes round its corner too (v2_stands.gd STRIP).
- **Evening matches** (owner): four faint shadows for each man and the ball, away from the corners' floodlights (_draw_flood_shadows; the sprites' sun shadow is taken off, _night_sheet);
  now and then a fan's phone flashes, more after a goal (_draw_phone_flashes; screenshots: --phones); brighter LED boards that light the grass (V2LedBoards.evening).
  Presentation only; v2's figures. Not measured: speed on a Steam Deck.
- **Referees' figures** (owner: "can we see refs attributes?"): on the modern page before a match (_referee_stats), and all of the country's referees on the career's REFEREES page
  with STRICT, AVERAGE or LENIENT (C26Referees.style: three parts yellow to one part red; v2's limits). They always counted in play. His arm with a card is 3 px shorter.

## 22 December 2026: 1.3.24 (committed, built and released as a pre-release, the owner asking)
- **Tired computer teams** (the owner's Munich Red v Evaley): they changed only at throw-ins and plain restarts, one man each. MatchFlow now also changes at corners,
  goal kicks, free kicks, goals (_quiet_subs) and half time, from TIRED_SUB 0.76. Before: 0, 1 and 2 changes at the three shortest lengths; now 3 in each match tried.
- **Energy after the match**: a bar for each player on the ratings page, and a legend for CAME ON and WENT OFF.
- **Tired for the next career match** (C26Fitness, option career_tiredness, Options > Rules; on by default): the top division recovers in about 3 days,
  0.9 more for each division below. In the save as "tired". The hub and SQUAD say who is still tired. v2's figures.
- **Free kicks after a foul or injury** (owner: "there is no pause ... I should be able to pass the ball"): the taker is the man nearest the ball, often the one fouled and still down;
  he could not play it, so it was loose at once. He is up now (MatchFlow._on_his_feet), at every free kick and plain restart. tests/injury_kick_probe.gd.
- **First-time shots** (owner: "if i hit fire as i'm just about to meet the ball it will be a sliding tackle"): the slide came before the kept tap (option tap_buffer),
  so a tap from over about 20 px slid. A tap at a loose low ball he will meet within 24 updates now shoots, player 2's too (GoalSimulation.first_time_ball). tests/first_time_probe.gd.
- **The computer's shots** (owner: "how the computer player can shoot so quickly"): in the original touch, choice and shot are one update. Option computer_shot_delay (on):
  10 updates on the ball before a shot along the ground (OutfieldTeam.SHOT_WAIT). Headers and volleys as they were.
- **Keepers gather loose balls** (option keeper_gathers, on): 45 to 70 % by skill to hold a slow ball in his box before the original's roll (OriginalKeeperActor._gathers).
  Both, North London Red v West London Blue, 24 computer matches: shots within 8 updates 722 -> 4, loose balls held 49 -> 78 %, goals 83 -> 60 (3.5 -> 2.5 a match). tests/shot_keeper_probe.gd.
- **Loose balls pushed wide** (option keeper_wide, on; the owner agreed): one he comes out for and can't hold goes up and to the side of the goal (OriginalKeeperActor._push_wide; pushed short along the ground it gave MORE shots). tests/keeper_wide_probe.gd.
- **Zoom on a goal** (option goal_zoom, on): in on the scorer and his fans once the camera follows him (MatchView._goal_zoom, _goal_centre). Presentation only.
- **Team-mates go for loose balls** (option mates_loose_ball, on; the owner agreed): nobody can be controlled during a slide (about 13 updates) and nobody went for a loose ball then.
  The nearest now does, until he is the player's (GoalSimulation._loose_in_slide, _mate_takes). 120 made-up loose balls near goal: the person's side first 32 -> 88, goals against 24 -> 10. tests/mates_loose_probe.gd.
- **Long shots**: a computer shot from 334 px went in 1 time in 60 against a keeper in place (the owner's match, West London Blue's second goal; not changed).
- **Pass back to the keeper** (option pass_to_keeper, on; owner): facing him with no team-mate nearer that way; he meets it and kicks it up the pitch (GoalSimulation._pass_to_keeper, OriginalKeeperActor.back_pass).
  Player 2 too; the computer's players don't. tests/keeper_pass_probe.gd.
- **The stand's shadow bends round the corners** the stand goes round, round or cut (v2_weather.gd _band, _bend; v2_stands.gd shadow_bends); an open end keeps its slant.
- **Fans' faces**: eyes and mouths dot for dot (crowd.gdshader face_front, face_side); the open mouth's outline used to cover the face.
- **Dugouts clap** at a goal, staff and substitutes, instead of jumping and waving (V2Cheer.clap).
- **Scarves with the team's name** in the stands (V2Crowd.scarves, crowd.gdshader name_scarf): seven picture dots high, moved as one piece. Side on they run along the stand, over the fans in front (name_scarf_side; the owner: "flags are the wrong way").
- **RANDOM and EVENING** on a single match's pitch choice (AmigaMatchScreen.pitches, pitch_of): RANDOM is any of the seven, one in four in the evening;
  EVENING is the normal pitch. EVENING isn't offered with the original look.
- **Career level** is now under Match length at the top of Options > Match.
- **"My defenders were so slow"** (the owner's North London White 3-3 West London Blue, SEMI-PRO, v2 levels): both sides run at the career level's speed. Bereni (pace 140) and Van Helle (142)
  make 210 and 212; Petto Neto (197) 251, Jair Petto (176) 236. Also match/close_down works only for computer-run sides: a person's other defenders
  hold their places (GoalSimulation.update_teammates), as the original. Both changed, the owner agreeing:
  - match/mates_close_down: the nearest goal-side team-mate runs to meet the man on the ball (GoalSimulation._mate_closing); he only runs, the tackle is
    the player's. Player 2's side goes by the same option. A scripted person (North London White v West London Blue, 12 matches) let in 23, not 41.
  - match/quicker_defenders (DefenderPace): up to 30 more pace for slow 2026/27 defenders, 85% of the way to 93 + his rating; whole to the age of 29, gone by 35
    (the owner: "older players will be slower"). Stored skills, ratings, values and quick results as they were; pages show the pace he runs with.
    Before: First Division defenders' median 171, forwards' 174, the slowest tenth of defenders 110-144. 224 computer matches: 256 goals with it, 275 without.
- **Players put right by the owner** (PlayerFixes): Kalanovski pace 179 (161); Mardiman pace 173 (155), shooting 179. Clubs, countries and first-season careers.
- **PICK PLAYERS, modern style**: the substitutes are under the starting eleven, those not in the squad on the right (the owner).
- tests/season_play.gd plays a whole First Division season, World Finals or European Finals in the match engine and prints the results (not in run_tests.ps1: about 20 s a match with twelve at once).
- Tests: tests/tired_probe.gd, tests/defenders_probe.gd.

## 22 December 2026: 1.3.23 (committed, built and released as a pre-release, the owner asking)
- **"The other team is not kicking off"** (the owner, Munich Red v Evaley, single match): the saved settings had both sides as people (match/controllers
  J, J), so the game waited for player 2. Not a fault in the kick-off, but nothing said so: after the KICK-OFF message it now says
  PLAYER 2 TO KICK OFF: PRESS FIRE (MatchFlow._kick_off_tick).
- **A board over the players' tunnel** (a fault of 1.3.22): V2LedBoards had been taught #444455, the tunnel roof's colour too. end_board_forward now
  recolours the end board's lettering instead. keeper_goal_probe.gd checks for four boards on every pitch.
- **Referees abroad have made-up local names** (the owner's idea; RefereeNames): the disk's sixteen keep their figures; England keeps the disk's names;
  European ties and nations' matches have one from each of sixteen countries. Counts in careers abroad pass to the new names on loading.
- A tick as the highlight moves in the menus was tried and taken out again: the owner didn't like it.
- **Kits gone black in the full-time highlights** (the owner's picture): the tunnel's darkness (_shades) is how the players stand now, and they had all
  gone down the tunnel. Not used in replays.
- Tests: tests/referee_names_probe.gd.

## 22 December 2026: 1.3.22 (committed, built and released as a pre-release, the owner asking)
- **An outfield player in goal** (the owner's North London White, R.BELLANTER): he and Kovsku had each other's shirts (1 and 21), as after SQUAD's swap of two
  players; the save had it on 21 Dec already. No tactic moves the keeper (all of them tried). C26Market.swap_refused stops it while a goalkeeper can play, so does
  the match's PICK PLAYERS in a career, and C26Market.mend_keeper puts a saved one right on loading.
- **IN AND OUT** (main.gd _c26_ins_outs; the owner: "show players in and out easily"): a season's moves at your club, from SQUAD and TRANSFERS.
- **The board behind the top goal** (the owner at Munich Red, a dry pitch): the wet, muddy and Wembley pictures have it 16 px further back than the normal
  one, under v2's stand, with lettering in #444455. MatchView.end_board_forward moves it; V2LedBoards.FACE knows the colour.
- Hair: Looks.HAIR_OF (Bereni black, as dark brown looks red on so small a head; Berstell and Kovsku blond), read as the squads are, so careers already going have it.
- **LATEST SCORES at half time** (the owner: "can we view the league's other results being played"): C26Career.latest_scores settles the day's other
  matches when the page is opened, on random numbers of their own, with every goal's scorer and minute; kept in season.s.latest and saved, and
  C26Season.advance uses them after the match. Days whose page isn't opened go as before. 2026/27 career only, not LAN. The break screen has a
  seventh button (SCORES in the original style). About 0.2 s.
- Tests: tests/keeper_goal_probe.gd, tests/latest_scores_probe.gd.
- play_through.tscn's length is 0-4 (4 is 2x20), not minutes: 20 gives an error from the test itself.
- **The papers name who could take your job** (the owner's idea; C26Jobs.rumours): from 4 points or fewer in 5 league matches with the board
  unhappy, one manager; after the board's warning, a favourite and two more. They're the managers in the squad data, at clubs from 30 below yours
  in size to 3 above, those furthest above their expected place. On the career page and JOBS. Talk only: it changes nothing about the sack.
- The release notes of 1.3.20 and 1.3.21 on GitHub cut down to their own version (the owner asking).
- **Reputation** (the owner agreeing): new careers start at 0.6 of the first club's size (60 at the strongest; North London White about 56, it was 93). The board
  wait 3 matches after their warning at reputation 0, 8 at 100 (C26Jobs.grace; 5 for everyone before). Careers already going keep theirs.
- **Pace with the ball** (the owner asked if a man on the ball should be a couple of points slower): the original has no such thing. The man on the
  ball is asked for his full maximum speed, yours and the computer's; in 6 computer matches the men on the ball ran at 0.98 of their maximum at best, the same
  as those without it. Two men of equal pace stay as far apart as they began. By the movement code alone, 4 seconds with the man on the ball
  2 points slower gains the chaser 6 to 9 px, 5 points about 20, 10 points about 40. Not changed: it needs the owner's agreement and an option.

## 22 December 2026, later: more leagues, local adverts, the tactic's picture, 1.3.21 (committed, built and released as a pre-release, the owner asking)
- **More leagues for transfers** (the owner: "yes ... remove russia and add Switzerland"): beside the eight strongest, C26Abroad.ALSO (Austria, Belgium,
  Croatia, Czechia, Greece, Norway, Poland, Scotland, Sweden, Switzerland) and the second divisions of Spain, Germany, Italy and France (SECOND). Never
  Russia (NEVER). Existing careers get them too. The second divisions are squads only: no season is played, and C26Europe.add leaves them out of the
  European cups (_below). Computer clubs still do four fifths of their dealing abroad with the eight strongest (sample): 49 in and 35 out, 50 and 36
  before. Belgium is only 17th by the world file's figures (36.0; Denmark 44.4), which looks low; the reason isn't known.
- A drop-down taller than the page is in columns, left and right going between them (ModernList._drop_rows): 30 entries ran off the screen.
- **The adverts at a ground abroad** (the owner: "do the advertising boards show in their language instead") are all in the home club's language now;
  they were about 80 English ones with 5 to 7 local ones among them. V2Adverts.local(): LOCAL and MORE, 13 to 16 a language. New languages: Norwegian,
  Greek (in Latin letters), Czech, Croatian. Countries without one (Romania, Finland, Hungary, Serbia ...) still have English. The words are Claude's,
  not checked by anyone who speaks them. GOAL! on the LEDs is GOL!, GOLO!, BUT! or TOR! where that's the word.
- In a European match the boards and the fans' faces went by the career's country, not the home club's (OriginalAssets.side_country).
- **Half time, TEAM CHANGES**: a picture of the tactic, each man's number where he plays going forward and a line to where he drops back without the
  ball. Pointing at another tactic with the mouse shows it before it's chosen (BreakPage._draw_shape).
- Tests: every probe passes. 27 careers (soak_probe manager; England, Spain, Germany, Italy, France, Belgium, Switzerland, Norway, Greece, Scotland, Poland),
  about 300 seasons and 665 matches in the match engine: no failures. Eight whole matches at 2*20 with the real keys (one a home match in a Norwegian career)
  and a LAN match on one PC over a poor link: no failures. Not tested: a real PC and Deck over Wi-Fi.
- Releases on GitHub: v1.3.16 to v1.3.18 deleted, the owner asking; v1.3.19 and v1.3.20 kept, all tags kept.

## 22 December 2026, evening: the owner's list after losing 5-0 at West London Bees, 1.3.20 (committed, built and released as a pre-release, the owner asking)
- **The wrong own goal**: `aerial.last_contact` stayed true after a slide's first touch, so any later slide of his counted as the last touch, even
  one that missed. Now only a slide on the ball that update (MatchFlow._slid_on_ball); the computer's slides on the ball count as touches too.
- **Injuries**: about 1 foul in 4 hurt somebody (181 in 762 fouls between computer teams, most in short matches: the original's odds).
  Option Injuries from fouls (match/injuries): FEWER, a third of that (v2's figure), is the default; ORIGINAL is the old way.
- **The home team first** everywhere when player 1 is away: the match screens, the score in play, the walk-out, report, team sheets, heatmaps and a
  saved goal's file name (OriginalAssets.first_side). Side 0 is still player 1's inside the game.
- **Ratings**: losing by 3 takes 0.5 off everyone, by 4 or more 1 (MatchRating.THRASHED), in quick results too.
- **Own goals** in the career's player stats (pstats "o"). This season's earlier ones are counted once from the results; past seasons show "-".
- **The season graph** was only in STATS; now YOUR SEASON GRAPH on TABLES too.
- **Under 21s** (scripts/career26/c26_youth.gd): with fewer than 14 fit, or no fit goalkeeper, before your match, they come up. Names and figures
  are made up. PLAYER has KEEP IN THE SQUAD or BACK TO THE UNDER 21s; those not kept go at the season's end. Not for sale or loan until kept.
- **A change of tactic during a match never did anything**: MatchView._set_tactic wanted 11 roles from a file of 10 and gave up. It works now, and
  each man keeps to his own line where he can (Assistant.seated).
- **The assistant** (scripts/match/assistant.gd, ui/modern/assistant_page.gd; option Assistant): before a match and at half time, a tactic and
  substitutions, each to agree to. Not in LAN, two-player or computer matches.
  tests/tactics_probe.gd, 768 computer matches (each figure about 0.05 either way): goals for and against 4-2-4 0.80-0.85, 4-3-3 0.71-0.79, 4-4-2 0.80-0.67,
  5-3-2 0.72-0.72. So 4-4-2 is a little better. It also has the most men near the ball in the middle of your
  half (5.0; the others 3.5 to 4.0): Assistant.cover first counted the other half by mistake (your goal is at y 1392 in the .tac files).
  Whether taking his advice wins more matches hasn't been measured.
- **New tactics** (the owner: "an extra player moved into the center of defense like a sweeper ... wingers are out wider or further up"):
  scripts/data/tactic_list.gd (TacticList), worked out at runtime from the player's own .tac files; option New tactics (match/new_tactics).
  Computer v computer against the original's four, goals for and against a match, each about 0.06 either way: 5-3-2 SWEEPER 0.84-0.74 (160
  matches), 4-4-2 WIDE 0.90-0.86 (160), 4-2-4 WINGS 0.83-0.80 (240). For comparison 4-4-2 is 0.80-0.67. Left out as they did worse: 5-4-1 (0.82-0.89, rebuilt 0.65-0.92),
  4-3-3 with wide forwards (0.63-0.91), 3-4-3 (0.74-0.97, rebuilt 0.78-0.87). Computer teams still use only the original's four. Not measured
  with a person playing. The tactic is a number in saves and LAN set-ups: only add at the end of the list.
- **LAN**: "LAN n MS" always top right (ENet's round trip; green under 40, gold under 90, red over).
Tests: youth_assistant_probe.gd (new, in run_tests.ps1); play_through uses the assistant at half time. Five whole matches
  at 2*20 with the real keys (career, league, cup, World Finals, random teams and options) and a whole LAN match over the poor link: no failures.
  Still failing: market_probe's bid check (since 1.3.19). Not seen: the LAN n MS text on a real screen.
  With the new tactics: a cup match (2*20), a career and a league match and a single match (2*10) with the second half in one of them, and a LAN match: fine.
  Career soak (soak_probe manager, now with injury crises, under 21s kept or sent back, not for sale and random tactics): seven careers, 48 seasons, no failures.

## 22 December 2026, later: 1.3.20, LAN lag and the stuck ball, transfers (released in 1.3.20)
The owner: "LAN testing was laggy at home on the same network PC vs Steam Deck also for some reason the ball stuck to the players feet on
the steam deck", and on transfers: "remove the abroad on the dropdown", no other club's budget, "how do I see who is interested", "block
any bids on my players and set to not for sale at any price". Then yes to the three fixes in the entry below.
- **The stuck ball** was player 2's fire (the joining computer, and two players on one computer): it counted only on the update his foot was
  on the ball, 43 of 154 taps. Kept now as player 1's is (OutfieldTeam.TAP_KEPT, option match/tap_buffer), and kicks from as far: 85 of 86.
  tests/player2_kick_probe.gd. cvc_probe's "player 2 plays the away side: kicks 0" had been failing for the same reason; it passes now.
- **LAN lag** (scripts/net/lan.gd): inputs were sent in order and guaranteed, so one lost packet held up all after it, and each left an update
  late. Now sent at once and unguaranteed, each packet with every input not yet acknowledged, and 3 to 8 updates ahead as the link needs (it was
  always 4). A press during a wait is no longer lost, and the picture stands still in a wait instead of shaking.
  tools/lan_wifi.py makes a poor Wi-Fi link on one PC: 195 waits in 3,395 updates before, 13 in 5,027 after.
  F4 (frames per second) shows "LAN: n AHEAD, WAITED n". The version is 1.3.20 as 1.3.19 can't play LAN with it: both need the new one.
- **Not for sale** (C26Deals.keep, C26Career.kept): button on SQUAD and on a player's page. No bids, loan requests or watchers; clubs look at your
  others. Listing him undoes it. Choosing a player on SQUAD says who's watching him. tests/not_for_sale_probe.gd.
- **Transfers:** the drop-downs say SPAIN, not ABROAD: SPAIN (the leagues are still there). Other clubs' budgets are gone from the clubs' list, a
  club's page and a player's page; a job offer still tells you the budget you'd have.
- **The three fixes:** tired players' injuries in the report, the set piece's taker named at the top (MatchFlow.set_piece_taker; on the joining
  computer your own man is named in play too, it was the host's), OG at each own goal's minute.
Open: market_probe's "a club bids for one of the player's players" fails, on 1.3.19 too (not looked into). Player 2 has no lob in play (B or L).
Not tested: the real PC and Steam Deck, which only the owner can.

## 22 December 2026: long test matches
The owner: "do some more testing, play a long match", then "play a few more and see what you find". Ten whole matches with the real keys,
eight at 2*20 and two at 2*10 (one on screen; single, career, league, cup, World Finals, five with random teams and options), and seven
minutes each of soak_probe match `--long` (two seeds), manager and intl: 127 engine matches. All without failures or script errors.
Found (all three fixed later the same day, above):
- **The match report misses injuries from tiredness**: match_flow.gd's tired strain adds to injury_log but not to discipline.minor, which
  report_stats() counts (report 0-0, the log had one). Fouls' injuries are counted.
- **The name at the top** is your controlled player while the other side takes a free kick, corner or throw-in (_controlled_name: nobody
  has the ball then), so he looks like the taker.
- **Own goals in the scorers' line**: "(5, 22 OG)" is two own goals, but reads as one; penalties have PEN at each minute.
Not faults: the scripted player loses heavily (it gives away 40 to 75 fouls); many own goals only with keeper_touch_scorer off (the original's rule).
Not tested: a person playing, two real computers on a LAN, a real Steam Deck.

## 21 December 2026, late: 1.3.19 (committed, built and released as a pre-release, the owner asking)
- Menu backgrounds a little animated (the owner: "make them a little anitmated in areas"): StadiumMotion (scripts/ui/modern/stadium_motion.gd)
  draws over the picture in its own 480x270 pixels: stars found in the picture twinkle, shooting stars, the sun's glow, clouds, birds,
  camera flashes in big grounds, and by scene aurora, fireworks, storm (rain, lightning), snow, sea glints, chimney smoke, city lights.
  StadiumPage.tick redraws only what drew last tick, at 30 a second, from a Timer in main.gd. Off with Options > Menu animation (`--still`).
- Substitution panel (the owner: "when your player gets injured and you need to choose a sub, you don't see their ratings"): OVR for
  everyone, and FIT and GAME (this match's rating) for those on the pitch. `--shot-on-subs` takes a picture of it.
- Adverts (the owner: "they always seem to be the same adverts"): 40 more in v2_led_boards ADS, 30 more in v2_adverts TOWN. Printed boards:
  about 40% of each ground's panels stay its own (the club's hash); the rest change with the match's seed.
- Throw-ins and goal kicks dropping at the taker's feet (the owner: "sometimes throw ins drop at the feet and you can't get the ball", "just
  happened on a goal kick too"): with no_double_touch the barred taker couldn't play it, and nobody else was near. MatchFlow._at_takers_feet
  frees him when the ball has lain loose and nearly still (height 4 px or less, under 0.6 px an update) within 24 px for 40 updates.
  A v2 rule under the v2 option, nothing of the original's changed. tests/taker_feet_probe.gd. Not reproduced in a real match first: the
  throw probes, computer and human, found nothing stuck, as a running player reaches the ball.
- Tests: play_through and soak_probe `--any-teams` (random disk teams), `--long`, a saved goal checked at each goal.
- Checked: the suite in parts, MENU FLOW 330/0, compile_all as usual (7 broken), 8 minutes of full matches of every kind (single, long,
  career, league, cup, international, engine), all without errors. A test copy needs `--import` once for the new class name.

## 21 December 2026, evening: 1.3.18, sharing saved goals (committed, built and released as a pre-release, the owner asking)
The owner: "how can we share goals saved between friends?", then ok to the teams in the file and dropping files on the window.
- Fault found: a career goal's file had only the club's id, which no team list has, so it was watched with other teams (Granite City Red v North London Red).
- A .replay now has both teams (name, kit, players, looks), which end was which (a second-half goal was turned round), who was at home and the
  country. Still format 3: older files open here, and older versions open these as they did before (a career's with the wrong teams).
- Never in the file: a disk team or a stand-in's players (original game data: the friend's disks give them), and the manager's name.
- A .replay dropped on a menu page or on a goal being watched is played; S or X keeps it. Several dropped are all added. Not on the team
  editor, the cup designer, the disks' page, or while a LAN game is being set up.
- Files are checked before use (ReplayStore.valid). After watching, the player's own teams are chosen again (they were left as the replay's).
- tests/replay_share_probe.gd. Not tested: a real file dragged with the mouse (the window's signal was sent by a test), Linux.
- Known: a tournament goal is shown at the home side's own ground, and a career ground's new seats aren't in the file.

## 21 December 2026, 1.3.17, finding LAN games (committed, built and released as a pre-release, the owner asking)
The owner: "Can the LAN game look up if a game is hosting automatically instead, like a broadcast on a certain port?", then yes to that and
to saved friends.
- LanFind (scripts/net/lan_find.gd): the computer looking asks once a second on UDP 24681, by broadcast from each of its own networks and at
  each saved friend's address (Tailscale carries no broadcasts); a host still waiting answers with teams, version and computer name.
  Answers are checked, cut to 40 characters and forgotten after 4 seconds. The match itself is as before (24680).
- LAN friendly page: GAMES ON THIS NETWORK, FRIENDS (HOSTING NOW or not; a silent one can still be tried), Save friend, Remove, Stop hosting.
  "No answer from ..." after 12 seconds (it said "Joining" for ever before), and a player leaving before the start is noticed.
- 1.3.16 and earlier don't answer, so they aren't in the list (and can't play a newer version anyway).
- tests/lan_find_probe.gd; --lan-auto=find joins the first game found (two copies found each other and played a whole match in step).
- tools/run_tests.ps1 had an unescaped apostrophe ("who's watching"), so the whole script didn't start; its parts had been run one by one.
Not tested: two real computers, a real firewall, Tailscale.

## 21 December 2026: 1.3.16, the second long test, two hours (committed and built for a pre-release, the owner asking; 1.3.14 and 1.3.15 are skipped)
The owner: "do another 2 hour long test". Aimed at what the first missed: a busy manager (buying, selling, lending, new contracts, building,
changing clubs, the sack; saved and loaded as it goes), Options set at random, the original menu style, and LAN between two copies on one PC.
58 careers (638 seasons, 11,800 deals tried), 356 leagues, 813 cups, 546 tournaments, 3,000 matches in the engine, 686 more by random presses.
Found and fixed:
- **LAN went out of step at the first goal** (normal settings): the scorer's run to his fans was worked out from each computer's own picture,
  and the joining one sees the ends the other way round. Both now use the scoring side's own view (_fan_spot, fan_spot_seen, Lan.views).
- **LAN: a long look at the team sheet** (or a replay) stopped the game listening, and the other computer said "THE OTHER PLAYER HAS LEFT"
  (seen at 60 seconds; 75 is fine now). Lan.poll() goes on while waiting.
- **A match at about 6 pictures a second** with Best eleven off, no team sheet and no line-up saved: side_team() read the team files again
  some 20 times an update (160 ms). match_view keeps the match's own copies.
- **A career club with no goalkeeper**: your only one could be sold, listed or lent. He can't be now (C26Market.only_keeper), and a club that
  has none gets one from the youth team in the summer (C26Contracts.youth_keeper). A made-up youth keeper there came out an outfield player.
- **Crowd sound off**: script errors in the crowd's reactions (nothing seen or heard).
- **Non-league off, relegated from the last division**: the Manager and History pages failed for that season ("OUT OF THE LEAGUES" now).
- The match page called your side HOME in away matches, and at full time said "see how the match is going".
Tests kept: soak_probe.gd has a mode "manager"; monkey and play_through take --shuffle (random options: shuffle_settings.gd, shuffle_file.gd) and
play_through --set=name=value,...; it fails if updates are too slow. --lan-play plays a LAN match as people would (--lan-slow=SECONDS on the team sheet).
Open: the crash as Godot closes, still about one test run in ten; also seen with the 1.3.15 exe in tests, 2 of 14 test matches that closed themselves after 200 updates.
Not tested: a person playing, LAN between two real computers, a real Steam Deck.

## 21 December 2026: 1.3.15, the long test and full test matches (committed and built for a pre-release, the owner asking; 1.3.14 is skipped)
The owner: "test for 1 hour across teams and leagues and international tournaments and custom leagues and cup", then "play some
full matches and test play". About 90 careers (some 310 seasons, many countries), 380 leagues, 710 cups, 220 tournaments and
1,780 matches in the match engine, some runs repeated after a fix; then whole matches with the real keys at 2*3, 2*10 and 2*20.
Found and fixed, each with a check in run_tests.gd:
- **A match left with Esc stayed in hand**: the next match played, a friendly even, was recorded as the career's (or the league's,
  the cup's, the tournament's). OriginalAssets.leave_match() now does it for all three ways out, and goes back to its page.
- **Shoot-outs after two legs** counted only the second leg's goals, so one side began ahead and it could end with nobody ahead
  (MatchFlow.shootout_gap).
- **A scorer who was later substituted** lost his goals to the substitute in the scorers' lines and the career's top scorers
  (MatchFlow.scorer_name).
- **Two men of one name**: in a list's team (Moldova, Guinea ...) or when a club signs a second one, they shared goals, cards and ratings;
  the second is "... II" now (C26Teams._tell_apart, C26Market.own_name).
- **Two or three keepers in the eleven** of a career squad short of players (C26Market._fill_gap).
- **Change kits** the same colour as the home side's (Newcastle all white at North London White): the kit's colours the other way round then
  (OriginalAssets.away_kit, v2's rule; 179 pairings in all the lists before, 23 now, whose colours both match).
Tests kept: tests/soak_probe.gd (match, league, cup, intl, career; seed, seconds), tests/monkey.tscn (random presses) and
tests/play_through.tscn (a whole match with the keys); the last two only run with APPDATA set to a copy in a folder with "goals-soak" in its name.
Open: about one test run in ten crashes as Godot closes, after everything is done (cause not found; not seen in the match or the menus).
A career lets you put an outfield player in goal without a word (the owner's save has R.BELLANTER there): a warning would help.
Not tested: a person playing, LAN, the original look's screens at random, a real Steam Deck.

## 21 December 2026: 1.3.14 (committed and built for a pre-release, the owner asking)
The owner's feedback after playing: who starts and who's a sub, club and player figures, ratings, awards, crowds.
- **Match ratings** (scripts/data/match_rating.gd, one rule for played matches and quick results; every figure is v2's): goals,
  assists (new), passes, tackles won, clean sheets, saves, cards (a yellow or red now costs). A goal is worth less to a forward than to
  a defender. Before, in 16 played matches: keepers 7.40, defenders 6.52, midfielders 6.65, forwards 7.66, and a defender was never man
  of the match. Now (16 matches) 6.85, 7.12, 7.06, 7.36; quick seasons 6.9 to 7.0, 7.1, 7.2, 7.2, with 4 or 5 forwards in the Premier
  League's best 30. tests/positions_probe.gd measures played matches, tests/awards_probe.gd quick ones.
  A long clearance by the keeper isn't an assist. The man of the match in a match you play is the ratings page's own.
- **Player figures** (C26Stats): matches, goals, assists, tackles, passes, clean sheets, man of the match and average, each season kept.
  SQUAD has matches, goals and average, and headings for the eleven, the bench and the reserves. STATS > YOUR PLAYERS lists them best
  first (those with few matches after the rest); a player's HISTORY has a row a season. IN FORM and BEST THIS SEASON go by position.
  Seasons before this have no assists or tackles ("-").
- **Club's season** (C26ClubStats, ModernChart): STATS > YOUR SEASON, and SEASON on any club's page: home and away, runs, best players,
  and a graph of its place after each match. Your own earlier seasons too. The original style lists the places instead.
- **Awards**: the month's player and manager only once the month is over ("SO FAR" before), earlier seasons' months kept in view. The
  manager of the season is now the one who did best against what his squad promised, from the top quarter of the table (it was always
  the champions'). Managers have no names in the data: "THE MERSEYSIDE BLUE MANAGER".
- **Ballon d'Or** (C26Ballon): worked out at the season's end and the summer's tournament, out in October; STATS > BALLON D'OR has the ten
  best. Clubs abroad play only results, so their players' figures are made up from the real scores, for the six strongest leagues.
  The first is in October of a career's second season.
- **Crowds** (Stadiums.DRAW, BIG_VISIT): how full went only by the size of the ground (West London Bees 74%). Now by how good the club is too, and
  a big club's visit fills it more. West London Bees v North London White 98%; averages: First Division 98%, Second Division 84%, Third Division 60%,
  Fourth Division 52%, non-league 32 to 51%. v2's figures. The gate money for added seats uses the same.
- **Picking the team**: PICK PLAYERS has the starting eleven on the left (green) and the bench (gold), then the rest, on the right.
- **Fixed:** right-click on PICK PLAYERS showed another player's statistics; in the original style a list's footer covered its last row.
- Tried: two more seasons on a copy of the owner's career, and played matches at home and away kept with a substitute's figures. Only
  by script: nobody has played it by hand yet.
- Next: the owner to try it and say how the ratings feel.

## 20 December 2026: 1.3.8 (released as a pre-release for the owner to test)
Agreed by the owner, 19 Dec. New careers only; a copy of the owner's saved career plays out the same as in 1.3.7, but for the fixtures fix.
- **Non-league divisions** (C26Pyramid, option teams/non_league, tests/pyramid_probe.gd): the Non-League Premier, North and South are
  played, with two up from each and four down from the Non-League Premier. Who plays North or South goes by latitude
  (data/club_latitudes.json). The bottom of the North and South swap with clubs from the cup's list, but the player's own club is let
  off: there is nowhere below to play. The English Cup starts with the third qualifying round.
  v2's figures: elevens of 58 (National) and 49 (North, South), 3 either way; cup prizes, crowds and a 45% gate share.
- **Money there:** part-time wages, no fees paid by the clubs, free players only; league place, gate and cups pay. Sponsors follow the
  division. A club just promoted can attract free players by its division's level (UP_GAP), or it went straight back down.
- **Grounds:** a village ground on the Stadium page and in the match alike; at least 5,000 / 7,000 / 10,000 / 15,000 seats once in
  Fourth Division / One / the Second Division / the First Division, and kept (C26Pyramid.GROUNDS).
- **Contracts** (C26Contracts, option teams/contracts, tests/contracts_probe.gd), every country: 1 to 5 years, made up by age and
  level. The price goes by the years left; dearer and mostly refused in January. Squad > Contracts, a player's page (new contract,
  release), Transfers > Free players, a contract filter. With computer transfers off, free players still sign.
- **Fixtures:** most clubs had ten or more home matches in a row (the round-robin never changed sides); three at most now.
- **Steam Deck slowdown** (the owner: 60 to 40 fps at corners and crosses with North London White): only the part of a stand in view is drawn,
  the crowd shader skips fans who can't be at a dot (same pictures, dot for dot), and a still net is drawn from a kept mesh. On the PC
  the crowd's GPU time at a corner is about a third, the net's frame time 3.99 to 1.28 ms. NOT measured on a Deck.
- Simulated: five seasons keep every division's level; a managed club can climb (Porthorg to Fourth Division) and can fall back.
  A season takes 8 to 11 s (5 to 7 before), a save grows from 1.5 to about 2.9 MB in five seasons.

**Played through by script, 20 December** (no screens; a share of the matches in the real match engine, the rest quick results; four
seasons each): Porthorg (England), Allan (Scotland, fourth division) and Hamanse (Germany, third division), since only England has
non-league divisions to manage in; a World Finals as England and a European Finals as Scotland, the nation's own matches in the real engine.
Squads, shirts, tables, home and away runs, saving, job changes, bans and injuries all held up. Found, both with the same rules in
1.3.7 (fixed the same day, below):
- **Small Scottish clubs can't pay their way.** Allan went to -£805,000 in three seasons. The least wage (£500 a week, WAGE_MIN) makes
  a squad cost about £12,000 a week, and the sponsors pay £2,000 to £5,000. Four fourth-division clubs tried each lost £306,000 to
  £413,000 before prize money; the third division's lost about £240,000 to £300,000, mostly made up by prize money.
- **Welsh clubs get First Division prize money**: one-division countries use the top tier's figures (£4.4M a place), so Aisbur UK had
  £43.9M after finishing sixth and Allangord £66.9M after winning it. Other small countries probably the same: not tried.
- Porthorg (Non-League Premier) had £1.3M after four seasons with little to spend it on, as clubs there pay no fees.

**Later on 20 December:**
- **Money abroad** (C26Money.place_prize, cup_share, sponsors): a middle place pays about half a year of the division's usual wages, as
  in England; national cups pay by the top division's wages; sponsors cover 80% of the usual wages, or of the club's if less.
  Saved careers get it too. England's figures are unchanged.
- **Lower divisions abroad** (C26Lower, option teams/non_league, tests/lower_probe.gd), asked for by the owner: France, Germany, Italy, the
  Netherlands and Spain down to the fourth level, new careers only. Groups keep the sizes the lists have, so some are short. How many go up
  from each (C26Lower.UP) is v2's figure. Clubs there pay fees, unlike England's part-timers.
- **Fixed:** league tables had lost their up, play-off and down colours in any loaded career (1.0 isn't `in` a list of 1s).

- Played by script afterwards, two or three seasons each: Borncherth, Genk, Allan (promoted, never in debt), Aisbur UK (about £1.6M after
  finishing second), Salamanca (promoted), Toulon, Emden, Villancia and Siano. Left as they are: the smallest clubs can be up to about
  £50,000 in debt late in their first season, until the prize money; groups with an odd number of clubs can have a run of home or away
  matches longer than three, as a week off comes in between.

**The owner's five requests, 20 December** (for 1.3.8):
- **Clubs in the transfer market**: VIEW CLUBS is now a top button (it was in the bottom row). Clubs by division or league abroad, their
  players with ages and prices; a search by name lists matching clubs first. BACK returns to where you were, on the same row
  (ModernList.start_row).
- **Any skill**: C26Market.for_sale filters `skills`, `max_age` and sorts by a skill; asked for any of these but age, it looks abroad too.
  The player's page has the skills first; free players have a page (c26_freeplayer).
- **Up or down held** (scripts/ui/hold_repeat.gd): every menu, and the pages in a match's breaks. 0.4 s, then every 0.09 s, 0.045 s after
  1.6 s: v2's figures.
- **Stewards** never did celebrate: it was the fans at the boards, drawn from the stewards' coat sheet. They now have short sleeves and
  no band, and no orange or yellow tops (match_view.gd _off_duty), nor do the coaches.
- **Curved corners**: in 1.3.7 the two stands at a curved corner cost about 45% more to draw than where there is none (0.81 against
  0.56 ms on the PC's card, whole stands, quiet crowd). 1.3.8 had cut that by drawing only the part in view; the shader's quick check
  (crowd.gdshader reaches()) now knows a fan's outline, another quarter off: 0.12 ms for both stands.
  tests/crowd_shader_probe.gd compares 640 pictures with and without it, dot for dot; it needs a graphics card, so it isn't in
  run_tests.ps1. Still NOT measured on a Deck: if it's still slow there, next would be redrawing the crowd every third frame.

**1.3.9, 20 December** (released as a pre-release for the owner to test):
- **No fans at the boards** after a goal (asked for by the owner, who took them for stewards celebrating). The paper stays:
  v2_goal_paper.gd, was v2_pitch_fans.gd; the option is still match/pitch_fans, now "Paper is thrown from the stand after a goal".
- **Three seasons each played by script** with the new market and contracts: Bolton, Grimsby (promoted, then relegated) and South London Eagles;
  searches, bids, sales, new contracts, releases and free players, some matches in the real engine. Found and fixed (C26Contracts):
  - Good players went a season or more without a club (Mouland, 92) or joined small clubs for a few weeks' wages (Rise, 88, to a
    Second Division club): clubs with 24 players signed nobody, and the very best were too good for all of them. Full squads now make room
    (GOOD, ROOM), the best clubs can sign anyone, and a free player lowers his sights less as the season goes on (PATIENCE 3, was 6).
  - The made-up free players of a new career were as good as their division's elevens (81 in the top one): now 3 or more under (START_UNDER).
  - A player could sign a new contract for less than he was paid.
  - A player's page says how long he'd sign for: a man of 35 signs to the summer only.
- Left as it is: buying a man in his contract's last year, giving him a long one and selling him later makes good money (Hirst, £6.1M to
  £26M in a year).
- **Tournaments and careers abroad played by script** (the owner, 20 December: look for faults, then an hour with different teams and
  countries, fix what's found, and release if all clear). Found and fixed:
  - Injured and banned men scored, were booked and won man of the match in tournaments' quick results (about 100 goals in 7,500):
    MatchDetails.made_up takes who is absent. A match's injuries were lost on loading (League._ints). Checks in intl_probe.gd.
  - Second teams (C26Seconds, new): AZ's under-21s went up to the Netherlands 1. Never in the first team's division or above it, never
    over the highest level for them in their country (from memory), not in the national cup; a player in both squads is the first
    team's in a new career.
  - Relegated clubs went to any region (Regensburg to the north). They go to the nearest group (C26Lower._share, data/club_places.json:
    places from memory), and the fourth level's groups vary from 12 to 20 clubs for it (_sizes). Not the Netherlands 4, which
    isn't regional. Checks in lower_probe.gd.
  - The smallest clubs abroad were in debt in their first spring: they start with C26Market.SMALL_START (£130,000) at least.
  - With an odd number of clubs some had more than three home or away matches in a row: at most three now (C26Season._round_robin).
  - Clubs near the bottom of a lowest division got next to no prize money and were in debt the next season (17 of 101 careers):
    the last places there pay at least what the sponsors leave of a usual squad's wages (C26Money.place_prize).
  - In all 51 tournaments and 101 careers in 55 countries, three seasons each, every eighth match in the real engine, then 25 careers again after the last fixes: no debts.
- Left as it is: overspending can still put your club in debt. 13 squads abroad have two men with the same name and initial in the data;
  a ban or an injury to one may count for both (not checked).

**1.3.10, 20 December** (released as a pre-release for the owner to test):
- Mouland's page said "he wants to leave" and "wouldn't leave": C26Moves.wants_to_leave is false for a SUPERSTAR, unless you manage
  SUPERCLUB. ModernList._nice no longer puts a capital after the apostrophe in "won't", "he'd" and the like.

**1.3.11, 20 December** (released as a pre-release for the owner to test, the owner agreeing):
- **Career menus quicker** (the owner: "sluggish"). On the PC, a career from 1.3.8: the career page took 78 ms a frame, now 6 at most;
  first visit to Transfers 1.1 s, now 25 ms. The career stays in memory while its file is unchanged (C26Career.current), the career
  page works its boxes out once, and the leagues abroad load a little at a time on that page, over about 2 seconds (C26Abroad.warm;
  straight to Transfers before that still waits). Still slower: opening Stadium 0.1 to 0.3 s, the career menu 0.1 s.
  NOT measured on a Deck.
- **Joypad** (the owner: "a bit confusing"): in lists, past the last or first row goes to the buttons there, and back to the same row;
  left and right stay in their own row of buttons; LB and RB turn a page; one push of the stick is one step (hold_repeat.gd); pages
  keep the highlight after a choice, and the career page keeps the button you came from (main.gd _places). Clearer highlight, a line
  saying what the buttons do, a dark strip behind the text under a list. Checks in menu_flow.gd, with made-up pad events, no real pad.
- **Two men of one name at a club**: the second is now "... II" in new careers (C26Seconds.tell_apart); a ban or injury counted for
  both. Saved careers keep the old names, and a man bought or lent can still meet his namesake.
- A player who only joined this season no longer "wants to leave" (his club can't sell him).
- **Old careers carried on**: 25 made with the real 1.3.4, 1.3.6, 1.3.7, 1.3.8 and 1.3.9 (England, Germany, Spain, Netherlands, Wales)
  and a copy of the owner's, two seasons each: no faults in the game. Careers from before 1.3.9 still have some men at both a club
  and its second team (AZ).

**1.3.13, 20 December** (released as a pre-release, the owner asking to once the long tests were clear):
- **Who's watching your players** (the owner: "if one of your players is creating interest ... where can I see that?";
  C26Deals.watch_list, watched_by, watchers, watch_news): each club, here and abroad once those leagues are in, watches the one of
  your players it would bid for (the place of its weakest starter, BUY_GAIN better, a fee it could find, he'd go, no rivals).
  C26Market.make_offer now bids only for that player, so a bid always comes from a club shown watching him. Listed players: the
  clubs watching him bid first (70%). Shown: INTEREST in the squad's STATUS, "WATCHED BY ..." on his page (your country's clubs
  first), two lines on the career page in and three days before a window. Bids for your players across four careers' first season:
  11, against 13 in 1.3.12. The watch list takes about 50 ms, once a day. Not done (asked about, left out): a player made unhappy by
  a bigger club watching.
- **Selling as the owner asked after trying 1.3.12** ("you should recommend a value and I should be able to set it ... a bidding
  war ... loans ... they should pay the wages or some of them or none at all"):
  - SELL and LOAN OUT open the player's page; it recommends his worth and you set the price (LOWER / RAISE PRICE) before TRANSFER
    LIST. The first asking price is his worth now, not 10% over.
  - A bid for a player you hadn't listed: ACCEPT, ASK FOR £X (LESS / MORE change it; it starts at his listed price, or the larger
    of his worth and a fifth over the bid), or TURN IT DOWN. Asking puts him in talks (listed with "talks", at your price) for the
    rest of the window: the club may come back nearer your price (as for listed players) and other clubs watching may bid. Talks end
    with the window. A comeback that would fall after the window comes the next day instead.
  - Loans: LOAN (EITHER / TO JANUARY / TO MAY) picks the length; clubs say what they'd pay of his wages (none, half, all: more for one
    who'd be among their best), no fee. ASK FOR MORE: 55% they come back next day paying half more. p.loan.share; C26Money._sum
    charges the borrower the share and you the rest.
  - The player page: "HIS AGENT ASKS FOR A N-YEAR CONTRACT ... AT £X A WEEK".
  - You can't take on a player whose wages the money left couldn't pay to the season's end (C26Contracts.wage_refusal: a club at
    the bottom in Spain had bought three and gone into debt).

**1.3.12, 20 December** (released as a pre-release for the owner to test, the owner agreeing; the owner's requests that evening):
- **Rivals** (C26Moves.rival_sale, old_rival; option teams/rivals; tests/rivals_probe.gd): the derby lists (Derbies) are the rivals.
  A club sells or lends to its rival one player in 30 a season; a player who left a club (p.left: club -> year) won't join its rivals
  that season or the next, and would after five, more likely each season between. Two seasons simulated: 356 deals, none between
  rivals. v2's figures.
- **Just joined** (C26Market.settled): a player bought this season won't talk or go, nor be lent; one bought in January stays to
  the next January ("moved_jan").
- **Contract length when you buy** (C26Contracts.wish, term_pay, term_refusal): he wants a length; FEWER YEARS / MORE YEARS on his
  page; each year more adds 5% to his wage, each year from his wish 8%; three or more years from it and he won't sign. v2's figures.
- **Transfer talks** (C26Deals; option teams/negotiation, off = deals at once as before; tests/deals_probe.gd): SELL and LOAN OUT
  put the player on the transfer or loan list. Asking price starts at his worth x 1.1 (worth: value with his contract taken into
  account), LOWER PRICE / RAISE PRICE on his page, with how keen clubs will be. Each window day a listed player draws a bid with
  chance 0.5, less the dearer he is (none at 1.6 x his worth); bids are 70-100% of his worth, never over your price; turned down, a
  club may come back a day or two later with more, up to three bids. Loan list: clubs he'd play for ask (0.4 a day). Your bids are
  answered after the day's matches (at once late in the window): accepted, or turned down with a price they'd take (between your
  bid and their asking, never under their least), which PAY £X takes at once. Loans in are still at once.
- Played by script (tests not kept: scratchpad soak_deals.gd), three seasons each, every eighth match in the real engine: West London Bees,
  North London Red, North London White, Chempspord City, Bilbao Red, Campicasse, Alles Deldenhorth, FC Borda, Ayr Uniton, then nine more after a
  fix. No deals between rivals, nobody joined a former club's rivals too soon. Found and fixed: a price named on the window's last
  day couldn't be paid; a club turned down came back later with less. Known: two different players of one name in a country (9 in
  Germany's 5,531, e.g. Jakob Hammang, Ben Marier in England) can confuse lookups by name (C26Moves.find).

**Other countries.** Scotland's and Wales's lower divisions are not built. The pack has these clubs below the divisions that play in 1.3.7:
France tier 3 (18 clubs), tier 4 (16, 15, 15); Spain tier 3 (18, 17), tier 4 (14, 13, 13, 14, 14); Germany tier 4 (14, 16, 12, 14, 15);
the Netherlands tier 3 (16), tier 4 (18, 18); Scotland tier 5 (18, 16, 16); Wales tier 2 (16, 16), tier 3 (15, 16, 16, 16).
Complete enough to play now: France 3, the Netherlands 3 and 4, Wales 2. The regional ones are short of clubs: play them short, or
fill them with made-up clubs.

## 24 November 2026: project started

- Source analysis (`C:\goal!-port\source`): the WHDLoad v0.96 and v1.01 installs (folders, .zip,
  .lha) and Goal.hdf all contain identical SPS 1817 Disk.1/Disk.2. The `[cr SR]` ADF is a cracked
  v1.0 disk 1 only, with a different layout (master.chp), so it is rejected with a message.
  Goal.hdf also holds Kickstart ROMs, which are not needed and are never read.
- Built: GDScript LHA reader (lh5/6/7, levels 0-2), AmigaDOS OFS/FFS reader (ADF/HDF without
  RDB), ZIP via ZIPReader, Goal! catalogue reader, recursive importer with SHA-1 verification,
  `GameData` autoload caching in user://gamedata (partial imports kept).
- Decoders: ILBM (keeps indices), pitch maps, .spr attached sprites, player/keeper sheets.
- Tests: 97 checks pass. Every container yields both disks; the LHA decodes in about 0.5 s; all
  37 ILBMs and 16 pitches decode; pitches, 12 player sheets, 2 keeper sheets, ball and shadow
  match v1 PNGs pixel-for-pixel.
- UI: import screen (file/folder dialogs, drag-and-drop, background thread), asset browser
  (images, pitches, sprites, sample preview, text/hex). Screenshots checked.

Next: milestone 2 in docs/ROADMAP.md (decode .tms teams, .tac tactics, text strings).

## 24 November 2026: milestone 2 (teams, tactics, text)

- Decoded the .tms team format from the data (v1 had not). All 9 files and 182 teams parse with
  exact extents, and encode/decode round-trips. Details in docs/formats.md.
- Skill bytes 1, 2, 3, 5, 6 and 7 match v1's RAM capture of the running original exactly
  (byte >> 1, team in shirt order). Pace (byte 0) feeds max speed through an unrecovered formula.
  Byte 4 is unknown.
- .tac decode matches v1 JSON. text.* is sectioned by "!" lines, and all six languages share sections.
- Asset browser: team tables (monospace), formation plots, sectioned text.
- Tests: 501 checks, 0 failures.

Next options:
a) Locate the player-editor and kit code in master.dex (Ghidra project in v1 vendor/) to name
   skill bytes 2, 3, 4 and 6 and decode the kit bytes. This is needed for kit recolouring and
   a team editor.
b) Milestone 3/4: start bringing v1 simulation modules into v2 behind GameData.

## 24 November 2026: team fields recovered from code

- Used v1's Capstone listings (read-only). Team loader $bb7e/$bbc2 (SR), $bc4c (SPS): skill
  bytes map to runtime fields; pace -> max speed = clamp((pace+160)*S/320,120,360).
- Player editor table A5-$4b38 (SPS) gives the labels: bytes = Pace, Stamina, Resilience,
  Aggression, Passing, Shooting, Tackling, Keeping. v1's "aerial" (+$184) is Aggression and
  its "contact" (+$188) is Tackling. Worth telling v1 (not edited from here).
- Record +40 = default tactic ($164f0). Byte 17 = shirt (shirts 1-11 start); byte 18 = formation
  role (+$16c, selects the .tac block).
- Kits: 2 x {main, second, style}. 16-colour palette read from master.dex at A5-$60f2 (SPS).
  Styles 0-5 match kit1-6ico.iff. Asset browser shows recoloured first and second kits per team.
- SR and SPS .tms and kit icons are identical; the four .tac files differ by about 30 bytes (v1.0 vs v1.1).
- New tool: tools/re/hunk_disasm.py (Amiga hunk disassembler; kickoff.pc turned out to be a small
  loader plus samples, not the menus).
- Tests: 867 checks, 0 failures (one documented data quirk: Nurnberg roles).

Next: confirm which player sheets (s1a-s6b) go with each kit style and which palette indices
take the kit colours. Then in-match player sprite recolouring, then milestone 3/4.

## 24 November 2026: v1 simulation running in v2, smooth widescreen view

- Player sheets: s1-s6 = kit styles 0-5. Sheet indices are 4 main colour (shirt, socks), 5 second
  (shorts, stripes, sleeves), 7 shadow. Kits.player_sheet recolours them (translucent shadow).
- tools/sync_v1.py copies v1's 98 scripts and 5 scenes (v1 game/scenes -> game/v1/, main.tscn ->
  lab.tscn). Asset loads become OriginalAssets.*. 30 numeric tables found in the SR binary
  become OriginalBinary.table() reads from SPS master.dex. All were found verbatim; two short
  code tables had several matches, so the nearest to the SR address was used (shift agrees
  with neighbouring tables). Kept as literals because they're computed, not original data:
  aftertouch LATERAL/LIFT, ground_decision group.
- Equivalence: tools/check_v1_equivalence.ps1 runs v1 from a temp copy and v2 with v1's JSON
  read in place. The 500-frame replay traces are byte-identical. With the player's own data the
  only difference is max speed +1 for outfield players: v2 computes kick-off speeds with the
  original formula (S=250), while v1's sample came from a mid-match capture after fatigue. The
  keeper (no fatigue) matches at 245, which confirms S=250.
- OriginalAssets maps v1's s1*/s2* sheets to real teams (--home=/--away=, default Granite City Red v
  North London Red; the away side switches to its second kit when the main colour groups clash).
- scenes/match.tscn (scripts/match/match_view.gd): ticks GoalSimulation at 50 Hz, snapshots a draw
  list per tick and draws interpolated every display frame. Scaled to window height, widened view
  (455x256 original px at 16:9). Measured at 144 fps: with interpolation the player moves ~1.8 px
  every frame with no freezes; without it, 106/158 frames freeze and steps reach 8 px.
- v1/play.tscn shows v1's lab at its original 320x256 layout.
- Tests: 899 checks, 0 failures; compile_all: all v1 scripts compile (UI scripts only fail under
  --script because autoloads aren't loaded there).

Next: v2 HUD (score, clock, player names from team files) and a team-select front end using
the decoded menus and text; then keep syncing v1 as its match rules progress.

## 24 November 2026: front end and match HUD

- Title menu (original goal.iff logo), team select (8 team files, first and second kit badges,
  home/away), asset browser, v1 lab, change files. main.gd accepts --screen=<title|teams|browser>
  and --shot=<png> for tests.
- OriginalAssets.select_teams() overrides --home/--away. The away kit switches on a colour-group
  clash (my rule; the original's is untraced).
- Match HUD: "Home v Away" and the controlled player's shirt and name (match slot = shirt order).
  No score or clock yet: v1's goal-event and match-clock modules are ported but not wired into
  GoalSimulation, and v2 won't invent them.
- v1 limitation shown on the team-select screen: both sides use one shared sample team's stats
  (Granite City Red), so team choice changes kits and names, not abilities.

Next: per-side stats need a change in v1 (simulation.gd/restart_roster/normal_roster_play take one
`sample`); propose it there. Meanwhile, v2-only items: pitch choice (the 16 .pit files: normal/wet/
muddy/Wembley, horizontal/vertical), camera tuned for wide views, sound effects from the .abs
samples (needs the Paula rate from master.dex).

## 24 November 2026: pitch choice with original physics

- 16 .pit files = 4 surfaces x vertical/horizontal x scale (1 = 85x101 tiles zoomed in,
  2 = 43x51 zoomed out). Header +16 bounce, +18 friction, +20 bump (pitch-editor labels in text.eng).
- $9c82 copies these from the loaded pitch's header (A5-$6cbe) into the ball state. v1's
  OriginalBallMotion already has bounce_multiplier/friction_shift (Normal 45/2), so v2 sets them from
  the displayed pitch (reapplied around each tick, since reset() replaces ball_motion).
- Original quirk kept: Wet has 45/2 (same as Normal) in the zoomed-in files and 33/3 zoomed out.
  Muddy 25/1, Wembley 50/2.
- Team select has a Pitch option; command line --pitch=norm|wet|muddy|wembl. The HUD shows the pitch.
- Unknown team names fall back to the defaults (national.tms is European nations only).
- Tests: 901 checks pass; v1 equivalence PASS (byte-identical trace).

## 24 November 2026: original sound effects

- Sound start SR $a6a2: an effect number indexes pointers (SR $25230 / SPS $26dc0) to records
  (SR $253c4 / SPS $26f54; this block is shifted +$1b90, not the usual +$1cf2). The first segment
  has priority +2, sample +5, period start/end/steps +8/+10/+12, volume start/end/steps +14/+16/+18
  and start offset +20. Later segments ($a9a2) aren't decoded yet. SPS records are identical to SR.
- Sample numbers follow the file-name list after the tactics (score1, chant4, chant7, whistle4,
  bounce1, kick1, ouch, nearclap, whistles, horn5, hitpost1, hitpost3, chant10, cheersv2, bongo1,
  bongo3). Confirmed by kicks (25-32 -> kick1, matching v1's [3, 32-strength] requests),
  bounces (9-16), whistles (6-8) and ouch (17-18). Sample 18 (effects 19-20) is unknown.
- Rate = 3546895 / period (PAL). Bounces run at ~16.6 kHz and kicks at 15.7 kHz; the old fixed
  8287 Hz preview was only right for period 428.
- scripts/audio/sound_bank.gd: SoundBank.play(channel, effect), using v1's request format, with
  pitch and volume sweeps (steps taken as 50 Hz ticks: an assumption). Browser: "Sound effects"
  group; .abs files play through their first effect.
- Not yet heard in matches: GoalSimulation (the lab model) doesn't collect sound requests; v1's
  set-piece and owner modules do. Connect them when v1 routes them through match flow.
- Tests: 902 checks pass.

## 24 November 2026: wide-view camera, per-side stats

- Match view: the camera uses its fixed-point position (keeps the 1/8 easing fraction); wide and
  zoomed-out views are clamped to the pitch image (centred if larger); --zoom=. F3 is the original
  look (whole pixels, 50 Hz updates); the motion log reproduces the 106/158 frozen frames.
- run_tests.ps1 now also runs compile_all and a 120-tick headless match smoke test.
- Per-side stats: sync_v1.py has a TARGETED list of exact-match rewrites (sync stops if one no
  longer matches). The first gives the opponents' OutfieldTeam the virtual
  sample-team-away.json (away team). OriginalAssets serves sample-team.json = home team and
  -away = away team. In --v1-reference mode both map to v1's single file, so the equivalence check
  stays byte-identical (PASS, 37 s).
- Fixed check_v1_equivalence.ps1: it used PowerShell's automatic $input, which waits for stdin
  when run from bash. Renamed to $inputScript.
- Set-piece exercises (restart_roster / normal_roster_play) still use one sample for both sides.
- Tests: 903 checks, compile OK, match smoke OK.

## 24 November 2026: team editor and data packs

- scripts/data/teams.gd: Teams.load_file() = original .tms plus the overlay in user://packs/edits.json.
  The overlay holds only changed fields, keyed "file.tms:Original Name", players by squad index,
  so a pack contains no original data and can be shared. find() accepts the original or edited
  name. validate() warns about duplicate/missing shirts 1-11, missing/duplicate roles and more
  than 30 players (the original's 898-byte slot).
- Everything goes through Teams: team select (lists show edited names; specs keep original
  names), OriginalAssets (kits and per-side stats in matches).
- scripts/ui/team_editor.gd (team select > "Edit team…", or --screen=edit:<file>:<team>): name,
  manager, default tactic, both kits (16 palette colours, 6 styles; live badge and player
  sprites), squad grid (name, position, shirt, role, 8 skills clamped 0-200 like the original
  editor). Save / Revert / Export .tms (whole file in the original format, to
  user://packs/export/, for use with the Amiga game).
- Tests redirect Teams.EDITS to user://packs_test, so they never touch the player's edits.
  909 checks pass.

## 24 November 2026: each side plays its own default tactic

- Two more TARGETED rewrites in sync_v1.py: simulation.gd's `formation` (own side) loads the virtual
  home-tactic.json, and the opponents' OutfieldTeam loads away-tactic.json. OriginalAssets maps
  these to the team's default tactic (record +40) .tac file. Reference mode maps both to 4-4-2.json,
  so the equivalence check still passes byte-for-byte.
- v1 itself has only been exercised with 4-4-2. Leeds (4-2-4) v Wimbledon (5-3-2) runs 300 ticks
  without errors, but other formations aren't compared against the original in v1's tests.
- v1 matches roles by slot order (shirt n -> role n); team files also carry a formation-role byte
  (+$16c) that v1's lab doesn't use yet. Edits to roles in the editor therefore don't affect the
  lab match yet.
- Team select shows each side's formation. 910 checks pass; equivalence PASS.

## 24 November 2026: first commit, action replays

- First commit 990c73d on master (owner asked); no remote, nothing pushed. Added .gitattributes
  (LF) to stop CRLF warnings.
- Action replay in the match view: a ring buffer of the last 500 ticks' draw lists and camera.
  Enter replays them through the same interpolation, with 1/2/3 for full/half/quarter speed; the
  simulation pauses meanwhile and resumes where it stopped. Presentation only; the simulation is
  untouched (the equivalence check is unaffected).
- Measured at quarter speed, 144 fps: 1,719 frames over 12 s, the player moves a median 0.37 px per
  frame, 2/1,712 frames without movement. --replay-at=N starts one at tick N for tests.
  run_tests.ps1 has a replay smoke stage.
- Not saved to disk yet (the original saves replays to a data disk; could become user:// files later).

## 24 November 2026: original fonts

- fonts.dat (320x145, 3 planes) holds four fonts, each 4 rows of 20 glyphs in 16 px cells from
  ASCII 32: small silver/orange (8 px rows at y 0 / 32) and large silver/orange (10 px rows at
  y 64 / 104). Capitals only; codes # $ % & are arrows, and the slots after Z hold the "GF"/"GA"
  logos, a dot, a box and a bar.
- scripts/decode/goal_font.gd builds Godot FontFiles (integer scaling only, no antialiasing,
  proportional widths measured from the pixels). Lowercase maps to the capitals, added after the
  sheet's own codes 96-111, which are blank cells and would otherwise overwrite a-o. Missing
  characters fall back to Godot's default font.
- Used for the match HUD (large silver 3x), the replay label (large orange 4x), and the title and
  team-select screens (menu_theme, 2x). The browser and editor keep the system font for dense data.

## 24 November 2026: Windows build, match flow, home keeper

- tools/export.ps1 builds build/Goal-v2.exe (105 MB, the engine plus v2's scripts; no game data)
  and runs a 120-tick match smoke test on it. main.gd --match goes straight to a match (release
  builds can't take a scene path).
- Match lengths: SPS $2811c (SR $2658c) = u32 x5 updates per half 3000/9000/15000/30000/60000
  (= 2*1 ... 2*20 minutes at 50 Hz), then u16 x5 match speed 150/200/250/300/320 (the team
  loader's S; 250 = middle). The kick-off code ($150f6/$1537a) sets elapsed = length, deadline 0;
  extra time uses length/3. Because the deadline test is strict, a period lasts length+1 updates.
- Sound effect table has 54 entries (null pointer at 54). 39-42 are goal-frame hits; samples
  16-18 aren't among the 16 known .abs names.
- sync_rewrites.py (new; sync_v1.py imports it, so run `python tools/sync_v1.py` without -I) holds
  the targeted rewrites. Two new flagged ones in simulation.gd, both off unless v2's match view
  sets them, so the equivalence check stays byte-identical:
  * v2_goal_frame: near the goal mouths, v1's verified OriginalBallBoundaries handles the ball
    (posts, bar, nets, goal status 3 top / 4 bottom). Elsewhere the lab edge handling stays,
    because original restarts aren't integrated.
  * v2_home_keeper: a second OriginalKeeperActor for side 1 (bottom goal, y 1386), stepped like the
    opposing one with mirrored context (last_touch_side 1 = own team; opponent_owner = opponents
    own the ball). Without it the scripted full match ended 0-20 (open goal); with it, 0-0.
- scripts/match/match_flow.gd: the OriginalMatchClock kernel with original lengths, half/full time
  (messages HALF TIME / FULL TIME / GOAL!), score, sound requests ([3,8] whistle; goal [2,0],[3,1]
  as OriginalGoalEvent requests them) through SoundBank. Simplified: after a goal or at half time,
  model.reset() repositions (no original kick-off, no change of ends); full time stops play.
  The minute display scales the half to 45 minutes (v2 presentation).
- The human team attacks the top goal (the opposing keeper starts at y 6).
- Fixed: the HUD's controlled player was off by one (players[] are roles 1-10, so slot = index + 1).
- Team select: match length option (original 2*1 ... 2*20). --length=, --test-shot=, --test-save=.
- run_tests.ps1 full-match stage: --fixed-fps 50 runs a whole 2*1 match in seconds; asserts the
  goal, and half and full time after exactly 3001 clock updates. 915 checks; equivalence PASS.

## 24 November 2026: options, saved replays, horizontal view

- Settings (scripts/data/settings.gd, user://settings.cfg): display (fullscreen, v-sync, fps cap),
  match (view, zoom, look, interpolation, pitch, length, last teams), volume, extra keys on top of
  v1's built-ins. The pad fire button is written to v1's user://joystick.cfg format, so the lab
  shares it. The match view passes input events to GoalPlayerInput (pad selection) and adds the
  extra keys. F2/F3/zoom/H in a match are remembered. Options screen on the title menu.
- Saved replays (scripts/match/replay_store.gd): S during a replay saves the 10 s buffer plus
  teams, pitch and score (zstd-compressed var, user://replays). Replays screen to watch (looping,
  1/2/3 speed) or delete. Format 2 (draw entries now hold world point + screen offset).
  --save-replay-at / --watch-replay / --replay-dir for tests; run_tests.ps1 round-trips one in a
  test folder.
- Horizontal view (H / Options / --view=horizontal): the h*.pit images are the vertical pitch
  turned a quarter clockwise. Measured lines give world (x, y) -> image (1503 - y, x + 224), so
  the human side attacks to the right. Standing (0-7) and running (8 + dir*8 + phase) poses turn
  by +2 directions. Action and keeper poses keep their facing (an approximation). The original's
  horizontal mode also passes a `rotated` flag to its goal-frame code (see
  OriginalBallBoundaries), so a faithful version needs v1's research. Physics come from the h file
  (same header values as v).
- Zoomed-out original look NOT done: tiny1/tiny2/tinykp(wb) are 16x12-cell sheets (2 kit sheets, no
  action set) and the original's mapping of poses to them is untraced. v2's zoom already shows
  the whole pitch width.
- run_tests.ps1 stages: unit (918), compile, match smoke, replay smoke, full match, saved replay.
  Equivalence PASS. Export OK.

## 24 November 2026: horizontal action poses; owner's new list

- scripts/match/pose_turn.gd: map of raw pose -> pose two directions on, plus its anchor, built
  from the same tables v1 uses (header dir*8+f, overhead dir*6+f, aerial dir, FALL/GETUP dir*3+f)
  and the formulas (outfield 0-71; keeper 560+d, 568+d*7+p, 808+d*3+f). Draw entries now hold the
  raw pose + anchor and are resolved per view (replay format 3).
- An edit removed _lerp from match_view by accident. That broke parsing, and run_tests.gd's _init
  then waited forever on the error. Fixed, and every Godot stage in run_tests.ps1 now has
  --quit-after so a script error can't hang the suite. 919 checks; all stages pass.
- Owner asked for: Steam Deck fullscreen, career mode, real 2026/27 First Division/EFL squads with
  correct names (suggested SWOS / OpenSWOS). Decided: names from public squad lists, not SWOS's
  database; skills are v2 estimates; kept as a data pack outside the public repo. Restarts are
  deferred until v1's engine work (see docs/ROADMAP.md "Next").
- GitHub: the owner created github.com/G0nz0uk/Goal-Port (public, empty at the time). They push by
  hand. I suggested making it private because of the transcribed original routines.

## 24 November 2026: owner playtest fixes (goal freeze, out of play, kick-offs), Steam Deck

Owner tested: scoring froze play, the ball never went out for throw-ins or corners, and
kick-offs were wrong (should be one side at the centre, the other outside the circle).
- Kick-offs are now the original's: the .tac files hold 152 cells per role = 144 sector/
  possession targets + 8 restart cells. Team states 5/6 (kick-off kicking/receiving) use cells
  150/151 (OriginalTactics.state_target, $142fe). In 4-4-2 the kicking side's roles 8 and 10 stand
  19 and 27 px from the spot; every receiving player is at least 161 px away (outside the circle).
  The whistle [3, 7] sounds and the clock stays stopped until the kick (OriginalKickoffEvent). v2
  holds all but the kicker in place until the ball moves (OriginalKickoffActor runs on v1's
  roster engine). The home side kicks off first, the away side second; the side that conceded
  after a goal. The previous reset (controlled player on the spot holding the ball) was v1's lab
  placeholder.
- Goals: play runs on for 3 s without controls, so the ball goes into the net (original net
  physics). There's no original celebration animation yet.
- Out of play: OriginalBallBoundaries now judges every line in v2 mode (the lab walls are off).
  Touchline -> throw-in to the side that didn't touch it last; end line -> corner or goal kick by
  who touched last and which goal. Messages use the original words. Simplified restart: ball on
  the spot, nearest player of that team takes it (the human gets it at his feet), the other side
  moved back 48 px. Not the original throw/corner/goal-kick routines.
- Steam Deck: Settings.is_steam_deck() (SteamDeck=1 or --steam-deck) -> fullscreen by default;
  focus on the first control of every menu; B = back; match pad buttons Y/X/L1/R1/Back; "Find my
  Goal! files" searches Downloads/Desktop/Documents/home/(run/)media (0.6 s here, found the
  WHDLoad .lha in Downloads). docs/STEAM-DECK.md. Linux build in build/Goal-v2.x86_64. Not tried
  on real Deck hardware.
- Owner also noted the menus aren't the original's and teams/players/stats can't be browsed.
  Next: decode the .men menu files and rebuild the original menus, including Pick/View Teams and
  Player Statistics.

## 24 November 2026: watching the original (owner played it in WinUAE)

The owner played the original (goal-sr-mixed.uae) while a passive recorder captured the WinUAE
window 4x a second (only while it was in front; no input sent). 654 frames. Observed:
- Menus: language choice (French/German/English/Spanish/Italian), then the main menu (green
  framed panel, bevelled buttons, orange gradient big font, a ball in the middle that points
  to the chosen button). Single Match screen (team/name/speed per side, J/C markers,
  Play/Quit; a small ball pointer moved by the joystick). Match screen: kits, PLAYER 1 v
  COMPUTER, Pick/View Teams, referee name (R.HART, R.MILFORD), pitch, wind, "<X> WINS TOSS,
  DIRECTION OF PLAY", Continue, then "PRESS FIRE TO START" with Joystick/Computer buttons.
- Before the kick-off the teams walk out beside the track and line up in two rows across the
  halfway line (keepers first), with "FIRST HALF" in the bar, then run to their places.
- Kick-off: two players of the kicking side at the spot (matches cell 150 data), the other side
  outside the circle. "KICK-OFF" shows in the bar for a few seconds after the kick. The toss
  winner chose ends; the other side (COMPUTER) kicked off.
- Clock: time left in real time, m:ss (5:00 for 2*5); it starts at the kick (5:00 -> 4:59). This
  confirms 50 updates a second.
- Bottom bar (about 36 of 256 lines): controlled player's number and name (small font, team
  colour), scores as large digits with up/down direction-of-play arrows, clock (small, yellow),
  and messages below in the large orange font: "GOAL! - COMPUTER", then "SCORER - P.TEN CAAT".
- Radar top-left (about 48x74 at 13,15): pitch lines and a dot per player in team colours.
- Controlled player: a short dark line under his feet.
- Auto scale: after a keeper save (keeper holding), the view switches to the zoomed-out scale
  (half-size pitch and small sprites).
Implemented in v2: countdown clock from the kick, bottom bar (names, arrows, scores, clock,
messages in the original fonts, PLAYER 1 / COMPUTER naming), radar, underline marker, toss (the
loser kicks off, the winner in the second half; --toss= for tests), F1 debug overlay, and
smooth pad zoom on L1/R1 and the analog triggers (owner's request).
Still to do from the footage: walk-out and line-up, SCORER message, auto zoom-out on keeper
possession, the original menus. A second session (menus, restarts, fouls, half/full time,
computer v computer) is being recorded.

## 24 November 2026: recordings of the original game (reference footage)

The owner played the original in WinUAE (working/winuae/goal-sr-mixed.uae, write-protected SR
disk 1 + disk 2) while tools/winuae/uae_watch.ps1 recorded the window 4 frames a second, only
while WinUAE was in front and with no input sent. Frames are kept in reference/ (gitignored:
they show the original's graphics and must never be committed). Contact sheets are in
reference/sheets/.

### What has been captured

Session 1, reference/session1 (655 frames, about 3 min), Granite City Red v Granite City Red, Normal pitch:
- 0-190 boot (Dini and Dini logo), 192-220 language choice, 224-236 main menu (the ball in the
  middle points at the chosen button), 240-310 Single Match setup, 316-420 match screen (kits,
  Pick/View Teams, referee, pitch, wind, toss "PLAYER 1 WINS TOSS", Press Fire To Start,
  Joystick/Computer).
- 424-444 walk-out: both teams line up in two rows across the halfway line ("FIRST HALF").
- 448-472 kick-off: two players of the kicking side (COMPUTER) at the spot, the others outside
  the circle; 476-510 play ("KICK-OFF" in the bar, clock counting from 5:00).
- 512-556 computer goal: "GOAL! - COMPUTER", then "SCORER - P.TEN CAAT"; play runs on.
- 564-588 kick-off by the side that conceded.
- 640-653 keeper save, then the zoomed-out (auto scale) view.

Session 2, reference/session2 (1,788 frames, about 7.5 min of foreground time):
- 112 main menu, 128-224 Options screen (all settings), 336-352 team picker ("The Teams"),
  368-416 Single Match Milano Blue Milano Red v Madrid White, 432 match screen, 448 squad/formation,
  464 Pick Players, 480 Player Statistics (skill bars), 512-528 Press Fire To Start.
- 544-1780 a long match: goals, SCORER messages, kick-offs, throw-ins, zoomed-out views around
  1392-1520. The owner says the muddy pitch was used and the ball behaves differently from
  Normal/Wet (to verify by tracking the ball).

Session 3, reference/session3 (930 frames; the stuck tail was dropped because the joystick ran
out of power on "Press Fire To Start"):
- 50 team picker, 75-275 Pick/View Teams (squads; tactics choice with the formation on a green
  pitch), 275 and 525 Player Statistics, 325 KIT DESIGN, 350-475 team lists and editing dialogs,
  575 League menu (New Competition, Restart, Load, Continue, Exit), 600-650 Design League,
  625 Options, 725-775 and 850-875 the Goal! League table and fixtures, 800 warning dialog,
  900-925 league match screen.

### Still to record (owner)

Use the numeric keypad if the joystick is flat (8/2/4/6 move, 0 fire). Ask Claude to "record
me" and it opens WinUAE and starts the recorder. Or run these yourself:
`& 'C:\Program Files\WinUAE\winuae64.exe' -f 'C:\goal!-port\working\winuae\goal-sr-mixed.uae'`
and `powershell -File tools/winuae/uae_watch.ps1 -OutDir reference/session4 -Seconds 1800`.
1. A short match (Options: 2*1) played to the end: half time, second-half kick-off (and whether
   the teams change ends), full time, and the match report screen.
2. Throw-in, corner and goal kick, each taken by you and by the computer, with a few seconds
   before and after each.
3. Fouls if they happen: the referee, free kick, any card or penalty.
4. Cup: the Design Cup screen and the first round.
5. Practice, Arcade Challenge and Action Replays: their screens.
6. Demo mode: leave the title screen or main menu untouched for 2 minutes (the code has a
   `demo` flag; a computer v computer demo may start).
7. One match each on Wet and Wembley, to compare ball behaviour with Muddy and Normal.

### Next for Claude, from the footage

1. Rebuild the original menus: main menu (pointing ball), Single Match, match screen (toss,
   referee, pitch, wind), Pick/View Teams (squad, formation, Pick Players, Player Statistics),
   Options, team picker, kit designer, League screens. Decode the .men files against these
   frames.
2. Match presentation: walk-out and line-up before each half, SCORER message, auto zoom-out on
   keeper possession, keeper positioning (owner: some keepers should come off their line;
   measure in the footage).
3. Check v2's ball against the footage on muddy and normal (deceleration and bounce).
4. Then the owner's list in docs/ROADMAP.md (Steam Deck testing, real 2026/27 leagues, career
   mode, presentation extras).

## 24 November 2026: original menus, part 1

- tools/winuae/measure_screen.py: converts a WinUAE capture to Amiga pixels and lists flat-colour
  regions (colour, OCS value, rectangle). Used to measure each menu screen.
- testopt.men ("MainMenu") has 8 buttons in a ring plus adiball.iff, but the real main menu in the
  recordings has 7 (Options alone at the top). So it's an earlier or test layout, and the footage
  is the reference for layouts, with the .men files as a cross-check.
- Main menu measured (session1 s1 capture): panel $464 x 9-311 with $ADD/$333 bevels; button
  faces $465 95x22 at Options (111,52), Single (24,92), Practice (202,90), Arcade (23,137),
  League (202,137), Replays (51,184), Edit (176,184); adiball 59x59 centred near (162,137) with a
  dark spot pointing at the selection.
- scripts/ui/amiga/amiga_screen.gd (320x256 virtual screen, bevel panels/buttons, original fonts,
  mouse in Amiga coordinates) and main_menu.gd (mouse, joystick/keys turn the spot, fire selects).
  It is now the title screen; F10 opens v2's extras (browser, v1 lab, change files). Choices not
  rebuilt yet open v2's screens.
- Single Match measured: panel $676 (12,34,297,184); title bar (21,37,281,17); fields $458:
  team (54,68,164,14) and (54,137); name (54,101) and (54,171); J/C boxes (32,84,18,15) and
  (31,154); speed boxes (223,84,75,15) and (223,154); Play (30,196,111,16) and Quit
  (181,196,111,16), faces $458 with $78C highlight. Each side's Speed (Novice..Ace) is the
  150/200/250/300/320 table: the pace formula's S, per side.
Next: Single Match screen, The Teams picker, match screen (toss/referee/pitch/wind),
Pick/View Teams, Player Statistics, Options, then kit designer and League.
- Single Match screen (scripts/ui/amiga/single_match.gd) and THE TEAMS picker (teams_picker.gd)
  rebuilt from the measurements. The picker: $567 panel, blue $35B bar, 3x11 magenta $A26 team
  buttons (x 12/113/213, rows from y 64 every ~11.4) with tick boxes, CANCEL / TEAMS TO SELECT /
  DONE. Team names use the SMALL font (measured ~4.7 px a character); AmigaScreen.label squeezes
  lines wider than their box so long names fit as in the original. v2 addition: "< >" in the bar,
  L1/R1 or PageUp/PageDown switch team files (the original's Single Match lists european.tms only).
- Flow: main menu > Single Match > team field > picker > back; PLAY sets each side's team and
  SPEED (Novice..Ace -> 150..320 from master.dex, OriginalAssets.side_speed, used in the pace
  formula per side) and starts the match. J/C stays J v C (v1's engine: one human side).
  Choices are remembered (Settings match/home, away, speeds).

## 25 November 2026: original menus, part 2 (match screen)

- Match screen rebuilt (scripts/ui/amiga/match_screen.gd) from session 1 frames 316-420. Measured:
  panel $555 (10,31,302,190) with $ABA/$ADD/$333 bevels; title box face (69,37,179,27); kit icons
  at (35,40) and (255,40); name boxes black (33,73,114,12) and (169,73,114,12), names in the kit's
  main colour; score boxes (33,90,37,25) and (245,90,37,25); middle slot (75,89,165,28); REFEREE
  field (124,122,179,13), PITCH up/down (124,140,28,13) and field (155,140,148,13), WIND
  (124,157,179,14); toss bar (17,177,287,18) with the direction box (178,180,122,12); CONTINUE
  face $458 (116,203,84,11); JOYSTICK 1 (59,192,92,14), COMPUTER (172,192,92,14); fire line
  (56,213,97,5).
- Two states, as in the footage: TOSS ("PLAYER 1 WINS TOSS. DIRECTION OF PLAY:", PICK/VIEW
  TEAMS, CONTINUE), then FIRE ("PRESS FIRE TO START"). In FIRE the player holds fire until the
  line under JOYSTICK 1 fills with their kit colour (text.eng's auto-fire warning describes this;
  the 0.5 s fill time is unverified). Strings come from text.eng MatchState, InGameMessages,
  SingleMatch and Options.
- Flow: Single Match PLAY > match screen > match. Esc goes back to Single Match. The screen's toss
  is handed to the match (OriginalAssets.toss_winner, used once), so the side that lost the toss
  kicks off as in MatchFlow. The PITCH choice is saved (Settings match/pitch).
  `--screen=match_screen [--match-screen=fire]` opens it for screenshots.
- Referee table found in master.dex (SPS 1817 file offset $24754): 16 entries, 4 bytes then a
  name (David Nigg ... R.Hart), decoded by scripts/decode/referees.gd and tested. Byte 0 is
  50-95 in steps of 5; S.Lodge's 85 equals v1's captured foul threshold (A5-$4b0), so byte 0 is
  probably the foul threshold. Unverified: where the game copies the entry and what bytes 1-3
  mean. The referee is picked at random (the original's default, PickRef "Random") and can be
  changed, but is shown only: play still uses threshold 85.
- Not done yet: wind is always NONE (wind_fixed is never set; the original's wind values aren't
  traced); ends are fixed, so the arrows show v2's direction and can't be changed; PICK/VIEW TEAMS
  and the two side buttons do nothing yet.

Next:
1. Trace the referee entry's use in the code (where byte 0 reaches A5-$4b0; bytes 1-3), then ask
   the owner about letting the chosen referee set the foul threshold (an option toggle).
2. Pick/View Teams (squad, formation, Pick Players, Player Statistics), Options, then kit
   designer and League.
3. Wind: find where the original sets the ball's wind vector and how the Options Wind On/Off
   chooses it.

## 25 November 2026: session 4 recording (owner, about 30 min)

reference/session4 (11,448 frames, ~8 a second), overview in reference/sheets/s4_overview.png.
Recording continues in reference/session5.
- 720-1320 match screen, computer wins toss: arrows point down (v2's screen already does this).
  Clicking the fields (840-960):
  - PITCH cycles NORMAL > WET > MUDDY on each click.
  - WIND flips between NONE and a new value on each click ("2▼ 4◄", "0▼ 2◄", "2▼ 4◄"): two
    numbers, each with an arrow, the first up/down and the second left/right. Looks random.
  - REFEREE opens "SELECT REFEREE" (frame 944): blue panel, the 16 names in two columns of eight
    in master.dex order (confirms Referees.decode), and RANDOM below.
- 1080-1200 Pick/View Teams (squad list and formation on a green pitch).
- 1320 PRESS FIRE TO START with the red fire line filled.
- 1440 walk-out, then a match on Muddy: goals, "FOUL: P.TEN CAAT ON D.DESCHAMPS", SCORER, INJURY
  TIME, zoomed views.
- 6600 match report; 6720 Practice screen; 6840-7320 penalty practice ("PENALTY 1 COMPUTER").
- 7560-7920 Player 1 v Player 2: JOYSTICK 1 and JOYSTICK 2, each with its own fire line in its
  kit colour (red, white).
- 8040-10680 computer v computer match on Wet, R.Milford, wind "0▼ 4◄" before kick-off.
- 10800-11447 half time: the same match screen with "HALF TIME" in the middle slot, scores
  (0-7), and three buttons CONTINUE / MATCH REPORT / QUIT. The wind reads "4▼ 0►" here, not the
  "0▼ 4◄" set before kick-off, so wind changes during the match or at half time (to check).

## 25 November 2026: match screen, part 2 (referee list, wind)

- reference/session5 (4,015 frames) is only the half-time screen left open: nothing new.
- REFEREE now opens SELECT REFEREE inside the match screen, measured from session 4 frame 944:
  $159 panels with $8CF light and $130 shadow bevels, title bar (12,35,297,11), 16 buttons 120x8
  at x 29/172 and y 58,73,89,104,119,134,150,165, RANDOM (102,181,120,8), empty bar
  (12,198,296,21). Mouse, or pad (up/down in a column, left/right between columns); Esc closes it.
- WIND flips between NONE and a random wind on each click, drawn as "2▼ 4◄". Strengths 0/2/4 are
  only what the footage shows (unverified). Display only: the ball's wind_fixed stays zero.
- Screenshots: `--screen=match_screen --match-screen=toss|fire|referee|wind`.

Next:
1. Trace the wind in the code: how the match screen's two numbers become the ball's wind vector,
   whether it changes during a match (session 4 showed "0▼ 4◄" before kick-off and "4▼ 0►" at
   half time), and the range. Also where the referee entry's bytes go. Both need the owner's
   agreement before they change play (option toggle).
2. Half-time screen (session 4 frame 10800): HALF TIME in the middle slot, scores, and
   CONTINUE / MATCH REPORT / QUIT; then the match report (frame 6600).
3. Pick/View Teams (session 4 frames 1080-1200; sessions 2 and 3).
4. J v J: JOYSTICK 2 with its own fire line (frame 7920) once v2's engine takes two human sides.

## 25 November 2026: wind and referee traced; half time, match report, Pick/View Teams

Traced in v1's SR listing (extracted/analysis/sr-annotated.lst):
- Wind. Match wind A5-$60fe (x) / -$60fa (y), 16.16 fixed. Rolled once per match by the match
  setup ($15016 calls $14f9a at $150dc): each part = (rand % 100 + rand % 100 - 100) * 1000,
  so -100000..98000, mostly near calm; zero when Options Wind is Off (A5-$4c60 = 1, the default
  set at $e65e). Clicking WIND ($1621e) rolls a new wind if it's calm, else sets it calm.
  The screen ($15d20) shows NONE (string $12f) or |y / $3d70| with ▲/▼ then |x / $3d70| with
  ◄/►; on a horizontal pitch (A5-$6cb2, set by the pitch loader at $7b0a) the arrows turn.
  $9e3c copies the match wind into the ball's air wind (A5-$184c/-$1848, used by
  OriginalBallMotion above height 4) at kick-offs and restarts; $9e32 clears it (set pieces).
  Nothing changes it mid-match ($17360 only saves/loads it). Correction to the session 4 note:
  the half-time frame was a different match (C v C, set up again), not a mid-match change.
- Referee. $1646c takes the SELECT REFEREE choice (-1 = RANDOM: rand % 16) and copies the
  entry: byte 0 -> A5-$4b0 foul threshold ($180d6: foul given when rand % 100 < it), bytes 1-3
  -> A5-$4ae/-$4ac/-$4aa, the red / yellow / warning multipliers in discipline $18af4
  (rand % A5-$308 < foul pressure * byte). v2's OriginalReferee already takes both as inputs.
- Not applied to play: v2 keeps threshold 85 and zero wind. Both are original behaviour, but they
  change gameplay, so they wait for the owner's go-ahead (with an option toggle).

Built (scripts/ui/amiga/):
- match_screen.gd: the wind now uses the original roll and display rule. New BREAK state for
  half time and full time (session 4 frame 10800): HALF TIME / FULL TIME in the middle slot,
  score, the match's referee/pitch/wind, CONTINUE / MATCH REPORT / QUIT. The match's referee and
  wind are kept in OriginalAssets.match_referee/match_wind.
- match_report.gd: MATCH REPORT (frame 6600). v2 fills corners, throw-ins, goal kicks, score and
  percentage play (ticks with each side on the ball; the original's measure isn't traced).
  Other rows show "-"; scorers aren't recorded yet.
- MatchFlow.hold_for_screen (set in play, not in scripted runs): half time waits on the screen
  until CONTINUE; full time shows it too (not in the footage: CONTINUE goes to Single Match, QUIT
  to the main menu). Checked by a probe run: screen at the whistle, held, report opens, CONTINUE
  starts the second half.
- squad_screen.gd: PICK/VIEW TEAMS (frames 1100, 1146, 1158): squad list in shirt order, kit,
  formation (tactic cell 5 by role: matches frame 1100 for 9 of 10 outfield players, shirts 8 and
  11 swapped there, possibly SR vs SPS 1817 data), ◄ tactic ►, PICK PLAYERS (two clicks swap shirt
  and role; unverified), PLAYER STATISTICS (click a squad name; right-click / pad Y on PICK
  PLAYERS; unverified) with eight skill bars (40 segments = 200, unverified scale).
  The side buttons beside PICK/VIEW TEAMS open each side's team (unverified).
  Changes go into OriginalAssets.match_team (a copy for this match; team files and edits are
  untouched); side_team() returns the copy, so the match uses the chosen tactic and line-up.
- Screenshots: `--screen=match_screen --match-screen=toss|fire|referee|wind|half|report|squad|pick|stats`.
- Tests: 924 checks (half-time hold, report figures, match team copy), all passing.

Owner's playtest (25 November, build of 24 November 20:07): no slide tackles or fouls, corners
a mess, slow dribbling doesn't keep the ball close, passes can bounce off the receiver. All are
v1 engine behaviour (not menu work); added to docs/ROADMAP.md item 8.

Next:
1. The owner's playtest list (ROADMAP 8): check each against the original before changing play.
2. Owner's decision: let the chosen referee and wind affect play (option toggle).
3. Scorers for SCORER messages and the report; then Options and the League screens.

## 25 November 2026: referee and wind in play; slide tackles and fouls (owner's list, item 1)

Owner: yes to the referee and wind affecting play; work through the playtest list in order.
- Options (v2 screen): "Wind" (the original's Options Wind; Off by default as in the original;
  On rolls a wind at each match's setup, $150dc) and "Referee and wind affect play" (On).
- Wind in play: MatchFlow.wind goes on the ball at every kick-off and restart ($9e3c);
  OriginalBallMotion applies it above height 4. Test: wind on the ball at kick-off, calm by
  default; the roll stays in the original range.
- Referee in play: MatchFlow.referee holds the chosen referee's four bytes; byte 0 sets the slide
  foul threshold (v2_slide.referee_threshold). Cards (bytes 1-3) wait for the discipline step.
- Slide tackles (scripts/match/v2_slide.gd, enabled by the match view only): $b08c-style fire
  clock and $1a6f2 decision (tap held < 10, released < 5, ball below 12) start
  OriginalAerialAction ($1b3d6): entry x3 speed (cap 520), $1b5fa decay, $126bc pose 96 and
  translation. Contact with the opponent on the ball: he falls (interruption "fall") and loses it;
  head-on (within one direction sector) it's a foul request, from the side a clean tackle. The
  referee ($180aa, match threshold) gives it or waves play on. MatchFlow shows
  "FOUL: <FOULER> ON <VICTIM>" and restarts with v2's simplified restart: free kick at the spot,
  or a penalty when $18a0a says so (v2 spot 11 m out, unverified). The report counts fouls and
  penalties. Assumption: a press used on the ball (trap/pass/shot) can't also start a slide.
- simulation.gd hooks: four targeted rewrites in tools/sync_rewrites.py (sync dry run applies all
  ten); v1 equivalence check PASS (byte-for-byte with v2 features off).
- Tests: 928 checks, all passing (slide with threshold 100 gives the foul, 0 waves it on).
- Not done: computer players don't slide; no cards or injuries; the original foul sequence
  ($1854e), free-kick wall and penalty routines aren't run (v2 restart stands in).

Next (owner's list, in order): 2 corners, 3 dribbling at low speed, 4 passes bouncing off the
receiver. Then computer slides and cards.

## 25 November 2026: corners, dribbling, pass reception (owner's list, items 2-4)

- Corners (MatchFlow State.CORNER): after "CORNER TO ...", the ball goes on the original spot
  ($176c0: x 4/908, y 4/1388), both teams on their corner cells (team states 1/2,
  OriginalTactics.state_target cells 144-147), the taker just outside the flag. Whistle [3, 6].
  Human taker: OriginalModalAim ($1e3a8-$1e604) with CornerKick.human_parameters: left/right
  aim, up/down power, up/down with fire held loft, a short press kicks; the four preview marks
  are drawn with the ball-shadow sprite (the original's marks look different). Computer taker
  (and every taker in scripted runs): CornerKick.automatic_plan after 37 updates. Kick: original
  impulse ($1e3c0), kick sound [3, 28], 25 updates of aftertouch for the human, wind restored.
  v2 simplifications: players are placed, not walked; no taker walk-back/run-up; no team states
  7/8 marking after the kick; setup wait 40 updates (approximate). `--test-corner=N` and
  `--shot-on-corner` for checks. Tests: a corner for each side (8+ players in the area, kicked in).
- Dribbling: v2_dribble (match view only; simulation.gd rewrite) uses the original owner rule
  ($1ac52 close test 11 px, $1af68 move): no stick traps; same stick while already on the ball
  waits until the ball is back within 8 px; stick within one direction of the facing touches the
  ball on in the stick's direction; a sharper turn pulls it back. Probe: slow dribble turned 90
  degrees keeps the ball within 17 px (lab rule: lost, 84-168 px). Letting go of the stick at
  full speed loses the ball in v2 and in v1's verified owner routine alike (ball ~55 px ahead), so
  that case already matches the original kernels.
- Pass reception: the original acquisition ($1abe8) runs the owner body in the same update, so
  the receiver now traps / touches / pulls back as the ball arrives. Probe, 12 updates after the
  pass arrives: 5-14 px with the original rule for every stick input (lab rule: 39 px carrying on
  in the pass direction, 26 px turning).
- sync_rewrites.py: 14 simulation.gd rewrites, all applied by the sync dry run; v1 equivalence
  check PASS. Tests: 932 checks, all passing.

Next: owner playtest of slides, corners, dribbling and receiving. Then computer slides, cards and
injuries; goal kicks and throw-ins with the same set-piece approach as corners.

## 25 November 2026: goal kicks, throw-ins, computer slides, cards and injuries, free kicks, penalties

Owner: "do them all" (the follow-up list), carrying on while away.
- Fix: v2_slide.gd ran the slide's $1b5fa decay twice per update (OriginalAerialAction.step
  already calls it), so slides were half as long as the original's.
- Goal kicks (MatchFlow.GOAL_KICK): $183b6 team states 3/4 (cells 148/149); the keeper's
  $1a1b0 routine (OriginalGoalKickActor) walks to the six-yard line, places the ball at
  x 348/564, y 66/1326, waits 50 and clears with the original kernel (aftertouch for the human
  keeper). restart_for now keeps the exit point and gives the original ball spot.
- Throw-ins (MatchFlow.THROW_IN): $1c876 whistle; the thrower $1c3f6 (OriginalThrower) on the
  line with the $1245e throw animation; human: modal aim after 5 + 75 updates (preview marks);
  computer: $1c838 throw_choice to a free team-mate after 5 + 50. Supporting players near the
  ball at the $13bfa radius points (60 px own side, 132 px other). Boundary status stays 1
  until the ball comes back in. Assumptions: thrower = nearest player; attacking support test
  uses the player's own x distance.
- Computer slides (scripts/match/v2_ai_slide.gd, simulation.gd rewrites 15-17): v1's team
  adapter already returned the original $1a7ae "aerial_kick" choice as a deferred request;
  it now starts OriginalAerialAction for that player (the team adapter's own move of him is
  undone that update). Contact knocks the human owner down; head-on fouls go to the referee.
  Probe: 2 slides in 40 dribbling runs of 400 updates (the original's skill/difficulty roll).
- Foul sequence (MatchFlow.FOUL): v1's OriginalFoulEvent ($1854e-$189e8) and OriginalFoulActor
  (protest $12da4, send-off $12eb2) with live state per player: pressure $1a0 and points $1a2,
  team fouls $74, yellow cards $7a, dismissals $78, victim resilience $18a and the fouler's
  aerial skill $184 (read from $18af4/$18bae in the SR listing). Referee bytes 1-3 are the
  red/yellow/warning multipliers. Messages from text.eng: $a2 "FOUL:", $a3 "-WARNING!",
  $a4 "-YELLOW CARD!", $a5 "-RED CARD!", $b3 "IS HURT", $b4 "IS INJURED" (which injury gets
  which message is assumed). Sent-off players stay at x -10000 and aren't drawn; injured
  players keep their reduced speed after kick-offs. The report shows cards and injuries.
  Unverified: denominator A5-$308 = max(updates per half / 150, 100) ($18c0e's input register
  at $15104 is assumed to be the match length). No substitutions (gate $66 passed as 0).
- Free kicks (MatchFlow.FREE_KICK): $1d3ce direct range (420 px); direct: team states 9/10,
  wall $1d2e8 (human defending side 5 players at 144 px, the wall-size input $1d61e skipped;
  computer 4-6 at 120-167), human modal aim with the $1cffc parameters and 25 updates of
  aftertouch, computer $1ce3a wait and $1cf86 pass. Indirect: computer as above; a human taker
  gets the ball at his feet (simplified; the original's human body isn't traced).
- Penalties (MatchFlow.PENALTY): $1ddf2 spot y 136/1256 (replaces v2's estimate), height 12;
  taker OriginalPenaltyActor: human press-and-release sets the height (5-25), stick steers;
  computer $1d95c. The keeper uses his normal routine (penalty-keeper save choice $19202 not
  joined). Others placed outside the area; taker = nearest player (kicker role untraced).
- Tests: goal kick and throw-in for each side, computer slide (threshold 100/0), computer
  foul penalty, foul sequence with a red-card and a lenient referee, penalty for each side,
  direct free kick with wall. 944 checks, all passing; out-of-play smoke now checks the
  throw; v1 equivalence PASS; sync dry run applies all 17 rewrites.

Presentation (same day):
- SCORER: MatchFlow.last_toucher (the human side's player on the ball, computer touches/kicks/
  passes/headers, keepers, set-piece takers); after "GOAL! - X" the bar shows
  "SCORER - NAME" (60 updates later; v2 timing). An own goal names nobody (v2 choice). The
  match report lists "NAME(goals)" two to a line, as session 4 frame 6600.
- Auto zoom-out (Options: on by default): while either keeper holds the ball the view eases to
  half its zoom, and back 100 updates after he lets go. Stand-in for the original's Scale: Auto
  (text.eng $4e); its own switching rule isn't traced.
- Walk-out (Options: on by default; not in scripted runs): MatchFlow.WALK_OUT before each half.
  Teams come from the tunnel on the left at the halfway line, line up at y 681 (away) and 712
  (home), keepers at x 13, players 18 px apart (measured from session 1 frames 424-446);
  "PLAYER 1 V COMPUTER", then "FIRST HALF"/"SECOND HALF" lined up for 100 updates; then they run
  to their kick-off cells. The camera looks at the tunnel side until they run. Screenshot:
  `--smoke=2000 --shot-on-walkout --shot=<png>`. Whether the original repeats it for the second
  half isn't checked (v2 does).
- Tests: 946 checks, all passing.

Options and League screens (same day):
- GOAL! OPTIONS (scripts/ui/amiga/options_menu.gd; session 2 frames 128-224, measured): the
  main menu's OPTIONS now opens it (v2's own settings page stays on the F10 extras page). Rows
  and what they do in v2: PITCH (RANDOM picks one per match), DURATION, WIND, VIEW: v2 settings;
  SCALE: AUTO = the keeper zoom-out, ZOOMED IN/OUT set the zoom; SCANNER: OFF hides the radar
  (AUTO/FIXED both show it, difference untraced); REFEREE: RANDOM or a name (cycles; the match
  screen starts with it). KEEPER LEVEL, COMPUTER LEVEL, SINGLE MATCH, REPLAYS, CROWD FX are
  kept but not used by v2 play yet. SAVE/LOAD SETUP save/reload v2's settings; CLEAR DISK does
  nothing. The text is v2's big font, a little wider than the original's.
- LEAGUE (session 3 frames 575-875, measured): league_menu.gd (NEW COMPETITION / RESTART /
  LOAD / CONTINUE / EXIT), design_league.gd (name typed on the keyboard; teams 2-16, plays
  1-4, points for a win 1-5, computer/human level NOVICE..ACE; matches per team), the teams
  picker in league mode (C / J marks, "TEAMS TO SELECT:n"), league_table.gd (POS TEAM P W D L
  GF GA PTS, scroll, next fixture, last result, PLAY / SKIP / SAVE / EXIT). scripts/data/
  league.gd: round robin x plays (first round as in the recording), table by points, goal
  difference, goals; current league in user://league_current.json, SAVE/LOAD use
  league_saved.json. PLAY on a fixture with a human team goes through the match screen to the
  match, and full time records the score (the human team is always side 0 in v2; the score
  goes back the right way round). Computer v computer fixtures and SKIP get a v2 quick result
  (Poisson goals from the teams' total skills, small home advantage), not a played match.
  Levels aren't applied. Screenshot switch: `--screen=league_table --league-demo`.
- Tests: 947 checks (league fixtures/table/save), all passing; v1 equivalence PASS; sync dry
  run applies 17 rewrites; build/Goal-v2.exe rebuilt, exported smoke OK.

Next: owner playtest of everything above. Open items: wall-size input, substitutions, the
penalty keeper's save choice, the original keeper/computer levels, the original's own scale
switch rule, computer v computer league matches played out, the Cup competition.

Owner requests (same evening):
- Aim previews (corners, throw-ins, free kicks) are clean white dots with a dark edge, not the
  ball-shadow sprite.
- Radar: in the window's top-left corner (13, 15 original pixels from the corner, as on the
  Amiga screen) rather than inside the centred 4:3 area; R / right-stick click cycles its size
  1x, 1.5x, 2x, 2.5x (setting match/radar_size).
- Test hooks: `--test-restart=kind,team,x,y` (throw_in, goal_kick, free_kick, penalty, foul) at
  tick 120, `--human-set-pieces`, `--shot-on-state=<state>,<updates>`.
- Seen in the screenshots: the penalty camera takes about 35 updates to reach the spot (it eases
  as in play); the free-kick wall stands 144 px towards goal, below the view at the kick.


## 25 November 2026: session 6 recording, computer v computer (owner)

reference/session6 (12,263 frames, ~8 a second, 20:14-20:47), contact sheets
reference/sheets/s6_00..03.png. Granite City Red (red) v Granite City Red (white), both COMPUTER, R.Hart,
Wembley, wind "3▼ 3►", computer won the toss (arrows up). The recorder stopped at 20:47:38 on the
main menu (exit 255, no message; WinUAE was still running), so it was restarted into
reference/session6b.
Verified from the footage:
- First half red ↑ / white ↓ in the bar (frame 480); second half red ↓ / white ↑ (3360): the
  teams change ends at half time. The second half starts with a fresh walk-out ("COMPUTER V
  COMPUTER", clock 5:00).
- Half time (3000): HALF TIME 1-3 with CONTINUE / MATCH REPORT / QUIT. The wind still reads
  "3▼ 3►", so here it did not change at half time (session 4's change stays unexplained).
- Injury time (12120), then "FULL TIME" in the bar with play frozen (12160, 3-7).
- Full-time match screen (12200-12212, 12232-12235): FULL TIME in the middle slot, score, and
  only two buttons, CONTINUE and MATCH REPORT (no QUIT). The pressed button turns bright blue.
  CONTINUE goes to the main menu (12238). v2 currently shows QUIT at full time and sends
  CONTINUE to Single Match: change to match.
- Match report (12214-12230), full values: corners 0/0, throw-ins 4/4, goal kicks 2/4, fouls
  2/2, penalties 0/2, red 0/0, yellow 0/0, injuries 0/0, "SUBTITUTIONS" 0/0, saves 9/7, shots on
  goal 11/10, percentage play 49/50 (sums to 99, so each side looks truncated). Scorers:
  "P.KANE(2) A.MCLEISH(1)" and "G.FERGUSON(1 OG) L.RICHARDSON(1) E.JESS(5)".
- Own goal: red's no. 7 G.Ferguson scored for white. In play the bar showed "GOAL! - COMPUTER"
  and then "SCORER - G.FERGUSON" (no OG), and the report lists him under the side that got the
  goal with "(1 OG)". v2 currently names nobody for an own goal: change to match.
- Action replays: "R" in the top-left corner, no radar, the clock as it was. Short replays after
  goals (around 1080, 1560, 3600). 5040-11040 (about 13 min) is the Ferguson own goal replayed
  over and over, clock 1:52-2:01. Unverified why it looped (owner input, or a replay that repeats
  until fire is pressed); ask the owner.
- Fouls: "FOUL: G.FERGUSON ON P.TEN CAAT" (11520).
- reference/session6b: 1 frame only (main menu at 20:55, as WinUAE was closed). Demo mode
  (menu left alone for 2 minutes) is still not recorded.

Changes from session 6 (same evening):
- Full-time match screen: CONTINUE and MATCH REPORT only, in the half-time slots (QUIT's slot
  empty, frame 12205); CONTINUE goes to the main menu. League matches still go back to the
  league table (v2; the original's league full time isn't recorded). Escape = CONTINUE there.
- Own goals: the last toucher is credited even when he's on the other side. The bar shows
  "SCORER - NAME" and the report lists him under the side that got the goal as "NAME(1 OG)",
  in scoring order. Unverified: "(2 OG)" for two own goals by one player.
- Auto zoom-out (owner: too quick, and a save shouldn't zoom out). Rechecked the footage: the
  original's Scale: Auto zooms out for goal kicks (session 1 frame 653, session 6 frame 950)
  and penalties (session 6 frame 830), and is back to normal right after the kick (session 6
  frame 965). Saves stay zoomed in (session 6 frames 1200, 2040). Session 1 frames 640-653 were
  a ball going wide and the goal kick, not a save (the old notes above misread them). v2 now
  zooms out in the out-of-play pause before a goal kick and during the penalty, and back when
  play restarts. The original switches scale at once; v2 eases over 1.5 s (was 0.33 s linear).
  Not seen yet: corners, free kicks, throw-ins (v2 stays at normal zoom).
- Bug (owner playtest): after a save the match gave a corner or a goal, and the ball then
  jumped back to the keeper, who kicked it upfield. The computer's keeper stands on his line
  (y 6), and after a diving catch he holds the ball at y 0-1, so OriginalBallBoundaries saw it
  cross the end line while it was in his hands. Fix (simulation.gd, also in sync_rewrites.py):
  _v2_goal_frame skips the line check while either keeper holds the ball. Assumption: the
  original doesn't check a held ball (consistent with the footage, where saves give no restart).
  Probe: `--test-save=200 --test-save-top=dx,height,speed --log-keeper` (top goal, logs keeper
  mode and ball every update); a sweep of 12 shots now gives catches and distributions, and
  goal kicks only for shots wide of the post. run_tests.ps1 checks a diving save on the line.
  v1 equivalence PASS; sync dry run OK.

FIRST (26 November): owner to merge and push. From C:\ports\goal-v2-port:
  git stash push -u -m "old copy of tonight's work"
  git merge --ff-only worktree-session6-fixes
  git remote add origin https://github.com/G0nz0uk/Goal-Port.git
  git push -u origin master
(Repo name may change later to Goals! or OpenGoal!; GitHub redirects the old URL.)

Next (owner's list for 26 November; compare each against a WinUAE run of the original):
1. Main menu at start: the ball is black and hardly moves around (title screen ball).
2. Players don't celebrate when they score.
3. Keeper saves: check in play that the zoom and restart fix above holds (done in code).
   The owner's 22:49 retest (screenshot: zoomed-out corner after a diving save) ran from the
   Godot editor on C:/ports/goal-v2-port/game, which still had the old code; the fix was only
   in the session6-fixes worktree. Retest with the worktree build or after copying the files.
   Owner, later that night, on the worktree build: "nicer".
4. Passing: holding fire before the ball reaches the receiver sometimes fails and the receiver
   kicks the ball instead (first-time shot/pass timing on receive).
5. Player selection: sometimes the player nearest the ball isn't selected.
6. Radar size button. R / right-stick click already cycles 1x-2.5x in matches (setting
   match/radar_size); the owner may want it more visible: an Options entry and/or a
   pad button shown on screen. Ask which.
7. Zoom smoother (auto zoom eases over 1.5 s now; check for camera judder while zooming,
   e.g. the camera clamp at the pitch edge fighting the zoom).
8. Frame rate: check the game's fps in matches (interpolated drawing over the 50 Hz
   simulation) and any stutter; maybe an fps display option.
9. Dribbling at low speed: the player should keep the ball when running slowly (the original
   owner dribble $1af68 is in; check against WinUAE at low speed).
10. In-game menu: make its black background more transparent (v2 presentation).
11. Keepers: white gloves (v2 presentation; recolour the keeper sheet's hand pixels, option).
12. Look at the Mega Drive version (Dino Dini's Soccer) as a visual reference: varied skin and
    hair colours, keeper kit colours. Reference only: v2 picks its own colours and recolours
    the player's own Amiga sprites; nothing is taken from that game's data. Option toggle.
(6. Radar size button: owner asked again; this is wanted.)

Later (owner, 25 Nov night; see docs/ROADMAP.md items 3, 4, 6):
- 2026/27 player and team data (data pack, public squad lists; v2 skill estimates).
- Career mode and cup competitions, along the lines of Sensible World of Soccer: player
  transfers, top scorers tables, save/load of a career.
- Owner can record SWOS (WinUAE or the Windows version) so its career/cup screens and flow can
  be studied. Reference for features and flow only: no SWOS database, ratings or artwork.
- Online multiplayer, one day (needs the deterministic simulation: lockstep over 50 Hz ticks).
- Releases (when the owner says it's ready): version tags (v0.1.0 ...) and GitHub releases with
  the Windows exe and the Linux x86_64 build (Steam Deck), both from tools/export.ps1. They
  hold no original game data (players import their own disks). Owner creates the tag and
  release (Claude gives the commands), e.g.
    git tag -a v0.1.0 -m "First playable release"; git push origin v0.1.0
    gh release create v0.1.0 build/Goal-v2.exe build/Goal-v2.x86_64 --title "v0.1.0" --notes-file <notes>
  Before the first release: version number in project.godot, Steam Deck checks (docs/STEAM-DECK.md),
  a short README section on importing disks.
Method: run the same situations in v2 and in WinUAE (tools/winuae) and compare frame by frame.
- Tests: 949 checks (own goal; full-time buttons), all passing.

## 26 November 2026: the menu pointer (owner's list, item 1)

Owner: "the ball is black and hardly moves around" on the main menu.
- Rechecked session 1 frames 222-239: the big adidas ball never changes. The small ball that
  moves about (language menu, main menu, Single Match) is the menu pointer, a hardware sprite.
  v2's "dark spot on the ball's rim pointing at the selection" was a misreading of the pointer
  sitting over the big ball in frame 226; it's gone.
- Traced (SR $1ee8a / SPS $20932 interrupt, $20a9c draw, $2086a set-up): sprite 0, colours
  17-19 $000/$AAA/$FFF, graphics at SPS A5-$2466 ($2a872), 16 frames of $48 bytes. The frame is
  ((x roll & 6) << 1) | ((y roll & 6) >> 1), where the roll counters add the pointer's actual
  movement, so the ball rolls as it moves (a new frame every 2 pixels). Mouse: counter delta / 2.
  Joystick (SPS $b338): speed +$40 per update from 0 (minimum $a), at most $800, times $80 per
  axis as 16.16 pixels: 0.125 px per update rising to 4 px, diagonals not normalised, stops
  dead on release. Position kept between screens; centred only the first time.
- v2: AmigaSprites.decode_pointer; AmigaScreen draws the pointer on every original screen and
  hides the system cursor there. The mouse moves it directly. Keys, d-pad and stick still jump
  between buttons (v2), and the pointer rolls to the chosen button with the original joystick
  acceleration (each screen has focus_rect()). Not original: the original's joystick moves
  the pointer freely and fire clicks where it is. Unverified: the hotspot (sprite drawn 1 px
  left and 3 up of it, assuming the usual $2c81 display window).
- Screenshot hook: `--press=<action>` before `--shot=` (e.g. `--screen=title --press=ui_up`).
- Tests: 951 checks (pointer frames), all passing.

## 26 November 2026: the rest of the owner's list (items 2-12)

2. Goal celebrations. Traced the scorer's routine (SPS $14b5c, SR $131b0; the goal event gives
   it to the scorer only when he is on the side that scored, so own goals get none). It picks one
   of three celebrations (SPS $14216 / $142b8 / $1435a, verified tables at A5-$40cc / -$406c /
   -$400c: 16 poses, then 16 anchor pairs): fist pump (236-241, 249-256), arms waving (242-247),
   somersault (260-273, 248, 254). Phase +$30 an update through 8 frames (about 43 updates), two
   facings ((direction + 2) & 7) >> 2, sliding on along his direction at his entry speed. Then he
   runs normally for a random 25-124 updates and picks again. Choices 2 and 3 only when his
   direction is straight (bit 0 clear). v2: MatchFlow._celebrate_tick. Unverified: record bytes
   $18e/$190/$191 that bias the choice (v2 picks at random, deterministic per goal), the -$6bea
   direction remap (taken as off), keepers (not given the routine in v2: no such poses in their
   sheets). The other players keep v2's goal-state play, not the original's formation return
   ($2355a). The horizontal view draws these poses unturned. v2's goal pause is still 150
   updates; the original's goal event runs 6 + 100 + 100 + 50 updates before the centre reset.
   Test: celebration tables; probe with `--test-shot=100` (the shot is now credited to the
   controlled player so he celebrates).
3. Keeper saves: fixed last night, owner confirmed ("nicer"). Nothing more.
4. Passing (fire held as the ball arrives): not changed (original behaviour; needs the owner's
   agreement). What the code does: fire held as the ball comes within 11 px and at most 10 px up
   traps it; releasing fire with a direction passes, a fresh press shoots. A ball arriving
   between 10 and 22 px up with fire held takes the original raised-ball contact ($1acea path,
   OwnerContact.high_contact), which knocks it on: the likely "receiver kicks it instead". To
   check in WinUAE: a bouncing pass received with fire held.
5. Player selection: not changed. It's the original rule ($1be92-$1bfda, verified): the current
   man stays while within 60 px of the ball (80 px when he's nearest and the next man is beyond
   120 px); with the stick held it prefers men in the stick's direction (others get +200000 on
   distance squared); only with no stick does it take the nearest. A v2 "always nearest" option
   is possible if the owner wants one.
6. Radar size: Options (v2 page) "Radar size" 1x-2.5x; in a match R / right-stick click still
   cycles it and now shows "RADAR 1.5X" in the top-right corner for 1.5 s.
7. Zoom: easing and the edge clamp were already continuous. The camera translation is now
   rounded to whole screen pixels, so the nearest-pixel pitch no longer crawls at fractional
   zoom (auto zoom easing, pad zoom). Owner to retest.
8. Frame rate: F4 or Options "Show frames per second" draws "60 FPS  17 MS" top right (fps and
   the slowest frame of the last half second, for stutter). Setting match/show_fps.
9. Slow dribbling: probe (no opponents, stick held from standstill, pace 40-236) keeps the ball
   10-25 px ahead and never loses it, so not reproduced in a straight line. (A first probe lost
   it at pace 120-160, but that was an opponent tackling him.) Need the owner's exact situation
   (turning? stop-start? a tired or injured player?) and a WinUAE run of the same.
10. Half/full-time screen and match report over a match: the backdrop is now see-through
    (AmigaScreen.backdrop; setting match/overlay_alpha, default 0.6; Options: Black (original) /
    Dark / See-through / Light).
11. Keeper white gloves (option, off by default): Looks.gloves whitens small skin patches (6 px
    or fewer) that touch no black, i.e. hands, not the face (touches hair) or knees (shorts,
    boots). Some frames where a hand touches the shorts stay skin-coloured. `--gloves` for shots.
12. Varied skin and hair (option, off by default): Looks.look_for(name) picks one of 5 skin
    tones and 5 hair colours (v2's own OCS-style picks) per player, stable by name. Hair is the
    largest black patch (8+ px) in each frame (boots are smaller); a few dive/fall frames get it
    slightly wrong. Sheets are recoloured from the player's own decoded sheets, the first time a
    look is drawn. `--varied-looks` for shots. Mega Drive version: reference only, nothing taken.
- New settings: match/overlay_alpha, keeper_gloves, varied_looks, show_fps (all on the v2
  Options page, F10 extras).
- Tests: 955 checks (celebrations, looks, gloves, pointer), all passing; match/replay smokes OK.

Next: owner playtest of 1, 2, 6-8, 10-12; answers on 4, 5 (option?) and 9 (exact situation).
- Chip button (owner, as a test): L or pad B in a match. v2 plays the original chip gesture
  (stick in the facing/stick direction, then the opposite, no fire) over two updates, so the
  simulation is unchanged. Probe: chips from a run and from standing (ball up 32 px, ~180 px on).
  It only works when the original's chip would (ball within 20 px and at most 10 px up).

## 26 November 2026: pad buttons in menus; console Tween errors (owner playtest)

- Menus with a pad: the d-pad and stick moved the selection but A and B did nothing, because
  Godot 4.7's built-in ui_accept and ui_cancel only have Enter/Space and Escape. GameData now
  calls Settings.add_pad_menu_buttons() at start and when a pad is plugged in: A (and each pad's
  chosen fire button) accepts, B cancels. Matches read pad buttons themselves, so play is
  unchanged. Probe (synthetic pad events on the real main scene): d-pad moves, A opens Options,
  B returns to the main menu.
- "Tween ... started with no Tweeners" in the console: SoundBank made a tween for every effect,
  even ones with no pitch or volume slide. Now only when something slides. Harmless before.

## 26 November 2026: kick-offs wait for everyone (owner playtest)

Owner: "a few glitches with kick off and no pausing for everyone to be ready". Checked against
the original's goal event (v1 port OriginalGoalEvent, $18ec0-$191ac) and session 1 frames
548-594 (goal, SCORER, players running back, the two kickers standing at the spot about 2-3 s
before "KICK-OFF"):
- The original sets team states 5/6 at the goal, so everyone runs back to his kick-off cell
  during the 6 + 100 + 100 + 50 updates; then the ball goes to the centre, it waits until
  nobody moves, then 100 more updates, then the kick-off event.
- v2 used to jump everyone to the kick-off cells when the goal pause ended and let the kick
  happen at once. Now (MatchFlow._return_to_places) the ball goes to the centre and everyone
  runs back (the walk-out's "places" phase), then a new "ready" phase holds them still, facing
  play, for KICK_OFF_READY = 100 updates, then the kick-off. The same ready wait follows the
  walk-out at the start of each half; with walk-out off, the second half also runs back to
  places instead of jumping.
- Still v2: the 150-update goal pause (the original's is 256 and players head back during it);
  the ball is placed, not dropped from 32 px.
- Test: after a goal, largest step 3.8 px an update (no jumps), 100 ready updates, kick-off
  after 449 updates. 956 checks.
- Owner retest: players jogged on the spot near their cells, the camera slid left while they
  waited, and the animation stepped. Causes: the original's off-ball request ($14398) crawls at
  speed 10 inside its braking distance and stops up to 8 px short (so they also jumped onto
  their cells at the kick-off); the heading flicked between two sectors; camera_focus looked at
  the tunnel in every walk-out phase but "places". Now v2's own run (_places_step): speed eases
  with distance (min 48), the heading changes only when the cell is more than 35 degrees off,
  within 3 px he stands exactly on his cell; the camera follows the ball except while lined up.
  Probe: settled at 396 updates instead of 492, nobody moving during the wait.

## 26 November 2026: owner playtest, round 2

- v2 menus with a pad: Start or Back (View) opens and closes the extras page (as F10); focusing
  the first control now waits a frame (it was lost when the old screen was freed, so nothing
  was focused); the Options page scrolls to the focused row. Probe: Start, d-pad to Options, A,
  d-pad to "Keepers wear white gloves", A -> setting saved.
- Gloves and looks "not working": they were never switched on (the owner's settings.cfg has
  neither), because the Options page couldn't be used with a pad. Fixed by the above.
- Stray line on slide tackles: slide pose 99 is 32 px wide in the last cell of a sheet row, so
  the draw read past the sheet's edge. The original sheet is one strip of 16 px cells: the
  right half is cell 100 (next row, first cell). MatchView now draws the two halves; checked by
  rendering cells 99+100 (a clean slide).
- Player selection (owner: "more responsive if the player is near the ball"): new option
  match/control, "nearest" (default, v2) or "original" ($1be92). v2: control goes to the man
  nearest the ball once he is 12 px nearer than the current man (no flicking between two men).
  Possession, passes and the loose-ball pickup rule are unchanged. Test: original keeps his
  man; v2 switches at 30 px nearer, not at 6.
- Eyes and blinking (owner's idea), part of the varied-looks option: the camera-facing frames
  have one-pixel black eyes (black with skin left and right, the highest such row; the mouth is
  lower). Each player gets an eye colour (black, brown, blue, green; darker skins dark eyes)
  and blinks for 4 updates every 150-249 updates at his own time (presentation only, from the
  match frame). One eye touched the hair, so blonde/ginger hair used to colour it: eyes now come
  out of the hair mask first. Recolour 6 ms a sheet; open and shut sheets are made together.
- Tests: eyes found and kept out of hair, blink rate, selection rule, after-goal walk back.
- Full test run takes several minutes: the match smokes run at real time (50 updates a second)
  and the full 2*1 match now has walk-backs after each goal.
- Owner on looks (26 Nov): each player must keep his look (he does: picked from his name), and
  eventually look like the real player. Plan: per-player skin, hair and eye fields in the
  2026/27 data pack and the team editor, with the name pick as the fallback. Source: public
  squad information only (no SWOS/OpenSWOS data).
- Session 7 recording: WinUAE started (goal-sr-mixed.uae); uae_watch.ps1 recording to
  reference/session7 (10 frames a second while WinUAE is in front, 30 min). Owner to test
  item 4 (bouncing pass received with fire held), item 9 (slow dribbling) and kick-offs.

## 26 November 2026: session 7 recording (owner played the original, tests A-F)

reference/session7, 2,417 frames (about 7.5 a second while WinUAE was in front). Owner: dribbling
was nice, passing always worked, and shooting then pulling back to lift the ball was easier
than in v2.
- First kick-off (frames 770-900): line-up with "FIRST HALF" (770-791), run to places
  (794-821; "FIRST HALF" gone by 809), all still about 5-6 s (821-863), then "KICK-OFF" at the
  start of the kick-off (866); the computer kicks at once; the clock starts at 2:59 after the kick.
- After a goal (frames 1752-1928): GOAL 0 s with the clock running (1:03 -> 1:00), SCORER at
  2.2 s, the automatic action replay ("R", no radar) at 4.3 s for about 7.3 s (the goal from
  about 6 s before to 1 s after), back to play with players at or going to their cells, the
  clock still running (0:59 -> 0:55), then "KICK-OFF" shows about 3.6-3.8 s while the clock
  stops at 0:55 until the human kicks (1928).
- Matches the goal event: 6 + 100 (cheer) + 100 (credit, SCORER) + replay request + 50, centre,
  wait settled, 100, kick-off event (stops the clock).
Changes:
- MatchFlow: CELEBRATE 256, SCORER_AFTER 106, REPLAY_AT 206 (were v2's 150 and 60). The clock
  runs during the goal and the walk back after a goal (_step_clock); only the kick-off stops it.
- "KICK-OFF" shows from the start of the kick-off for KICK_OFF_MESSAGE = 185 updates (measured,
  unverified), not after the kick. "FIRST/SECOND HALF" clears when the players stand waiting.
- Automatic goal replay (the original Options screen's Replays row; off = none): MatchView
  replays history from REPLAY_BEFORE = 300 updates before the goal to REPLAY_AFTER = 60 after
  (measured, unverified), at normal speed, then play carries on. Smoke runs skip it unless
  --goal-replay. Probe: 353-update replay of the second goal.
- Out-of-play smoke no longer expects "FIRST HALF" (that's the walk-out's message; smokes run
  without the walk-out).
Open: shot lift. v2's aftertouch is the original routine ($9e4a: lift only if the pull starts
within the first 10 of 25 updates and is held). The difference is likely input (stick dead
zone, diagonals). Next: a probe of lift against when the pull starts, and a recording of the
owner shooting in both versions.
- Shot lift probe (v2 simulation, run-up then shot, stick straight back from update k): peak
  height 70 px (k 0), 59 (1), 49 (2), 33 (4), 22 (6), 14 (8), 8 = none (10+). No re-kick after
  the shot (contact cooldown 10). Holding forward after the shot dips the ball (LIFT -5500),
  as in the original. So the simulation matches $9e4a; the difference the owner felt is likely
  input-to-screen delay (smooth look draws up to one update behind; V-sync). Owner to try F3
  (Original look) and V-sync off. If still harder: a v2 "easier aftertouch" option (longer
  window), off by default.

## 26 November 2026: menu pointer, fire on release, original kick-off routine (owner playtest 3)

- Gloves and varied looks are now on by default (owner expected them; they were never ticked).
- Menus: the d-pad, stick and arrow keys move the ball pointer freely, as the original's joystick
  does ($b338 acceleration), and fire (pad A, Enter, Space) clicks under it. AmigaScreen feeds
  the screens mouse events, so every original-style screen works the same. Exceptions: PRESS
  FIRE TO START takes fire anywhere (fire_anywhere()); league-name typing is left alone. The old
  jump between buttons is gone. Probe: hold up 0.7 s from the centre -> OPTIONS, A opens it.
  The base class now has an empty _gui_input (the exported build refused to compile without it;
  the tests' compile check skips UI scripts, so only the export smoke caught it).
- Receiving and shooting (owner: holding fire before receiving felt off). Traced the original's
  human owner routine ($1acea-$1b0e2): the controller record's press timer ($6) is reset to
  20000 when the ball first comes within 20 px ($1ad32); within 11 px and at most 10 px up, fire
  down traps the ball (loop $1aeee, the stick turns him); on release, a press shorter than 10
  updates kicks in the facing direction ($1af1c -> $1afd0/$1af84: a shot near goal, else a kick
  with 25 updates of aftertouch), a longer one with the stick passes to a team-mate in that
  direction ($139b0/$13c4c/$13ef2), without the stick keeps the ball. A tap released with the
  ball within 20 px but not trapped also kicks ($1ad44). A raised ball (11-22 px up) within
  11 px takes the raised contact whatever the fire button ($1adaa). v2 used to shoot on the
  press, so a press as the ball arrived kicked it away. Now GoalSimulation.v2_release_fire (on
  in matches): press traps, release decides. v2 kicks at once on the untrapped tap (the
  original sets up a kick action) and uses its normal shot for both of $1af84's kicks.
  Test: tap -> shot, hold + stick -> pass, hold alone -> kept.
- sync_rewrites.py: the nearest-to-ball selection and fire-on-release are now targeted
  rewrites (the nearest option had been edited into simulation.gd only and would have been lost
  at the next v1 sync). Checked: a sync into a scratch copy reproduces every script exactly
  (apart from line endings: sync_v1 writes CRLF, the repo has LF).
- Kick-off (owner: the kicker should pass to the man beside him, not boot it): v2 now runs the
  original kicker routine ($132ca-$134c8, v1 OriginalKickoffActor) in MatchFlow._kick_off_tick;
  the simulation waits meanwhile and everyone else holds his cell. The human's kicker walks onto
  the ball, brakes and aims: stick left/right gives the table's soft tap (about 1.5 px an
  update) to the man beside him, forward or no stick a hard kick upfield (5 px an update), fire
  kicks. The computer picks one of the eight table kicks at random (about half are taps).
  Test: stick right -> (1.49, -0.13), no stick -> (0, -5.0).
- Not done: "a second player comes in and boots it" after the computer's kick-off is the
  partner's normal AI on receiving; the original's kick-off event keeps the receiving side in
  its kick-off state until the first contact (OriginalKickoffEvent "wait_contact"), which v2
  doesn't model yet. Next to look at.
- Test changes: the keeper-save smoke clears the goalmouth before its shot (where players stand
  now depends on the kick-off); the saved-replay check accepts 120+ updates (kick-off updates
  don't advance the frame counter). 961 checks; all match smokes pass.

## 26 November 2026: owner playtest 4 (gloves, looks, radar button, half time, score bar)

- Keeper gloves were mostly skin with the odd white frame: keeper frames have black hair,
  outlines and shorts, and the hands touch the outline, so "skin touching no black" missed them.
  Looks.gloves now: head = black patch with the frame's topmost black pixel; shorts = the row in
  the lower two thirds with the most other black; a hand = a skin patch of 8 px or fewer, not
  touching the head, ending above the shorts. Rendered both keeper sheets: white in standing,
  running, upward dives and holding frames; some lying-flat dive frames still bare (arms and
  legs make one patch there).
- Looks: ginger hair (HAIRS[4]) rare (weights 12/10/6/4/1); the two darkest skins always black
  hair; blinks last 8 updates (4 was too quick to see). Ponytails for about one player in eight
  (Looks.ponytail): MatchView._draw_tail draws 2x3 or 2x4 px of hair colour from the hair's box
  in each cell, for standing (cells 0-7) and running (8-71) frames only, where the facing is
  known; hidden when facing the camera; not in the horizontal view. --ponytails gives everyone
  one (screenshots). Rendered for all eight directions.
- Radar size: also on pad Start (R3 was hard to find); Options text updated.
- Score bar: see-through over the pitch, match/bar_alpha (default 0.5; Options: Solid
  (original) / Dark / See-through / Light).
- Half and full time (session 7 frames 2340-2386): "HALF TIME", every player jogs off to the
  tunnel left of the halfway line with the camera there (~4.6 s), then a black screen and the
  menu. v2 now: MatchFlow._walk_off_tick for WALK_OFF = 230 updates (measured, unverified),
  camera on the tunnel, then the match screen over the pitch (owner likes that). SCREEN_AFTER
  230, HALF_PAUSE 280 (scripted runs). Checked in a smoke log: everyone moves left in state 3.
- 961 checks; all match smokes pass.

## 26 November 2026: playtest 5 (v2 recording, Mega Drive reference)

Recordings (reference/, gitignored): v2session1 (owner playing the v2 build, 1,900 frames,
tools/watch_window.ps1 -Process Goal-v2) and megadrive1 (the Mega Drive Dino Dini's Soccer in
BlastEm 1.0.0, 3,024 frames). The Mega Drive game is reference only (owner's cartridge dump):
emulator and ROM live in C:\ports\megadrive (outside the repo; BlastEm crashed on the .smd
copier format and on the "!" in C:\goal!-port, so a plain .bin was made from the .smd).
tools/watch_window.ps1 is uae_watch.ps1 with -Process (any program's window).
- Report scorers: the minute of each goal, "S.BOOTH (34)", "K.CAMPBELL (12, 40)",
  "A.MCLEISH (44 OG)" (MatchFlow.goal_minute: football minutes from the updates played); one a
  line while they fit, else two a line (the original shows counts, "S.BOOTH(1)"). The old
  two-a-line text was squeezed to fit, which looked like an odd font size.
- The match report hides the half-time screen under it (its edges showed round the report).
- Hair, eyes and ponytail boxes are found on OriginalAssets.mask_sheet: the same frames with the
  kit in two colours that are never black, so black kit stripes no longer go blond.
- Blinks are timed from Engine.get_physics_frames(): model.frame stands still in kick-offs,
  goals and walk-offs, so a player caught mid-blink kept his eyes shut ("went blank").
- Keeper gloves: the face is skin touching the head within its width and below its top; hands
  in dives reach over or past the head and now count as hands. Lying-flat dives (32 px frames)
  still show bare hands: each half of the frame is checked on its own.
- After a goal nobody plays the ball (owner: the scorer ran into the net and kicked it): during
  the goal sequence every outfield player's touch is held (cooldowns), the AI's move is replaced
  by v2's walk back to the kick-off cells (_goal_hold/_goal_return), keepers that take the ball
  are reset and the ball put back (the goal event gives keepers $1a31e, not goalkeeping). The
  celebrating scorer is left alone. Test: attackers and the keeper by the ball in the net, no
  touch in 256 updates.
- The ball drops on the centre spot from 32 px up and bounces while the teams walk back (goal
  event "centre": height 32 << 16; seen in the Mega Drive version too). Probe: 32, 13, 5, 2 px.
- The camera follows the scorer from "SCORER - NAME" (goal event credit step: focus_player);
  the Mega Drive version does the same.
- Score display (owner liked the Mega Drive's): match/hud "floating" (default, v2): no bar; the
  controlled player's number and name at the top, the message, scores with arrows and the clock
  along the bottom, in the large font with a dark shadow, about a third larger than the bar's
  text (whole-pixel steps). "bar" is the original bottom bar (see-through per match/bar_alpha).
- Chip higher: pull back straight after pressing B (aftertouch, as on shots).
- 962 checks; all match smokes pass.
- Time running out during a goal (checked): the clock's period end ($17f00-$17f48) calls
  $180fc, which resets the match coroutine stack to $18124, the half-time sequence, giving every
  player $12e14 (the walk-off). So the original cuts the goal sequence (SCORER, replay) at the
  whistle too; v2 already does the same.
- Lying-flat keeper dives still show bare hands: tried treating two cells whose figure carries
  across the boundary as one 32 px frame, but neighbouring frames touch too, which merged
  unrelated frames and turned some faces white; reverted.
Open: lying-flat keeper dive gloves; the Mega Drive's under-player number and bar (stamina?)
not copied.

## 26 November 2026: aimed tap shot near goal, kick-off hold checked, crash on quit

- Shot lift (owner: easier to lift a shot in the original). Traced the original's tap ($1af84):
  within 108 px of the centre of the goal being attacked (distance squared < $2d90 from x 456
  on the goal line) the tap isn't the ordinary kick but the aimed shot $14cfa: it goes for the
  side of the goal the keeper leaves open, with a lift worked out from the distance, and no
  aftertouch. Further out it is the ordinary kick with 25 updates of aftertouch ($1afb0). v2
  always used the ordinary kick, so close-range taps lacked the original's automatic lift.
  GoalSimulation.v2_tap_shot (fire-on-release mode) now does both, using v1's
  OriginalShooting.close_goal_shot. Unverified: the target's fraction words (D1/D2 high words on
  entry), taken as 0 (under a pixel). Registered in sync_rewrites.py; a sync into a scratch copy
  reproduces every script. Test: tap at (430, 80) -> aimed up and right, lifted, no
  aftertouch; at (456, 400) -> 25 updates of aftertouch. Owner to retest lifting shots.
- Computer kick-off, second player boots it (checked): after the computer's kick the original
  waits only until the "last toucher" pointer (-$4f6) is set ($17ee2), and the kicker routine
  sets it as it kicks ($13324/$13396), so the other team is free within one update. v2 frees
  both teams at the kick: the same. What the receiver then does is the computer's normal play.
- Godot crashed on quit (0xC0000005), so the test script always ended with a failure code even
  with 0 failures (already in a506e5f). The cause: GameData's lambda on Input.joy_connection_changed.
  Now a method, disconnected in _exit_tree; a bare quit and the suite exit 0.
- 963 checks; all match smokes pass; build/Goal-v2.exe rebuilt.

## 26 November 2026: dive gloves, player marker, per-player looks

- Keeper gloves on lying-flat dives: the hands' half of a sideways dive has no shorts, so the
  rule skipped it; now the whole half counts as above the shorts. Forward dives join both hands
  into one patch of 11 pixels, so a hand may be up to 12 (Looks.HAND_MAX). Three faces seen from
  the front (keeper cells 118, 126, 127) are 9 pixels and lost their skin at that size: a patch
  with eyes in it (black with the same patch's skin on both sides) is a face. Looks.KEEP_SKIN
  lists three patches the rule still gets wrong in keeper.iff (cell 92's face, the knees in
  sideways dives 98 and 108), found by comparing old and new rules cell by cell and checked by
  eye. Test: a lying dive's hand and the forward dive's hands white, both faces skin.
- Player marker (owner, after the Mega Drive version): under the controlled player, his shirt
  number (white, small font, shadow) and a 12x3 bar beside the original's feet line. The bar
  fills while fire is held, over the 10 updates that make a press a hold ($1af1c), in team
  colour; full (gold) means letting go passes or keeps the ball rather than kicking. What the
  Mega Drive's bar measures wasn't found in the recording (partly filled in some frames, empty
  in others); this use is v2's. Option match/player_marker (F10 page), on by default; hidden
  in replays.
- Per-player looks: TeamFile.Player.look (v2 only, not in the .tms format): skin, hair, eyes
  (indices into Looks.SKINS/HAIRS/EYES) and ponytail. Stored in the edits overlay with the
  other changed fields (Teams.apply/diff; Looks.clean limits values), edited in the team
  editor's new Skin, Hair, Eyes and Ponytail columns (Auto = picked from the name, as before),
  used by MatchView ahead of the name's pick. This is what the 2026/27 data pack will fill in
  for real players; the pack itself isn't built yet (docs/ROADMAP.md, owner's list 3).
- 965 checks; all match smokes pass.

## 26 November 2026: playtest 6 (bar, white legs, headers, smoothness, rolling ball)

- Player marker: the bar is gone (owner: "offers nothing"); the shirt number stays, centred
  under the feet line. Option text updated.
- Keeper white legs: the keeper's front-on crouch (cells 128-131, his ready pose) had both
  knees white: the "shorts row" (most black in the lower two thirds) is the boots' row there,
  so the knees counted as above the shorts. Tried "black straight above = leg": it turned many
  real hands back to skin (the arm's outline is above them), reverted. The knees of 128-131 and
  146 are now in Looks.KEEP_SKIN, after checking every frame with white in its lower half by eye.
- Smoothness (owner: fps worse, not as smooth): MatchView._team_colours() decoded the palette
  from master.dex on every call (about 20 ms); the floating score display added calls every
  frame, so a scripted match ran at 22 fps (48 at a506e5f, where only the radar called it).
  Cached, cleared after the break screen: 165 fps (the screen's rate).
- Headers and overhead (bicycle) kicks for the controlled player (owner: none in play). The
  original's $1a6f2 (OriginalControlledFree.choose) already sent a tap with the ball 12+ high to
  the header ($1b626) and a reversed stick to the overhead ($1b73e), but v2 only ran the slide
  and never kept the remembered direction. Now v2_slide.gd also runs the header (through the
  player's OriginalOutfieldActor) and the overhead (OriginalOverheadAction), and keeps $b094's
  remembered direction: a direction held 3+ updates, forgotten 4+ updates after the stick stops
  being steady. Overhead: fire up, stick reversed against it, ball 12+ high within 84 px.
  simulation.gd passes the stick direction to v2_slide.update (sync_rewrites.py updated; the
  scratch sync reproduces every script). Unverified: no aftertouch after an overhead kick (the
  original reads its direction from the shot's Y speed and looks it up past the 8-way table).
  Test: a tap under a 28 px ball heads it; up for 4 updates then down overhead-kicks it.
- Rolling ball (owner: "spins realistically"; v2 only: the original's six ball sprites only
  grow with height, $9d66): drawn each frame in the original sprite's outline, centre and three
  shades, as a sphere lit from the top left with twelve dark patches (icosahedron corners,
  16 degrees), turned about the axis across its path by distance / radius on the ground (capped
  at 0.45 rad an update), slowing in the air. Rotation kept in the history, so replays roll too.
  Option match/rolling_ball (on); F3 shows the original sprite. Still 165 fps.
- 966 checks; all match smokes pass.

Next: owner's "the menu system needs updating everywhere" (to discuss); Sensible Soccer (Steam)
recording of menus and career mode as reference (tools/watch_window.ps1 -Process <name>).

## 26 November 2026: v2 pages restyled; Sensible Soccer reference

- v2's own pages (owner: "the black v2 menus" hard to read, messy): new V2Theme
  (scripts/ui/v2_theme.gd), after the original's menus: green panels and bevelled buttons in
  AmigaScreen's measured colours (light top/left, dark bottom/right; nine-patch images so the
  bevels stay sharp), dark inset fields, lists and tables, orange headings ("Heading", "Title"
  type variations, BIG_ORANGE font) and an orange focus frame for the pad, and the small font
  for notes ("Note"). Menus (extras, options, team select, replays) use the original font;
  the dense pages (team editor, asset browser, import) get the same look with Godot's font
  (V2Theme.get_data_theme()).
- Options page rebuilt: it scrolled sideways (each checkbox carried its whole explanation as
  its label), cutting every row off on the left. Now a centred 900-pixel column of panels
  (Display, Match, Match screen, Players and ball, Sound, Controls); each row has the name on
  the left, its explanation under it in the small font, and the control (On/Off box or choice)
  in one column on the right; never scrolls sideways. Its pad-connected signal is now a method,
  disconnected on exit (as GameData's).
- Team select: orange title, small-font note, wider centred Back / Kick off buttons. Team
  editor: wider name column.
- Sensible World of Soccer 2020 (owner's Steam copy, swos-port-Release): reference/sensible1,
  242 frames (about a minute: career bank statement, menus, quit). Its menus: big pixel font,
  centred, flat coloured buttons with light borders, label/value tables over a background
  picture. Reference only; more recording when the owner plays career mode.
- 966 checks; all match smokes pass.

## 26 November 2026: Sensible World of Soccer 2020, career and leagues (reference/sensible2)

Owner's Steam copy, played by the owner; 512 frames (about 5 minutes, 2 a second). Reference
for ideas only: none of its data, text or graphics goes into v2.
- Start: Compete > Career (Player-Coach or Coach) > choose a region (World, Europe ...),
  country, league, then the club; "Message from the club chairman" welcome.
- Career hub: manager name, club, season (2020/21) along the top; the next eight fixtures
  (competition, home/away, opponent), cup ties in yellow; buttons Play match, Next match,
  Squad, Transfers, Job offers, Club business, View competitions, View world, Exit.
- Squad: shirt numbers, names, position, three-letter skill highlights, nationality, goals,
  value; the starting XI then subs; Training; trialists.
- Before a match: the squad list beside a pitch diagram with each player's name in his place,
  formation buttons (4-4-2, 5-4-1, 4-5-1, 5-3-2, 3-5-2, 4-3-3, 4-2-4, 3-4-3, 5-2-3, sweep,
  attack, defend) and six user tactics; View oppo, Edit tactics, then the team-sheet screen
  (both line-ups side by side) and the match.
- Transfers: bank balance, the domestic and foreign transfer markets (filter by position,
  price, skill), buy from another club (offer screen with an amount), list your own players.
- Competitions: league table (P W D L F A Pts), fixtures and results by round, cup draws and
  rounds, a competition's rules page (season Aug-May, number of teams, play each team x2,
  points for a win 3, substitutes 5 from 5, teams promoted / in play-offs / relegated),
  highest scorers, the manager's record over the seasons.
- Bank statement after each match: old balance, gate receipts, running costs, player sales and
  purchases, wages, profit, new balance.
Ideas for v2 (to agree with the owner): a career hub like this on top of v2's league code
(scripts/data/league.gd); the pitch-diagram team screen for choosing the XI and tactic (Goal!
has its own .tac tactics); per-competition rules pages; a simple money model. Goal!'s own menus
had leagues and cups; the career and money are new to v2.

## 26 November 2026: line-ups before kick-off, animated crowd

- Line-ups (owner liked Sensible World of Soccer's): TeamSheetScreen (ui/amiga), an AmigaScreen
  over the pitch before the walk-out: each team's kit, name and tactic over its starting XI
  (shirt numbers in orange, names in the large silver font), PRESS FIRE; fire, a click or any
  pad button goes on (ignored for 0.4 s so the PRESS FIRE TO START press doesn't skip it). The
  match waits meanwhile and the score display is hidden. Option match/team_sheet (Options >
  Match). Screenshots: --team-sheet --shot-on-sheet.
- Animated crowd (owner: animated, lots of colour): MatchView finds the stands' speckle (outer
  64 px of the long sides; 4+ colours in a pixel's 3x3, not next to the grass colours $694/$392)
  and builds 4 calm and 4 excited frames where 35% / 70% of the specks take bright colours or
  the teams' kit colours (each team's main colour weighted 3x: its fans); cycled every 8
  updates, every 3 in the goal celebration. About 0.4 s to build when the pitch loads. Option
  match/animated_crowd (Options > Players and ball).
- Owner's next requests (to plan): stadiums without the running track; lower-league clubs with
  worse pitches, smaller grounds and smaller crowds. Font too large "in places" (asked where).
- 966 checks; all match smokes pass.

## 26 November 2026: pitch condition (mud and bumps)

- Owner: lower-league clubs get worse pitches, and "the ball is unpredictable in areas like mud
  and bumps". scripts/match/v2_pitch.gd: GOOD / WORN / POOR from the home club's level (its
  XI's average ability against the thirds of every team in the original team files; until the
  2026/27 leagues exist). Worn: muddy goalmouths and centre circle, 30 bumps; poor: bigger,
  deeper mud there plus seven random patches, 90 bumps. Mud: a ball on the ground loses up to
  12% of its speed an update; a bump: a ball rolling into it at 1 px an update or more turns by
  up to about 15 degrees and one time in three hops. Seeded by the home club's name, so the same
  club always has the same pitch, and replays match. One hook after the original's ball step
  (GoalSimulation.v2_pitch, registered in sync_rewrites.py; the scratch sync reproduces every
  script). MatchView paints it: dithered browns blended between cells (soft ragged patches),
  white lines kept, bumps as darker specks. Option match/pitch_wear (Options > Match); scripted
  runs keep the original pitch unless --pitch-condition=good/worn/poor.
- Test: goalmouth mud on a poor pitch; a ball rolls less far through it than on a good pitch;
  same club, same pitch.
- Still to do from the owner's list: stadiums without the running track, smaller grounds and
  crowds for smaller clubs.
- Owner found that the Sensible Soccer port can export its player and team data to CSV. Not used:
  the port's code being open source doesn't make its database (names, ratings) free to copy;
  the earlier decision stands (public squad lists, v2's own estimates; NOTES 24 Nov).
- 967 checks; all match smokes pass.

## 27 November 2026: grounds without the running track; smaller grounds for smaller clubs

- Owner's list: "stadiums without the running track"; smaller clubs with smaller grounds and
  smaller crowds. scripts/match/v2_ground.gd, picture only (simulation, camera limits and pitch
  size untouched). For each long side the picture's strip is turned so the stand is on the left
  and measured, not assumed (the four surfaces use different colours): the track is the longest
  run of columns mostly the strip's commonest colour (lane lines allowed as gaps), the stand the
  outer columns that are often crowd speckle, the gangways' slope and repeat from the light
  pixels, and the players' tunnel from rows that aren't crowd. Then the stand, wall and verge
  move in over the track (all four surfaces: track 66-159, stand 49, slope 0.43 vertical; posts
  every 128 horizontal), and behind them:
  - big clubs: more stand, gangways carried on along their slope, tunnel rows not copied; full;
  - middle clubs: the same, about 70% full (empty terrace patches, steps every 4 px);
  - small clubs: the original's shallow stand, about half full, banks and trees behind it.
  The horizontal view's bottom edge (only a railing in view) borrows the top stand's crowd.
  Track left in the grass corners is grassed. The animated crowd's band widens to the new stand.
- Level from the home club (v2_pitch.gd level(), as the pitch condition). Option match/ground
  (Options > Match, "Grounds"): By club (default), No track (every club big and full), Original.
  Scripted runs keep the original unless --ground=original/stadium/half/small.
- Wembley's horizontal stand has green-flagged posts, not light ones: the repeat then comes
  from matching colours (128, as the other surfaces). Its posts aren't evenly spaced beside
  the tunnel, so one faint post line shows in the copied tiers there.
- Build 0.2-0.4 s when a match loads, cached for the session (H to switch views, rematches).
- New test arg --dump-pitch=<png> saves the whole pitch picture as drawn (for checking; the PNG
  is decoded original data, so keep it out of the repo).
- Test: on vnorm1, vmuddy1 and hnorm1 the track, stand and tunnel are found, the track's colour
  drops from 90%+ to under 25% of its columns (crowd speckle shares the colour), size unchanged.
- 970 checks; all match smokes pass.
- Unverified look choices, for the owner to judge in play: terrace colours ($447 / $011 from the
  stand's own palette), how empty "about 70%" and "about half" look, the trees behind small
  grounds, and the copied stand's tier walls every 49 px (they read as stepped tiers).

## 27 November 2026: text overflowing on two screens (towards "font too large in places")

Screenshots of every menu screen at 1280x800 (main.tscn --screen=<name> --shot=<png>):
- The Teams picker: long names (HEART OF MIDLOTHIAN, F.C. MUNICH RED MUNCHEN, MANCHESTER RED)
  ran over their buttons' bevels: AmigaScreen.label() squeezed a too-wide line to the box's
  width + 2 px. Now to the width - 4 px (2 px clear each side). Only lines wider than their box
  change; any squeezed label elsewhere (e.g. SEMI-PRO, POINTS FOR A WIN) is a little narrower.
- Saved Replays: the hint line didn't wrap, so the page was wider than the window and the hint
  and list ran off the right edge. Now wrapped, in the small note font.
- Checked and fine: title, extras, options, team select, match screen, league menu, league
  table, design league, single match. Tight but as the original: NEW COMPETITION on two lines
  against its button's top (league menu); CANCEL / DONE on the picker.
- Owner: still to say where else the font looks too large (perhaps at another resolution,
  e.g. 1920x1080 or the Steam Deck).
- Likely cause, found at 1920x1080: project.godot lays out for 1280x720 with stretch mode
  canvas_items, so every v2 page grows with the window: 1.5x at 1080p (Choose Teams shows only
  11 teams a list, Options fills the screen), 2x at 1440p, 3x at 4K. The Amiga screens and the
  match are meant to scale (whole-number Amiga scale, match by window height); the v2 pages
  (team select, options, replays, extras, editor) probably aren't.
- Owner chose a "Menu size" option: Options > Display > Menu size, Large (as before) / Medium
  (3/4) / Small (0.6), setting the window's content scale factor on v2's pages only (extras,
  team select, options, replays, asset browser, import, team editor); main.gd puts it back to
  1 for the original's screens and when leaving for a match. Applies at once when changed.
  At 1920x1080 Medium shows 20 teams a list on Choose Teams (11 at Large); Small fits most of
  Options on one screen; notes in the small font get tiny at Small. --menu-size=<size> for
  screenshots without saving it.
- 970 checks; all match smokes pass.

## 27 November 2026 (evening): owner playtest; crowd, change of ends, pitch condition off

Owner: "the stadiums are ok", "the crowds are bad", "they need to be close to the sensible
soccer ones"; home and away supporters in sections, not all in team colours ("neutral colour
tops"), flags; "revert the pitches as the mud and other bits look terrible"; in the second
half his team still attacked the top goal.
- Crowd (scripts/match/v2_crowd.gd, our own drawing in the style of Sensible World of Soccer,
  reference/sensible2 frame 496; nothing of SWOS copied): little fans 7x9 px (hair, skin-toned
  face, shirt with a shaded side) on a 6x6 grid, alternate rows staggered, drawn back to front
  on near-black so each row half hides the one behind. Clipped to the stand area: the
  original's crowd speckle found as before (now with colour bit masks: 0.9 s faster), made
  solid (7x7 density, gaps of up to 24 px filled when no light line crosses), less the light
  gangway and post lines. Home sections: 60% in the home team's colours (main 2/3, second
  1/3), the rest in plain tops (8 neutral colours). An away section on the first stand (70% to
  92% of its length), 70% in the away colours, with empty seats either side. Empty seats are
  stripes in the home colour; attendance from the v2 ground (big 100%, mid 70%, small 50%;
  the ground keeps its stands full when the crowd is on and the crowd leaves seats empty).
  Poses: still, bob, clap, arms up; calm 4 frames (every 8 updates), excited 4 (every 3) after
  a goal with most arms up. Flags (pole and cloth in the team's two colours, waving) on 3% of
  team-coloured fans, 8% after a goal. Built at the first draw, about 0.75 s with a v2 ground
  (0.3 s on the original stadium). Option: Animated crowd (Options > Players and ball). --dump-pitch now
  includes the crowd's first frame (--excited for the goal frames).
- Change of ends (original: session 5 frames 480 / 3360). The simulation keeps the human side
  attacking the top goal; for the second half the view turns the field half a turn about the
  centre spot (456, 696): positions, direction poses (+4 directions via PoseTurn), the radar,
  the score bar's arrows and the player's controls. Not turned (approximations): keeper dives
  and carries, and the second-half walk-out comes from the far side of the picture (the
  tunnel is in the picture). --fixed-ends keeps the first half's view; --shot-second-half
  screenshots the second kick-off.
- Pitch condition (mud, bumps) switched off: matches use the original pitches whatever
  match/pitch_wear says, and the option is gone from Options; --pitch-condition= still turns
  it on for work on it. Grounds stay (owner: stadiums OK).
- To check: the horizontal view doesn't turn the controls (pressing right moves the player in
  the simulation's right, which that view draws downwards), as far as the code shows. Owner to
  say whether it plays oddly.
- 970 checks; all match smokes pass.

Owner feedback on the new crowd (27 Nov, late): "the crowd is bad. there needs to be seats
and people. tops of the stands are green? they should be the roofs of the stadiums".
To do next session:
- Draw proper seats (rows of seats in the stand) with people sitting in them, rather than a
  solid packed mass of fans; empty seats should read as seats.
- The top edge of each stand (the back of the terrace, away from the pitch) currently shows
  green: the grass colour where the decoded stand ends (see the dump, top band above the
  tunnel). Draw a stadium roof there instead (roof edge/shadow across the back of every stand).
- Compare again with SWOS reference/sensible2 frame 00496 (style only, nothing copied).

Next: fix the crowd as above (seats, people, roofs). Then career mode (owner asked, 27 Nov;
plan: a career hub on the league code, see 26 Nov). Still open: "the menu system needs
updating everywhere" (to discuss).

## 28 November 2026: crowd in seats, stadium roofs (owner's list from 27 Nov)

- Crowd (scripts/match/v2_crowd.gd) redrawn as a terrace: rows of seats parallel to the
  touchline on concrete steps (a lighter front edge to each row), a person in most seats, empty
  seats drawn as seats in the home colour (its second colour when the first is too dark to show).
  Everyone is upright on screen, as the players are, facing the pitch, so each stand has its own
  sprites: horizontal view top stand from the front (as SWOS frame 496), bottom stand from
  behind (backs of heads, seat backs in front of them), vertical view's side stands side on
  (the right stand mirrored). Seats every 7 px in rows 8 deep (side on: rows 8 across, a seat
  every 7 down); only whole seats inside the crowd area are drawn. Trousers in four colours.
  Excited: most stand up (raised 1-2 px) with arms up. Sections, plain tops and flags as before.
- Roofs (scripts/match/v2_ground.gd): every v2 ground has a roof along the back of each stand:
  corrugated sheet (lines running back to front), a frame every 96 px, a light fascia along the
  front edge and a 6 px shadow on the stand in front (the crowd darkens its own fans in that
  strip too). Big and middle grounds: 36 px deep over the back of the stand. Small grounds: the
  roof covers everything behind the shallow stand (the banks and trees are gone).
- Grass-coloured specks inside the stands (the back rows of each tier under the gangways, the
  "green tops") are dark concrete, so the seats now run up to the gangways.
- The original ground option (Grounds: Original) has no roof; the crowd is drawn as seats there too.
- Unverified look choices, for the owner to judge in play: roof colours and depth, the small
  grounds' very deep roof (a covered stand; alternatives: a street or car park behind a shallower
  roof), concrete and seat shades, the side-on sprites at this size.
- 970 checks; all match smokes pass.

Owner, after seeing it: "the crowds are better but need improving to look better, the people
look too basic and like a c64 game"; "sound needs improving too, no atmosphere".

## 28 November 2026: career mode, first version (seasons only)

Owner chose: Goal!'s own teams, seasons only (no money or transfers yet), the original's
screen style, league only (no cup yet). Not in the original; all v2 choices below.
- scripts/data/career.gd (Career): a club from one of the six country files (England,
  Scotland, France, Germany, Italy, Spain; not the European clubs or national teams). Each file
  is one league's clubs, so they are split in two by squad strength (sum of the starting XI's
  skills): Division One the stronger half, Division Two the rest (England 14/14, France and
  Spain 10/10, Germany and Italy 9/9, Scotland 6/6). Each division is a League. Divisions of 8+
  play each other twice and swap 2 clubs up/down; smaller (Scotland) 4 times, 1 club.
  First season 1993/94. Saved in user://career.json after every change.
- The club plays its own fixtures; every other fixture gets the league's quick result (its own
  division up to the club's next match, the other division kept at the same stage). SKIP
  gives the club's match a quick result too. Season's end: champions, promoted, relegated, the
  club's finish (CHAMPIONS / PROMOTED / RELEGATED) kept in the career's history.
- Screens (league screens' look): CAREER on the main menu (v2 button in the free top-right
  corner); with a career saved, NEW CAREER / CONTINUE / EXIT (the league menu); choosing a club
  (the team picker, < > through the six countries only); the hub (club, season, division,
  position, the next 7 matches H/A, last result, last season; PLAY / SKIP / TABLE / EXIT; at
  the season's end the final standings and NEXT SEASON); TABLE (the league table, OTHER
  DIVISION / EXIT). Matches go through the original match screen; full time records the score
  in the career (match_view.gd, OriginalAssets.career_match).
- League: team strengths cached for the session (cleared when team edits are saved).
- LeagueMenu / LeagueTable buttons can be replaced (career uses them); the team picker can be
  limited to some files.
- Test: England split 14/14 with Division One stronger, the club's fixture left for it,
  a season resolved, 2 up and 2 down, history, save/load. 971 checks; all match smokes pass.
- Not yet (later steps, to agree): money, transfers, job offers, a cup, the manager's name,
  per-country division names, menus modernised once everything works (owner, 28 Nov).

Next (owner's list, 28 Nov):
1. Crowd: fans look "too basic, like a C64 game": bigger, better-shaded people (more
   colours, shading, varied heights and clothes), better reference of the SWOS crowd needed.
2. Sound: "no atmosphere": a crowd bed (murmur, chants, reactions to chances, goals, fouls).
   Check what the original's samples offer first (asset browser) and what v2 plays now.
3. Owner to play career mode and say what to add next.

## 28 November 2026: session sensible3 (owner played SWOS 2020, about 10 min, 1166 frames)

Reference only (reference/sensible3, gitignored); nothing of SWOS is copied. Window 1456x1119.
- Contents: main menu, options, controls, practice / team training, friendlies (North London White v
  West Ham; two Icelandic clubs), team-choice screens (regions Europe ... Oceania, club and
  national team lists). No career league structure or rules pages were captured.
- Crowd, top stand (frames 1076-1082, near a goal): only three rows of fans in a strip above
  a grey concrete wall, on black; fans packed shoulder to shoulder, about 8 px wide and 10 high
  in the game's pixels (as tall as half a player), nearly all in the home colours (yellow and
  orange here), many with arms up in a V; a grey corrugated roof behind them.
- Side stands (frames 880-960): grey concrete terraces with a few fans along the front edge,
  not a packed crowd.
- So SWOS's crowd is itself simple; what reads well is size (fans big next to the players),
  density and mostly team colours. v2's fans are 7x9 in Goal!'s pixels and spread over deep
  stands with many plain tops, so they read as speckle.

## 28 November 2026: crowd redrawn after sensible3; career rules as data

Owner agreed the recommendations from sensible3 (bigger packed fans, team colours, deep stands
under the roof).
- Fans (v2_crowd.gd): 8x11 (side on 9x11), shoulder to shoulder (seats every 8, rows 8 deep,
  so heads rise over the legs of the row behind), lit from the top left (hair highlight, skin
  shade, shirt highlight and shade). 85% of home fans and 90% of away fans in team colours
  (was 60/70). Where the crowd is thin, the front rows fill first (depth measured across the
  crowd area), so the empty seats are at the back. Big grounds' roofs 52 px deep (was 36).
- Known: the horizontal view's bottom stand (the camera side, only a railing in the original)
  still shows empty seats near its front at part-full grounds.
- Career rules now in res://data/career_rules.json (owner, 28 Nov: data-driven rules): first
  season, points for a win, per country (default over own entries) its divisions (name, teams:
  a number / "half" / "rest", plays) and moves (clubs up and down). Career keeps its division
  names, plays and moves in its save. Promotion and relegation work for any number of
  divisions (test: three divisions 10/9/9, 3 up 3 down at each step). 972 checks; smokes pass.
- Owner's research pastes (28 Nov): OpenSWOS / SWOS career rules (First Division 20, 38
  matches, 3 down; Second Division and Third Division 24, Fourth Division 24; English Cup, League Cup, European
  places). Unverified (chatbot summary); OpenSWOS stays an ideas reference only (ROADMAP item 3).
  Also a suggestion to export SWOS's player/team database to CSV for v2: against ROADMAP item 3
  ("Not copied from SWOS (its database and ratings are its own work)"); the World 2026/27
  database is built from Transfermarkt values and EA Sports FC ratings. Owner to decide; if
  wanted, the project's way would be reading the player's own installed copy at runtime (as
  with the Goal! disks), never storing it in the repo or exports.

## 28 November 2026: crowd atmosphere sound (owner: "no atmosphere")

- scripts/audio/crowd_atmosphere.gd, v2's own (the original's crowd routine isn't traced; its
  effect table has score1, chants, cheers, drums and horn as one-shots, and nearclap is in no
  effect record). From the player's disks: a bed of cheersv2 and nearclap looped quietly on
  three players at different rates (7000 / 6400 / 7700 Hz, so the short loops drift apart);
  it swells (louder, a little higher) as the ball nears a goal, more for the home side's
  chances, loudest after a goal. In play a chant every 16-34 s (chant4/7/10), half of them over
  a drum beat (bongo1/3 in turn, about 4 hits a second). A home goal: the original's roar
  (MatchFlow's requests, as before), the horn, a chant 3 s later. A near miss (corner or goal
  kick after a chance): applause. Applause at kick-offs, half and full time. Paused during
  replays and the line-ups. Home supporters: the fixture's home side (league/career matches).
- Option: the original Options screen's CROWD FX (match/crowd, was unused).
- Rates: 8287 Hz for chants (the original gives chant10 and cheersv2 period 428); the bed's
  rates, volumes and timings are v2 choices, unverified by ear: owner to listen and judge.
- 972 checks; all match smokes pass.

## 28 November 2026: full, finer, livelier crowd; v2 goals and nets

Owner: "the stadiums need to be full up with more supporters, and animated better and less
pixelated"; then a screenshot of a packed pixel-art crowd from another game ("as a test this
style is good") and one of its 3D goal; "we need to make the goal nets better too". Those
pictures are a style reference only; nothing of them is copied.

- Crowd redrawn on the graphics card: shaders/crowd.gdshader draws each stand band into its own
  picture at 3x the game's resolution (v2_crowd.gd SCALE), shown smoothed. Every fan is an
  outlined, three-tone shaded pixel-art figure (head, hair or bobble hat, eyes, shirt, sleeves
  sometimes in the second colour, arms, hands, legs), built from circles and boxes in the
  shader. Packed: staggered rows 7 across and 5 deep (was 8 x 8), so each head comes up
  between the shoulders of the row behind: about 1.8 times as many fans.
- Full: attendance now 1 - (1 - club level) x 0.15 (about 0.94 at the smallest clubs; was
  0.5-1.0). Where seats are empty the back rows empty first.
- Animated all the time from crowd_atmosphere.gd (its logic now runs with CROWD FX off too):
  level (the swell as the ball nears a goal) stands fans up as it passes each one's own
  threshold, and makes some clap; after a goal (joy, per end, fading 3 s after play restarts)
  the scoring end jumps with arms up and mouths open, and the other end sits down, some with
  hands on heads; while the home end sings (5 s per chant) scarves go up and others clap in
  time; flags wave. Off-screen bands aren't redrawn.
- match_view: _draw_crowd() draws the bands' pictures (SubViewports); --dump-pitch no longer
  includes the crowd (it's drawn on the graphics card; use --shot). New screenshot args:
  --look-at=x,y (camera on a field point), and --excited now means "just after a home goal".
- Goals: scripts/match/v2_goal.gd. The original's goals are pixel art in the pitch picture;
  v2 paints grass over them (copied from the nearest unmarked stretch along the goal line, so
  the line carries on) and draws its own in 3D each frame: white posts and crossbar with a
  shaded edge, a fine net of thin lines on the roof, sides and sloping back, foot ropes, and
  the goal's shadow on the grass. When the ball goes in the net bulges where it hit and
  ripples back. Geometry measured from the original pictures: goal lines at 0 and 1391, posts
  97 apart, crossbar 26 px up (vertical view) or 22 up and 7 out (horizontal), net 38 deep
  (0.6 down the screen in the vertical view). Roof depth 28 and the sloping back are v2's.
  Off with the original look.
- Still as the original: the goals are drawn under the players and ball, so a player in front
  of the near goal in the vertical view shows over its crossbar. Sorting the goal's parts in
  with the sprites is a next step if wanted.
- 972 checks; all match smokes pass. Speed not measured on a slow graphics card: two
  stand pictures of up to about 4800 x 600 are redrawn each frame while on screen.

Next: owner to play and judge the crowd (look, packing, animation), goals and net, and the
crowd sound. Then the goal depth sorting if wanted.

## 28 November 2026 (late): nets as cloth, goals in depth, stairs and sellers

- Net (owner: "make the nets move when the ball hits it like a real net would"): v2_goal.gd
  keeps a grid of points on each net's back, roof and sides, pulled to their neighbours and
  their places and damped (tension 900, return 40, damping 5 a second, 120 steps a second:
  v2 choices). The ball pushes the points it touches; arriving, it gives them 0.9 of its speed,
  so the net billows and wobbles back. Only worked out while the ball is in a goal or a net is
  still moving.
- "Sometimes the ball goes through the net": the simulation's ball goes 32 behind the top goal
  line and 24 behind the bottom one (vertical view; 40 both ends horizontal,
  original_ball_boundaries.gd), but the original's pictures draw the top net 23 deep. The drawn
  net is now as deep as the simulation's at each end (swapping with the ends at half time).
- Depth ("players and ball appear on top of the goal"): each goal is drawn in two parts sorted
  in with the players by how far down the field they stand: far goal: back net, then sides,
  roof and frame at the goal line; near goal: frame at the line, then nets behind; horizontal
  view: far post, side and back, then roof, bar, near post and side. The ball (always over the
  players, as the original) goes under a goal part in front of it that it overlaps. Tested with
  the keeper on, off and behind his line (new test arg --test-keeper=x,y with --test-shot):
  the keeper in front of the far goal shows over it; the near goal's keeper shows behind its
  bar, through the net; the ball in the net under the netting, which billows.
- Grass over the original goals: now also where the advertising boards run beside a goal (the
  right-hand goal in the horizontal view wasn't covered).
- Stairs (owner: "stairs in between sections and the odd person walking up and down them with
  refreshments"): a gangway every 112 px along each stand, 6 wide, concrete steps, no seats;
  about half have a seller (white jacket, red cap, a tray of drinks) walking up and down,
  pausing at each end. Side on, the fans overlap the gangways, so they show less.
- 972 checks; all match smokes pass.

- Owner: "the number doesn't need to show below the player": the shirt number under your
  player (match/player_marker) is now off by default (still in Options). "The black line
  showing the active player is fizzy like there are 2 lines": it was drawn at the last
  update's place while the sprite is drawn smoothed between updates, so it lagged behind
  the sprite; now drawn at the sprite's own place.

- Crowd variety (owner: "some of the crowd with hats or caps, and show there are males,
  females, kids, families"; "the odd empty seat"): per seat a man, woman (long hair either
  side of the face, down the back from behind) or child (drawn at 0.72 size, lower in the
  seat); 10% of each four seats together are a family (man, woman, two children), otherwise
  32% women and 5% children. 14% wear a peaked cap (team colour), 8% a bobble hat as before.
  3% of seats are empty even at a full ground. All v2 choices.

Owner's list of 28 Nov, all done 29 Nov (owner to test; 975 checks, all smokes pass):
- Red cards (owner: "the sent-off player didn't walk off, and seemed back on at the kick-off").
  He did walk off ($12eb2: to the touchline at halfway, then off), but the camera stayed on the
  foul, so he was never seen going. And he came back: every set piece and kick-off placed him
  on his cell (match_flow.gd _place), and during a goal the walk back to places brought him on
  (_goal_hold). Now _place leaves a sent-off player off the pitch, the goal walk skips him, and
  (v2) the camera follows him to the touchline (camera_focus). New check "sent-off player walks
  to the touchline, then stays off at corners and kick-offs". The old foul check called
  after_tick during the foul, which the match never does, and that hid the walk. Test argument
  --test-referee=threshold,m1,m2,m3 (e.g. 100,255,0,0 always sends off) with
  --test-restart=foul,0,456,500 shows it in a match.
- Ponytails: one player in 25 (was one in eight), about one a match (decode/looks.gd).
- Half time (owner: "they go round in circles"): each player used to stop on his own point
  beside the tunnel; unable to turn tightly enough to land on it, he orbited it, and players
  from the far side ran out of time on the pitch. Now (match_flow.gd _walk_off_tick) they head
  for the tunnel mouth (left touchline at halfway), walk straight on through it and are gone
  (the view stops drawing them past TUNNEL_IN, x -40). The walk-off is 320 updates (was 230);
  anyone still walking from the far side when the half-time screen comes up is hidden by it
  (player speed is capped at 235, so they can't jog faster).
- Ball into the crowd: v2 option match/ball_stops_at_stand (on; Options, Rules), v2 grounds
  only. Once the ball is out (state OUT, before the restart moves it), a low ball (under 6 px,
  assumed board height) bounces back off the advertising boards with a quarter of its pace; a
  higher one goes over and drops dead at the stand's front wall (sides) or on the grass behind
  the end boards. Measured from screenshots of the v2 stadium ground: side boards 19-26 px
  outside the touchline, stand front about 34 px; end boards 36-42 px behind the goal line,
  grass behind. Not checked against the original's recordings: the original's ball runs on
  over its running track until the restart. Only the ball's look before the restart changes.
  Check: "ball out: low off the boards, high stops in the stand".
- Kits: v2 option match/kit_details (on), scripts/match/v2_kit_details.gd. Number on the back
  (frames facing away), a small badge in the second kit colour on the left chest and a made-up
  sponsor across the front (frames facing the camera), in v2's own 3x5 font at a quarter of a
  sprite pixel (one screen pixel at the usual zoom), standing and running frames, vertical
  view. The torso is found on the sheet (first shoulder-wide row of kit colour under the
  hair). Sponsors are v2's own words (NOVA, ORBIT, KITE ...), one per club by name.
- Policeman and substitutes: v2 option match/touchline_people (on), scripts/match/v2_touchline.gd.
  A policeman down each side (two on the left at a full big ground) walks the length between
  the boards and the stand, stopping now and then, in a dark navy uniform (the player sheet
  recoloured) with a helmet drawn on. Three subs a side jog up and down between the touchline
  and the boards on the tunnel side (home bottom half, away top), stopping to stretch; they go
  in at half and full time. Presentation only, own random numbers; not on the radar. Off in
  test runs unless --touchline.
- Pitch marks (owner's idea): v2 option match/pitch_marks (on), scripts/match/v2_marks.gd. A
  keeper's diving save leaves a few dithered pixels where he lands, a slide (either side) a
  thin trail; kept all match, in ground coordinates (they stay put when the teams change ends
  and are repainted after a view change). Colour: the commonest brown in the muddy pitch
  picture's goalmouth, read at run time (#996666 on the disks tried); FALLBACK only if that
  picture can't be read. Not the old v2_pitch mud (still off).
- Crowd size: v2 option match/crowd_size (Options: Smaller 0.85, As now 1.0, Bigger 1.2,
  Biggest 1.4); seats and fans scale together (v2_crowd.gd fan_scale, shader fan_scale).
  Screenshots: --crowd-size=1.4.
- Chip button (owner: "chip button doesn't work, I can't do high chips"): fixed in the view,
  owner to confirm in a match. The simulation's chip gesture was fine: a new check (run_tests,
  "chip gesture while dribbling chips") dribbles, plays stick one way then the opposite without
  fire, and gets a chip every time. The fault was the button: it played the two-step gesture
  at the moment of the press, and the chip only happens if at that update the ball is within
  20 px, no higher than 10 px and the touch cooldown is over, which a press while dribbling
  rarely hit. Now (match_view.gd CHIP_WAIT) the press waits up to 25 updates (half a second)
  for those, and the gesture's two steps only count on updates the simulation runs. Still
  true: a bouncing ball (above 10 px) can't be chipped, as in the original. The --test-chip
  argument is gone: in the smoke match the ball is nearly always bouncing when the player
  reaches it, so it never proved anything.
  The original's chip is a long, flattish lob (original_shooting.gd chip: vertical speed
  120000): at the top about 31 px high, 27 updates after the kick. Ask the owner whether
  "high chips" means a higher, shorter chip than that; if so, a v2 option toggle.
- Goal shadows (owner, 29 Nov: "a bit harsh, it's only a net ... more the posts causing
  shadows"): v2_goal.gd now shades the net's shadow at 0.08 (was 0.28 over the whole goal) and
  draws the posts' and bar's shadows solid (FRAME_SHADOW, 0.42).
- Owner to judge: crowd, stairs and sellers, nets, goal depth, crowd sound, and all of the above.

## 29 November 2026: substitutions, the human's free-kick wall, the penalty keeper's choice

Owner testing; these from the open list (979 checks, all passing; a full match with every new
option on plays through with no script errors).
- Substitutions (v2, option match/substitutions "on"/"off"; Options, Rules). The original's
  text has no substitution message, only the report's "Subtitutions" row (sic), so its
  substitution was made in a menu that isn't traced. One verified hook: the foul sequence's gate
  (victim team field $66, $1880a): above 0, a serious injury waits ("injury_pending") before the
  restart. v2 passes $66 = substitutes left (assumed meaning) and, after SUB_WAIT (100 updates of
  "X IS INJURED"), brings on the bench player in the injured player's position (else the first
  on the bench), for both sides; then the sequence picks the free kick or penalty as before.
  The human can also make a substitution at any stoppage: U (pad: left-stick click) opens a
  panel, the match waits; stick and fire pick who goes off, then who comes on. Bench: the first
  five squad numbers from 12; at most 3 a side (MatchFlow.SUBS_ALLOWED, BENCH: v2 choices,
  owner to say: early-nineties rules were 2 from 5). The substitute brings his own name, skills
  and pace (as OriginalAssets.sample_from), his own look and shirt number; the report counts
  substitutions. Message "X ON FOR Y" is v2's words. Keepers and sent-off players aren't
  replaced. MatchFlow.on_pitch is who plays in each slot now (the view reads shirts, names and
  looks from it). Checks: "substitutions: ...", "injured player substituted ...".
- The human's free-kick wall ($1d61e, v1's OriginalSetPieces.wall_input; timer 300 from v1's
  $1d404 port, which the original-trace fixtures check): at a computer free kick in range, the
  human's wall of 5 at 144 px can be changed for 6 seconds: stick left/right one player fewer or
  more (0-7, a new push each), up/down nearer to or further from the ball (120-204 px from it,
  repeating while held); no fire shortcut, as the original. v2: the wall moves the way the stick
  is pushed (the original adds depth on N as read from the joystick; how that looked on screen
  is unverified), and a line of help at the top (v2's words). Check "human wall: ...".
- Penalty keeper ($19202, v1's OriginalPenaltyKeeper): when the computer strikes a penalty at
  the human's goal, his keeper waits (up to 25 updates for a push or press) and the stick read
  on the next update picks the save: none or down a low save, up a standing high save, left or
  right a dive (up-ish high, down-ish low); the keeper then makes it through his own save
  routine. A line of help shows while he waits (v2's words). The computer's keeper keeps his
  normal routine (the original's "normal"/"projection" routes there aren't joined). Check
  "penalty keeper: ...".
- New test arguments: --open-subs (the panel at the kick-off, for screenshots),
  --test-referee=threshold,m1,m2,m3 (from earlier today).
- Not done, and why: keeper/computer levels (how the original turns a level into play isn't
  traced; v1 passes a fixed difficulty 25, so anything now would be invented); the original's
  scale switching for corners, free kicks and throw-ins (not seen in the recordings yet);
  computer v computer league matches played out and a cup (owner to agree, as career steps);
  the horizontal view's bottom-stand empty seats (a strip behind a railing; minor, left).

## 29 November 2026 (evening): owner's test fixes, and the list for tomorrow

Fixed tonight (979 checks, 0 failures; not yet retested by the owner):
- Free kick stuck (the taker wouldn't move or kick): a chip gesture under way when play
  stopped froze, because its steps only counted down while play ran, and it held the stick and
  fire for the whole set piece. Now any chip is called off when play stops (MatchView).
- Second-half walk-out from the right, over the stand: the view turns the pitch round for the
  second half, so the tunnel (on the screen's left) is on the world's right. The walk-out,
  walk-off, tunnel check and camera now use the turned-round places (MatchFlow.swap_ends,
  tunnel_right(), _tunnel_side()). Checked by screenshot: the second half lines up on the left.
- Players walking over the stand and crowd when coming out: they were drawn from 300 px out.
  Now they are hidden until they reach the front of the stand (SIDE_STAND), as at the break.
- The bottom keeper diving feet first in the second half: dive frames depend on the side of the
  pitch, so turning the view round showed the top keeper's dive at the bottom. PoseTurn.
  half_turned() now swaps the save frames (directions 1/5, 3/7) when the ends are changed.
  Not yet checked on screen in a second-half dive.
- Goal shadows: now fall the same way as the players' and the ball's (the original's ball
  shadow rule, height/4 right and height/2 up the screen); the net's shadow is faint, the posts'
  and bar's darker.
- Stairs in the crowd: 9 px wide (was 6) and no fan drawn over them.
- Subs warming up by the pitch: removed (the police stay). Option renamed "Police walking
  round the pitch".
- Shirts: the sponsor and the badge on the front removed (owner: silly). The number on the
  back stays (owner: fine). They now show from 2x screen scale (they were missing at 720p) and on
  striped kits (black stripes were taken for hair, so no torso was found).
- New screenshot switches: --shot-at=<update>, --shot-in-second-half.

To do tomorrow:
1. Kick-off: the owner can't turn to face a team-mate to pass. Look at the human kick-off
   (MatchFlow KICK_OFF, the taker's turning while the clock waits).
2. Retest the list above, especially the second-half keeper dive (screenshot a dive after the
   change of ends).
3. Keepers' kits (owner, 29 Nov, with a picture of modern keepers' shirts): black gloves as
   an alternative (the keeper_gloves option exists already), and keeper kits in other colours
   instead of the original's one green: charcoal/black, bright green, pink, red, dark green,
   yellow, pale yellow. Each keeper's colour must not clash with either team's kit (or the other
   keeper's) in that match. Presentation only, behind an option (the original's green stays
   the default unless the owner says otherwise). Look at how keeper.iff is recoloured.
4. Crowd stairs at the wrong angle (owner, 29 Nov, screenshot of the right-hand stand): v2's
   gangways run straight across the stand, but the original's own stand walkways (the light
   diagonal strips in the stand picture) slant. Make v2's stairs follow the same angle as the
   original's walkways, and check they line up with them along the stand.
5. Keeper tipping the ball round the post (owner, 29 Nov, "as a test"): now and then a diving
   save pushes the ball wide of the post for a corner instead of always catching it. A gameplay
   change to the original's saves, so behind an option (owner agreed to try it). First check
   what the original's save does when the catch fails (OriginalKeeperActor._try_catch and the
   save window) so the tip builds on that, then pick how often and when (hard, wide shots).
6. Questions still open for the owner: 2 or 3 substitutions; "high chips" as an option; the cup
   and computer v computer league matches; menus; the SWOS database.
7. Not done, needs tracing or footage: keeper and computer levels; the scale switch at corners,
   free kicks and throw-ins.

## 30 November 2026: kick-off aim, second-half dive check, keepers' kits

981 checks, 0 failures; compile, smoke, full-match, out-of-play, keeper-save and replay stages pass.
- Kick-off (item 1, owner: "can't turn to face a team-mate to pass"). The taker does turn: the
  stick picks one of the original's 8 kicks a side (SR tables A5-$3d98/-$3dc8, v1's 32 traces).
  For the human side: forward and the forward diagonals are long balls (power 350), left and
  right (and down-left/down-right) are short passes nearly square (85 degrees, power 100), and down
  is a short ball forward. No kick goes backwards. At the kick-off the nearest team-mate stands
  to the taker's left (4-4-2, Granite City Red: about 24 px left and 12 px back), so stick left (or
  down-left) passes to him.
  Nobody stands to the right, so a pass that way runs into the taker's path and he usually
  picks it up again.
  The likely fault: the original's aim ($133fa) reads the stick afresh every update and goes
  back to the long ball forward as soon as the stick is let go, and fire held before the taker
  reaches the ball kicks the long ball at once. So turning, letting go and then pressing fire
  always launches it upfield. New v2 option match/kickoff_aim_held (on; Options, Rules): the
  aim stays on the last direction pushed during the kick-off, and fire only counts once the
  taker has had one update to aim. The kicks themselves are unchanged. Owner to confirm this
  was the problem. Check "kick-off: stick let go ...".
- Second-half keeper dive (item 2): screenshotted the bottom keeper's diving save after the change
  of ends (--test-save=100 --test-save-top=30,8,9 --look-at=470,60 --shot-at=113
  --shot-in-second-half). He reaches head first toward the ball, not feet first. He's small
  and partly behind the net, so the owner should still watch for it in a match.
  Test switches: --test-save now waits for the second half when --shot-in-second-half is
  given (model.frame restarts at every kick-off), and --shot-at no longer fires during
  walk-outs, half time or kick-offs.
- Keepers' kits (item 3): v2 option match/keeper_kits (Options, Players and ball): "original"
  (default, the original's one green) or "varied" (--keeper-kits for screenshots).
  scripts/match/v2_keeper_kits.gd: keeper.iff/keeperwb.iff draw the kit in one colour (#004400
  from the disks; black is the outline, hair and boots). Each keeper gets a colour from the
  owner's list: charcoal, bright green, pink, red, dark green, yellow, pale yellow (the colour
  values are v2's choices). Each club has its own starting colour (from a hash of its name); the
  next colour on the list is taken if it clashes with either side's kit as worn or with the
  other keeper. Clash = RGB distance under 0.36, or two strong colours within 30 degrees of hue
  (so pale yellow can't go with a yellow kit). If every colour clashes, the one furthest from the rest.
  Granite City Red v North London Red (yellow second kit): home keeper bright green, away pink. The gloves are kept.
  Only charcoal is offered for the "charcoal/black" request: pure black would lose the outline.
  Owner to say whether "varied" should become the default.

Still to do from the 29 Nov list: 4 (crowd stairs at the walkways' slant), 5 (keeper tipping
round the post, behind an option), 6 (questions for the owner), 7 (needs tracing).

## 1 December 2026: crowd stairs follow the stands' walkways; Mega Drive kits looked at

982 checks, 0 failures; compile, smoke, full-match, out-of-play, keeper-save and replay stages
pass; build/Goal-v2.exe rebuilt.
- Crowd stairs (item 4). Measured on the original pitch pictures (--dump-pitch, light pixels):
  vertical view, the walkways slant 1 row down the screen per 2 px towards the pitch, about 7
  rows thick; right stand one every 160 px, left stand every 192 px and then every 176 past the
  tunnel. Horizontal view, top stand: straight posts every 128 px. v2's stairs were straight,
  every 112, so they lined up with neither view.
  v2_crowd.gd _walkways() now finds each band's walkways from its light lines (_lines(), the
  runs _solid() already left out of the seats): the slope that lines them up best (-1 to 1 in
  1/16ths), then each walkway on its own (no fixed repeat, since the stands aren't regular). A
  flight of stairs runs beside each walkway, on its far side (below it in the vertical view,
  right of the post in the horizontal); which side is v2's choice. Fewer than two walkways:
  straight stairs every 112 as before (the horizontal view's shallow bottom strip). The shader
  takes a list of centres (aisle_centres, up to 48) and the slope; the sellers are drawn
  upright on the slanting flights. Works on the v2 grounds too (they carry the walkways on
  along their slope). Checked by screenshot: both vertical stands and the horizontal top
  stand. Check "crowd stairs: ...".
- Mega Drive kits (owner, 1 Dec: "nice"; reference/megadrive1, England v Germany, reference
  only): shirts shaded in two tones (a light side and a dark side, so the body looks rounded),
  white trim at collar and cuffs, contrasting shorts, dark socks. Next: a v2 option for shaded
  kits on the player's own Amiga sprites (v2 picks its own tones; nothing from that game's
  data), alongside the keepers' kits.

Still to do: 5 (keeper tipping round the post, behind an option), Mega Drive-style kit shading
(option), 6 (questions for the owner), 7 (needs tracing).

## 1 December 2026 (later): keeper tips round the post; shaded kits

984 checks, 0 failures; every stage passes; build/Goal-v2.exe rebuilt.
- Keeper tips (item 5; option match/keeper_tips, Options, Rules; off by default, owner to
  try). The original's catch ($1a02a, OriginalGoalkeeper.catch_ball): caught with chance
  3200 / (100 dx^2 + 3200), dx the ball's distance across from the keeper; failing that, the
  ball's speed is halved and it's knocked back out (skill / 110) or carries on, with a random
  sideways spread and some lift. v2 (OriginalKeeperActor.tip_chance, _tip_shot(), _tip()): a
  diving catch (high or low dive) of a hard shot (4+ px per update) 20+ px from the goal's
  middle becomes a tip a third of the time: the ball goes on towards the goal line at half
  speed and out past the post on its own side (x below 396 or above 516, clear of the frame at
  404-508), so the keeper's touch gives a corner. All values v2's choices. The extra random
  number is only drawn with the option on, so with it off every save is the original's (the
  trace checks still pass). Checked in a match (--test-save=100 --test-save-top=30,8,9
  --keeper-tips=100): with tips off the shot is caught, with tips on "CORNER TO PLAYER 1"; a
  shot already going wide is unchanged. New test switch --keeper-tips=N (%). Check "keeper
  tips: ...".
- Shaded kits (Mega Drive reference; option match/kit_shading, Options, Players and ball; on):
  scripts/match/v2_kit_shade.gd. In each row of a player sheet, a run of 3+ kit pixels (either
  kit colour, from OriginalAssets.mask_sheet, so hair and skin are never touched) gets its
  first pixel lightened (0.22) and its last darkened (0.3): light from the left. Black stripes
  aren't lightened (they showed as grey specks). Screenshot switches --kit-shading,
  --no-kit-shading. The Mega Drive's white collar and cuffs aren't done (at 16 x 24 a white row
  reads as the shoulders); owner to say if wanted. Check "kit shading: ...".

Still to do: 6 (questions for the owner), 7 (needs tracing: keeper and computer levels, the
scale switch at corners, free kicks and throw-ins).
- Owner, 1 Dec: substitutions stay at 3 a side (as now). Still to ask: high chips as an
  option; computer v computer league matches played out, and a cup; a SWOS database importer.
- Chip checked against the original's code (owner, 1 Dec, before deciding on "high chips").
  SR $14a52: ball speed 400 x the direction vector (#$190), vertical speed 120000 (#$1d4c0),
  player +$174 = 10, sample $1b; the port's OriginalShooting.chip and kick_ball match. The
  human chip's callers ($1ad7c, $1cf02) start 25 updates of aftertouch (-$185a = $19) before
  it, as the shot's caller does ($1afba); the computer's chip ($1bbb0) doesn't. v2's kick_ball
  already starts aftertouch for chips, so that matches too. Worked out from the original's
  gravity ($d84) and air resistance: no stick, the chip peaks at about 27 px after 31 updates;
  stick pulled back for the whole aftertouch, about 78 px after 55 updates; pushed forward,
  about 9 px. So the original already has high chips: pull back after chipping. Distances
  depend on the direction vector table, not worked out here.

## 1 December 2026 (evening): item 7 traced: computer and keeper levels, the set-piece zoom

985 checks, 0 failures; every stage passes; build/Goal-v2.exe rebuilt. All from the SR
listing (extracted/analysis/sr-annotated.lst), options.men and text.eng (read in place).
- The Options rows: options.men has a 42-byte record per button: x, y, width, height, then the
  id; id / 10 - 1 is the option word (A5-$4c64 + 2 x that) and id mod 10 the value, left to
  right ($bc74). Rows by y: KEEPER LEVEL 61 (ids 40-42, A5-$4c5e), COMPUTER LEVEL 73 (110-112,
  A5-$4c50), SINGLE MATCH 85 (50-52, A5-$4c5c), REPLAYS 97 (60s, A5-$4c5a), SCALE 121 (80-82,
  A5-$4c56), SCANNER 133 (90-92, A5-$4c54). So the words' order in memory isn't the screen's.
  text.eng: Keeper Level Hard, Medium, Easy (value 0 is Hard, the leftmost); Scale Auto, Zoomed
  In, Zoomed Out; Scanner Auto, Fixed, Off.
- COMPUTER LEVEL: single match start ($df5a) difficulty A5-$2db6 = level x 25: Hard 0, Medium
  25, Easy 50. Higher is easier: the computer waits difficulty / 2 updates before passing or
  shooting (original_ai_wait), chases less ($1ab7e gate) and wins fewer volleys. The captures'
  25 is Medium.
- KEEPER LEVEL: $c32e keeper bias A5-$2db4 = -(level - 1) x 15: Hard +15, Medium 0, Easy -15;
  added to the time since the kick in the keeper's misjudgement of hard shots ($19ffc, both
  keepers): error x (200 - skill - 4 x clamp(time + bias, 0, 25)). Hard keepers misjudge less.
- League (not wired yet): $e692 takes speed words, difficulty and keeper bias from a table at
  A5-$4bd0 by the league's computer level, NOVICE..ACE: difficulty 100/75/50/25/0, bias
  -25/-17/-10/-5/0, speeds 250/150, 260/200, 280/230, 300/270, 320/320. Single match team
  speed NOVICE..ACE (A5-$4be4): 150, 200, 250, 300, 320 (with 40, 30, 20, 10, 0).
- v2: GoalSimulation.set_levels(computer, keeper) from Settings match/computer_level and
  keeper_level (the Options screen; Medium by default, so no change unless set): the computer
  team's difficulty and both keepers' keeper_clock_bias. Check "levels: ...".
- SCALE Auto ($14f82 sets the auto flag A5-$4a6): each set piece's match routine saves the
  scale and zooms out, putting it back when it ends: corners ($17812/$1792c), goal kicks
  ($184b0/$18516), throw-ins ($1c8cc/$1ca5a), free kicks ($1d542, $1d750/$1d7d8), penalties
  ($1df3c/$1e03c). The keeper-catch routine ($182f0) only when the keeper's +$166 is above 0
  (catches seen in the footage don't zoom out). v2's auto zoom now covers corners, throw-ins
  and free kicks too (match_view.gd auto_zoom_wanted). Checked by screenshot at a corner.
- SCANNER (found on the way): Off hides it ($151d0 -> $111ba); Auto (A5-$4a2 = 1) moves the
  radar to one of six screen places away from the ball at corners and throw-ins ($1112c: ball
  y against 360 and 1032, x against 456) and back afterwards ($11100); Fixed leaves it. Not in
  v2 yet.

Still to do: the league's levels and the single-match team speeds (tables above); SCANNER
Auto; questions for the owner (computer v computer league matches and a cup; SWOS database).

## 1 December 2026 (night): league team speeds; SCANNER Auto

- League speeds (traced, $f2a2-$f348): the original's league match gives every team the speed
  for the league's computer level, then each human team the speed for its human level (both
  NOVICE..ACE, the Single Match speed table A5-$4c70: 150/200/250/300/320, which v2 already
  reads as MatchFlow.speeds()); difficulty = the league's own copy of the Options computer level
  (A5-$4abc) x 25. Player top speed ($bbf2): clamp((pace + 160) x team speed / 320, 120, 360),
  as TeamFile.max_speed. v2 (main.gd _play_league_match): side 0 at the human level, the other
  side at the computer level (or human level if it's a human team too); difficulty from Options
  as in a single match. Correction to the notes above: the A5-$4bd0 table ($e642) isn't the
  league's; what uses it isn't known. Career matches: both sides at 250, as before (a match
  played before no longer carries its speeds over).
- SCANNER Auto (match_view.gd _radar_at): at corners and throw-ins the radar moves away from the
  ball (six places, rule and positions from $1112c and $10f80) and goes back when play
  restarts. Checked by screenshot at a corner (the ball top right, the radar bottom left).

## 1 December 2026 (late): SINGLE MATCH (extra time, penalties) and REPLAYS

987 checks, 0 failures; new run_tests.ps1 stage "shoot-out: played to full time".
- SINGLE MATCH (Options, ids 50-52, A5-$4c5c: NORMAL / EXTRA TIME / PENALTIES; text.eng words
  49-52): $deee sets bit 0 (and 1) of the match flags A5-$2f10. At full time with the scores
  level and bit 0 ($1533e): extra time, two periods of a third of the half's length
  (-$2f0e / 3), ends changed and the kick-off passed over before each ($15386, -$2ef6). Still
  level after them with bit 1 ($154a8): the shoot-out ($1e13a): A5-$4d0 = 1, five each
  (A5-$2b6), round A5-$2ac from 1, the first team then the second; takers each team's next
  slot 1-10 in turn (the keeper never; $1e10a), skipping anyone off; "PENALTY n" + team ($bc);
  goals on the match score; over ($1e22e) when the gap >= max(5 - round, 0) + 2 after the first
  team's kick, + 1 after the second's (sudden death from round 5). A quit gives 0-5 ($15560).
- v2 (MatchFlow.extra, halves 3 and 4, _begin_shootout/_shootout_tick, shootout_decided):
  breaks before extra time and the shoot-out are short (150 updates, no walk-off or screen;
  the original's $1054c screen isn't traced), messages "EXTRA TIME" and "PENALTIES" are v2's;
  each kick is v2's penalty set piece (the human keeper's $19202 choice included), over when the
  ball is in the net or out, the keeper holds it or 150 updates pass; each team shoots at the
  goal it attacks (the original's end isn't traced); shoot-out goals aren't listed as scorers
  and missed kicks give no restart. Single matches only. The clock shows 90-105 and 105-120.
  Test switches: --extra=1|2, --test-shootout.
- REPLAYS: Off already stopped goal replays. Auto+Save: after a goal the original asks for the
  replay with key $0d instead of Auto's $72 ($190cc -> $106d2 -> A5-$19d0); what $0d does isn't
  traced. v2 saves each goal's replay (ReplayStore, as F-key saving) and shows it.

Still open: questions for the owner (computer v computer league matches and a cup; SWOS
database). Everything else on the 29 Nov list is done or traced.
- Owner, 1 Dec: yes to computer v computer league matches played out (not quick_result) and a
  cup; yes to another database source, e.g. github.com/oritzio/football-database. Looked at
  (1 Dec): clubs only for the 2026/27 season (team_id, team_name, team_abbreviation,
  team_stadium; one JSON file per league, 27 leagues incl. five US non-football ones); no
  players, positions, skills or kits; no licence stated, source not given. So it can give
  club names and stadiums but not squads.
- Played out: the match engine without drawing runs a whole match in about 1.8 s (6000
  updates), so a 20-club matchday is about 15-20 s. But side 0 is the human side throughout
  (simulation.gd players/kick_ball, about 50 human branches in match_flow.gd set pieces).
- Owner's choices (1 Dec): computer v computer done properly (side 0 can run the original's
  computer team code, as the original's C v C); database: clubs from a source, v2 makes the
  squads. The owner then gave their own starter dataset,
  Downloads\Goal_English_Football_2026-27.zip (read in the session scratchpad; not copied into
  the repo): Teams.csv (team_id, team_name, country, division, tier, season: 116 English
  clubs, First Division 20, Second Division, Third Division, Fourth Division and Non-League Premier 24 each),
  League_Rules.csv (per division: clubs, matches, points, automatic promotion, play-off places
  and winners, relegation places, tie-break notes), Cup_Rules.csv and Cup_Rounds.csv (English Cup,
  English League Cup, English League Trophy, English Trophy, English Super Cup: rounds, entry tiers, legs, how draws are
  settled), README (sources footballpyramids.com and thefa.com; cup rules marked as starter
  assumptions to verify; no players, stadiums or ratings).

## Plan (1 Dec): computer v computer, then the 2026/27 pack, then cups

A. Computer v computer (both sides the original's computer team code).
   1. Simulation: a side-0 computer mode. A second OutfieldTeam (side 0) moves side 0's
      players instead of the human path (kick_ball, dribble, teammates); the home keeper's
      routine as the computer's. Check against the original's C v C ($1be92 player selection
      only for J sides) before changing anything shared.
   2. MatchFlow: every "team == 0 waits for the human" branch (kick-off, throw-in aim, corner,
      free kick, penalty, goal kick, keeper's penalty choice) takes the computer's route when
      side 0 is a computer side. A test: C v C plays a full match with no input.
   3. Single match J/C switches used: C v C can be watched (a demo), J v C as now.
   4. Headless fixture runner: plays a C v C match without drawing (about 1.8 s), in a
      thread so the table screen stays live; deterministic from a seed per fixture.
   5. League and career: unplayed fixtures are played out instead of quick_result (option,
      quick results kept for speed: "Results: played out / quick").
B. Football pack import (the owner's dataset; runtime, like GameData).
   1. Import screen: pick a zip or folder; read Teams.csv and League_Rules.csv into user://.
   2. Generated squads: per club a deterministic squad (16 players: names from v2 name lists,
      positions for 4-4-2, skills scaled by tier, pace), kits (colours from a hash, no clash
      with near rivals), written as v2 team data the match can use (TeamFile-compatible).
   3. Career in the pack: five divisions with its rules (automatic promotion, play-offs,
      relegation; Non-League Premier needs a tier-6 feeder: v2 generated clubs).
C. Cups (from Cup_Rules/Cup_Rounds): knockout rounds, entry by tier, one or two legs, extra time
   and penalties (now in the match). English Cup and English League Cup first; the Trophy's groups later.
   Goal!'s own teams get a v2 cup too (all clubs of the file, single matches, penalties).

## 1 December 2026 (late): goal net from behind; career plan written

- Goal net (owner: "when the ball goes behind the goal and hits the net the net moves
  unrealistically"): v2_goal.gd took any ball behind the line and level with the mouth as one in
  the goal, so a ball round the back pushed the back of the net out to it and billowed it away.
  Now the net remembers whether the ball came in through the mouth (crossing the line between
  the posts, under the bar); a ball that didn't presses the net in where it touches (back from
  behind, sides from outside the posts, roof from above), with none of its speed (_press()).
  Check "goal net: ...". 988 checks, 0 failures; build rebuilt.
- docs/CAREER_2026_PLAN.md: review of the owner's 2026/27 dataset against the governing bodies,
  the extra clubs needed, and the implementation plan (sections A-E), with decisions for the
  owner (section 6). The brief's data folder C:\goal!-port\data\football\2026-27\ doesn't exist;
  the zip's five files were reviewed instead. Also OpenFootballBase-Data (owner's link): real
  First Division and Second Division squads (names, shirt numbers, positions), club colours and
  stadiums; Parquet; data CC BY-SA 4.0. Waiting for the owner's decisions before code changes.
- OpenSWOS World 2026-27 (owner, 1 Dec, Downloads\OpenSWOS-World-2627 (2).zip, read in the
  scratchpad only): England = 92 clubs, First Division to Fourth Division, real 16-player squads with
  names, numbers, positions, seven SWOS ratings 0-15, kits, coaches; no Non-League Premier; no
  licence stated (the SWOS 96/97 Mod team's work). Added to docs/CAREER_2026_PLAN.md as the
  proposed squad source for the EFL clubs, as the owner's own runtime import (reverses the
  roadmap's "OpenSWOS only a format reference": owner to confirm, decision 8).
- Owner, 1 Dec: "that last zip can be used": OpenSWOS World 2026-27 is the squad source for the
  92 EFL clubs, as the owner's runtime import (never in the repo or a release). ROADMAP item 3
  and the plan's decision 8 updated. Decisions 1-7 still open.
- Owner, 1 Dec: build with the plan's proposals for decisions 1-7 (settings, changeable).

## 1 December 2026 (night): career 2026/27, steps C and D (rules and engine, quick results)

993 checks, 0 failures. New, separate from the original game and the old career (career.gd):
- data/career26_rules.json: v2's rules beyond the pack's CSVs, each with a status (verified /
  reported / assumed): tie-break orders, play-off stages (Second Division eliminators 5v8 and 6v7
  at the higher-placed club, then 3rd/4th join; Third Division/Two two-legged semis; Non-League Premier
  quarter-finals 4-7, semis with 2nd/3rd), the feeder (48 placeholder clubs, 4 up), cup entry by
  round (FA from Qualifying 4 with 40 feeder clubs; EFL Round 1 tiers 2-4, Round 2 First Division
  non-European, Round 3 European), how each round is settled, seven European places, calendar.
- scripts/career26/c26_pack.gd (C26Pack): reads the owner's zip or folder at runtime (CSV with
  quotes), checks columns, ids and club counts per division, keeps it in
  user://packs/<id>/pack.json.
- c26_table.gd (C26Table): tables with any tie-break order; head-to-head among the clubs still
  level.
- c26_season.gd (C26Season): one season as days: English Super Cup, 46 league days (the Premier
  League's 38 rounds spread over them), cup rounds, then play-offs a stage a day. Cup round sizes
  worked back from the final, with a preliminary round or byes when the numbers don't fit (FA:
  Q4 64, R1 80, R2 40, R3 64 ... as the real one; EFL: byes for 2 this season). Play-off stages
  paired best v worst by league position (so the lower eliminator winner meets 3rd). The
  player's match waits (pending()); every other gets a quick result, with extra time and
  shoot-outs as each round's rule says.
- c26_career.gd (C26Career): setup from a pack; strength by tier until squads come (B);
  rollover (promotion, relegation, play-off winners; the Non-League Premier's relegated swap
  with four placeholders); European places and the English Super Cup from the season; history;
  save/load in user://career26/<slot>.json (versioned).
- On the owner's real pack (scratch probe, not in the repo): a whole season in about 30 ms,
  sizes kept 20/24/24/24/24 over two rollovers, save and load fine.
- Tests (made-up clubs): CSV, pack checks, tie-breaks, round robin, a season with play-off and
  cup brackets, two rollovers, save/load.

Next: B (OpenSWOS squads for the 92 EFL clubs, made-up for the Non-League Premier and placeholders;
strength from squads), E (screens), then A (computer v computer) and played-out results.

## 1 December 2026 (night): "skip national leagues"; step B, squads from OpenSWOS

994 checks, 0 failures.
- Owner: "skip national leagues". The Non-League Premier isn't played: career26_rules.json feeder
  {divisions: ["Non-League Premier"], placeholders: 0}. Its 24 clubs are a pool below Fourth Division
  (Fourth Division's two relegated join it, two come up at random) and still enter the English Cup, which
  now starts at Round 1: 48 Third Division/Two + 24 pool = 72 for 80 places, so the top 8 entered
  get byes (Round 1: 32 ties). No placeholder clubs any more.
- scripts/career26/c26_squads.gd (C26Squads): reads teams/ENGLAND.json from the owner's
  OpenSWOS World 2026-27 zip or folder; matches its 92 clubs within each division by name words
  (four nicknames in NAMES: MANCHESTER RED, QPR, WOLVES, SHEFF WED; all 92 matched on the real files);
  converts to Goal! teams: SWOS positions to G/D/M/F, the first eleven into 4-4-2 roles (role 2
  left back, 3 right back, 4-5 centre backs, 6-7 central, 8 right, 9 attacking midfield, 10 left
  forward, 11 right forward, from the original tactics' places), Goal! shirt = slot, real number
  kept; skills scaled onto english.tms's ranges with a square-root lift (SWOS ratings are mostly
  low), pace straight from speed, stamina/resilience from price, keepers' keeping from price;
  kits: SWOS shirt types 0 plain, 1 sleeves, 2 stripes, 3 hoops and colours (worked out from
  known clubs) to the nearest original kit colour. Kept in user://packs/<id>/squads.json.
- Strength for quick results from the squads, spread onto the tier scale
  (100 x (s / 108) ^ 3.8; medians about 100/82/71/65). Real runs: North London Red 109, Manchester Blue 106,
  Lancashire Claret 85, North Wales Red 85, North London Amber 68. The First Division is still too even in quick results:
  to tune, or left for played-out matches (A).
- Tests on a made-up club: roles, full-backs on their sides, skills in range, kits, name table.

Next: E (screens: import the pack and squads, start a career, match day, tables, play-offs, cup
draws, history, save/load) with the player's match played in the real match using the squad.

## 2 December 2026: career 2026/27, step E (screens) and the player's matches in the real match

- CAREER on the main menu now always opens the career menu: NEW CAREER, CONTINUE (Goal!'s own
  teams, as before) and 2026/27 SEASON.
- 2026/27 SEASON (main.gd `_c26_*`, scripts/ui/amiga/c26_list.gd): one screen class in the
  league table's style (title, text rows or a table, scroll bar, footer, one or two rows of
  buttons), used for:
  - the menu: what's imported (pack, squads, saved career), PACK and SQUADS (a file dialog for
    your zips, read at runtime into user://packs, as before), NEW, CONTINUE;
  - club choice, division by division;
  - the hub: season and day, the club's place, today's match, the next six, the last result;
    PLAY MATCH / QUICK RESULT when the club plays today, CONTINUE (days without a match for the
    club go by), NEXT SEASON at the end; TABLES, CUPS, RESULTS, HISTORY, EXIT;
  - tables (position box green for promotion, gold play-offs, red relegation; v2 colours);
  - cups and play-offs (OTHER cycles English Super Cup, English Cup, English League Cup, each division's
    play-offs), opened at the latest round drawn;
  - results by day (PREVIOUS DAY / NEXT DAY); history (champions, up, down, cup winners, your club).
  The career saves after every change (one slot, user://career26/slot1.json). Several slots: not yet.
- Text views come from scripts/career26/c26_view.gd (C26View), kept apart from the screens for tests.
- PLAY MATCH: the real match with the imported squads (C26Squads.team_for; the club is side 0,
  default speeds). Clubs with no squad (the Non-League Premier pool in the English Cup) play as a copy
  of one of english.tms's teams under their own name (v2 stand-in until made-up squads, plan B3).
  At full time match_view records the result the right way round, plays the rest of the day and
  saves (C26Career.record_played). Leaving before full time leaves the match to play.
- Cup and play-off rules in the match (v2 only, MatchFlow; the original and single matches are
  unchanged): `carried` is the goals each side brings from a tie's first leg, so extra time and
  penalties come when the aggregate is level; `extra = 3` is penalties straight after 90 minutes
  (English League Cup early rounds, English Super Cup). The shoot-out's goals are taken out of the score
  before recording.
- Known gaps: a replay saved from a 2026/27 match names teams that aren't in a team file (it
  plays back with the default teams); the file dialog takes zips only (folders work from
  tools/career26_try.ps1).
- Tests: 998 checks, 0 failures; match smoke, shoot-out and full-match runs pass. New: career26 play (match recorded the right way round, a day's results, a second leg's
  carried goals, penalties-only), views (competitions, cup and play-off rows, history, next
  matches in order), the stand-in team.

Next: screenshots of each screen and a played career match checked by the owner; then A (computer
v computer) so other matches can be played out.

## 2 December 2026 (later): the 2026/27 zips baked into the owner's builds

- Owner, 2 Dec: "bake into my build" (reverses "kept out of releases" for his own builds).
  Put the zips in game/data/football/ (git-ignored: never committed); export_presets.cfg's
  include_filter adds data/football/*.zip, so the exported .exe carries them. On the first visit
  to the 2026/27 menu, C26Bundled (scripts/career26/c26_bundled.gd) imports them as PACK and
  SQUADS would; again only when a zip changes (user://packs/bundled.json). Which zip is which comes
  from its contents.
- Copied there now: Goal_English_Football_2026-27.zip and OpenSWOS-World-2627.zip (from Downloads).
  Checked: from the project both import (116 clubs, 92 squads), a second visit does nothing; the
  rebuilt build/Goal-v2.exe contains both zips. Not yet checked by running the exported build.
- Caution: any build given to someone else now includes the OpenSWOS squads (no licence stated)
  and the pack. To make a clean build, move the zips out of game/data/football first.

## 2 December 2026 (later): modern menus, first screens

Owner, 2 Dec: "modernise all the menus"; chose "new look, original kept": a new high-resolution
style as the default, the original Amiga screens kept as an option.
- Settings display/menu_style: "modern" (default) or "original". F10 extras > Options > Display >
  Menu style. (Not yet on the original-style OPTIONS screen.)
- scripts/ui/modern/modern_style.gd (ModernStyle): drawn at the window's resolution in units of
  height/720, so it is sharp at any size: dark green page with faint mown stripes and the
  halfway line, flat rounded cards, the original's menu orange as the accent, Godot's built-in
  font, the normal mouse cursor (the football pointer is the original style's).
- Done in the modern style:
  - main menu (modern_main_menu.gd): the Goal! logo from your disk, the original's choices in
    its own words (text.eng) in two columns, plus EXTRAS;
  - every 2026/27 screen (modern_list.gd, the same use as c26_list.gd, so main.gd picks one by
    the setting): menu, club choice, hub, tables (a coloured bar for up / play-offs / down),
    cups, results, history. Rows in title case with abbreviations (FA, EFL, AET, AFC) kept.
  Keys and pad: up/down and left/right move a highlight, fire chooses, Escape goes back.
- Screenshots checked at 1600x900 (main menu, 2026/27 menu, hub, table, cups).
- Owner, 2 Dec: "i mean the whole game menu system". Every other screen now has the modern
  look too:
  - the original-style screens (single match, team picker, OPTIONS, the League screens, the
    Goal! career, the pre-match and half-time screen, match report, squad, team sheet): a
    modern skin in AmigaScreen. Their layouts stay; their boxes go through fill_rect() (was
    draw_rect), which maps the original colours onto the modern palette (blue panels dark,
    green headings and buttons, grey rows, magenta value fields gold, kit colours kept),
    rounds the corners and leaves out the 1-3 pixel bevel lines; label() draws sharp text at
    the window's resolution (the original font's arrow glyphs # $ % & drawn as triangles);
    panel() and button() are flat rounded boxes; the modern page behind; the normal cursor
    (the football pointer still shows when keys or pad move it);
  - v2's own pages (extras, team select, options, replays, browser, import, team editor):
    V2Theme builds flat rounded boxes and Godot's font in the modern style (rebuilt when the
    style changes); main.gd draws the modern page behind them.
  The original style (Menu style ORIGINAL) draws exactly as before.
- Screenshots checked at 1600x900: single match, OPTIONS, design league, pre-match, squad,
  team select, v2 options.
- Still to do for a fuller modern look: the original-style screens keep their 4:3 layouts (a
  proper widescreen redesign screen by screen, as the main menu and 2026/27 screens have); the
  Menu style setting is on v2's Options page only.

## 2 December 2026 (later): 2026/27 and European teams in every team list

- Owner: "include them" (the 2026/27 teams in Single Match and the League), then "i need to get
  all the european teams and players too".
- scripts/career26/c26_teams.gd (C26Teams): virtual team files Teams reads like the disk's .tms
  (Teams.original, Teams.all_files), so Single Match, the League, the team editor (edits keyed
  "file:name" as usual) and replays all have them:
  - England: First Division, Second Division, Third Division, Fourth Division 2026/27 (pack + squads; the
    Non-League Premier has no squads);
  - Europe: every European country's divisions from the OpenSWOS zip (teams/<COUNTRY>.json, its
    "league" field: 0 top division ...), and Europe's national teams (teams/EUROPE.json),
    imported with the squads into user://packs/world2627.json (import_world). *_POOL files and
    other continents left out.
  On the real zip: 1,270 teams in 83 lists. A list holds at most 33 (the original-style
  picker's 3 x 11 slots): longer ones split ("European Nations (1/2)").
- Names: player names over 15 characters as the original writes them ("T.BOUSTEIS");
  OpenSWOS's capitals in title case with abbreviations kept (AC Milano Red, PSV, Aisbur UK).
- C26Bundled imports at game start now (not only on the 2026/27 menu), and again when its
  FORMAT changes (now "2"), so existing installs get Europe and the new names.
- Open: the attributes passing, stamina and keeping aren't used by the match (see below).

## 2 December 2026 (later): player attributes, traced from the original

Owner: "do the players attributes actually affect the players on the pitch, they should do".
The team loader (SR $bbc2) puts each skill byte, halved, in the player's record: pace $17c (top
speed, the formula), stamina $182, resilience $18a, aggression $184, passing $186, shooting
$180, tackling $188, keeping $18c. Every read of them in the code (SR listing; callers checked
in v1's chip-wet RAM capture):
- Stamina: tiring, $17e1e-$17e8a. A cursor goes round the 22 players, one per update, cycle
  half length / 120 ($15108), so 120 steps a player a half; a player still at 150+ loses current
  speed x (100 - stamina) x 4 / 65536 of top speed; nothing restores it. v1 had ported the
  arithmetic (OriginalFatigue) but nothing called it. Now MatchFlow._fatigue_step, with the
  match clock (unverified: the original's loop may also run while the clock is stopped);
  substitutes come on fresh.
- Keeping: the keeper's crossing error ($19fd0) and the save roll ($1a02a: random % 110 <
  keeping). Ported in original_goalkeeper.gd, but both keepers had the captured Granite City Red
  keeper's 90 and top speed 245. Now each keeper has his own team's keeping and pace
  (GoalSimulation.keeper_attributes; a keeper coming on brings his own).
- Passing: in a match, nothing. Its routine ($13e86, a pass error from four random draws over
  (100 - passing) x 128 + 1) is in both SR and SPS but nothing calls it (no branch, no jump-table
  entry, no address taken). Passing counts only in the next item.
- All of them: the original's computer v computer result ($10460, called by the league at
  $f25a): teams loaded at speed 200; rating = sum over the ten outfield of ((pace x stamina) x
  passing / 10000) x shooting x tackling / 2000 (16-bit 68000 arithmetic); (half / 50) + 1
  chances, each an attack 1 in 10; who attacks by random % rating; a goal when random % 110 >
  the other keeper's keeping; every draw steps the generator 20 times ($21ce4). Now
  OriginalQuickResult, used by the Goal! League's quick results (replacing v2's guess). With the
  real squads at 2*3: North London Red v West London Blue 56/24/20 % (win/draw/loss), North London Red v North London Amber 87/11/3,
  Madrid White v Aisbur UK 97/3/1; goals grow with the match length, as the original's would.
- Already used before: pace (top speed), shooting (shots), aggression and tackling (challenges,
  fouls), resilience (injuries).
- Not changed yet: the 2026/27 career's quick results still use v2's strength formula (could
  move to OriginalQuickResult; slower, about 1 s a season).
- Tests: 1002 checks, 0 failures (rating arithmetic, same seed same result, tiring by stamina,
  keepers' own keeping).

## 2 December 2026 (later): transfer market and squad in the 2026/27 career

Owner: "is there a transfer market in career mode?" ... "yes do the other bits". Not in the
original: all v2 (scripts/career26/c26_market.gd, C26Market; rules in its header):
- values from the OpenSWOS price index (25,000 x 1.2 ^ index; Mouland about £158m, Conini
  £44m), kept with each converted player now (C26Bundled FORMAT 3 imports again);
- windows: days 0-3 and 22-26; budget a fifth of the squad's value at the start (North London White
  £46.3m), prize money at each season's end by division and place (shown in the history);
- TRANSFERS: one division at a time, a position filter, dearest first; asking price value x 1.5
  for a first-eleven player, x 1.1 otherwise; squads 16-30; the seller's eleven is refilled
  from its bench;
- SQUAD: first eleven and the rest; choose two to swap shirts and places; SELL sells the one
  chosen (90% of value, to the division's club with the lowest squad value that has room);
- the career keeps changed squads (C26Career.squads over the pack's), the budget and every
  transfer in its save; old saves get the starting budget; the match plays the career's
  squads (line-ups included), quick-result strength follows the squads.
- Not yet: computer clubs buying and selling among themselves; wages; loans; contracts.
- Tests: 1004 checks, 0 failures. Screens checked on the owner's career (save backed up and
  restored). build/Goal-v2.exe rebuilt.

## Next (for 3 December)

- the owner to try: the modern menus, the 2026/27 career (squad, transfers, a played match), the
  2026/27 and European teams in Single Match and the League (build/Goal-v2.exe is current).
- 2026/27 quick results with the original's formula (OriginalQuickResult) instead of v2's.
- Computer clubs buying and selling among themselves; wages, loans, contracts if wanted.
- Step A of the career plan: computer v computer played out.
- Widescreen layouts for the original-style screens; Menu style on the original OPTIONS screen.
- the owner, 2 Dec: "a single match needs to be updated and use the 2026/27 teams, as does when
  creating a league". Today the 2026/27 and European lists are already in both team pickers,
  but only after the eight disk files (reached with < > in the blue bar, 83 more lists), and
  the screens keep the original's 4:3 layout. To do: a modern Single Match and Design League
  (team choice) screen that puts the 2026/27 teams first and is quick to browse (country and
  division lists, search by name), with the disk's teams still there.
- Nothing from 2 December is committed yet.

## 5 December 2026: 2026/27 teams only, new menus, menus and saves checked

Owner, 5 Dec: "allow all 2026/27 teams in friendly and custom leagues and forget the old teams.
check all menues work and carry on with list. Make the menus look even better. check you can
save replays, leagues, career, cups."

Team lists
- Teams.match_files(): Single Match, the League, Edit Teams / Play match (extras) list only the
  2026/27 teams (England's four divisions, Europe's leagues, the national teams; 1,270 teams).
  The disk's 1992 teams come back with a new option, Disk teams (Settings teams/disk_teams,
  default off; on the modern OPTIONS screen and v2's Options page), and are the only lists
  before anything is imported. Teams.DISK_FILES is now the one list of the disk's files.
- The Goal! career (CAREER > New Goal! career) still uses the disk's leagues: it is built on them.
- A Single Match side from a list no longer offered becomes North London Red (home) or West London Blue (away)
  from the 2026/27 First Division (Teams.usable_spec), and is saved like that.

New modern screens (Menu style MODERN; ORIGINAL still shows the original's screens)
- Team picker (modern_team_picker.gd): countries down the left (England, Spain, Germany, Italy,
  France, then A-Z, then the national teams; TeamCatalogue), the country's divisions as tabs,
  the teams as cards with the kit (the disk's kit icons in the team's colours) and a rating;
  typing searches every team (Backspace, Escape clears); League mode marks CPU, then YOU.
  The rating is v2's own figure (the starting eleven's skills, 0-100), not the original's.
- Single Match: the two teams as large cards (kits, competition, rating), speeds, the match
  length and pitch from Options, PLAY.
- Design League: the name and the five settings as rows with < >, matches per team, CHOOSE TEAMS.
- League and Career menus (modern_menu.gd): cards saying what each choice opens (the league in
  progress and how far it has got, the saved league, the careers' clubs and seasons); choices
  with nothing behind them are greyed out.
- League table and the Goal! career's tables: the modern table (human teams or the club
  tinted), the next match and last result; SAVE says it saved. An empty league no longer says
  LEAGUE COMPLETED.
- OPTIONS from the main menu (modern_options.gd): the original screen's rows (its own words and
  settings) as pills in two columns, plus Menu style and Disk teams; MORE OPTIONS opens v2's
  page and comes back. Choosing Menu style ORIGINAL switches at once.
- Extras (F10), Action Replays (date, time and teams; choose then WATCH or DELETE) and the
  2026/27 career menu as the same cards and lists.
- Shared list screen: text already in ordinary case is no longer forced into Title Case.

Checks (tests/menu_flow.tscn, now in tools/run_tests.ps1; everything in user://menu_test, so
the player's own saves and settings are untouched): every screen in both menu styles opens;
Single Match picks a team by search; a league is designed, its teams chosen, quick results
saved, SAVE / RESTART / LOAD work; a Goal! career is started, SKIP saved, loads back the same;
a 2026/27 career is started and played on until 20 cup ties are decided, then saved and
loaded back the same (league, cups, squads); a replay is saved, listed, loaded and deleted;
OPTIONS choices are saved. 102 checks, 0 failures. All tests: 1004 checks, 0 failures; match,
replay, shoot-out, out-of-play, keeper and saved-replay smokes OK. build/Goal-v2.exe rebuilt
(smoke OK).
- Save paths League.CURRENT/SAVED, Career.PATH and C26Career.DIR are now static vars (tests point
  them elsewhere); the game uses the same files as before.

Not checked by a person yet: the new screens by mouse, keys and pad on the real build; a played
(not quick) League and career match from the new screens.

## 5 December 2026 (later): today's country names; the ratings questioned

- Owner: "Yugoslavia doesn't exist anymore". OpenSWOS keeps SWOS's old file names:
  YUGOSLAVIA.json is Serbia's top division (Scarlet Star, Partizan, Villodina ...). C26Teams now names
  countries as today (Serbia, Netherlands, Bosnia and Herzegovina, North Macedonia, Republic of
  Ireland, Czechia) and four national teams likewise; C26Bundled FORMAT 4 re-imports at start.
  The lists' files are renamed with them (c26_w_serbia.tms ...).
- Owner: Leeds better than South London Eagles, Merseyside Red better than Manchester Red, North London White better than
  Palace. Found: the picker's rating (mean of the eleven's skills / 2) runs only 82-87 across
  the First Division: C26Squads.skills turns SWOS's 0-7 scores into Goal! skills on a square-root
  curve, which bunches everyone near the top (the match plays from the same skills, so big and
  small clubs are probably too close on the pitch too). And the OpenSWOS data itself puts Palace
  (eleven worth about £172m by its price index) above North London White (£163m) and Leeds (£77m), and Manchester Red
  (£301m) above Merseyside Red (£261m). Waiting for the owner's choice of fix.

- Season simulator (game/tests/season_sim.gd; godot --headless --path game --script
  res://tests/season_sim.gd -- "First Division" | "Spain 1" | "France 1" | "Italy 1" [seasons]):
  plays a division hundreds of times with the career's quick results (C26Season.quick) and prints
  the average table, for (a) the career's strength today (skills ^ 3.8), (b) the eleven's market
  value (OpenSWOS prices) spread so champions average about 86 points, (c) strengths fitted to a
  reference table. Found: (a) far too flat (First Division champions 69 pts, bottom 35; North London Red,
  Manchester Red and City level); (b) a sensible top but odd elsewhere (Manchester Red above Merseyside Red, Palace
  8th, Leeds 18th, Coventry and Hull down almost every time); (c) reproduces a reference within
  1-3 points.
- Reference tables: the owner pasted another AI's predicted 2026/27 tables (First Division, La
  Liga, France 1, Italy 1, European Champions league phase), kept in season_sim.gd as TARGETS.
  They are opinions, not data: the "current standings" they quote aren't checked.
- Proposed (waiting for the owner): club strengths fitted to reference tables the owner
  corrects, kept in a data file; used for the picker's rating and the 2026/27 career's quick
  results, and (as an option) to scale players' skills in played matches. Each league fitted on
  its own gives strengths that only compare within it; the leagues' levels against each other
  would come from the market values, checked against the European Champions table.
- "Paris-Sg" now "Paris Blue" (C26Bundled FORMAT 5).

- Cup simulator (game/tests/cup_sim.gd [seasons]): whole career seasons (C26Career.simulate_season)
  counting English Cup, English League Cup and First Division winners. Today's strengths: near random (English Cup
  Bournemouth 7%, Villa 6% ...; title North London Red 18%, Manchester Red 16%, Sussex Blue 13%). With only the
  First Division fitted to the reference: English Cup North London Red 23%, City 21%, Merseyside Red 17%, West London Blue 7%
  (the pasted prediction: City 23, North London Red 20, Merseyside Red 17, West London Blue 13); title North London Red 59%, City 33%.
- Player check against the pasted award predictions: the stars are the stars in the data
  (Mouland and Hano shooting 189, Pouani, Shvich, Yamic (Spain) 191; Bousteis and Raou keeping 196;
  Martz, Nico Pas, Yamic passing 194; Rise tackling 189), but good players crowd near the top
  (Mballó shooting 163 below Shvich's 191): SWOS's 0-7 scores max out. The game keeps no
  scorers, assists or awards, so those predictions can't be checked.

- National teams (Europe's only; the game has no others): ranked by the starting eleven's value
  the data gives Spain, France, England, Portugal, Norway, Netherlands, Germany, Italy, Belgium;
  the pasted ranking's European order is the same apart from Norway (5th here, 9th there) and
  Germany (7th, 5th). The data alone is good enough for national teams.

- Player values against a pasted "top 50 players and values" (another AI's estimates): the
  game's value is 25,000 x 1.2 ^ price index, capped at index 48 (£158m), so one step is 20%:
  Yamic, Mballó, Mouland, Mardinha and Hano all £158m (estimates: Mardinha £75m, Hano £65m);
  Derri, Odine, Vinícius £53m (estimates £115-155m). Some data looks wrong or stale: Foron index 24
  (£2m), Brian Marranden 28 (£4m); my name search matched another Rondi and Lautaro, so those two
  aren't compared. Skills: all fifty have a best skill of 187-197, so the top players can't be
  told apart (the 0-7 ceiling again).
- Owner: "you can just ask AI for answers and use to build". Plan offered: the AI's tables and
  values as an editable reference file (opinions, marked so), clubs fitted to it, values from it
  where given, a gentler value curve elsewhere, skills spread by value; matches as an option.

## 5 December 2026 (evening): club strengths, faces, overall ratings, CSV, walls, v1.0

- Club strengths from a reference (owner: "you can just ask AI for answers and use to build"):
  game/data/club_reference.json holds another AI's predicted 2026/27 tables (First Division, La
  Liga, France 1, Italy 1: points by club) and 46 players' values. Opinions, editable. ClubStrength
  (scripts/data/club_strength.gd) fits each listed club's quick-result strength so its expected
  points (worked out exactly from C26Season's Poisson means) match. Option: Options > Teams > Club
  strengths, and the modern OPTIONS' CLUB STRENGTHS (REFERENCE, default; SKILLS = as before).
  - 2026/27 career (new careers only): First Division as the reference; the other divisions keep
    their order by skills, their medians spread by DIVISION_GAP 3 (Second Division median about 55%
    of the First Division's, Fourth Division 27%) and each spread so its best club expects 1.95 points
    a match (v2 assumptions). Transfers move a club's strength by (skills now / at start) ^ 11.4.
    tests/cup_sim.gd, 100 seasons: champions 90 pts, bottom 24; title North London Red 58%, City 33%,
    Merseyside Red 6%; English Cup North London Red 26%, City 19%, Merseyside Red 13%; promoted clubs finish 18th on
    average the next season. (Skills alone: champions 69, Manchester Red favourites, cups near random.)
  - Ratings (picker, Single Match): every 2026/27 team's rating spread by power 3 about 85; listed
    clubs in the reference's order. First Division now North London Red 94 ... Wearside 79 (was 82-87).
  - Values: a player the reference names is worth its value (Yamic £190m, Rise £110m ...).
    Left out: Matinho, Luciano Mattinov, Esteley (same names elsewhere); Rondi isn't at City.
- Skin and hair (owner: "important"): the 2026/27 players' looks were picked from a hash of the
  name. Now from OpenSWOS's "face" (re-import, C26Bundled FORMAT 6): 0 fair, dark hair (Rise);
  1 fair, blond (Odeliand, Guineres); 2 Black (Suki, Sanova); 3 Black, blond (Alichen). Shade
  within each is v2's pick from the name. Team editor and CSV can still set any player's look.
- Overall rating (PlayerRating): skills weighted by position, half from the OpenSWOS price index
  (or the reference value); 35 + 0.65 x, so First Division starters about 80, Fourth Division about 60,
  the best 90+ (Yamic, Mballó 93). Shown on PLAYER STATISTICS (the two boxes under the bars,
  with the value), in the 2026/27 squad and transfer lists (OVERALL), and in the team editor
  (Overall and Value columns).
- CSV (TeamCsv): Play match / Edit Teams page, EXPORT CSV writes every listed team's players to
  %APPDATA%/Godot/app_userdata/Goal! v2/packs/export/teams.csv; IMPORT CSV applies the changes as
  edits (Revert in the editor undoes them); OPEN FOLDER. The 2026/27 career keeps its own squads.
- Free-kick walls (owner: "didn't seem right"): the traced original stands the wall 144 pixels
  from the ball (the computer's 120-168): about 14 yards by the goal's 84 px for 8 yards. New
  option Options > Match > Free-kick walls: Original (default) or 10 yards (v2). Owner to try.
- Sound: the ball's bounces (effects 9-16, bounce1) and the foul cry (17-18, ouch) were decoded but
  never played (their triggers in the original aren't traced). v2 now plays a bounce when the ball
  lands from a fall faster than 50000/65536 px an update (harder = louder record) and ouch as a
  foul is given (MatchView._v2_sounds; assumptions, presentation only). Unused records: hitpost
  (39-40, 49-52), horn (36-37, the crowd uses horn5 itself), whistles (33-35, 38), and samples
  16-18, which aren't in the disk's list. Tests log every sound started (--log-sounds) and fail if
  the kick, whistle, bounce, goal roar or the crowd's bed and applause are missing. Set pieces
  (fouls, free kicks for both sides, penalties both ends, a throw-in, a corner) each played on to
  later restarts with no errors; a foul plays ouch.
- Three full 2*3 matches with 2026/27 teams (North London Red v Merseyside Red, Catalonia Blue v Madrid White, Milano Blue
  v Manchester Blue), scripted input: played to full time, no script errors. (The scripted side doesn't
  really play, so the scores are one-sided.)
- Version 1.0.0 (project.godot). Tests: tests/data_probe.gd, tests/strength_probe.gd,
  tests/cup_sim.gd, tests/season_sim.gd.

## 5 December 2026 (late): the way back to the modern menus

- Owner chose ORIGINAL menus on OPTIONS and couldn't get the modern ones back (the only way was
  F10 / Start > Options > Display > Menu style). The original OPTIONS' CLEAR DISK (does nothing
  in v2) is now MODERN: it switches straight back. Menu test checks it (105 checks).
- One menu test run failed once in the team picker ("Invalid access to property 'team' on Team")
  and passed on four runs after; not reproduced. Watch for it.

## 5 December 2026 (night): 2026/27 transfers, budgets, injuries, top scorers

Owner: "search for players and clubs and look at their teams and players and player stats and then
offer a bid ... all teams have their own budget? ... win the league and cups you get money ... some
teams just won't sell ... top goal scorer ... players can get injured like in SWOS". All v2 rules
(not in the original Goal!); figures are v2's own, not SWOS's (its rules aren't traced here).

- TRANSFERS: all divisions or one, position, SEARCH (type part of a player's or club's name).
  Choosing a player opens his page: club, overall, value, skills, goals this season, injury,
  the asking price or why he isn't for sale. LOWER BID / RAISE BID / OFFER. CLUBS lists every
  club with its squad value and budget; a club's page shows its squad.
- Bids: the club takes anything over its own minimum (80-100% of the asking price, fixed per
  player and season), else says what it wants. A club's three best first-team players cost 30%
  more and a stronger club won't sell them to you; one club in five keeps its first eleven for
  the season.
- Every club has a budget (a fifth of its squad value at the start). Season end: league prize
  money for every club, plus cups (English Cup 5M / 2.5M / 1M semi, English League Cup 2M / 1M / 0.5M). Fees go
  to the selling club; a club buying your player must be able to pay.
- Top scorers for each division and cup (SCORERS on the hub; the winners go in HISTORY). Played
  matches use the real scorers; other results pick a scorer weighted by position and shooting.
- Injuries: 7 in 100 matches a side loses a first-team player for 1-8 matches; in a played match
  "IS INJURED" means 2-6 matches, "IS HURT" one match one time in three. Injured players sit out
  (their best substitute plays), weaken the quick results, and show on the hub, squad and player
  pages. The summer heals everyone.
- Test: tests/market_probe.gd (24 checks) in run_tests; menu test 115 checks. All passing.
- Search on the Steam Deck: open the on-screen keyboard (Steam + X) after choosing SEARCH.

## 5 December 2026 (late night): League up to 20 teams, whole leagues, the Cup

Owner: "the league needs to be up to 20 teams and choose what teams or be able to choose the
country and which league ... a cup option like the league too ... how many rounds".

- League: 2-20 teams (was 16). Team picker (both styles): ADD THIS LEAGUE (modern button; original
  style: click the list's name in the blue bar, or A / pad X or Y) marks the division shown,
  strongest first. For the League the number of teams grows to fit (up to 20); CLEAR goes back to
  the number chosen. Teams can still be picked one by one, from any country.
- Cup (main menu CUP, both styles). The original had one: text.eng MainMenu "Cup", DesignCup and
  LeagueCup words (rounds, legs 1 / 2 / 2 AG, extra time, penalties No / Yes / If Replay,
  pre-semi / semi / final, replays up to the 5th). Its code and screens aren't traced: the rules
  (scripts/data/cup.gd) and the original-style Design Cup grid (amiga/design_cup.gd) are v2's
  reading of those words (unverified). 1-6 rounds (2-64 teams), each round drawn at random; level
  ties go to extra time / penalties as set, else a replay at the other ground; the 5th replay
  always ends on penalties. Played matches get the rule (MatchFlow.extra, carried, and new away
  goals: away_side / carried_away). PLAY, SKIP (to the next human match), SAVE, OTHER ROUND.
- RANDOM in the team picker (owner: "the computer to randomly pick the teams ... in your chosen
  country/league"): fills the places left at random from the division shown, then the rest of its
  country (original style: click TEAMS TO SELECT, or R / the pad's Back). Design Cup's rows now
  shrink to fit small windows (the note at the bottom ran into the buttons at 720 high), and the
  picker's count line sits above its buttons.
- Original-style main menu: CUP in the free top-left corner (v2 placement; the recorded menu has
  no Cup button). Not yet looked at on screen.
- Tests: tests/cup_probe.gd (every rounds x legs x penalties x extra time to a winner, away goals,
  replays, saving, the match's away goals); menu test 139 checks (20-team league, the Cup in both
  styles). Not tested: a real played cup match end to end (the plumbing is shared with the
  League's and the career's).

## 6 December 2026: the to-do list worked through

Owner: "please do all this" (the list from NOTES' Next and docs/ROADMAP.md).

- 2026/27 career, Options "Career results" (teams/career_results): V2 (as before) or ORIGINAL,
  the original's computer-match formula (OriginalQuickResult, traced 2 Dec) for every match the
  player doesn't play, from each club's match squad (injured players replaced; clubs with no
  squad play their stand-in team). No home advantage, as the original. Extra time in a quick
  result is the formula over a third of the match length (v2's choice); shoot-outs stay v2's.
  C26Season.result() is now the one place quick results are made (the day's matches, QUICK
  RESULT and simulate_season all use it; simulate_season's level ties now get extra-time goals
  as the others did). Measured: about 2.2-2.3 goals a game in a First Division season. Default
  V2 until the owner has tried it.
- Computer clubs trade among themselves (Options "Computer transfers", teams/computer_transfers,
  on by default; C26Market.computer_deals). v2 rules, all guesses to tune: on each window day a
  club shops with chance 15%; it looks for a better player (by 3 or more on PlayerRating) in the
  position of its weakest first-eleven player, whose club will sell to it (stance()'s rules),
  costing at most 70% of its budget, best gain for the money; he takes the weak player's place.
  A squad over 26 lets its weakest outfield substitute go to the club with fewest players that
  can pay. Seeded by season, day and career, so a saved career plays the same. The player's
  club is never involved (computer bids for your players would need offers on screen). About
  170 deals a season, both windows. Shown on the hub (LATEST DEALS) and on a new DEALS page
  (TRANSFERS > DEALS).
- The team editor's and CSV edits now start a new 2026/27 career (Options "Edited squads in
  career", teams/career_edits, on): C26Squads.with_edits finds each club's edits under its list
  name (C26Teams.team_name) and applies them to its squad; its strength follows the change in
  skills as after a transfer, so the reference strengths still place it. A career already
  started keeps its squads. Looks set in the editor are kept (squad "look").
- Computer v computer (career plan A): GoalSimulation.set_home_computer runs the home side's ten
  outfield players with the original's computer team code (OutfieldTeam, side 1: goal_y 0,
  preference -24, as v1's two-team roster engine has them), the OutfieldTeam's actors being the
  side's own player_actors; MatchFlow.scripted gives every home set piece to the computer. The
  human path is untouched: tools/check_v1_equivalence.ps1 still passes byte-for-byte.
  v2 simplifications: the home side updates where the human would (before the ball), the
  opponents after; the home side makes no slide tackles, so gives no fouls; a kick now ends the
  last shot's automatic aftertouch in this mode. GoalSimulation.v2_seed varies the generator at
  each kick-off (otherwise every kick-off replays the same move).
  - Single Match: the home J/C box now switches (C: a computer v computer match to watch, "COMPUTER
    1 / COMPUTER 2" in the messages, v2's words). The away side stays C.
  - MatchRunner.play(): a whole match with no screen, deterministic from teams, seed and options;
    about 1.5 s for the shortest length.
  - Not yet verified against the original: results come out high (about 5-10 goals a match;
    attackers often run through and chip the keeper). The original's own computer v computer
    play isn't recorded, so I can't tell whether that's the original's or a v2 mistake. Not
    used for career results yet: the owner to watch some and judge first.
  - Test: tests/cvc_probe.gd (full time with no input, both sides play and shoot, the same
    teams give the same match, every goal has a scorer).
- tools/sync_rewrites.py: the computer v computer edits are registered. Found on the way: three
  earlier v2 edits were in the synced scripts only (the Options levels and each keeper's own
  skills in simulation.gd; keeper tips in original_keeper_actor.gd) and would have been lost at
  the next v1 sync. Registered too; a sync into a scratch copy now reproduces every script.
- Modern style: the match screen (toss, referee list, pitch, wind, press fire, half and full
  time) is now laid out for a wide window (modern/modern_match_screen.gd, the original screen's
  logic underneath; keys and pad move a highlight instead of the ball pointer). The team sheet
  before kick-off (modern/modern_team_sheet.gd) and the Goal! career hub (a ModernList page) too.
  Edit Teams already fills the window. Still 4:3: the squad screen (PICK/VIEW TEAMS).
- Tests: market probe 39 checks (original results, computer deals, edits in a career), menu test
  150 (J/C, the modern match screen's keys), computer v computer 8. All passing.

## 6 December 2026 (later): scorers and MOTM, corner run-up, packs, presentation

- Results show who scored and when, as "Hano(24, 67) Suki(45+2) - Mattind(12)   MOTM Suki",
  under each played fixture (both careers' fixtures and cup ties, the hub's LAST RESULT). Played
  matches keep their real scorers and minutes; made-up results get them from the scorer chart's
  draw. Added time (45+n, 90+n, and in extra time 105+n, 120+n) is v2's: about 3% of made-up
  goals at 45+1..4 and 7% at 90+1..7 (unverified, v2 figures). Played matches never show
  added time, because the original's clock stops at every stoppage (verified: its clock).
- Man of the match: in a played match, from a rating out of 10 per player (MatchFlow
  player_ratings(): 6 + touches + goals, win/loss, keeper's clean sheet; all v2's weights),
  shown at full time and on the results. In made-up results, a weighted pick (overall rating,
  winners twice as likely, goals, clean sheets; v2's).
- Corners: the taker walks back, waits and runs up before the kick, using the original corner
  actor ($1ca78, synced from v1). Option Match "Corner run-up", on. Players still take their
  places without walking. tests/corner_probe.gd.
- Graphics packs (GraphicsPack): Options > Graphics pack picks a folder of PNGs in
  user://packs/graphics; "Make a template" writes the disk's player sheets, keepers, pitches and
  ball as a starting point, with a README on the key colours (kits are still recoloured from
  pack player sheets). A file of the wrong size is ignored. Packs are the player's own files,
  never in the repository. tests/pack_probe.gd.
- The squad screen (PICK, VIEW TEAMS, STATS) in the modern wide layout
  (modern/modern_squad_screen.gd).
- Presentation (all v2's, all options under Match, all on, presentation only, replays unaffected):
  - Referee on the pitch (v2_referee.gd): runs the diagonal, about 90 px from the ball, in black.
  - New surfaces: SNOW (the muddy pitch's physics: friction_shift 1 against 2, so the ball slows
    about twice as fast once rolling; verified from the .pit headers), DRY (Wembley's physics),
    ARTIFICIAL (the normal pitch's). Pictures are the disk's pitches recoloured at load time.
    On snow the ball is orange (owner) with a grey-blue shadow, and slide tackles and keeper
    dives scrape the snow away to grass green (owner, 6 Dec).
  - Weather (v2_weather.gd): rain on the wet pitch with a rain sound (audio/rain_sound.gd, made
    here, not a sample), falling snow on snow; on the dry surfaces the main stand's shadow over
    one side of the pitch.
  - Grounds (owner, 6 Dec: different roofs, more levels and more fans): each club's ground has
    its own roof (grey sheeting, sheeting in the club's colour, glass, white membrane) and
    number of levels (a big club 2 or 3, a middling club 1 or 2, a small club 1), fixed by its
    name. Each upper level has a front wall in the club's colour; more levels mean a shallower
    roof, so more stand and more fans show. Crowds still fill by club size as before. Choices
    and colours v2's. Screenshot switches --roof= and --tiers=.
- Tests: full suite passing (1004 decoder checks, menu flow 153, market 45, computer v
  computer 11, corners 7, packs 7, cup).

## 6 December 2026 (evening): club ratings from ClubElo, players' skills to match

- Owner: the top clubs should be PSG, Madrid White, Catalonia Blue, Munich Red and North London Red; then a
  screenshot of ClubElo's top 20 (5 Dec 2026), "do their players stats match these teams ratings,
  make sure they do", and the First Division's top speeds.
- data/club_reference.json gains europe_elo (the top 20 by ClubElo, from the owner's screenshot;
  the clubelo.com page itself only gave Spain's and part of England's tables to the fetch, which
  confirmed Catalonia Blue 2043 and North London Red 2037; the full-list address refused the connection) and
  fastest (seven players' best speeds).
- ClubStrength.adjust (when C26Teams loads the lists, reference option on): each club's players'
  skills are scaled so the eleven's mean matches its target: the leagues with predicted points
  as before, the Elo clubs from rating 85 (Sporting, 20th) to 96 (Catalonia Blue), every other club
  held to 84. The team rating (TeamCatalogue.rating, display()) is now worked out from the
  players, so it always matches them, the team editor's changes included. Before, the rating was
  a separate fitted number and the skills were left alone.
- The career's squads (C26Squads.load_squads) get the same skills as the lists, so played
  matches, quick results and values follow too. New careers only; saved careers keep theirs.
- Fastest: Mardel and Alanne pace 200, Bardoni 197, Van de Jev 196, Samanya 195 (was 153),
  Schino 194, Barry 193; every other First Division player 192 at most.
- Top 10 now: Catalonia Blue 96, North London Red 96, Munich Red 95, Manchester Blue 94, Madrid White 93, PSG 93, Milano Blue 91,
  Merseyside Red 90, Atletico 89, Ruhr Yellow 88. The 85-96 scale and the 84 cap are v2's choices.
- Tests: full suite passing; the menu test now checks the rating is the skills' with the option off.

## 6 December 2026 (night): wages; the owner's player file

- Every player now shows a weekly wage beside his transfer value (owner: "in each players stats
  show their transfer value and wages"): the career player page, the squad screen's player
  statistics (both styles; the original style's right box holds "£2.4M £11K/WK"), the team
  editor (a Wage column) and the CSV export (weekly_wage, ignored on import).
  C26Market.wage(): £5K a week for a £1M player, rising as value ^ 0.89 (£100M about £300K,
  £250K about £1.5K), at least £500. v2's figures, unverified. Wages aren't paid in the career yet.
- Screenshot switch --menu-style=original/modern (not saved).
- the owner's own player file (OneDrive "players (1).csv", about 17,800 men's players with
  attributes): compared with the squads, not imported yet. About 90% of England's squads and
  most top European divisions match by name and club (some clubs named differently: North London White,
  Manchester Red, Newcastle Utd, Lombardia FC = Milano Blue, Milano FC = Milano Red, Latium = Rome Sky, Bergamo
  Calcio = Bergamo Blue). Plan agreed so far: one file attribute per Goal! skill only (sprint speed,
  stamina, strength, aggression, short+long passing, finishing, standing+sliding tackle, the
  four keeping ones); team ratings from the players; the overall rating's weights fitted to the
  file (Hano, Mballo, Mouland top); ClubElo order and top-speed list then dropped. Open: Goal!
  has no dribbling skill, so Yamic and Khanovskhelia rate about 84; check in v1 whether the
  original's close control reads one of the eight skills.

## 6 December 2026 (late): the owner's player file in the game, star ratings, values

- Owner: "use all these and the csv files and work it all out": his player file, ClubElo, a
  market-value list, a top-ten ranking, Hiram Hano's 2026 Ballon d'Or, the top speeds; "each
  player should only use what goal uses".
- PlayerFile (scripts/data/player_file.gd): Options > Teams > Import a player file reads a CSV
  and keeps, per men's player, only the eight values Goal!'s skills need (sprint speed, stamina,
  strength, aggression, short+long passing, finishing, standing+sliding tackle, the four keeping
  ones) in user://packs/players.json (on this computer only; the owner's file was imported: 17,849
  players). Option "Your player file", on.
  - Matching: full name, common name, surname or initial+surname, at the club sharing most name
    words (ALIASES for North London White, Manchester Red, Lombardia FC = Milano Blue and so on); a club the file names
    differently is found by its squad's full names (OM, Stade Rennais FC, 1. FC Nurnberg); a
    name alone only for national teams (it had matched an Icelandic Rondi to Catalonia Blue's).
  - Mapping: a x value + b per skill (MAPS), fitted to keep the squads' average and spread.
  - Players the file lacks: at a club with 3+ found, moved with their team-mates (SLOPE);
    elsewhere only brought down to the fitted line, never raised. Without this, OpenSWOS's many
    191-shooting forwards (Romi, Stassenkov, Pouani) outranked the stars.
- PlayerRating: from the skills alone, weights per position fitted to the file's overall ratings
  (typical difference 2-3). Forwards: shooting then passing; midfielders: passing then
  shooting; defenders: tackling then passing; keepers: keeping (a keeper tops out about 86).
  The OpenSWOS price/reference value no longer mixes in.
- ClubStrength with the file: ClubElo pulls its 20 clubs half way to its order (ELO_BLEND); no
  predicted-table fit or cap on ratings (the career's quick results still fit the predicted
  First Division points); player_ratings (31 players, v2's judgement of the owner's lists) sets
  each named player's rating by scaling his weighted skills; top speeds only raise pace.
  Without the file it works as in the evening's version.
- Values: the market-value list (EUR x 0.86) in the reference; Matinho left out (two in the
  lists).
- Results: clubs PSG 97, Catalonia Blue 95, Manchester Blue 95, Madrid White 94, North London Red 93, Munich Red 92,
  Atletico 91, Milano Blue 90, Merseyside Red 87, then Istanbul Red, North London White, Manchester Red 85. Players Yamic 93,
  Mballo 93, Hano 92, Mouland 92, Odine 91, Sambale 90, Rondi 90, Bellinskic 90, Derri 90,
  Khanovskhelia 89, Matinho 89. Fastest in the First Division pace 200: Bardoni, Brissong,
  Vilmer Manov, Mouland, Van de Jev, Lachein, Alanne, Mardel, Emetti.
- Unverified (v2's): the mappings and weights, the star ratings, the 0.5 blend; what the
  original uses aggression and shooting for is not traced (v1 calls aggression "aerial").
- Tests: tests/playerfile_probe.gd (14 checks) in the suite; full suite passing.

## 6 December 2026 (late evening): transfer filters, team editor, League and Cup details, 1.1.0

- Transfer market FILTERS (owner: "filters to quickly find the player you want"): minimum
  rating, maximum price or "within my budget", only players their club will sell (stance()),
  first eleven or reserves, sort by dearest, cheapest, rating, value for money (rating against
  log price, v2's measure) or name. C26Market.for_sale takes them as a dictionary; the transfer
  list shows how many it found and a summary of the filters in use. market_probe: 6 new checks.
- Team editor (owner: "how do we scroll over to the stats on the right? hard to use"): one view
  at a time so nothing is off the edge: SKILLS (positions, eight skills, overall, value, wage a
  week) or LOOKS (skin, hair, eyes, ponytail), switched by "Show looks"/"Show skills".
- League and Cup details (owner: results should show "the scores and their times or any yellow
  or red cards, plus ... players stats"; "the same on the cup too"): MatchDetails keeps each
  match's goals with minutes, cards and man of the match. A played match's come from the match
  (MatchFlow now logs every card with its minute, card_log); a quick result's are made up from
  the team files (scorers and times as the 2026/27 career; cards: v2 figures, about 1.8 yellows
  a side and a 5% chance of a red, unverified). The last result's line shows under the table; a
  new STATS page (League and Cup, both menu styles; the original-style table got a fifth button)
  lists RESULTS, SCORERS, YELLOWS, REDS and MOTM. Saved with the competition. Results already
  played before this have no details. cup_probe: 7 new checks.
- main.gd's _modern() now honours --menu-style= for screenshots (AmigaScreen.modern()).
- Version 1.1.0: docs/release-notes-v1.1.0.md; builds made (tools/export.ps1, Windows smoke OK).
  Steam Deck: checked on Windows at 1280x800 with SteamDeck=1 only (no Linux on this PC);
  the owner's checklist added to docs/STEAM-DECK.md. Full suite passing.
- Asked for, not done yet: the World Finals and the European Finals for the national teams
  (an International section): next.

## 6 December 2026 (night): International section

- Every continent's national teams now imported from the OpenSWOS zip (C26Teams.NATIONS:
  African, Asian, North American, South American, Oceania Nations; bundled FORMAT 7, so the zip
  is imported again on the next visit to the 2026/27 menu). They show under National Teams.
- Tournament (scripts/data/tournament.gd): World Finals (48 teams, 12 groups, 8 best thirds,
  round of 32, third-place match) and European Finals (24, 6 groups, 4 best thirds, round
  of 16). Default fields: the 2026 World Finals's teams (play-off places: v2's pick, unverified);
  Europe's strongest 24. Your nation replaces the weakest of its confederation if not in. Draw by
  pots of strength and a seeded bracket: v2 simplifications. Scorers, cards, MOTM via MatchDetails.
- tests/intl_probe.gd: both play through to a champion (104 and 51 matches). Not yet in
  run_tests.ps1.
- Screens (both menu styles): INTERNATIONAL on the main menu (original style: a v2 button below
  the bottom row); WORLD FINALS / EUROS / CONTINUE; choose your nation (the field first, then the
  other nations, or none to watch); the tournament page with GROUPS (qualifying places marked,
  best thirds amber) and KNOCKOUT views, PLAY, SKIP (to your nation's next match), STATS
  (results, scorers, cards, MOTM). Saved as you go in user://intl_current.json.
- Your matches: match_view takes OriginalAssets.intl_match; knockout matches go to extra time and
  penalties; the result, scorers and cards go back to the tournament. Not yet tried in a real
  played match here (the same path as the Cup's): the owner to check.
- tests/intl_probe.gd (10 checks) in the suite; tests/intl_shot_setup.gd makes a part-played
  World Finals in a test file for screenshots (--intl-file=). Full suite passing.

## 6 December 2026 (late night): menu animation

- Owner: "the menus could do with some animation". Modern style only (the original-style
  screens stay as the Amiga's); Options > Menu animation (on by default) turns it off.
- ModernAnimator (added by main.gd to each modern screen): the screen fades and rises in
  (0.24 s); redrawn about 30 times a second while open. Not replayed when the same screen is
  only refreshed after a choice (ModernStyle.calm).
- ModernStyle.page: a soft band of light drifts across the pitch (11 s) and the centre circle
  breathes. ModernStyle.enter (items arriving one after another) and glide (the highlight
  moving smoothly to the chosen item).
- Main menu: the logo drops in and floats; the buttons slide in from their own side; the
  highlight glides; every 16 s the original's ball (adiball.iff, from the disk) rolls and bounces
  along the bottom. Choice menus (League, Cup, Career ...): cards rise in turn, the chosen card's
  arrow nudges. Lists: rows ripple in, the button highlight glides.
- --shot-wait=N (frames before a screenshot), --still (no movement). Presentation only; full
  suite passing.

## 6 December 2026 (late night): result cards, coloured skills, stats tabs

- Owner: results should look like a results page, not one long line of text. Modern style:
  every result in the Cup rounds, the International knockout view and the competitions' RESULTS
  page is now a card. It shows the teams and the score either side of a bar, then FT, AET or
  the penalties in the middle with each side's scorers under its name, then the bookings (a
  small yellow or red card and the minute) and the man of the match. Unplayed matches are one
  line ("Humber Tigers v Merseyside Red"). The RESULTS page has a heading for each round. The
  original-style screens are unchanged. (MatchDetails.card_rows; ModernList._draw_card_row.)
- The footer lines read "Goals Hano 24' 67'  ·  Yellow Rise 33'  ·  MOTM Hano" now, with no
  leading dash. The Cup and the knockout view don't repeat the last match's details in the
  footer, because the cards show them.
- STATS tabs: the view on show is in orange and the rest are plain, and the pad's highlight
  starts on it. The players' tables have columns (position, player, club, number). A League or
  Cup saved before details were kept had empty tables, so the tabs showed nothing. Their played
  matches now get made-up details on loading, as quick results do, and the tables are counted
  from them.
- Player statistics: each skill bar and number is coloured from red (weak) through amber and
  light green to green (strong). The bands are v2's own: 160+ green, 125+ light green, 90+
  amber, under 90 red. Underneath it names the player's strengths (the best two, if 125+) and
  weaknesses (the worst two under 125). An outfield player's keeping is greyed out and doesn't
  count.
- cup_probe: old saves get details, result card rows. Screenshot options --stats-of= and
  --stats-view= work on the real League and Cup.

## 6 December 2026 (late night): v2 results option, the name Goals!

- Owner asked how computer v computer results are worked out (Bosnia 3-0 England looked odd).
  They come from the original's formula (OriginalQuickResult). In 2,000 runs of Bosnia v England
  it gives England 60%, a draw 24% and Bosnia 16%, with 2.6 goals a game. So it was an upset but
  not a silly one. The original has no home advantage, and every attack is a draw against the
  keeper.
- Owner: "do it for the v2". New option, League/Cup results (Options, and on the full Options
  page under Teams). Original is the default; v2 (League.v2_means) works like this:
  - It uses the same team ratings as the original, with the ratio raised to the power 1.2, so
    the stronger side is favoured more.
  - Each side expects 1.3 goals when the teams are equal.
  - The home side's goals are multiplied by 1.15 and the away side's by 0.9. Neutral for
    International.
  - A keeper above or below 92 at keeping changes the goals against by 1.5% a point.
  - Goals are then drawn from those means (Poisson).
  - Extra time uses a third of the means.
  - All these figures are v2's own (unverified).
- With your teams, v2 gives:
  - Bosnia (home) v England: 17% / 21% / 60%;
  - the same at a neutral ground: 13% / 19% / 66%;
  - Austria (home) v Romania: 63% / 19% / 17%.
  The 2026/27 career keeps its own option (Career results).
- The game is called Goals! now: the window title, the main menu's corner, the import screen,
  the builds' product name and the graphics pack readme. The project's own name stays
  "Goal! v2", because Godot names the save folder after it: changing it would leave everyone's
  saves, settings and imported disks behind. The logo on the main menu is the original's, from
  the disk, so it still says GOAL!. The build files are still Goal-v2.exe and Goal-v2.x86_64.

## 6 December 2026 (late night): player values, referee's shirt, net shade, stand shadow

- Values (owner: "many tottenham players are on 18k a week and valued at 4million"). They came
  from the OpenSWOS price index alone, which undervalued many players: Mardiman, overall 80,
  was £4.1M. C26Market.value now takes the greater of that and v2's value for the overall
  rating (value_of_rating). That is £30M at 80, about 18% more or less a point (85 £70M, 75
  £13M, 70 £5.5M, 60 £1M), keepers half, at most £200M. These are v2's figures (unverified).
  The index still lifts young players it rates highly (Pollan, overall 71: £30.6M). North London White now:
  Mardiman £30M at £103K a week, Parri £35.6M, Van de Jev £42.1M. The reference's own values
  for the players it names still come first. Transfer fees and squad values in the career rise
  with this.
- The referee's shirt (owner: an all-black team clashed with him). It is black unless either
  side's colours are close to black, then the first that doesn't clash of yellow, sky blue,
  lime, orange and pink (the First Division's). Shorts stay black. (MatchView.referee_shirt;
  checked in cup_probe.)
- The goal net (owner: "needs to have a little shade"). The netting's panels get a faint fill
  that follows the cloth (the roof lightest), and the grass inside the goal is a little darker.
- The stand's shadow (owner: "must follow the same direction as the players and goal
  shadows"). It falls up and to the right like theirs (SUN, 0.25 right and 0.5 up per pixel of
  height). The main stand is along the left touchline in the upright view and along the bottom
  in the view across. Its shadow has a straight edge, and a slanting edge at the stand's end
  in the sun's direction. It is now worked out in drawn (screen) space, so it stays put at
  half-time. Before, it reached further down the pitch, the wrong way.
- Full suite passing. Builds not remade since 22:13 (they lack the v2 results option, Goals!,
  values, referee shirt, net and shadow).

## 7 December 2026 (after midnight): values x2.2, currency (unfinished)

- Owner: values still too low ("about x2.2 times more"; Conini cost North London White £92.5M; the dearest
  players are about £185M). value_of_rating is now £66M at overall 80. It rises 17% a point up
  to 82 (£93M), then 7% a point above that (85 £114M, 88 £141M, 91 £174M). Below 80: 75 £28M,
  70 £12M, 65 £5M, 60 £2.2M. Keepers get half, at most £200M. The season income is x2.2 to
  match (First Division champions £127.6M). Two sorting keys that assumed values under £100M
  now use £1,000M.
- Money in pounds, euros or dollars: Options (Money £ / € / $) and the full Options page.
  Values are kept in pounds and converted at fixed rates (€1.17, $1.27: v2's, unverified).
  C26Market.money and wage_text convert. The transfer filter's prices are labelled in the
  chosen currency (_c26_filter_label).
- (Fixed on 7 Dec, see below.) The suite had 1 failure. In run_tests.gd _test_career26_market, the buy of
  t1_01 P9 (asking £6.0M, budget raised to £1,000M) no longer succeeds: find why (C26Market.buy
  with the new values). The season income check has been updated to £127.6M but not re-run.
- Owner's question: Julien Dora is 84 in the owner's FC 27 file but 78 in the game. Our overall is
  worked out from the eight Goal! skills (PlayerRating, fitted on 6 Dec, typically 2-3 out). It
  loses a winger's dribbling, agility and ball control, which Goal! has no skill for, so
  dribblers come out low. Fix to look at: when the player file has the player, show the file's
  own overall_rating (and base the value on it), and use the fitted one only for players not in
  the file. Then check the values against the real ones again. (owner: column E of the FC 27
  sheet, overall_rating, is the overall. PlayerFile already keeps it per player, at OVERALL.)

## 7 December 2026: the market test, the player file's overall

- The failing market test was the test's fault, not the game's. The made-up players all have one
  value now, so the "dearest forward" it picked was one of the club's three stars, listed at
  30% more. The test bought him with C26Market.buy and no fee, which charges the plain price.
  The game always buys through bid(), which pays the listed price. The test now pays the listed
  price too. Full suite passing.
- Overall ratings (owner: Dora 84 in the file, 78 in the game). A player the owner's player file has
  now shows the file's own overall (TeamFile.Player.overall, "overall" in a career squad),
  set by PlayerFile.apply. His value (C26Market.value) follows from it. The fitted rating from
  the eight skills is still used for players the file hasn't got. It is also used again once a
  player's skills or position are edited (team editor, CSV, saved edits), and for a player
  named in the reference's player_ratings (ClubStrength.rate). The skills, and so the match,
  are unchanged. The overalls are carried to the career's squads (C26Teams.adjusted_overalls,
  C26Squads.load_squads). A club a career has already bought or sold players at keeps its saved
  squad, so in an old save those players show the skills' rating until a new career is started.
  Checked in playerfile_probe.
- Still to do: check the values against the real ones again with the owner's file (Dora should
  now be 84 and valued from it).

## 7 December 2026: the owner's match list (keeper, referee, flags, crowd, dugouts, kick-off, age)

Full suite: 1005 checks, 0 failures; menu flow 153, 0 failures; every match smoke and probe passes
(player file 18 checks, 0 failures).
Builds remade (tools/export.ps1): build/Goal-v2.exe and build/Goal-v2.x86_64; Windows smoke OK.
- Keeper running backwards with the ball: the simulation was right; the carrying poses
  (720-807: standing 720+dir, running 728+dir*7+phase) weren't turned by PoseTurn, so after the
  change of ends and in the view across he was drawn facing the other way. Now turned like the
  others. Test in run_tests (PoseTurn).
- Referee at the kick-off: he was hidden for the whole WALK_OUT state (walk-out, places, ready,
  and the return after a goal). He now leads the teams out (MatchFlow.referee_walk: beside the
  first keeper, between the two lines) and runs to his place for the kick-off (V2Referee.lead).
- Varied referees (varied_looks on): Looks.referee_look picks bald (3 in 12), grey (2 in 12,
  lighter skins only) or ordinary hair, from the fixture's names. New Looks.BALD and GREY.
- Corner flags (v2_flags.gd; off with the original look): a white post and a fluttering yellow
  and orange flag at each corner, blown the wind's way, with a shadow; sorted in with the players.
  The original's tiny painted flags are painted over with grass (and the line put back).
- Players warming up: the walking policemen looked like them and are gone. In their place
  (v2_touchline.gd, option renamed "Police and stewards by the crowd"): police and hi-vis
  stewards standing behind the boards (75 px out, measured), facing the crowd, now and then
  taking a few steps. Three a side, five at a big ground.
- Dugouts (v2_dugouts.gd, new option match/dugouts, on; Options, Looks): one either side of
  halfway on the tunnel's side, between the touchline and the boards: a floor, back wall and a
  see-through roof, five substitutes in their team's colours, and the manager and a coach in dark
  suits standing in front, facing the pitch. They stay put on the screen when the ends change.
- Shouting fans (crowd.gdshader): about one fan in fifteen, for 3 s in each 25 s (each at his own
  time), stands, points at the pitch and shouts. Not while his side celebrates or despairs.
  Checked by screenshot with the share turned up for the shot.
- Goal celebrations (new option match/celebration: "To the fans (v2)", default, or "Original";
  Options, Rules). The scorer runs to his own fans and celebrates there; his three nearest
  team-mates run with him and stand round him. The away fans are in their section of the first
  stand (70-92% along it, as the crowd draws it); the home fans: the nearer touchline, level with
  him, at least 160 px from the goal lines, the other side if that's the away section. Everyone
  then walks back for the kick-off as before (MatchView._fan_spot, MatchFlow.celebrate_to_fans).
  The crowd's cheering is the existing joy by section.
- Away section: already there (the away colours in their part of the first stand); checked on
  the screen.
- Kick-off pass (new option match/kickoff_pass, on; Options, Rules). Checked against the
  original ($132ca-$134c8, v1 OriginalKickoffActor): the human's short kick-offs are the table's
  soft taps, nearly square and aimed at no one, and control stays with the taker, so the man
  beside him treats it as a loose ball (the slide) and the taker can run on to it. With the
  option a short kick-off (table power 150 or less) is an ordinary pass (pass_to, as fire held
  with the stick) to the nearest team-mate within one direction of the tap, who gets control when
  it reaches him. Long kicks are unchanged; off, the original's. Test "kick-off pass".
- Values by age: the player file's birthdate column is now read (optional; dd-mm-yyyy or
  yyyy-mm-dd) and the year kept with the player (TeamFile.Player.born, carried like the overall).
  The value from the rating is multiplied by C26Market.age_factor (age = 2026 less the year
  born): 21 and under 1.35, 22-24 1.15, 25-28 1.0, 29 0.85, 30 0.72, 31 0.6, 32 0.5, 33+ 0.38.
  v2's figures, unverified. the owner needs to import his file again (Options > Teams) for the dates.
  Test in playerfile_probe.

## 7 December 2026 (later): the career rework (other countries, club choice, Import Data)

Full suite: 1005 checks, 0 failures; menu flow 164, 0 failures; new world probe 13, 0 failures;
every other stage passes.
- Career menu: the 1992 Goal! career is off it (owner: "drop the 1992 career"). CAREER on the
  main menu opens the 2026/27 career straight away. The 1992 career's code and saves are kept
  (its screens still open in the tests), only not offered.
- Other countries' careers (C26World, career26/c26_world.gd): every country in the imported
  OpenSWOS world file, built from it when the career starts (nothing new to import). Its leagues
  in order (Italy: Italy 1 and B only, its lower lists being regional groups; at most four),
  clubs moving between divisions by the real automatic places where known (Spain 3, Italy 3,
  Turkey 3, France 2, Germany 2, Portugal 2, Netherlands 1, Scotland 1; otherwise 2; play-offs not
  played), none down from the lowest. One national cup (Spanish Cup, German Cup ...; every club
  in round 1, byes for the strongest, single matches, extra time and penalties), a super cup
  from the second season, the top four "in Europe". Rules are kept in the career like England's.
  Strengths from the squads and, for Spain 1, France 1 and Italy 1, ClubStrength's reference.
  Budgets and prize money as England's (v2's figures; to judge in play: Madrid White start with
  about £430M). Engine changes: the cups come from the rules (England's FA/EFL unchanged), the
  super cup's second club from rules.shield_cup, ClubStrength.apply_career uses the first
  division's own reference. Test: tests/world_probe.gd (Spain season, promotion and relegation,
  the cup, saving; Scotland's four divisions; Italy's two), in run_tests.ps1.
- Club choice (owner: "see a club's squad and budget before taking the job"): CHOOSE A COUNTRY
  (England from the pack, then the rest) > DIVISION > CHOOSE YOUR CLUB (strongest first, squad
  value and budget) > the club's squad (overall and value) with TAKE THE JOB / BACK. The saved
  career is only replaced when the job is taken. Checked by screenshot (Spain, Madrid White) and
  in menu_flow. Screenshot flags: --screen=c26_club_list --c26-country=Spain
  --c26-club=w_spain_real_madrid.
- Import Data (owner: "move the importing out of the Career menu into its own section, with a
  CSV export"): a page of its own, from Extras and from the career menu: the 2026/27 pack, the
  squads (England, Europe, national teams), the player file, Export teams to CSV (every club,
  squad and player with edits: TeamCsv), Import the CSV, Open the folder. The career menu no
  longer has PACK and SQUADS. The player file can still also be imported from Options > Teams.

## 7 December 2026 (afternoon): added time, corner walk, offers for your players

Full suite: 1006 checks, 0 failures; menu flow 164; world 13; corners 8; market, data and every
match stage pass. Builds remade (tools/export.ps1).
- Added time (new option match/added_time, on; Options, Rules). The original's clock stops at
  every stoppage (out of play, set pieces, fouls; checked: MatchFlow steps it only in play, the
  goal and the walk back after a goal), so a half is all playing time. Now the clock shown runs
  on through the stoppages; when it reaches 45:00 (90:00 ...) the board shows "ADDED TIME +n"
  and the clock 45+1, 45+2 ... The half ends when the original's clock runs out, as before: only
  the clock shown changes. Not with the original look or the "original" clock style.
  MatchFlow._count_stoppage, clock_text, added_minutes. Test "added time" in run_tests.
- Corners (new option match/corner_walk, on): everyone but the taker walks from where he was to
  his corner cell (team states 1/2) while the taker gets ready, with the walk used after goals
  (_places_step), instead of being put there. Unverified: the original's own routine still isn't
  traced (it runs the players to their state targets); the walk is v2's. Test in corner_probe
  (19 of 19 away at first, all there before the kick).
  The taker waits until they are within 24 px of their cells (at most 250 updates, 5 s), so the
  box is full when the ball comes in (the run_tests corner check counts the players at the kick:
  12).
- Offers for your players (new option teams/computer_bids, on; Options, Teams). On each window
  day, after the computer clubs' own deals, a club may bid (4% each a day) for one of your
  players who would improve its weakest first-eleven position by 3+, if it can pay (70% of its
  budget): his value x 1.0-1.3, x1.5 if he's in your first eleven. One offer at a time, shown on
  the hub ("OFFER"; ACCEPT OFFER / TURN IT DOWN); CONTINUE stops when one arrives. Accepted: he
  goes, the fee comes in (as a computer deal, in the deals list). Turned down: that club won't
  ask for him again this window. Offers end when the window shuts. Saved in the career
  (offers, refused). v2's figures. Test in market_probe.
- The career hub's EXIT went to the old 1992 career menu: now the 2026/27 menu.

Not done from the list, needing the owner:
- LAN friendly: the match has one human side only; the other is always the computer's team code
  (GoalSimulation.opponents, from v1's rewrites). A friendly over the network needs a second
  human side first (a two-player match on one computer, which would also be a feature of its
  own), then the lockstep link. To agree before starting: is a two-player match on one computer
  wanted first?
- Career results played out (computer v computer): waits on the owner judging the cvc matches (a
  played-out match takes seconds, so a whole day of results would take minutes; perhaps only
  the player's division).
- Wages, loans and contracts: "if wanted".

## 7 December (evening): Edit Teams with a pad, suspensions, the GOALS! logo

- **Edit Teams** (owner: "goes wrong for me", no kick-off wanted, hard with a joypad):
  - The cause: opening the editor hid every child of the page, including the modern menu's
    animator node, which isn't a control. That raised an error and the editor never opened.
    Only controls are hidden now, and only the ones that were showing come back.
  - EDIT TEAMS is its own page (`edit_teams`): one list, no Home/Away, no pitch or Kick off.
    The list has focus, so A (or Enter, or a double-click) on a team opens the editor.
  - In the editor the grid has focus. A on a number starts changing it: left/right by 1,
    up/down by 10, then A or B to finish. A on a name or position edits it. B closes the editor.
  - The Value column is wider, so £106.7M is no longer cut short.
  - Menu flow test: a pad walk-through (4 new checks, 170 in all).
- **Suspensions in the 2026/27 career** (the owner's rule):
  - Two yellow cards in one match, then a red: banned for the next match.
  - A straight red: banned for the next 3 matches.
  - Bans are served in the club's next matches, in any competition, like injuries. The player
    is left out of the match squad. Bans carry over the summer.
  - The played match's cards come from the match. Made-up results get cards too: MatchDetails'
    figures, plus a second yellow for a booked player a quarter of the time. These are v2
    figures, unverified. Each result keeps its cards.
  - The squad, team and player pages show SUSPENDED n. The hub lists the club's suspended players.
  - World probe: 3 new checks.
- **GOALS! logo**: the title logo from the disk (goal.iff, "GOAL!") gets an S drawn in at
  runtime (ui/goals_logo.gd). It has the same slant, gold gradient and dither, black outline and
  grey edge, and the "!" moves right to make room. Nothing from the disk is stored. If the
  picture isn't the one expected, it is shown unchanged. Both menu styles use it.

- **Match report: saves and shots on goal** (owner: they showed "-" at half time):
  - A save is counted when a keeper's save ends with the ball still in play, or out for a
    corner. It isn't counted for a goal, or a goal kick (a shot wide).
  - Shots on goal are a side's goals (not own goals) plus the other keeper's saves. This is
    v2's measure; the original's counting isn't traced.
  - Cards and injuries now show 0 before the first foul, not "-".
- **Tiring** (owner: "players should get tired in games based on their fitness"):
  - The original's tiring was already in, but it stops at a top speed of 150, so a player
    loses only 1-5% in a match. Also, the kick-off reset after every goal and at half-time
    rebuilt the players at full speed.
  - New option, Tiring: "Stronger (v2)" (the default) or "Original". Stronger takes the
    original's loss twice over (TIRING_STRONGER 2), with a floor of 60% of the player's
    starting top speed, and keeps tiredness over kick-offs. These are unverified v2 figures.
  - Measured: by full time the hardest runners and lowest-stamina players are at 60-75%, the
    fitter ones at 85-95%. A substitute comes on fresh.
  - Injuries in fouls were already in (from the original), with the injured player slowed.
- **Marks over players** (option, on):
  - A small white square with a red cross while a player plays on injured.
  - A bar, yellow running to red, once he is below 88% of his top speed.
  - `--marks` forces some marks on for screenshots.
- **Substitutions** were already there: U, or a click of the left stick, at a stoppage opens
  the panel. A badly injured player is replaced automatically.
- **Values** (owner: Bereni's is too high): Bereni is overall 82, has no reference value and no
  birthdate in the player file, so his value is the rating's alone, £92.7M (his OpenSWOS price
  gives £4.1M). The rating curve climbs too fast above 80, especially for defenders.
  the owner chose both (3):
  - A value set by hand (`TeamFile.Player.value_set`, saved in the team edits as "value",
    carried into new careers like the other edits) wins over everything. It's typed into the
    Value cell in Edit Teams ("15m", "500k", "£15.5M"; empty works it out again; a set value
    shows a *), or comes from the value column of teams.csv on import (a figure other than the
    worked-out one is kept; an empty one is worked out).
  - Selecting a Value cell says where the value comes from: set by hand, the reference, or the
    rating with its factors, against the OpenSWOS price.
  - Defenders are now worth RATING_DEFENDER (0.7) of a midfielder or forward with the same
    rating. This is unverified; the Conini calibration (82, about £93M) stands. Bereni: £64.9M
    from the rating; less once a birthdate gives his age (29, x0.85), or set it by hand.
  - Data probe: value set in the CSV, money amounts read, the defender factor.
- **The keeper carrying the ball** (owner: "the goal keeper at the bottom the ball drags behind
  him"): the original puts a held ball 6-13 px up the screen from the keeper's feet, at his
  chest. In a turned view (the change of ends, the view across) that offset was turned with the
  pitch, so the ball showed below his feet, trailing. It is now drawn from his place with the
  original's offset for the way he is shown facing (MatchView._held_ball). Not yet seen in a
  picture: the owner to check.
- **Career pitches by season** (option, on): each career match's pitch comes from the month (the
  season's days spread August to May) and the country's climate.
  - In-between countries (England, Scotland, France ...): mostly wet or muddy in midwinter, now
    and then snow.
  - Cold countries (the east and north, Germany, the Alps): snow likely in midwinter.
  - Warm countries (Spain, Italy, Portugal ...): dry at the ends of the season.
  - The same fixture always gets the same pitch. The match screen still lets the player change
    it. Chances are v2's, unverified. World probe: Scotland in January about two-thirds wet,
    muddy or snow; Spain in August about half dry.
- **Tipping round the post** was already in (29 Nov), as an option that is off by default:
  Options > "Keepers sometimes tip hard, wide shots round the post for a corner". A third of
  hard, wide diving catches become a tip for a corner.

## 7 December (evening, after 1.2.0): LAN friendly, player 2's set pieces, editor, ratings

1.2.0 was committed (10a9950) but not released; all this is in 1.2.1, the release for the
Steam Deck (docs/release-notes-v1.2.1.md). Also in 1.2.1:
- **LAN friendly** (Extras > LAN friendly; Lan, scripts/net/lan.gd; lan_screen.gd). Two
  computers on one network. The host plays the home side (player 1) with its Single Match
  teams; the other computer plays the away side (player 2). Lockstep: both run the same match
  and swap each update's stick and fire 4 updates ahead (Lan.DELAY); an update runs when both
  have arrived. The host sends the set-up first: both teams as .tms data, its match settings
  (not the view ones, Lan.LOCAL_KEYS; the joiner's own come back after the match), pitch, wind,
  referee, toss, speeds, length. Half time: the second half starts when both have pressed
  CONTINUE. Every 50 updates each sends a fingerprint; "OUT OF STEP WITH THE OTHER COMPUTER" if
  they differ. ENet, UDP port 24680. Both need the same version.
  - Tested with two copies on this computer (--screen=lan --lan-auto=host /
    --lan-auto=join:127.0.0.1 --smoke=N): 9773 updates, 196 fingerprints, all the same.
  - Not yet: substitutions over LAN (the panel says so), the away player seeing the match from
    his end, a real network (firewalls may ask to let Goals! through), the Amiga-style screens.
- **Player 2's set pieces:** MatchFlow.player2/input2_*: player 2 takes the away side's
  kick-offs, corners, throw-ins, direct free kicks and penalties, and faces player 1's
  penalties in goal. Goal kicks and indirect free kicks stay the computer's (player 1's are
  automatic too). Keepers: player 1 doesn't steer his own keeper either, so nothing to add.
- **Team editor** (owner): each player's flag beside his name (country as the tooltip); shorter
  headings (Stam, Resil, Aggr ...; the full name while changing a value) so it fits the window
  again; Export CSV (this team, TeamCsv.export_team) beside Export .tms (the original game's
  file, for the Amiga game).
- **Overall ratings** (owner): on Pick Players (Ovr column) and on the team sheet before
  kick-off, with each team's overall (PlayerRating.team_overall: the starting eleven's average).
- **Substitutions moved to Start** (see below).
- **Team editor's Export .tms removed** (owner: no Amiga files needed, this is a PC, Linux and
  Steam Deck port). Export CSV stays; the game still reads .tms files from the disks.

## 7 December (later): match tuning, own goals, cards, competitions, subs on the d-pad

the owner's answers and notes after the computer v computer report:
- **Match tuning** (owner: goals and out of play "tuned and tested"): Options "Match balance",
  v2 (default) or Original. GoalSimulation.v2_tuning: keepers reach 18 pixels for a save
  (KEEPER_REACH 324 squared; the original's 12, $19416), and computer passes, long balls and
  clearances go up to 30 degrees astray and 15% long or short (PASS_ERROR). v2 figures, picked
  from batches of 20 computer v computer matches between random teams (normal length):
  - Original: 6.9 goals, 0.8 corners, 1.2 throw-ins, 2.7 goal kicks a match (30 matches).
  - 256 and 14 degrees: 4.0 goals, 2.4 throw-ins; 256 and 22: 4.6 to 5.2 goals.
  - 324 and 30 (chosen): 3.7 goals, 1.8 corners, 3.2 throw-ins, 2.8 goal kicks.
  - Check on 40 other matches: 3.05 goals, 3.0 corners, 4.1 throw-ins, 3.7 goal kicks a match,
    12 draws, 1 own goal in 122 goals; every match reached full time.
  The ball still goes out less than in real football: the computer players collect nearly
  everything. More would need changes to the computer's play itself.
- **Own goals** (owner: "lots of own goals ... sometimes the defender gets in the way too and
  confuses the keeper"): MatchFlow keeps a trail of who touched the ball (touch_trail). A goal
  the defending side only touched within DEFLECTION_WINDOW (50 updates, about a second) of an
  attacker's touch is the attacker's (deflected_from), as well as shots in off the keeper.
  Same option as before, reworded: "A shot that goes in off the keeper or a defender is the
  shooter's goal". Own goals went from 0.33 a match (5% of goals) to about 1 in 100 goals.
- **Cards** (owner: "lots of yellow cards, maybe check that"): checked. The original's draw
  ($18af4, OriginalReferee.discipline) over the 16 referees books about 20% of fouls and sends
  off nearly 30% (strict referees' red draw, or a warning then a card), in matches of up to 5
  minutes a half (A5-$308 at its floor of 100). Options "Cards": Fewer (v2, default) divides
  the [red, yellow, warning] draws by MatchFlow.FEWER_CARDS [20, 3, 3]: about 13% yellow, 3%
  red. Injuries unchanged.
- **Referee, pitch and wind in competitions** (owner: you can choose them, but shouldn't in a
  career, cup or league match; an option to allow it): the match screen's `locked`, set when
  OriginalAssets.competition() (league, career, cup, international, 2026/27 career) and the
  option "Choose the referee, pitch and wind in league, cup and career matches" is off
  (default). Shown, not changeable; the Options referee, pitch and wind settings and the career
  pitches still apply. Quitting the match screen now clears cup_match and intl_match.
- **Substitutions on the pad** (owner): first d-pad left at stoppages (in 1.2.0). the owner found
  it took over passing left at the kick-off and opened the panel ("could not get off it"), so
  after 1.2.0 it is Start (or L3, or U): at a stoppage the panel opens; in play or during a
  replay one is booked ("SUBSTITUTION AFTER THE REPLAY"). B, Start or U closes the panel. The
  radar size moved from Start to R3 only.
- Tests: own-goal credit, the fewer-cards draw and the keeper's reach (run_tests, 1010 checks).

## 7 December (night): computer v computer testing, flags, fouls, player 2 slides

- **Computer v computer batch** (owner: "run a computer to computer match against different
  teams and test everything"): 100 normal-length matches between random 2026/27 teams (clubs
  and national teams of every level). Every one reached full time; both sides always played the
  ball. Found and fixed:
  - No fouls ever: the computer's slides only tackled a human player, and the home computer
    side never slid. v2_ai_slide now works for either side (team_side); the home side's is
    GoalSimulation.v2_home_slide. Now 0-4 fouls a match, some injuries; no cards yet (too few
    fouls for the original's discipline points).
  - A keeper's own goal in about half the matches: a shot going in off the keeper was his own
    goal (the original's last-touch rule). Now the shooter's (MatchFlow.shooter_credit, option
    "A shot that goes in off the keeper is the shooter's goal", on). v2.
  - Still to decide with the owner (not changed, as it is the original's computer play):
    6.6 goals a match on average (home 28 wins, 8 draws, away 24 in the first 60), and the
    ball hardly ever goes out (2-8 throw-ins, corners and goal kicks a match; corners nearly
    never).
  - The batch runner: scratchpad batch.gd (not kept in the repo); a probe could be added.
- **Flags** (the owner's idea): every player's country from OpenSWOS (Nations). The numbers are
  named from the national teams' squads at the import (211 of 214; 99.9% of players). Kept
  as TeamFile.Player.nation (squads' "nat"), and in user://packs/nations.json with an index
  of names for older career saves. The bundled import's FORMAT is now 8, so the owner's build
  imports again by itself. Flags are v2's own simple drawings, about 150 countries; others get
  a three-letter tag. Shown in PICK/VIEW TEAMS (modern) and on a player's statistics page
  with the country's name.
- **Player 2's slide tackle:** fire off the ball (ball below height 12) slides, through the
  computer's slide code (contact, fouls). CVC probe: a check.

Next:
- the owner: try LAN between the PC and the Deck; substitutions over LAN; the away player's view.
- Flags on the Amiga-style screens (left out: the original's look).
- **After 1.2.3 (7 Dec, late; not committed):** the owner on the Deck: the player file imported
  but "a weird menu came up" (the system's own file dialog in Game Mode, through the portal);
  he quit, went back in and the players were there. Exports "don't work": they went to a hidden
  folder (user://packs/export) and Open the folder can't open anything in Game Mode. Now:
  - CSVs go to Documents/Goals (TeamCsv.folder(): ~/Documents/Goals on the Deck); Import
    teams reads teams.csv there (or the old place if it's only there); the team editor's
    Export CSV writes there too.
  - On the Deck the game's own file dialog (use_native_dialog off: main, import screen,
    options).
  - Extras has two pages: Import data (pack, squads, player file) and Export and import teams
    (export, import, open the folder; on the Deck it shows the folder's path instead).
  - README updated. Untested on the Deck.
- **To do (owner, 7 Dec):** all four done on 8 December (see that section).
  1. League and cup set-up: choose teams from any league or country (and random from all of
     them), keeping today's way of choosing from one league.
  2. The cup menu has an odd "add this league" option: look at it (wording or a leftover).
  3. Wages: Brian Marranden (88, one of the best) earns less than lower-rated team-mates.
     Cause: C26Market.wage() is worked out from the value, and the value has the age factor
     (0.6 at 31, 0.5 at 32), so older stars earn less. Fix: wages from the rating (and a much
     smaller age effect), not from the value.
     the owner's guide: Bruno is United's best paid in the real world; Mailia, Senso, Mbouli and
     Boulamans would never be on 300K+; 250K or more only for the world's best (Mballo about
     500K, Mouland 450K, Bellinskic 400K). Now (no player file): Bruno 88 at 32 GBP 148K,
     Canna/Mbouli/Senso 319K, Mailia 316K, Mareine 87K. Proposed (unverified v2 figures):
     these points, in between in proportion (owner: 85 about 180K): 91 530K, 90 450K, 85 180K,
     80 90K, 75 40K, 70 18K, 65 8K, 60 3.5K (so 89 about 375K, 88 310K, 84 155K, 82 120K); age (owner: "younger should not mean higher
     wages; 34 or older lower"): the same wage for any age up to 33, then 34 x0.8, 35 x0.65,
     36 and over x0.5 (v2 figures, unverified). Conini (85, 26, North London White) now 340K, would be 180K; and, as an addition (owner: "if a player is valued
     at over 100 million then they will be over 250k"), a value over GBP 100m means at least
     250K. With it, values come down so only the world's best (about 87+, or an outstanding
     young player) pass 100m: now Conini 85 114m, Canna/Mbouli 84 107m, Senso 82 107m, Mailia 81
     106m (real fees: Senso about 74m, Mbouli 71m, Canna 62.5m); the young players' boost
     (x1.35 at 21 and under) smaller. Aim: Senso or Mailia about 60-75m; above 91 the
     wage stops at 550K (Hano 92, 33: 550K; real about 400K: the owner may want 500K). the owner
     agreed the planned wages (7 Dec: "much better"): Bruno 310K, Conini 180K, Hano 550K; perhaps less in lower divisions (clubs' income).
  4. The lob (owner: "the button needs improving, I can't get it to lob high"). Now: the chip
     button (B / L, match_view CHIP_WAIT) only plays the original's chip gesture (stick one
     way, then the opposite way, without fire, within 20 px of a low ball), and the original
     chip is one fixed kick (OriginalShooting.chip: ground speed 400, upward 120000): always
     the same height and length, and it often doesn't come at all while dribbling. Ideas, for
     the owner to agree (a gameplay change: option toggle): hold the button longer for a higher,
     longer lob (two or three heights); the press kept until the ball is in reach rather than
     25 updates; a lob over the keeper when he's off his line.
- **1.2.2 and 1.2.3 committed (7 Dec, late).** 1.2.2: the list below (report, attendance,
  crowd, tired marks, player file columns). 1.2.3: ratings without a player file
  (ClubStrength._cap): each player eased (ease_down, from SOFT under the ceiling) under the
  lower of his club's ceiling (its eleven + 3 + 0.5 a point over 60, 5 to 16) and his
  division's (its average eleven + 10, more for leagues over 72, up to 16); the player file's
  ratings and player_ratings' named stars stand; run with the club scaling (Club strengths
  option). Measured without the file: best player First Division 92, Second Division 79, League
  One 74, Fourth Division 69, Spain 1 92, Spain 2 79, Germany 1 94, Germany 2 77, Italy 1 85,
  Netherlands 1 80, Scotland 1 75; nobody 80+ outside the top leagues (before: 30 in
  the Second Division, one 91). Derby's best 79 and 79 (were 87, 85). With the file: as before.
  the owner: lower leagues mostly not better than the league above, a few exceptions; a relegated
  club better than most of its new league (its club ceiling is higher). Values follow the
  ratings (Derby's 79: GBP 55.7m; the value curve doesn't know the league: maybe later).
  Release steps for both: docs/GITHUB.md. Items 1 and 4 below are done by these.
- **Where we stopped (7 Dec, late; the owner stopped for now).** To pick up:
  1. Nothing since "No Godot logo at start-up" (e8cda17, pushed, and the 1.2.1 release's builds
     replaced) is committed: the list below. The build in build/ has it all. Commit, the owner
     pushes, `gh release upload v1.2.1 ... --clobber`, then pscp the Linux build to the Deck
     (the repository is private, so curl can't download it; see docs/GITHUB.md).
  2. the owner to listen to the new crowd sounds (kick-off and save cheers, fewer chants).
  3. the owner to try a fresh import in Game Mode (move gamedata aside; steps in the chat of 7 Dec)
     and send the log if Find my Goal! files fails there again.
  4. **Ratings without the player file are far too high for lower leagues** (owner, playing
     Derbyshire White on the Deck: two players over 80 and worth over GBP 100 million). Cause: the
     Deck has no player file (user://packs/players.json, from the owner's spreadsheet; on the PC
     only), so the 2026/27 squads' ratings come from the bundled skills (v2 estimates by
     position, then scaled to club strength) through PlayerRating.overall. Measured on the PC:
     Derby's best with the file: Mottin 74 (GBP 23.8m), Cherne 73, Mainger 73; without it:
     Aboumang 87 (GBP 131.6m), Mainger 85 (GBP 114.4m), Cherster 81, Bereini 81.
     the owner's guide: top leagues' players mostly 70s and 80s, the world's best 90+, lower
     leagues lower; 80+ only for top players.
     To do: (a) quick: copy players.json to the Deck (same path under
     ~/.local/share/godot/app_userdata/Goal! v2/packs/); (b) the real fix: calibrate the
     no-file ratings by league level and club strength (check exact() and the bundled skills'
     scale: Derby's forwards have pace/finishing 160-177 of 200), and values from those, so
     the game is right for anyone without a spreadsheet. Needs a test over every league:
     average and top overall per division.
     the owner asked to build his players.csv (Downloads) into the game: it is the EA Sports FC
     player database (EA ids, playstyles, FC attributes; 19,789 rows), so it stays a local
     import only, never in the repository or a release. Then (owner: "don't bake it in, allow
     users to import it if they have it"): PlayerFile.import also accepts plain column names
     (COLUMN_NAMES: sprint_speed, ability_rating, keeper_diving ...) and dd/mm/yyyy dates;
     README "Your own player ratings". Imported the owner's myplayers_generic_attributes.csv on
     the PC (17,849 players; the old file kept as packs/players-before-7dec.json): Derby's best
     74, 73, 73, 72. The calibration must not copy figures
     from it either: v2's own scaling by league level and club strength.
- **After the owner's Deck test (7 Dec, evening; not committed yet):**
  - Match report in the modern style: no v1 ball; CONTINUE highlighted (AmigaScreen.pad_pointer).
  - Pick/View Teams: right on the squad list jumps to PICK PLAYERS, left goes back.
  - Crowd (crowd_atmosphere.gd): a cheer and applause at each kick-off and for each save (the
    original has no gasp sample, so the cheering swells); chants rarer (35-70 s), drums under a
    quarter of them, the bed's pitch swell smaller (the owner found odd cheers in play).
  - Tired marks from 0.85 of top speed (0.8 showed none in the owner's friendly; full-time energy
    0.7-0.95 with stronger tiring, depending on the teams' stamina).
  - Attendance on the match report (Stadiums, scripts/data/stadiums.gd): grounds from the owner's
    lists (England by club; Spain, Germany, France, Italy, Portugal, Netherlands, Sweden,
    Mexico, Brazil, Argentina matched to clubs by v2), else estimated from the home side's
    overall; 80-100% full. All v2 figures, unverified.
  - The keeper's injury: injuries only come from fouls (the $18bae check on the fouled
    player), so he was fouled, probably by a slide; the "IS HURT" message shows at the
    restart.
- **Deck import in Game Mode** (owner, 7 Dec): Find my Goal! files with Goal_v1.01_1817.lha in
  ~/goals failed when started from Steam in Game Mode, but worked in Desktop Mode (same file,
  sha1 9d12813e...; the same search finds it on Windows). Cause unknown: get the Game Mode
  run's log from ~/.local/share/godot/app_userdata/Goal! v2/logs/. Over SSH the game needs
  DISPLAY=:0 (Desktop Mode).
- Godot's logo at start-up turned off (boot_splash/show_image=false, black; the owner, 7 Dec).
- **Updates (owner, 7 Dec: to add and think about).** The game can't update itself; Steam
  doesn't update non-Steam games. Two ways, the owner agreed to the first:
  1. Update notice: at start-up ask GitHub's API for the newest release
     (api.github.com/repos/<owner>/<repo>/releases, pre-releases included while testing) and,
     if newer than config/version, say "Goals! x.y.z is out" on the main menu. An Options
     switch (off = no internet connection at all). Only works while the repository is public.
  2. Self-update (later, maybe): download the new build and replace this one after asking.
     Windows can't overwrite a running .exe (needs a helper step); a broken download must not
     leave a build that won't start (download beside it, check it, then swap).
  If the repository is renamed (Goal-Port -> Goals), use the new name; GitHub redirects the old.

## 7 December (late): two players, winter wind, keeper shadows, the owner's match notes

- **Two players on one computer** (owner: both this and LAN; this first):
  - Single Match: set the away side's C to J (PLAYER 2).
  - Controls: player 1 has the first pad (or WASD with Space or K); player 2 has the second pad
    (or the arrows with Numpad 0 or /).
  - Player 2 plays the away side's man on the ball, else the nearest one, through the computer
    side's own routines (OutfieldTeam.human, OriginalOutfieldActor._human_ground). The stick
    runs and dribbles. Fire shoots when within 380 px of goal and facing it; otherwise it
    passes to the nearest team-mate within 45 degrees of his facing; otherwise it kicks long.
    v2's choices.
  - The away keeper and the set pieces stay the computer's for now. Player 2 has no slide
    tackle yet.
  - CVC probe: a scripted player 2 plays a whole match.
- **Computer v computer, to watch:** Single Match, set the home side's J to C.
- **Winter wind in the career:** each career match is windy by the part of the season:
  45% in midwinter, 30% in the autumn months, 15% at the ends. The same fixture is always the
  same. Part of the "Career pitches and wind by season" option. v2 figures.
- **Keeper shadows** (owner: a green keeper's shadow was green): the original draws the keeper's
  kit in the shadow colour, so recolouring the kit recoloured the shadow. Shadow and kit are
  now told apart by shape (V2KeeperKits.recolour). Checked by eye on every pose.
- **Tiring** (owner: bars too big, too many by half time, some back at half time):
  - The bar is 9 x 2 and shows below 80% of top speed (was 13 x 3, below 88%).
  - At half time each player gets half his lost speed back (HALF_TIME_REST, v2).
- **Keeper tips** (owner: "100 miles per hour"): the tip now goes straight to a point past the
  post at 45% of the shot's speed, 1.5-3.5 px an update. It used to be sent across in the
  updates left before the line, very fast near it.
- **Slide after the kick-off** (owner: "when i kick off and press fire the player slid tackles
  for miles"): the press that took the kick-off was read again when let go, as a tap for a
  slide. It is now used up (V2Slide.consume_press). Main tests: a check.
- **Substitutions:** U, or a click of the left stick, in play now books one, and the panel
  opens by itself at the next stoppage (pressed again, it is called off). At a stoppage it
  opens at once.
- **Cup rounds page:** the shaded "not drawn yet" row is the round your club enters; it
  now says "yours among them".
- **Referee, pitch and wind in League, Cup and career matches** (owner: can't choose): every
  kind of match opens the same match screen. The tests change all three on it, so the owner has
  been asked for a picture of what he sees.

Next:
- Player flags in squad lists (the owner's idea): the OpenSWOS files give each player a
  nationality number, which can be matched to countries from the national teams' squads.
  Flags would be drawn simply by v2 (nothing copied). Needs the nationality kept in the
  squads, so a re-import of the world file.
- Player 2: the away keeper's throws and kicks, set pieces, and slides.
- LAN friendly after two players (plan below).

## 8 December: smoothness, shots that connect, the lob, wages, picking teams

Committed as **1.2.4** with the "After 1.2.3" Deck changes above (release notes
docs/release-notes-v1.2.4.md; push, tag and release steps in docs/GITHUB.md).

- **Smoothness** (owner: "check the game and match run very smoothly and no slowdowns"). New
  `--perf=SECONDS` on the match scene (with --cvc the computer plays both sides) prints frame
  times, the simulation update, _draw by section and the renderer's CPU and GPU time, then quits.
  Measured on the PC (windowed, 60 Hz, computer v computer, 60 s):
  - Before: _draw 9.2 ms a frame, 7.9 ms of it the two goals' nets (about 650 small draw calls
    a goal, every net point worked out up to six times, both goals drawn even off screen);
    render CPU 2.4 ms; a 60-80 ms hitch whenever a player first came into view (his skin and
    hair sheet made then, Looks.recolour over every pixel).
  - Now: _draw 1.4 ms (nets 0.2 ms), render CPU 0.6 ms, simulation 0.7 ms an update; no late
    frames in 60 s, slowest frame 18.9 ms (at 60 Hz, 16.7). Zoomed out (both goals in view) the
    same. One 37 ms frame remains at the walk-out's first frame (kit numbers' first set-up),
    before play.
  - How: v2_goal.gd works each panel's points out once and draws its fill in one call
    (RenderingServer.canvas_item_add_triangle_array); goals out of view aren't drawn; looks
    (Looks.plan/planned) find each sheet's skin, hair and eye pixels once, and each player's
    look is made one a frame as soon as it's known. The nets look the same (screenshots
    compared). The Deck's CPU is slower, but these costs are now a small part of a frame there
    too. the owner to try on the Deck.
- **Shots that connect** (owner: "the ball connects to the player ok for shooting"): a fire tap
  only kicked if the ball was within 20 px at the moment it was let go; dribbling at speed the
  ball is 20-25 px ahead about a third of the time (measured), so about a third of shot taps
  did nothing. Now a tap let go with the ball within 45 px waits up to 12 updates (a quarter of
  a second) and kicks as soon as the ball is in reach (GoalSimulation.v2_tap_wait). v2,
  option "A fire tap just before the ball reaches the player still shoots" (on).
- **The lob** (item 4): the cause of "can't get it to lob high": the original's aftertouch dips
  a chip while the stick is held towards where it's going (LIFT -5500), which is how anyone
  aims a lob, so it barely left the ground. Now (option "Chip button": Hold for height, v2,
  default; Original chip): B or L, tap = the original chip (about 27 px high, 325 px long),
  hold 0.2 s = high lob (about 58 px, 420 px), 0.5 s = highest (about 74 px, 500 px). The higher
  two ignore the dip from the stick (bend and pull-back lift still work). The request waits up
  to 1.5 s for the ball to be in reach. Three small bars over the player fill as it's held.
  Over LAN the lob goes with the inputs. Heights and lengths are v2's (unverified). Test: run_tests
  "lob: the highest rose to 74 px".
- **Wages** (item 3, as agreed): C26Market.wage(player) from the overall rating (the agreed
  points), age 34 x0.8, 35 x0.65, 36+ x0.5, at least £250K for a player valued over £100M.
  Values lowered (the owner's aim: only the world's best over £100M): £55M at 80, 8.5% a point to 87
  (£100M), then 10%; young players' boost 1.15 (21 and under) and 1.05 (22-24). Without the
  player file: Bruno 88 £312K (value £45M), Conini 85 £180K (£84M), Hano 92 £550K, Senso 82
  £119K (£68.5M), Mailia 81 £103K (£68.9M), Canna/Mbouli 84 £157K (£77M), Bellinskic 90 £450K
  (£138M), Mouland 92 £550K (£189M). Not done: less in lower divisions; keepers earn as
  outfield players of the same rating (the owner to say).
- **Picking teams** (items 1 and 2): the picker already kept teams chosen when changing
  country or division (now said on screen). New RANDOM, ANY: from every country's teams;
  RANDOM HERE is the old RANDOM. The Cup's "ADD THIS LEAGUE" is now FILL FROM HERE (the
  division's strongest teams, up to the places left); in the League ADD THIS DIVISION; while
  searching ADD THESE TEAMS. Original style: Shift+R picks from all lists. Buttons fit small
  windows. Menu tests: both checked.
- Tests: run_tests all pass (1013 checks, menus 172), v1 equivalence PASS.

Next:
- the owner: play a match on the PC and the Deck (smoothness, shots, the lob button and its bar);
  check wages and values in Edit Teams and the career; try RANDOM, ANY in a cup.
- The version is shown on the title screen (GameData.version(), from config/version), bottom
  right in both menu styles (owner, 8 Dec). Part of 1.2.4.
- the owner: push, tag and release 1.2.4 (docs/GITHUB.md), copy the Linux build to the Deck.
- the owner to decide: keeper tips over the bar and onto the post or bar, and keeper tips on by
  default; wages lower in lower divisions; keepers' wages.

## 8 December (later): the original's crowd, heads and stars, the moving formation

the owner: "check the crowd sounds with the original": no gasp at a near miss, the save gasp late,
the kick-off sound wrong, crowd sounds cut off; heads on Pick/View Teams and the player view;
stars for 85+ (bronze, silver, gold; 90+ spinning or flashing); the tactics pitch's icons to
move; an odd crowd sound before the match; the opponent on the ball not named at the top.

- **The original's crowd, traced in the SR listing** (now the default; Options > Sound > Crowd
  "Original", or "v2" for the earlier crowd; settings match/crowd_style):
  - Kick-off ($13fcc): no cheer. Two murmurs start, effects 21 and 22 (bongo3, a low rumble),
    the second half a second later.
  - Every second update ($1402e): the excitement aims at 10, or, when the ball is in the half
    the last kicker's side attacks, 10 + (640 - (|x - 456| + distance to that goal line)) / 8
    (10-64); it moves one step a check. Murmur volume = excitement + a random wobble 0-10,
    periods 750 and 825 less 1.5 x excitement. A 30-in-1800 chance of a random sound from the
    table at A5-$3bea (chant4, chant7, cheersv2 once each, hitpost1 nine times, and samples 16
    and 17, not on the disks, so silence, eighteen times).
  - Saves ($1a0ac/$1a132): whistles, effects 33 and 34, at the keeper's touch (MatchFlow
    crowd_events "save"; was v2's applause when the save ended, so late).
  - Near miss ($175e6): over the end line with x 372-540 and under 56 high: effects 33 and 34,
    or 35 and the horn (36) if the kick was within 144 px of that goal.
  - Post or bar: half the time the crowd's "oooh" (chant10), already played as the original.
  - Unverified: that the murmurs loop (the effect record's later segments aren't decoded), and
    the wobble's step (+-1 a check).
  - Not cut off: SoundBank plays the crowd's samples on four players of their own, so a kick on
    the same Paula channel doesn't stop them (the original's four channels did). The crowd's
    reactions each take a free player of six.
- **Odd sound before the match:** it was v2's crowd (cheering and applause at the kick-off,
  and its bed starting while the team sheet was up). Original crowd: nothing before the
  kick-off whistle. v2 crowd: silent until the kick-off.
- **Opponent's name:** the name at the top is the opponents' player on the ball (or their keeper
  holding it), in their colour in the bar HUD; otherwise your controlled player as before.
- **Heads** (scripts/ui/player_faces.gd): the disk's standing player, head and shoulders, in
  his skin, hair and eyes (Looks; his set look first) and the team's shirt colour, by each name
  on the modern Pick/View Teams, Pick Players and the statistics card. The original-style rows
  are 7 px high, so no heads there.
- **Stars:** 85-86 bronze, 87-88 silver, 89 and over gold; 90 and over turns and glints. Both
  menu styles, squad and Pick Players lists, and the statistics card.
- **Moving formation** (both styles, with menu animation on): a ball goes round the pitch and
  the players move to the tactic's spots for its zone (the 12 loose-ball zones the match uses,
  OriginalTactics), so each player's area shows. Still pictures as before.
- Tests: run_tests all pass (1013 checks, menus 172; the sound check now wants the murmurs),
  v1 equivalence PASS.

Next:
- the owner: play a match and listen: the murmur rising near the goals, gasps at saves and near
  misses, nothing odd before the kick-off; look at Pick/View Teams (heads, stars, the moving
  formation). Pick/View Teams: done (owner, 10 Dec).

Then (owner: "yes to all those questions", and "create a new release"):
- **Keeper tips on by default**, and now three kinds (OriginalKeeperActor; option
  match/keeper_tips, tip_chance 33): a high shot (18 px or more up) is tipped over the bar (3 in
  4) or onto it; a wide low one round the post (3 in 4) or onto it. The tip's lift is found by
  trying the flight with the ball's own steps, so the ball is 46 px up at the line (over; the
  bar's top is 36), 32 (the bar) or 12 (the post, aimed at its middle). Checked in computer
  matches at --keeper-tips=100: heights at the line as aimed. The run_tests save-on-the-line
  check runs with --keeper-tips=0 (it checks the original's save). v2's figures, unverified.
- **Wages:** keepers WAGE_KEEPER 0.7; divisions WAGE_TIER 1.0, 0.55, 0.3, 0.18 (tier 1 the top).
  The tier is the club's division in the world file (C26World.tier_of: "England 2" is 2; Goal!
  disk teams 1), in the career the club's division this season. v2's figures.
- **Release 1.2.5** (docs/release-notes-v1.2.5.md, docs/GITHUB.md): committed, builds made;
  the owner to push, tag and release.
- Tests: run_tests 1014 checks (a new wage check), menus 172, all pass; v1 equivalence PASS.

Then the owner's notes after 1.2.5 was released (all in 1.2.6; 1.2.5 is tag v1.2.5, commit 95ea5e0):
- **Sound driver** (SoundBank, from SR $a6a2/$a86c, read this time): an effect is a chain of
  18-byte segments from record +4 (flags, sample, updates the sample plays, period from/to/
  updates, volume from/to/updates, start). The sample loops (Paula repeats it) for its time,
  then flags & 3: stop, next segment's sample, again, first; pitch sweeps chain on flags & $0c,
  volume on & $30 (hold, next, again, first). Priority: a sounding effect with a lower priority
  number isn't interrupted. Callers can hold a voice's period or volume ($26/$28: the crowd's
  murmur). Traced: effect 33 (save whistles) lasts 5.3 s and fades, 3 (chant4) 12 s, 28 (kick)
  0.1 s. Before, only segment one played, once. Assumed: 50 updates a second (vertical blank).
  the owner to judge whether it now sounds like the original.
- **Free kicks:** OriginalFreeKickAIShot made its pass inside assert(), which release builds
  leave out: in the exported game the computer never kicked its free kicks (the taker ran on).
  Fixed there and in three roster sweeps (not used in matches); run_tests now fails on an
  assert that does work.
- **Kick-off pass:** the team-mate is looked for in the stick's direction (before, the tap's,
  nearly square in the original's table), the nearest with the stick centred, within 240 px.
- **Pauses:** a corner off a keeper's touch in the last 100 updates waits 90 more (SAVE_PAUSE);
  option match/long_celebration (on) adds 150 updates of celebration before the scorer's name
  and the replay.
- **Tunnel:** players are drawn 40 px into the tunnel, darkening (MatchFlow.tunnel_shade), then
  hidden; the same coming out.
- **Ratings page** on the match report (MatchFlow.player_ratings; keepers +0.25 a save).
- **Single Match away:** home C, away J swaps the sides (OriginalAssets.single_swapped; player 1
  is always side 0); OriginalAssets.home_side() for the crowd, stands and team sheet.
- **Match report CONTINUE:** fire went to a hidden pointer in the modern style; now fire, K or
  any pad button goes on.
- **Shirt numbers** (match/kit_details) off by default.
- **Not reproduced:** "they just fouled me but they got the free kick". A long scripted match
  gave every free kick to the side fouled. the owner: what did the FOUL message say (who on whom)?
- Tired players: Options > Rules > "Marks over players" (on by default) shows a small bar over
  a tired player, red when very tired.
- the owner may send menu music as a WAV (his own) to add to the menus.
- Later the same evening (1.2.7; 1.2.6 is tag v1.2.6, commit a586615): option match/skill_effects (passing stray from the
  passing skill, shooting skill counts more, harder shots from good shooters; GoalSimulation);
  match/penalty_pause (150 updates, then a whistle); the crowd's murmur from each half's start
  ($1054c is the match loop, once a half: $13fc6 then, not at kick-offs), stopped at half time;
  Paula stereo (buses PaulaLeft/Right, option sound/stereo, 70 default: WinUAE's default
  separation, assumed) and samples held x4 (no smoothing); celebration timing fix (the
  scorer/replay checks subtracted celebrate_extra); team badges (PlayerFaces.team_badge) and
  team-sheet flags; long kicks stray at most 20 degrees and never backwards; face 1 always blond.
- 1.2.8 (1.2.7 is tag v1.2.7, commit ee693bb). Levels (owner: "the game is just too fast at higher levels ... harder teams pass the ball
  quicker and shoot better and make better decisions"): option match/levels "v2" (default):
  OriginalAssets.effective_speed maps the speed setting to V2_LEVEL_SPEEDS [195 210 225 235 245]
  (the original 150 200 250 300 320); GoalSimulation.v2_levels moves each computer team's
  difficulty by LEVEL_DIFFICULTY [20 10 0 -12 -25] (lower chases more, $1ab7e) and scales its
  pass error by LEVEL_PASS_ERROR. Tests set OriginalAssets.level_style = "original" (captures).
  match/career_level (2) for both careers (before: always 250). v2 figures; the owner to judge feel.
- Wrong-side free kick: likely the 1.2.5 free-kick bug (the computer never kicked, so the free
  kick was set up again after SET_PIECE_LIMIT). Check in 1.2.6.
- the owner's throw-in bug ("he threw it and it just spun on the spot and no player could get the
  ball"), 9 Dec: the pass_to suspicion was wrong (46 computer throws in 40 matches, none stuck).
  Cause: a human throw at the aim's limits (along the line, lowest power; e.g. yaw 5, power
  100) on the left touchline drops at x -2 to -9, outside the pitch. The boundary stays status 1
  from the throw ($9fbe flags a touchline only from status 0), so no new throw-in comes; v1's
  lab clamp keeps the human's player 6 px inside the lines, so he can't reach a ball at -9, and
  running at it only pushes it further out. Fix (v2 option match/throw_retake, on; Options >
  Rules): if the ball is still out THROW_RETAKE (50) updates after the release, the same side
  throws again (MatchFlow._retake_throw). The original's own handling of this case is untraced.
  the owner to agree the rule. Probe: tests/throw_probe.gd [matches] [human|extreme].
- LAN, 9 Dec: the away player (Lan.role "client") sees the match from his own end: match_view's
  _ends_swapped = (swap_ends and second period) XOR client, so the existing change-of-ends view
  (pitch, poses, radar, arrows, the stick) does it. Drawing and input only; two copies over
  localhost, 3000 updates: 71 fingerprints compared, none different.
- Sound, 10 Dec (owner: "sounds like it's in slow motion ... the crowd ... need to be
  singing/cheering and get louder as the team attacks the opposition's goal, hit a post, keeper
  saves, goal scored"):
  - **Bug since 1.2.6:** SoundBank stores each sample value HOLD (4) times but set pitch_scale
    for the unheld rate, so everything played 4x slow. SoundBank.pitch_for() now includes HOLD;
    run_tests checks period 428 plays at 8287 Hz. (The 8 Dec descriptions of bongo3 as "a low
    rumble" were heard at 4x slow.)
  - **Stadium crowd** (match/crowd_style "stadium", the new default; "original" and "v2" kept):
    the original's crowd (murmurs, reactions, random sounds) under v2's cheering bed (cheersv2 x2
    at 8050/8500 Hz, nearclap at 8287 Hz, assumed), its swell from the original's excitement
    (0.3 + e x 0.7 for the home side on the ball, 0.4 for the away), songs (chant4, chant7,
    drums 2 in 5) every 25-50 s and up to 3x as often while the home side presses, two more
    songs after a home goal's chant, the post or bar (effects 39-42, now a crowd event "post")
    swells to 0.9 with a cheer and applause 0.8 s later, applause at near misses and saves.
    v2's mix, all figures v2's; presentation only.
  - Tests: 1015 checks pass.
  - the owner to listen: the effects' speed against the original, and the Stadium crowd.

## 10 December (evening): the owner's notes after playing 1.2.8 (for 1.2.9)

- **Keeper's ball at his feet after a diving save:** with the ends changed, _held_ball drew a
  caught ball at its place on the pitch, turned with the pitch, so the original's "up to his
  hands" offset (-5 to -20 px) pointed down. Also PoseTurn.half_turned took the turned frame's
  anchor from low_diving for high dives too (they share poses). Now PoseTurn.save_frame/
  save_ball/half_turned(raw, kind) use the save's own table (the draw entry carries "save":
  save_kind) and the ball offset of the frame actually drawn. Screenshots: top keeper first half
  and bottom keeper second half, ball at the hands end of the lying sprite (keeper.iff 652/658).
  Check "keeper's caught ball with the ends changed".
- **Crowd sounds cut off** (save cheer): stadium cheers and applause (cheersv2, nearclap) now
  loop, hold SWELL_HOLD 1.2 s and fade over SWELL_FADE 2.8 s; songs and the horn fade over their
  last END_FADE 1.5 s (crowd_atmosphere._fade_tick). v2's figures.
- **"I got fouled and one of the opposition just ran off with it":** the original's referee
  only gives a foul when random % 100 < his threshold ($180d6), from the disk's referee table:
  50 (D.Allison) to 95 (J.Marrald, R.Milford); otherwise play goes on and the loose ball is
  anyone's. So this is probably the original's behaviour. Asked the owner: was "FOUL" shown? Does he
  want an option (e.g. the referee sees every foul, or the side fouled keeps the ball)?
- **Kick-off pass:** probe (MatchFlow + simulation, Granite City Red): the taker (9) at (457,697), the
  man beside him (7) at (432,708). Stick left, up-left or centred: pass to 7, who gets it 10
  updates later, also with the stick held on after the kick. Right: passes to 2 behind-right
  (nobody to the right). Up: the long ball. Not reproduced; asked the owner which way he pushes and
  what the ball does. Note: a team-mate closer than 16 px is never chosen.
- **"People watching the crowd don't look right":** asked the owner (the police and stewards facing
  the crowd, v2_touchline.gd?) for a screenshot.
- Tests: 1016 checks pass. Release notes started: docs/release-notes-v1.2.9.md.

## 11 December: the owner's list after 1.2.9 (for 1.2.10)

- **Kick-off pass, the receiver kicked it at once:** reproduced (tests/ko_pass_probe.gd). The
  simulation doesn't run during the kick-off, so the press that took it looked fresh when play
  started; letting go was a tap, and the tap buffer (V2_TAP_BUFFER, 12 updates) shot with it as
  the pass reached the receiver (10 updates later). Now GoalSimulation.use_press() marks a press
  used by a human set piece (kick-off, corner, throw-in, free and goal kicks) as held from before
  ($1ad32's rule): held on, it still traps; let go, it is no tap. run_tests checks the receiver
  keeps the ball.
- **Fouls: 10 yards and a pause** (v2 option match/free_kick_distance, on; Options > Rules):
  the side not taking a free kick is moved out to 105 px (the ten-yard wall option's scale) and
  held; the human's indirect free kick waits 55 updates with the taker at the ball, then the
  other side is kept back until the ball moves (or 250 updates). Before: the human had the ball
  at his feet at once with nobody moved, and the human's players stayed put at the computer's
  free kicks. 2 checks.
- **Team names in the messages** (option match/team_names, on; Options > Screen): "THROW-IN TO
  GRANITE CITY RED", "GOAL! - GRANITE CITY RED" (MatchFlow.names from the teams). Scripted tests keep PLAYER 1.
- **Keepers always dark green:** that is the original (one green, keeper.iff); v2's "varied"
  keeper kits (29 Nov) is now the default.
- **People by the stands looked like players:** they were the player sprite with a coloured
  shirt (short sleeves, shorts, socks). V2Touchline.coat_sheet() makes a long-sleeved hi-vis coat
  (police yellow, stewards orange, a reflective band) over full-length dark trousers, from the
  sheet's indices (rule in its comment, checked by eye; tests/sheet_dump.gd prints the indices).
  They now patrol slowly (0.3 px an update, up to 110 px either way of their place).
- **Crowd too small next to the players:** at crowd size 1.0 a fan's head is about two thirds
  of a player's; 1.4 matches it (screenshots); 1.4 is now the default (Options > Looks).
- **Ratings: time on the ball and passes**, and **each player's figures at full time:**
  MatchFlow.player_stats counts, in open play, time on the ball, passes and passes completed,
  shots (kicks towards goal from within 420 px at 5 px an update or more), the ball won and lost;
  the rating uses them (weights in player_ratings). On the ratings page a player is chosen (the
  pointer, or the stick in the modern style) for a page of his figures. tests/ratings_probe.gd
  prints a computer v computer match's.
- **Sound** (recorded and analysed: match.tscn -- --record-audio=<wav>, tools/analyse_sound.py):
  - the "high pitch echo" and "crowd on a loop": the original's murmur (effects 21/22) loops
    bongo3, a 0.4 s drum sample, all match, up to full volume near goal (a 108 Hz tone in 51 of
    61 half-second windows, 87% of the energy; the loudness repeating every 0.37-0.53 s at
    correlation 0.9); v2's Stadium bed looped cheersv2's 2.4 s; the original's random crowd
    sounds loop chant7's 1.3 s for up to 6 s; and the mix clipped for seconds (the goal roar).
  - The Stadium crowd (default) now has a generator (audio/crowd_noise.gd): a noise roar in a
    crowd's band, brighter and louder as the excitement rises (4x the loudness at full), grains
    of cheersv2 and nearclap from random places at varied speeds, swells that rise and die away.
    No murmur, no random looped sounds; saves and near misses: the "oooh" (chant10) then
    applause, not the original's whistles. Songs, drums, horn and the goal roar stay. A hard
    limiter on the master bus (SoundBank._limit_master). The recording after: no steady tone,
    no repetition (best correlation 0.06-0.09), no clipping. "Original" and "v2" crowds unchanged.
  - Cost: 3-6% of a desktop core (tests/crowd_noise_probe.gd); to check on the Steam Deck.
  - the owner suggested real recorded crowd samples: possible as v2's own files if they are free to
    use (CC0); not done, the owner to say if wanted.
- **World Finals and European Finals:** a start: a full stadium (unless Options has the original ground),
  each nation's fans along half of each stand, four times the flags (12%), and the walk-out
  announces the match first ("WORLD FINALS GROUP A", "EUROS QUARTER-FINAL", Tournament.occasion).
  the owner then said (11 Dec): he meant the menus: "the presentation area when you go into
  International ... it's awful presentation, no team ratings, kits, flags, it just all a bit
  flat and boring".
- **International screens, modern style** (ui/modern/modern_intl.gd; the original style keeps
  its lists): the menu shows the World Finals and the European Finals as cards (a trophy drawn by v2, the
  format, the eight favourites' flags and ratings) and the tournament in progress (your flag,
  the next match). Choosing a nation: cards (flag, name, confederation, rating) sorted strongest
  first, tabs (in the tournament, all, each confederation), typing searches, and a panel for the
  nation in focus (big flag, rating, home and away kits, its best players, PLAY AS ...). The
  hub: your flag, the next match as flag v flag with ratings, the groups as twelve (six) cards
  with flags and the places going through marked, or the knockout as a bracket from both sides
  to the final (third place under it); the champions get a banner with how the final went.
  Arrows move to the nearest choice; fire, Escape, PgUp/PgDn as elsewhere.
- **Flags** (ui/nation_flags.gd): all 211 nations, v2's own simple drawings from short recipes
  (stripes, crosses, discs, stars, crescents, the Union Flag ...): coats of arms and fine detail
  are simplified to plain shapes. Painted at 360x240 and halved smoothly, 1.8 ms each, cached.
  tests/flag_sheet.gd draws them all on one picture to check by eye; tests/intl_demo.gd writes a
  part-played tournament for screenshots (--screen=intl_table --intl-file=...).
- **1.2.10 built** (11 Dec): version 1.2.10, both builds made (tools/export.ps1, the exe's smoke
  OK), release commands in docs/GITHUB.md; the owner to release and test on the Steam Deck (the new
  crowd sound's cost there, the International screens at 1280x800).
- Tests: 1019 checks pass; MENU FLOW 188 (new: International in the modern style, choosing
  England by typing, the hub's knockout and SKIP; the three screens in both styles).

## 12 December: the owner's list after 1.2.10

- **Passes in the player figures** ("passing player stats not working"): two faults in
  MatchFlow._track_stats. (1) The human side's passes and kicks were never counted: the check
  was last_kick_frame == frame, but the simulation adds one to frame at the end of its update.
  (2) Every computer pass counted as completed: the computer team's owner moves to the receiver
  as soon as the pass is played, and that counted as the receiver's touch. Now a touch is the
  player on the ball (within 16 px), a touch/kick/pass/header event, a keeper's or a slide's;
  any kick that isn't a shot counts as a pass (in Goal! a tap to a team-mate is the usual pass);
  a pass played on first time ends the one before (completed if the same side); a ball counts
  as won only if the side that took it still has it 10 updates later (a loose ball bouncing
  between a keeper and a forward counted every bounce); a shot the keeper catches isn't the
  shooter losing the ball. New tests/human_pass_probe.gd (scripted human; in run_tests.ps1).
- **Man of the match** ("usually always goes to a player on the winning team"): the winners'
  best rated player (a shoot-out's winners too) unless a loser was rated 1.0 or more above him;
  a draw: the best rated (MatchFlow._motm_index, MOTM_LOSER_MARGIN). The ratings list marks
  him (motm), and the report's star and MAN OF THE MATCH follow it. The career's made-up
  results (C26Career.pick_motm) already weight the winners 2x and the losers 0.3x.
- **Tactics and line-ups remembered** ("remember the last game's selected team and tactics and
  not reset every time"): PICK/VIEW TEAMS changed a copy for that match only. Now each team's
  choice is kept (Settings match/lineups, by team spec) and used the next time that team plays
  in any match picked from a team list (Single Match, League, Cup, International); not the
  2026/27 career's squads (the career's own). A saved line-up whose players no longer match the
  team (edited, new squad) is ignored. The team files are unchanged. Off in tests
  (OriginalAssets.remember_lineups, turned on by main.gd). The Single Match screen's J/C for
  each side is remembered too (match/controllers). The Single Match teams were already kept.
- **Keeper kit shadow bleed** (a coloured keeper top): V2KeeperKits.recolour worked in 16 x 24
  cells, so a dive 32 px wide was split in two (shirt left green, shadow coloured at the join),
  and the column rule looked all the way down (shadow under a diving body coloured when a hand
  or boot was lower). Now cells the keeper's body (black or skin) runs across are one pose, and
  the column rule stops at a gap. Checked by eye on every pose in pink (a scratch dump). Small
  leftovers: a line of shadow under a few crouching poses, a 1 px strip beside the outline in a
  few standing ones (kit and shadow are one colour on the disk, so the split is a guess).
- **Crowd size:** the default has been "Biggest" (1.4) since 1.2.10; a value chosen before in
  Options > Looks stays.
- **Recorded crowd sound:** the owner found four ZapSplat MP3s ("crowd sounds/", 48 kHz stereo,
  54-105 s). Kept out of git (.gitignore: "crowd sounds/", game/audio/crowd/): bundled in his
  builds only, like the 2026/27 pack. ZapSplat's Standard licence (8 May 2026, the owner pasted it):
  games allowed; free accounts must credit "ZapSplat" wherever reasonably possible (credits,
  README, release notes); never share or redistribute the sounds themselves (so never in the
  public repo; inside the built game is fine). The game must work without them (others building
  from the repo won't have them): the generator stays as the fallback. ffmpeg installed (winget Gyan.FFmpeg). Loudness mapped; 16 candidate clips cut to
  "crowd sounds/clips/" (list and times in CUTS.txt) for the owner to listen to and pick.
- **Recorded crowd in the Stadium crowd** (audio/recorded_crowd.gd, from crowd_atmosphere.gd):
  clips in game/audio/crowd/ (never committed; in the owner's builds; the exports' all_resources
  takes them), loaded if there; without them the crowd is as before. The bed: Saxony Bulls's first
  20 s (owner: "good for the normal background ambience"), the only bed, on two players, each
  part from a random place, crossed over 2.5 s at equal power; louder with the excitement, dips
  under a goal, cheer or song. The build-up (West London Blue 46.5-59 s) fades in above level 0.45 (the
  roar of an attack). One-shots fade in (0.15 s) and out (1 s); a second of the same kind fades
  the first out. Home goal: goal_1 over the disks' roar and horn. Saves and near misses: a
  recorded "oooh" with the disks' chant10 at half under it, then recorded applause with the
  generator's. Songs: half recorded, half the disks'. A foul (new crowd event "foul" from
  MatchFlow._foul): the original's whistles (33 and 34; one for a home foul), the roar up, and
  boo_n.ogg if there is one (none yet: the owner to find a booing recording). The generator stays
  under at 0.7. A 2.5-minute recording: no clipping (peak -0.5 dB, the limiter), no sudden
  drops; preview in "crowd sounds/preview_test_match.mp3".
- the owner said he removed some clips and renamed one, but "crowd sounds/clips/" was unchanged
  when checked (12 Dec): to ask which.
- Tests: 1020 checks pass (new: remembered line-ups); human passes probe; MENU FLOW 188; all
  others pass. run_tests.ps1 now fails if run_tests.gd doesn't load (a parse error used to
  print nothing and still pass).
- **1.2.11 built** (12 Dec): version 1.2.11, both builds made (tools/export.ps1, the exe's smoke
  OK), release notes docs/release-notes-v1.2.11.md, commands in docs/GITHUB.md (commit first:
  not committed). the owner to try in a match: the passes and MOTM on the ratings page, a tactic
  change kept for the next match, a coloured keeper diving.
- Committed (12 Dec, the owner asked): 1.2.11 by the owner (50e29fb); the recorded crowd and the foul
  boos (ee3f48f). Not pushed.
- **Defenders step out** (owner: "from kickoff I can run in a straight line to the keeper and
  shoot, no midfielder or defender tries to block me"). Found (tests/run_through_probe.gd: a
  human who only runs straight at goal): in the original only the player nearest the ball
  chases it ($1a7ae); once the runner is past him, that is the man behind, at the same top speed,
  40-70 px back all the way, and the rest keep the tactic's shape (the back line holds until
  he is at the box). That is the original's logic as ported, not a bug. New v2 option
  match/close_down (Options > Rules, on by default; OutfieldTeam.close_down): the nearest player
  goal-side of the ball (8 px or more nearer his goal, within 220 px) also takes the primary
  pursuit, so he steps out; the original's contact, steal, slide and level gate decide the rest.
  Both computer teams (also the home side in computer v computer). Measured, seeds 1-8, straight
  runs reaching 200 px from goal centrally with the ball: original 18 of 41, stepping out 2 of
  31. The lob test runs with --no-close-down (a defender meeting the kicker cut its lob off).
  run_tests.ps1: the probe at seed 2 both ways. the owner to try: does it feel right, too hard?
- **1.2.12 built** (12 Dec): the owner had pushed 1.2.11 and its tag, but no release page was made
  (gh release create didn't run), and the tag is before the crowd and defending. So 1.2.12 has
  everything: version, docs/release-notes-v1.2.12.md (lists the 1.2.11 changes too), commands
  in docs/GITHUB.md. Both builds carry the 13 crowd clips. ZapSplat credit (their licence): the
  title screen (only when the clips are in), README Credits, the release notes. Not committed.

## 12 December (night): the owner's list after the European Finals and the World Finals

- **Favourites / ratings** (owner: only European teams, "portugal have a score of 90, this is not
  realistic"; pasted FIFA's ranking of 25 Nov 2026, all 211). data/club_reference.json
  fifa_ranking (the game's names: Turkey, Rep. of Ireland, Taiwan ...). ClubStrength.targets now
  sets national teams too: rating 90 for Spain's 2004 points, a point less per 30 points
  (Uruguay 78, Qatar 70, New Zealand 66), all the way even with the player file (NATIONS_BLEND 1;
  clubs keep ELO_BLEND 0.5). No division ceiling for nations (_cap: it held Asia's best to Asia's
  average). Ratings shown now match the targets within a point; the favourites: Spain 90,
  Argentina 89, France and England 88, then Portugal, Brazil, Morocco, Belgium, Netherlands 83.
  Pots, the European Finals' field and quick results follow (League._strength is from the skills).
- **Tournament scores and scorers:** a RESULTS view (hub tab and the list's buttons): every match
  played, by group and round, as result cards (score, scorers and minutes, cards, MOTM). The
  hub's "Last:" line also names the scorers.
- **Shoot-out** (owner: "terrible", both goals, ball missing, "only go in a few pixels and not hit
  the net"). Found and fixed:
  - one goal: every kick at PENALTY_SPOTS[0]; for the away side's kicks the keeper there plays the
    home keeper (MatchFlow.shootout_swap: his keeping and speed, his kit in the view, the human's
    save choice); a goal counts for the side kicking;
  - the pause after a kick ran nothing, so the ball froze on the line: now the ball alone runs on
    (GoalSimulation.v2_ball_only_tick), into the net or out;
  - a keeper's catch leaves the ball frozen ($9bf8, gravity 0) until he throws it out, which he
    never did in a shoot-out: the next kick, struck, didn't move (a miss). _start_penalty frees
    the ball (gravity) and any keeper holding it. (This hit match penalties after a catch too.)
  - v2 tuning's keeper reach (324) saved nearly every penalty: shoot-out kicks use the original's
    144 (GoalSimulation.v2_reach_override; _apply_tuning runs every update);
  - a kick back out past the spot ends that kick (it played on up to 150 updates).
  The test's shoot-out went from 1 goal in 18 kicks to the computer scoring 3 of 4. The camera no
  longer crosses the pitch between kicks (likely the missing ball). --log-shootout prints each kick.
- **Frame rate at corners and throw-ins** (owner: "I think it's the crowd"): not reproduced here
  (whole frame about 1 ms, the stands' drawing 0.01 ms, camera at a corner too). The crowd
  generator's sample loops were the one cost that grows at set pieces (the applause swell, ten
  grains): locals instead of dictionaries and arrays in the loops, same sound: calm 0.51 to
  0.20 ms a frame, full swell 1.69 to 0.51 ms. F4's readout now has a second line: PLAY, DRAW and
  CROWD ms (smoothed). the owner to press F4 at a corner and say what it shows.
- **Injuries** (owner: no substitution, "normally you see the walk or hobble off"): the original
  only replaces a seriously injured player ("IS INJURED", swapped where he lies); "IS HURT" plays
  on slower. New v2 option match/injury_subs (Options > Rules, on): a hurt player is replaced
  too, and either kind hobbles off to the nearest touchline first (his injured speed, 300
  updates at most, "X GOES OFF INJURED"); the substitute comes on there. Main tests: a check.
- **Still running from the kick-off:** with close_down on, straight runs from the centre (seeds
  1-6) were all stopped (0 of 6). This PC has no settings.cfg and its last tournament save is
  6 Dec, so the owner played elsewhere (the Deck?): to ask which build, and whether Options > Rules
  shows "Defenders step out" ticked (it is in 1.2.12, not 1.2.11).
- Tests: 1021 checks; shoot-out, lob, run through, MENU FLOW 188, WORLD 17 and the rest pass.
- **13 Dec: finish the next release with this list** (owner). His aim for the crowd: the recordings
  blended with each other and with the original's own sounds for the atmosphere, and each clip
  used at the right moment by what it really is ("using the correctly named ones at the right time
  is critical"): check every clip's name against what it sounds like and where it plays. the owner may
  find more recordings.
- **For 13 Dec (owner):** (1) a "particular chap singing that is annoying and repetitive" in the
  crowd: the owner to say which clip and roughly when (bed_1 most likely: the 20 s background plays all
  match on two players); then cut it out or pick another stretch of Saxony Bulls. (2) New recording
  "crowd sounds/sport_soccer_match_stadium_crowd_chant_cheer_001.mp3" (ZapSplat, as the others):
  map its loudness, cut candidate clips for the owner to hear, add the ones he keeps.
  (3) World Finals and European Finals, PLAY (QUICK) (owner): "you can't see the match scores, they are too
  small and you need to show the scorers". The only result on the hub is the small "Last:" line
  at the bottom (ModernIntl._draw_hub, 15 px). To do: show the result just played large (flags,
  score, both sides' scorers and minutes), e.g. in the banner until the next match, and bigger
  text on the RESULTS view's cards.
  (4) chant_4 stays out (owner: "don't use chant_4"; it never was in game/audio/crowd).
  (5) applause_2 is "more of a booing" (owner): copied to game/audio/crowd/boo_1.ogg (imported;
  fouls play it: a foul on the home side 0.8, by it 0.3); other applause now any applause clip
  (OTHER_APPLAUSE 0); applause_2 deleted from game/audio/crowd.
  (7) Keeper colour bleed again (owner), only when he dives one way (the other looks fine): check
  V2KeeperKits.recolour on the mirrored dive (the 32 px pose cells joined by _joined; the flip may
  put the body edge in the other cell), with pink dumps of both directions (scratchpad kp/).
  (8) Jili Bellinskic has a ponytail but the owner's CSV doesn't say so: an empty ponytail cell erases
  look.tail (TeamCsv), and then Looks.ponytail(name) gives one player in 25 a ponytail by his name's
  hash. To do: a player whose looks come from the owner's file/CSV gets no ponytail unless it says yes
  (an empty cell = no for him); the random one only for players with no looks given.
  (6) The annoying singer was oooh_2 (West London Blue 28.5-35 s; the owner found it): deleted; the old oooh_3
  (West London Blue 12-18 s) is now oooh_2 (clips load by number and stop at a gap). Done (12 Dec).
- applause_1 (owner: "great for shots on target or close shots or keeper saves"): now always the
  one after a save, a near miss or the post (RecordedCrowd.shot number); applause_2 at kick-offs,
  the breaks and restarts. Not committed (after 1.2.13; goes in the next version).
- **Added to the list, 13 Dec (owner):**
  (9) Crowd size by ground: small clubs get smaller stands (v2_ground.gd already does small /
  middle / big by V2Pitch.level(), with "Grounds" in Options) and the crowd SOUND should follow:
  fewer people, quieter and thinner. Now a World Finals final sounds as loud as a Fourth Division game.
  To do: crowd volume, how many layers and how big the reactions are, from the ground's level,
  with finals and big international matches at the top.
  (10) Career mode, a big piece of work (all v2's own rules; not in the original), in parts:
  a. The World Finals and European Finals menus' screens (hub, results, tables) for the career's competitions.
  b. Stats around the leagues: top scorers, best average match rating (who's in form), the
     transfers made, and other leagues' tables and results through the season.
  c. Player and manager of the month and of the season; club and career records.
  d. Manager stats page: clubs managed, played/won/drawn/lost, win %, players bought and sold,
     awards.
  e. Player history: clubs, fees he was sold for, his stats at each club.
  f. Transfers made more real (C26Market has the windows, bids, stars and clubs that won't sell):
     - a player picks his club: a star at a top club (Madrid White) won't drop to a small one
       (Crewe), by reputation and division;
     - the clubs can agree a fee and the player still turn it down (wages, playing time, ...);
     - bidding again and again annoys the club, agent or player: they stop talking for a while;
     - a player can ask to leave while his club won't sell (the computer's players and yours);
     - buying only in the two windows (already so); loans as well: August to January or August
       to May;
     - a wish list (shortlist) to keep an eye on the players you want.
  Suggested order: a and b first (screens over data the career already has), then d/e (needs
  stats kept per player and manager), then c, then f.
- **Done 13 Dec (not committed):**
  - (8) Ponytails: Looks.has_tail(look, name): the look's "tail" if set; no for a player whose
    looks were given (skin, hair or eyes: the owner's file or CSV); the name's 1-in-25 only for players
    with no looks. The match view is the only place ponytails are decided. Test added.
  - (2) New recording cut: 6 candidates in "crowd sounds/clips/new_001/" (CUTS.txt there):
    fading_cheer, burst, lumpy, rise_and_roar, rise_only, murmur (named by loudness shape, not
    yet heard). the owner to listen and say which to keep and what each is.
  - (3) World Finals / European Finals hub: the banner shows the match just played (flags, 36 px score, each
    side's scorers and minutes, AET/pens) beside the next match; Tournament.last_index (saved;
    older saves keep the small "Last:" line). Result cards (all result lists: league, cup,
    career, international) taller (rows 42) with bigger text (names 25, score 36, scorers 19).
    Screenshot switch --intl-view=groups/knockout/results.
  - (7) Keeper colour bleed on flat dives: the row rule ("body to the right") reached past a
    gap, so a strip of shadow under the arm took the kit colour because a boot or hand was
    further right on the row. Now it stops at a gap (_unbroken_to), unless coloured kit is just
    above or up-right (_kit_above: a raised arm's sleeve). Checked by eye on every pose of both
    sheets (pink dumps): the dives' shadows are clean in both directions, and the shadow between
    the legs of the side-on crouches and under the knees went back to dark. Left as before: the
    crouches facing the camera still have a little kit colour between the legs where the
    shorts' shadow touches a leg. Test updated (a solid shirt row; the dive strip; the sleeve).
  - 1022 checks; MENU FLOW 188, WORLD 17 pass.
- Next: (9) crowd sound by ground size; then the career list (10).
- **the owner's list, 13 Dec (he is out for 3 hours: carry on without questions):**
  (11) A computer player was injured and went off, then came back on: couldn't tell if it was a
  new player. (12) Change tactics during a match and at half time. (13) Teams play their best
  players (unless injured) in their right positions. (14) Free kicks on the edge of the box near
  goal are too zoomed out. (15) League tables (career and league): form, the last 5 results as
  W/D/L boxes after the points (as the BBC's table). (16) Star players should control better,
  the ball kept closer when dribbling, easier to turn with it. (17) Odd goals where the ball
  doesn't go in and hit the net: play long games, ace v novice, and look. (18) Play matches
  between all sorts of teams: are the scores realistic? (19) Temporary relaxing menu music
  until the owner finds some.
  (20) European competitions in the career (owner, 13 Dec): European Champions and the others;
  the top 4 (for example) go into the European Champions the next season; a new career starts
  with them already filled (pick the top teams). Promotion, relegation and play-offs already
  work (C26Career; rules european_places: the top 7 now only skip early English League Cup rounds).
- **Done 13 Dec while the owner was out (not committed):**
  - (11) Injured computer player "came back on": the substitution message was wiped at once by
    the free kick (_start_free_kick's message = ""), and the substitute appeared where the injured
    man had walked off. Now "SUB: X ON FOR Y" stays its 150 updates (restarts use
    _clear_message, which keeps a SUB: message), and with injury_subs the substitute comes on
    from the halfway line on that touchline.
  - (15) Form in league tables: League.table() and C26Table.rows() give "form" (the last 5 results,
    oldest first); the modern table draws a FORM column of W/D/L boxes (green/grey/red) after
    PTS, for the League and the career tables (the Amiga-style screens unchanged).
  - (14) Free kicks near goal: Scale: Auto zooms out only to 0.8 (FREE_KICK_NEAR_ZOOM) for a free
    kick within shooting range (OriginalSetPieces.direct_free_kick), 0.5 as before elsewhere.
    Presentation only.
  - (13) Computer clubs' line-ups (career): C26Market.best_eleven: each starting slot keeps its
    position (G/D/M/F) and goes to the best fit player of that position by PlayerRating;
    starters among the best keep their slots; a short position takes the best of the rest.
    For every club but yours, every match (match_squad/all_squads); your team stays your pick
    (injured still swapped). Test added. Not for the League/Cup with disk teams (the original's
    shirts 1-11 start there).
  - (17) Odd goals: tests/goal_probe.gd plays whole computer v computer matches (strong v weak,
    ace v novice, MatchRunner gains levels, watch and like_match) and follows the ball around
    every goal. Found: the original's crossbar rule ($after_impact "bar") gives a goal whenever
    the ball comes down off the bar, even when the bounce sends it back onto the pitch (it then
    plays on during the celebration): 1 goal in 72. New option Rules > "Off the bar" (match/
    bar_rebound, on): such a ball is a rebound, play on (GoalSimulation.v2_bar_rebound, in
    _v2_goal_frame; simulation.gd edited directly: tools/sync_rewrites.py's GOAL_FRAME_FUNC was
    already behind it). After: 75 goals in 18 full matches, none odd. Not found: anything else;
    the owner's odd goals may have come from this (to see if they still happen).
  - (18) Scores: tests/score_probe.gd plays a career season of quick results: First Division
    2.76 goals a match, home 45% draw 23% away 32% (real about 2.75, 45/25/30), Second Division
    2.70, Third Division 2.58, Fourth Division 2.66: realistic. 1-0 is too common (21% v about 10%) and
    0-0 a little rare (5% v 7-8%): left (the original's quick result). Played computer v computer
    matches (goal_probe, default length): about 4.2 goals a match, more than real football;
    ace beats novice, strong beats weak (Blackburn won 6-0 and 4-0 at Teesside). Left as the
    original's play.
  - (19) Menu music: audio/menu_music.gd (MenuMusic, a child of main.gd, so not in matches):
    v2's own slow loop of four pad chords (Fmaj7 Em7 Dm7 Cmaj7, 8 s each, 4 s crossfades) and
    quiet pentatonic bells, from a 1 s tone sample and a bell strike made at start, played by
    AudioStreamPlayers at each note's pitch. Option Sound > "Menu music" (sound/menu_music, on).
    Not heard here (no sound device on this PC): the owner to listen. (A first try rendering the
    whole loop in GDScript took over 5 minutes: dropped.)
  - (9) Crowd sound by ground size: CrowdAtmosphere.crowd_size (MatchView: the home club's
    V2Pitch.level as the ground picture's attendance, 1 / 0.7 / 0.5; internationals 1.2). The
    stadium crowd's players (recordings, generator, bed, one-shots) go through a "Crowd" bus at
    size_db (0, about -4, -8 dB, +2 for internationals), and songs come less often in a small
    crowd. The disks' own effects (SoundBank voices) unchanged. By ear: the owner to judge.
  - (12) Tactics in a match: the substitution panel (U, or Start/L3 on a pad) shows "TACTIC < 4-4-2 >":
    stick left/right changes it at once (MatchView._set_tactic: the tactic file's roles into
    model.formation.roles, and the team's remembered tactic). It opens at half time too
    (SUB_STATES has HALF_TIME), and with no substitutes left (tactics only; fire closes it).
    Not in LAN games. Not seen in a screenshot (the switches don't catch the paused panel).
  - (16) Star control (option Rules > "Star players ...", match/star_control, on): the human
    side's players rated 85+ (GoalSimulation.v2_stars, by slot, updated on substitutions) touch
    the ball on at 1.125 x speed (1.25), drawn back twice as firmly (0x1000), lower bounce, run
    on only to 6 px (8), and turn with the ball through 90 degrees (45). v2's figures, by feel.
  - Tests 1023 checks pass; v1 equivalence PASS.
  - (20) European competitions: career26/c26_europe.gd (C26Europe.add after every
    C26Season.create, start and next_season). EUROPEAN CHAMPIONS (UCL) top 4 of the top division,
    EUROPEAN SHIELD (UEL) next 2, EUROPEAN PLATE (UECL) the rest of european_places (England 7:
    1); first season by strength, then by the final table (C26Career's existing "european").
    Each filled to 32 with the strongest first-division clubs of the other countries in the
    world file (at most 4 a country per competition); they join c.clubs ("foreign": true,
    country) and c.strength (squad figure x the career's median strength ratio); their squads
    from C26World.squads (C26Market.squad falls back to C26Europe.squad; all_squads includes
    them). Season cups, so draws, two legs (aggregate, then extra time and penalties; no away
    goals), neutral one-match final, scorers, the cup screens and top scorers are the cups' own.
    Days (CALENDAR) 7/17/27/36 + 3 for the second legs, finals 47-48. Prize money (PRIZES)
    through C26Market.cup_prize. All assumed: the real ones have a 36-club league phase and
    qualifying. A career saved before gets Europe from its next season. tests/score_probe.gd
    prints each competition's English clubs and final (two seasons: e.g. 2027/28 Merseyside Red
    1-0 Turin White in the final, West London Bees won the European Plate).
    Not done: the World Finals-style hub screens for them (10a); English clubs can meet in the
    first round (no country protection in the draw).
  - (10f, part) Transfers: C26Market.bid: after PATIENCE (3) turned-down bids for a player in a
    window the club breaks off talks about him until the next window (C26Career.talks, saved;
    the second refusal warns "their patience is running out"). Once the fee is agreed the
    player decides (player_says): 80+ won't drop down a division; 75+ won't go to a club under
    85% of his club's strength (85+: 95%); else 1 in 8 can't agree personal terms (wages); fixed
    for the player, club and season. Test added (1024 checks).
  - (10b-e) Career stats: career26/c26_stats.gd (C26Stats). Every result rates both elevens
    (rating(): 6.0 + (overall-75)x0.04, win +0.5 / loss -0.5, +1 a goal, +1 MOTM, clean
    sheet keeper +0.8 / defender +0.5, 3+ conceded -0.5, yellow -0.3, red -1.5, luck +-0.6;
    3.0-10.0; v2's own) into season.s.pstats (apps, goals, rating total, MOTM, division,
    per month, last 5). The hub's SCORERS button became STATS: IN FORM (last 5 average, 3+
    matches), BEST THIS SEASON (season average, 40% of the rounds played), MONTHLY AWARDS
    (player of the month: best average with 2+ league matches; manager of the month: most
    points a match, 2+ matches), SEASON AWARDS (player of the season: best average, 40% of
    the league; manager of the season: the champions'), RECORDS (biggest league win, most
    top-division points, most goals in a season, best season's average; the career's and this
    season's), MANAGER (played, W/D/L, win %, goals, bought/sold with fees, clubs, each
    season, trophies and awards); TOP SCORERS and DEALS from there. The player screen shows
    his seasons (club, matches, goals, average) and transfers with fees
    (C26Career.player_history, records: saved). Months: the league's days split August-May.
    tests/stats_probe.gd plays seasons and prints the pages (about 2 s a season; a save 750 KB
    after a season). main.gd --c26-slot= and --c26-stats= for screenshots.
- **Still to do from the owner's lists:** crowd: (2) the owner to hear the 6 new clips.
- the owner to try: menu music; crowd by ground; tactics on the substitution panel (U / Start);
  star dribbling; free-kick zoom; injured sub message; form column; Europe in a new career.
- **README (17 Dec, the owner: "update the github front page with the instructions and controls and how
  to install the game and how to import the spreadsheet"):** the release's files, the player file
  from the Releases page (Extras > Import data > Player file; assumed to be the player ratings
  CSV), How to play (aftertouch, Curl shots, set pieces, wall, penalties, subs), the controls
  with the quit question. GITHUB.md: gh release upload for the player file.
- **19 Dec, in 1.3.7 (built and committed; the owner pushes), from the owner's three things on:**
  - Own menu music: MenuMusic plays every .wav/.ogg/.mp3 in user://music in a random order; Options > More options > Sound > Add a song / Open
    folder / Remove (to the bin). The owner may send a WAV for the built-in one (game/audio/music/menu.wav).
  - Stewards stop at the edge of the stand when they see a fan off (v2_pitch_fans.gd EDGE); they used to follow him in among the crowd.
  - "an odd boo sound mid game": suspects copied to build/listen (foul_1-3, jeers_1-2, applause_2, near_miss_1-2): none of those. N in a match
    now names the sounds of the last 15 s (MatchView._note_sounds, "sounds heard.txt" in Documents\Goals).
  - Crawley v Salford: four of the owner's six presses came 11.5-12.2 s after goal_2 (played as applause) began; it has a low surge at 9.5-10.5 s. Cut out as build/listen/"0 IS THIS THE BOO.wav"; the owner to confirm.
  - Asked for (19 Dec), examples only so far: non-league English Cup grounds (rated 40s and lower) with no roofs, some sides without seats, bumpy pitches; fans behind the
    goals at every ground. Pictures in build/looks, the prototype's code in build/looks/prototype (not in the game). The owner to choose.
  - Confirmed: goal_2 was the boo; out (RecordedCrowd.RECLASS). The small ground's goal 2.5 dB up (owner: "a little louder").
  - Fixed: the view across at small grounds showed the disks' crowd in the top stand (a rusty roof's many colours used up _build_crowd's colour bits).
  - Chosen: village ground D's stand behind the goal with the dirt in the goalmouth, B's stand and car park with a worse centre circle; pitches 1-4 flat, with a few small bumpy
    spots, no puddles; stands behind the goals at every other ground, joined to the sides by curved corners. Redrawn (build/looks, 2nd round); the owner to say yes before it goes in.
  - Ball (proposal, v2's figures but for the mud): the disks' wet pitch has the normal one's bounce 45 and friction 2, so rain changes nothing. Rain: friction 3, bounce 38;
    mud patches: the disks' muddy pitch's 1 and 25; bumpy spot: 0.36 of the pace kept, a hop of 0.3 px an update, up to 4 degrees. The present small_ground_bumps hop
    (0.35 x the pace) sends a firm pass far further than a smooth pitch does: to be replaced by this. Needs an option; not over LAN.
  - **In the game since 19 Dec, evening** (owner: "2 few small bumpy spots, make these even less visable and smaller. corners are great, but some stadiums can also not have
    coreners as this is an upgrade remember in the careers. All th bigs clubs and leagues will mostyly have them"; "patches are hard in normal weather, but slower in wet days"):
    - v2_stands.gd: the picture goes on 124 px past each goal; a stand behind each goal at every ground, joined by curved corners or open ones; or a village ground.
      Built in about 0.3 s (a village 0.9 s) in the exported game, several times that in the editor; kept for the session. Frame times unchanged (--perf).
    - Corners: Stadiums.corners, by seats and name: all four at 92 grounds in 100 of 35,000 and up, 85 from 20,000, 55 from 12,000, 20 from 6,000, none below; a third of the rest have two.
      The career: "corner" jobs fill the open ones in turn (Stadiums.parts), in the match and in StadiumPicture; all four there: BUILD UP A CORNER. New stands and corners have no rust.
    - Village grounds: a career's clubs below its divisions (C26Career.non_league) whose ground isn't in the lists, 15 of the 24 Non-League Premier clubs: 600-2,400 seats, one of two grounds
      and one of four pitches by the name, a changing hut where the tunnel is. No club in the game is rated in the 40s (these are about 60). The English Cup's first round was eight clubs
      short: since 19 Dec filled from the owner's list of tiers 6 and 7 (data/non_league.json, 136 clubs; c26_non_league.gd): eight others each season, rated 45-49 and about 36-46,
      made-up squads for the season only, in no other part of the career; older careers from their next season. All on village grounds.
      A fifth pitch, "busy": mud in the goalmouths and centre circle only. No cars or bays by the hut. No standing people (the owner, 19 Dec): seats on all four sides, 4-5 rows, or 1-2 rows with the odd seat broken or gone.
      Roofs (the owner, 19 Dec): a third of the clubs with old roofs as rusty as before, a third less, a third hardly (v2_ground.gd RUSTY); the puddles, which looked like windows, are gone.
      The owner's lists of eight countries' clubs (19 Dec, kept outside the repo): the divisions the game has agree with them. Not in the game: France 3-4, Spain 3-4, Germany 4, Netherlands 3-4, Scotland 5, Wales 2-3
      (names only). Used for those countries' cups since (the owner's "yeah"): small clubs fill the first round, which had byes (France 28, the Netherlands 26, Scotland and Spain 22, Wales 16 in a
      round more, Germany 8; Italy 24 from its own Italy 3 and D squads), no reserve sides, made-up players by the level's rating (non_league.json), at home to bigger clubs in Spain, Germany, France and
      the Netherlands (as the real cups, from memory). New careers now, others from their next season (Wales: new careers only). tests/small_clubs_probe.gd.
      Non-league lists (the owner, 19 Dec): the Non-League Premier and the six divisions of tiers 6 and 7 after Fourth Division, for single matches, own leagues and cups, the editor and the CSV
      (C26Teams._non_league; made-up players, the same every time; Team.small_club gives the village ground). Careers make their own squads, so edits there don't reach a career.
      The modern picker's tabs go a page at a time. tests/non_league_lists_probe.gd.
      Round the non-league grounds (the owner, 19 Dec): car parks, brick buildings, trees and bushes instead of plain grey, laid out by the club's name (v2_stands.gd outside()).
      The muddy pitch has less mud and it is a little lighter (shade B of four); tier 7 clubs rate about 36 to 46.
      Corners (the owner, 19 Dec): the rows of fans bend round them (V2Crowd.bend/flat, crowd.gdshader curve), three shapes by the club's name (v2_stands.gd corner_style(): curve with three or two
      flights of stairs, or straight across; 15% of big grounds and 45% of smaller ones straight, v2's figures); the stray straight stairs are gone. --corner=round/open/angled for screenshots.
      Clapping (the owner, 19 Dec): while applause is heard most home fans and about half the away fans clap along (CrowdAtmosphere.clapping); --clapping for screenshots.
      Stewards (the owner, 19 Dec): no more running after the fans; from a goal until play goes on they and the police stand facing the crowd (v2_pitch_fans.gd).
      Levels of seats by capacity (the owner, 19 Dec): three from 60,000 (8 px of roof, a deep top level, 1% empty when over 80% full), two from 35,000, one below (V2Ground.choose).
      Stadiums.NOT_THEM and RESERVES: clubs that matched a word of a bigger club's name, and reserve sides (4,000 seats, v2's figure).
      The main stand's shadow (the owner, 19 Dec: "something wrong with the shadows"): one band, no stepped edge, clipped to the grass inside the stands (v2_stands.gd grass_shape()).
      Non-league pitches: half green, 15% busy, 15% dry, 10% bare, 10% muddy (Stadiums.VILLAGE_PITCHES).
      Car parks (the owner, 19 Dec): five kinds of car, vans (7 in 100) and minibuses (4), 14 colours, three in ten backed in (v2_stands.gd car(), vehicle()).
      Non-league grounds' own sound (the owner, 19 Dec: "very quite at times, don't use the large crowd sounds"): a park recording from
      Freesound, CC BY 4.0 (608893 klankbeeld, its 27 to 34 s cut), as game/audio/crowd_new/bed_park_1.ogg (not committed,
      as the rest), with the small ground's chatter, applause and goal_small_1 (RecordedCrowd.NEW_VILLAGE). bed_park_2.ogg: 627061 KaleidacousticsAudio (CC0), its 0 to 31 s and 1:45 to 2:15. 444904 (mars_98) tried and taken out: "an annoying bird in it, I'll find another". The background turned down twice (PARK_DB -11, -17, now -21).
      No bumps at league grounds (the owner, 19 Dec: "no league two should have bumpy pitches", Gloucester Red had them): option match/small_ground_bumps removed;
      non-league pitches keep theirs (under match/pitch_effects).
    - The ball (v2_pitch.gd setup_worn; option match/pitch_effects, on; not LAN): rain [38, 3]; bare patches hard [54, 3] when dry, the muddy pitch's [25, 1] when wet; a bumpy spot keeps 0.42
      of the pace with a hop of 17000/65536. A firm pass: 127 px, rain 192, all hard 192, all mud 73; over a bumpy spot 111 against 91. small_ground_bumps uses the same spots (9 a pitch).
    - Tests: stands_probe.gd (in run_tests.ps1), pitch_play_probe.gd (whole matches on each pitch, by hand). Screenshots: --village=best,muddy --corners=0 --new-parts=2 --ground-bumps.
- **19 Dec, in 1.3.6 (built and committed; the owner pushes): a random stadium picture behind the menus by default** ("random": one each start,
  never the last one again; owner: "a different one everytime you play it"); it was the plain pitch. Anyone
  who has chosen one keeps it.
- **19 Dec, in 1.3.5 (built and committed; the owner pushes): the players' goal celebrations put back as before 1.3.3** (owner: "revert the player celebrations they look
  terrible, i never asked you to do those"): three team-mates run with the scorer, no drawn arms or jumps on players. Dugouts and the fans
  at the boards keep theirs.
- **19 Dec: public, and the owner's name taken out** of the code, notes and builds (asked: "not my name anywhere"); write "the owner".
  The repository is public, MIT licence, 1.3.4 its only release (rebuilt for this). Older commits still have the name.
- **1.3.4 built and committed (19 Dec; the owner: "commit and build, then I need to make public so others can test"; not pushed, the owner pushes
  and makes the repository public):** the entries below marked "in 1.3.4". Checked first: no original game data, keys or private
  addresses in the code or its history. Licence: MIT for the code (owner:
  "create one"), held by "The Goals! contributors", as the owner takes no credit as author. the owner is to delete the releases before 1.3.4.
- **19 Dec, in 1.3.4: the first run, and a fresh copy for developers.**
  - Bug (found in 1.3.3's code; earlier ones not tried): in the session where the disks are first imported, no match works until
    the game is restarted. OriginalBinary's tables are read by static initialisers when main.gd loads the match
    scripts, before there are any disks. Fixed: the first scene is now scenes/boot.tscn (ui/boot.gd), which imports
    first and only then loads main.tscn. Test: tests/first_import.tscn, in run_tests.ps1 ("first run").
  - A fresh clone opens, imports the disks, plays a match and exports for Windows. Without data/football the menu,
    international and data tests fail (no 2026/27 teams; the data test hangs until its limit). README "For developers" says so.
  - GITHUB.md: "Letting a developer help". the owner wants the repository public soon; his decision: the squads and
    ratings stay in the releases.
- **19 Dec: the career findings below fixed (owner: "fix all those!  and run again"; in 1.3.4).**
  All figures v2's own.
  - Elevens: every club starts with, and keeps after each deal, its best eleven in shirts 1-11 (C26Market._restrength), so the
    market knows who starts. Strengths unchanged: C26Market.rebase.
  - Selling on: an offer for a first-eleven player is value x 1.15 x 1.0-1.3 (OFFER_FIRST; was x 1.5).
  - Once a season: a bought player has "moved" (the season) and can't be bought or sold again in it (C26Market.settled).
  - Wages (c26_money.gd, option teams/wages): paid by the week, 52 a season; prize money only for the place and cups (the
    division's flat sum is the running costs); top-division sponsors 0.8 of the opening wage bill; the board keep the wages back;
    computer clubs keep at most a quarter of their squad's value each summer (they had reached 600M).
  - Ages (c26_ages.gd, option teams/ageing): change by age, talent, games and the level of the club; retirement from 33 (keepers
    37); a youth player for each who retires. LEVEL tuned over 3 careers of 10 seasons: the divisions' average elevens end
    within 1.6 of where they began (with the first figures the First Division fell from 79 to 74.5).
  - Not playing (owner, 19 Dec): under a fifth of the side's matches, a player may lose a point in January and 0.4-1.6 in the
    summer, his value with it; boys to 20 improve at half pace instead; keepers half. C26Ages.january, rusty; hub news lines.
  - Non-League Premier: made-up squads of 21 for the 24 clubs (no imported file has them); colours from memory, unverified.
  - Older careers get all this on loading, with their money as it was (tried on copies of the owner's five saves).
  - The hub's summer news also says who improved (owner: "show playersd improving too"): the four biggest, then how many more.
  - Real ages (owner: "can you not search there for player ages?"): game/data/player_ages.json, 26,120 players' birth years from
    Wikidata (CC0), made by tools/make_ages.py; PlayerAges, used where the ratings file gives none. Nothing from the owner's file is
    in it. Checked against his file (England, 1,583 names in both): 97.7% the same, 98.9% within a year; 17 wrong, mostly
    namesakes in the lower divisions. 1,755 of the career's 2,475 players get one without his file (First Division 502 of
    542); the rest are still guessed (18-31). fminside.net (the owner's link) not used: its data is Football Manager's.
  - Tests: ages_probe.gd (new, 29 checks, in run_tests). "run through" had judged by one match of 3 to 5 runs; now six each way:
    12 of 26 runs reach goal as the original plays, 2 of 21 with the defenders stepping out.
  - Again as Kent White (seed 2026, quick results): 17th, then champions of Third Division; budget 12.4M to 4.6M to 18.0M. Five more:
    10th/2nd, 18th/5th, 7th/2nd, 8th/3rd, 6th and up/15th in the Second Division; 7.8M to 11.8M after two seasons (21.8M to 98M before).
  - Building: a seat costs by the ground's size now (C26Stadium.SEAT_COST): 1,200 to 10,000 seats, 3,000 at 20,000, 8,000 at 45,000,
    11,000 from 60,000. Was 1,200 for all.
  - Rated over 80, a player gains at most 3 a summer (C26Ages.TOP, TOP_STEP). Values keep falling from 36 (Sarric at 41 was 32M).
  - Who goes where (owner: Bruno wouldn't join another First Division club, Mouland maybe only Madrid White): C26Moves STAR 82 only to a
    club in his league as strong as his own, LOYAL 85 to none in it unless he isn't playing, SUPERSTAR 90 only to Madrid White. Clubs don't
    lend an 82 to a rival.
  - Transfers abroad (owner: "you sell and buy from abroad teams and leagues?"): c26_abroad.gd, option teams/abroad. The 8 strongest first
    divisions abroad buy, sell and lend; in Transfers they follow the divisions in the list. Their squads age too. Careers in other
    countries now have the First Division to deal with, and in their European cups (they had no English clubs). abroad_probe.gd: 19 checks.
  - Managed for two seasons each, quick results, no errors, books balanced: North London White (about 5th to 9th now, was 2nd), Salford, Kent White, PSG,
    Paris Navy, Madrid White, Catalonia Blue, Milano Blue, Glasgow Green, Teesside, Huddersfield, Crawley. Ten seasons, 3 seeds: the divisions' elevens
    end within about 2 points of where they began.
  - Lower-division money (owner: "alot of money for such a poor small club", Crawley): values fall 32% a point under 75 (RATING_STEP_LOW), so
    Fourth Division's middle budget is 1.3M (was 8.6M), Third Division's 3.7M (15.4M), Second Division's 19.4M (38.3M). Prize money below the
    First Division cut to match (C26Money.PLACE), and sponsors and television now pay a share of wages in every division. Unverified figures.
  - One strength scale for careers in every country (C26Europe.world_scale: the English clubs'). Without a reference table Munich Red won 44% of
    their leagues and Glasgow Green 38%; now 91% and 95% of first seasons. English clubs abroad keep their own strength.
  - Strength follows the eleven's average rating (C26Career.curve, strength_now); what the reference tables predict fades 15% a season (FADE).
    It was the sum of the skills to the power 11.4. New careers only: older ones keep their sum and their scale.
  - European places by country (C26Europe.PLACES, unverified), cup winners included; leagues abroad send the clubs that finished highest.
  - Clubs keep their best (C26Market.keeps, the owner: "not sure they would sell Muriani, Millich if playing well"). Great clubs (an eleven of
    83.5) buy the best rated they can afford, up to 3 a season (_great_deal). No club sells its last keeper; one keeper in an eleven.
  - Ground work is rare (owner): none for 2 seasons, then a job every 5 (C26Stadium.SETTLE, GAP), with the board on.
  - Madrid White and Catalonia Blue are level in a Spanish career (ClubStrength.LEVEL, the owner).
  - Computer-run leagues, five seasons: Glasgow Green 15 titles of 15; Catalonia Blue and Madrid White every Spanish title; Munich Red about 3 in 5.
  - Manchester Red stay at 42 predicted points though their eleven is the 4th best (owner: "keep man united like that as they are doing
    bad in real life atm even though they are huge and very rich").
  - Jobs (C26Jobs, option teams/jobs; the owner: "other clubs might try and get you to manage them ... you might get sacked and wait for a new
    job"): a reputation of 0 to 100, offers from bigger clubs in August and January, a warning then the sack after a long bad run, or the
    sack for going down; out of work you wait for an offer. Same country only. All its figures are v2's own. JOBS page on the hub.
  - Summer tournaments (C26Summers, option teams/internationals): the World Finals (2030, 2034 ...), the European Finals (2028, 2032 ...) and the Africa Cup
    (2027, 2028, 2032 ...; dates unverified) on quick results between seasons, shown once, then under NATIONS and in HISTORY. Nobody is
    called up, and the nations' squads don't age with the career.
  - Tests: jobs_probe.gd, in run_tests.ps1. A test that had been stopped left its settings file behind and the next full run hung on it:
    the tests now delete theirs first.
  - Open: the clubs promoted from the Non-League Premier are drawn at random; abroad no play-offs, nobody goes down from the lowest division. Past
    seasons' match scores and the leagues abroad's final tables aren't kept. Change clubs mid-season and
    your record counts the new club's whole season, not only your part of it.
  - README credits the squads' makers (worldofswos.com/static/openswos/README.txt, found by the owner).
- **19 Dec: two career seasons as Kent White, tested (the owner asked), quick results, 11 careers (6 with transfers and
  building, 5 left alone).** No script errors; books, squads, fixtures, promotions and save/load all right. What it found (all fixed since, above):
  - 356 of the 1,012 players who start for their clubs are listed outside shirts 1-11, so the market takes them for
    reserves (C26Market.asking, stars, stance use the listed shirts; matches use best_eleven): Van Dins asks 32.2M,
    Brian Marranden 49.5M (87.8M once listed in an eleven).
  - Buying to sell pays too well: an offer for a first-eleven player is 1.5-1.95 x his value, the asking price 1.1-1.5
    (1.95 a star). One career went from 12.4M to 85.5M in two seasons.
  - Wages are shown but never paid; nobody ages or retires (SEASON_YEAR is fixed at 2026).
  - All 24 Non-League Premier clubs have no squad, so the two that come up to Fourth Division each year play with stand-ins.
  - A player can move again straight after a transfer (Brian Marranden: 3 clubs in January).
- **1.3.3 built and committed (19 Dec; the owner: "commit and release"; not pushed, the owner pushes):** the entries below marked "in 1.3.3". To listen to the crowd without
  scoring: scenes/match.tscn with `--sound-keys` (1 goal, 2 save, 3 near miss, 4 foul, 5 song, 6 on to the whistle) or `--sound-goals` (a goal
  sound every 25 s). the owner
  chose the new big-ground goal ("keep new goal sound"). Next: the free kick that "gets stuck".
- **18 Dec, in 1.3.3: stadium menu backgrounds, ground pictures, Controls page.**
  - Throw-ins and free kicks (owner): option match/no_double_touch, on. MatchFlow._bar_taker sets
    GoalSimulation.v2_barred [side, slot] when the set piece is released; the taker can't gain, kick, slide or
    head the ball, and isn't picked for control or as the nearest chaser, until _another_touched(). A free
    kick at your player's feet: _hold_taker keeps him at the ball. The computer's taker passes to the nearest
    man after 75 updates if all are marked (he used to stand for 1500, then dribble): may be the "stuck"
    free kick the owner saw. tests/taker_probe.gd (-- on, off, person): off, 51 of 212 played twice; on, none.
    Corners, goal kicks and the kick-off too since 19 Dec (owner). Unverified what the original did.
  - 19 Dec (owner): derbies (data/derbies.gd, option match/derbies): louder crowd (+2.5 dB), more songs; fouls by
    MatchRunner.derby_mood: fine, more, or lots (about 0.3, 0.9, 1.8 a shortest match). All v2's figures.
    tests/derby_probe.gd (-- fouls measures them).
  - 19 Dec: goal celebrations: v2_pitch_fans.gd (fans to the boards, stewards, paper; option match/pitch_fans; not by the
    dugouts), six team-mates round the scorer, v2_cheer.gd's random arms and jumps (dugouts, fans). Cold crowd: breath, cups.
  - 19 Dec: penalties marked: goals carry "penalty" (a sixth value in saved details, absent in older ones); the player
    ratings page shows goals, P, OG and cards.
  - 19 Dec: half time: ui/modern/break_page.gd (tactic, substitutions, heatmap; heatmap also at full time) from
    v2_heatmap.gd. Changes not in LAN, computer v computer or practice.
  - 19 Dec: practice set pieces: a missed ball runs on for 2.5 s (PRACTICE_AFTER) before the next one.
  - Adverts: MR EKE'S BARBERS and ARTHERY'S BAKERY (the owner's), all grounds, twice in the draw at small ones.
  - Fans' faces by their side's country (v2_crowd_faces.gd MIXES, each end its own; v2's rough mixes).
  - More options (options_screen.gd): 13 groups on the left, one shown at a time, search over all, the option's
    explanation at the foot; L1/R1 change group. _check/_choice texts are still "Name: explanation".
  - Half-time: the Crowd bus fades 16 dB after the players are clapped off (CrowdAtmosphere._half_time); the
    applause no longer repeats behind the page.
  - Snow: the crowd in coats, 45% bobble hats, about half with scarves round their necks (V2Crowd.winter).
  - Snow: the net matched the boards' FACE colours and got an advert; V2LedBoards.find() leaves goals out
    (--log-boards prints where they are).
  - The referee's card 3 x 4 px (was 6 x 8). Replay zoom (REPLAY_ZOOM in match_view.gd).
  - Crowd: raised arms with elbows, crowd.gdshader arm_style (0 old, 1 fine, 2 a game pixel wide, the default);
    the owner asked for examples, to choose.
  - Menu background: PITCH (default), All changing (45 s), By the clock, or one of 21 (5 morning, 5 afternoon,
    5 evening, 6 night) (StadiumPage). Stadium names: StadiumNames, 660 of 1215 clubs, from memory, unverified. The pictures are ours, drawn by
    tests/make_menu_art.gd into game/art/menu from the owner's two examples of the style; nothing copied.
  - StadiumPicture (scripts/ui/stadium_picture.gd): a ground from above, the long sides from v2_ground.gd choose()
    (the match's roof, levels, rust). The ends are never seen in a match: v2's choice by size. Career jobs are now
    remembered (C26Stadium jobs(), job(); older saves judged by seats); "rebuild" also takes the rust off in the match.
  - Controls page (ModernControls, PadPicture). After changing PadPicture run tests/make_pad_picture.gd: it makes the
    README's docs/images/controller.png.
  - At half time and full time the camera moves towards the stand (match_view.gd _stand_look()) to show the fans clapping.
- **18 Dec, in 1.3.3: small grounds' crowd, clean backgrounds, roofs, shadows, boards.**
  - the owner after Crawley v North London Amber: "too repetitive ... a weird clapping ... the goal celebrations were way too loud".
    A small ground (crowd_size < RecordedCrowd.SMALL, recordings "mixed") now has two 75 s murmurs
    (bed_small_long_1/2; was one of 10 s), goal_small_1 alone at a home goal (the disks' roar muted there, no
    made-up cheering, no songs after; an away goal very quiet; since thickened, below), an "ooh" for near misses, the post and the
    saves, never over another. No applause, cheers, nearclap, build-ups or crowd_noise.gd there. A goal there
    measured -10 dB, nearly a big ground's -8; now about -21.
  - After a second match ("much better"; more people in the goal, "mix up" the background): goal_small_full_1/2
    (goal_small_1 thickened with shifted copies and a faint bigger crowd), buildup_small_1/2 rising with the
    attacks and stir_small_1-4, a short swell every 12-30 s of play (STIR_GAP).
  - After England v Croatia: boo_1 out (an odd sound at 3 s; a foul has the disks' whistles only), goal_1 from 2 s,
    and at the bigger grounds the recorded goals 6 dB up with the disks' roar 7 dB down (ROAR_UNDER), so they are heard.
  - Then: buildup_big_2 and cheer_big_1 out; goals the loudest thing (at a bigger ground goal_big_3 alone, from the owner's crowd-goal.wav; CrowdAtmosphere.BIG_GOAL
    false brings back the disks' roar, which he had liked "until i find a better big goal sound"; the rest ducked,
    GOAL_DUCK), the Crawley goal up 8 dB in all; the "oohs" 3 dB up (4 at a small ground) and the small ground's
    build-up 7 dB up, earlier and quicker; its odd song (recordings only, every 45-80 s, one 9 s after a home goal) and applause for every save
    (applause_1, goal_2, oooh_2; nowhere else there; 4.5 dB up, it was under the murmur), also when he gathers a shot
    without a dive (MatchFlow "shot_held", not a save in the stats); the referee's whistle 8 dB down (SoundBank.REF_DB). The odd sound at a foul was the disks'
    whistles (effects 33/34): left out with the new recordings; the player's cry stays, with foul_1-3 (angry crowd, 3.5 s,
    from the jeers recording's clean part). The small goal is now goal_small_clap_1/2: goal_small_full with applause.
  - Dugouts redrawn (v2_dugouts.gd), by the ground's size ("big stadiums should have amazing dugouts, small clubs not
    so"): long, glossy, lit and badged with nine padded seats; ribbed with seven; or a short block shelter, rusty
    tin roof, five on a plank. The fans stand and clap
    the players off at half and full time (CrowdAtmosphere._clap_off(), shader applaud). 30 more LED adverts, 24 more
    printed ones and 3-4 more in each language, six new animations, another order each match. H (pad B) during the
    highlights plays that goal again in the other view. Boards' lettering in colours, not nearly all white. No advertising behind them (clear_boards()), so they reach back further. The substitutes are
    the players' own sprites (owner: "can just look like the on field players side view"), up and jumping at their side's goal. The manager and two coaches (one at a small ground; in club tops) walk about, turn
    to the ball, point at a team-mate and shout, throw their arms out, and celebrate or despair at a goal.
  - A bug: a new crowd sound was put on the Crowd bus only every 25th frame, so for up to half a second it
    played at a big ground's loudness. Now on it from the start.
  - "someone shouting and kids screaming ... before kick off" (England v Croatia): by measurement bed_2 (and the
    quiet bed_3); the owner to confirm by ear. With the new recordings the big grounds use bed_big_long_1/2, made from
    the clean parts of bed_1 and bed_4. "Before only" in the options still has the old ones.
  - Run from the editor, the Output panel names each crowd clip as it starts ("crowd clip ...").
  - Roofs run the whole length of every stand; no missing sheets, skylights or glass style (those clubs: sheet).
  - Shadows: the striped style (sun through a see-through roof) is gone; solid ones only, straight or stepped.
  - Printed boards at small grounds: strong colours, no fading, flaking or blank panels.
  - How the clips were cut: the owner's goals-sounds/clips/CUTS.txt. They are git-ignored (game/audio/crowd_new).
- **After 1.3.2 (18 Dec), in 1.3.3:** free kicks at goal harder (owner: "too easy to
  score", "maybe the line moves automatically", "hit it in the grey or red with Suki he scored"):
  the line runs along the bar and back by itself, fire stops it, letting go shoots. Grey is a scuff at
  the keeper, red always goes over: none scored in the probe. Every player's bar is his own ("the bar
  should be different for every player"; Crawley's 71-75 had looked like West London Blue's 87): shooting 45-90
  sets the green (34, 60 and 94 thousandths at 60, 75 and 90), the line's speed and unevenness and the
  stray; tired, less green and quicker. The other side's keeper counts too (his reach). A person's
  timing (up to 0.1 s out) at a corner, against Villa's keeper: 2, 4, 15 and 25 in 100 at shooting 50,
  62, 75 and 90; the computer about 1, 1, 5 and 16 of all its free kicks. v2's figures; not played by hand.
  Also: the keeper goes back to the middle of his line (he stayed where the foul caught him, outside the
  post); players placed at set pieces are drawn facing the way they stand; the taker stands beside the
  ball, facing it. LAN: both need the same version. free_kick_probe 31 checks.
  OPEN: the owner: aiming at a post or the bar and shooting, trying to curl or dip, "it gets stuck". Not
  reproduced in the match flow (over 1,000 kicks at the frame, stick held); what sticks isn't known yet.
- **New crowd recordings mixed in (18 Dec), in 1.3.3:** 13 clips cut from the owner's eleven
  files (C:\Users\<you>\Downloads\goals-sounds, cuts and times in clips\CUTS.txt) in game/audio/crowd_new/,
  played at random with the ones before (RecordedCrowd.add_new), by the ground's size (under about 8,000
  people: its own background, goal and cheers). Near miss, wide, post: the new "ooh", 6 in 10 alone with
  its quiet end, else with applause as before; jeers with the home side three behind. Options > Sound >
  Crowd recordings: All (default) or Before only. The first
  backgrounds left out and a cheer shortened (owner: "i can hear talking in one of them", "a weird clapping
  sound and also a whistle"); the small ground's is now built from the plain murmur only ("better yes"). Levels not yet judged by ear.
  From Freesound (each file's page read off Windows' download record, licences checked 18 Dec): used, CC BY
  4.0 paulw2k 196464, 196461, 196463 and YannSauvin 778329; CC BY 3.0 Quistard 237682; CC0 audiosmedia
  182799, felix.blume 241630, huubjeroen 39733. Not used: FlatHill 324757, Mydo1 169909, huubjeroen 113698 (CC0).
  Credited in README and on the Extras screen; release notes must credit them too. In the exports; the
  clips stay in .gitignore like the others.
  Snapshot of the sound before this (clips and code): C:\ports\goal-v2-port-sound-snapshot-2026-12-18.
- **1.3.2 (18 Dec; the owner: "commit and release"):**
  - The career's board (C26Board; the owner: "the board have to agree"; Options > MORE OPTIONS > "The
    board", on): each window they set aside 80 / 60 / 35% of the money for players (delighted /
    satisfied / unhappy: the place against the one expected from the club's strength); every sale adds
    its fee. Money under 4% of the squad's value is low: nothing until you sell. Building work needs
    them too. BOARD on the career hub. v2's figures, to judge.
  - Who'd join whom (C26Moves.move_refusal), for every move, the computer clubs' too: regulars better
    than your eleven won't drop down; those who hardly play (under 35% of matches) may, if not too good
    for you; nobody joins a much weaker club unless he's keen. His page says what he thinks, and
    FILTERS has "Would join you". Your own substitutes who never play ask to leave more often.
  - Dates instead of "day 12" (C26Calendar; the owner: "why do the fixtures say day?"): Saturdays from
    August to mid-May, five midweek league rounds, cups Tuesday to Thursday. The second window is now
    in January (match days 24-28, was 22-26). Pitches and monthly awards follow the dates.
  - Other countries: 46 match days as England's, so their windows and European rounds fit; league cups
    for Scotland and Portugal (single matches; the real ones have groups or fewer clubs). Careers
    already begun get these from their next season.
  - Tests: 1033, menu flow 216, world 21, board 64 (new, in run_tests.ps1), others as before; "FAIL
    run through" still there from before. Not played by hand.
- **1.3.1 (18 Dec; the owner: "commit and release"):**
  - the owner's teams.csv comes with the game ("this file is what needs to be included in the game"):
    TeamBase, data/football/teams_2627.json (git-ignored, 1.9 MB), what differs from the imported
    squads, applied in C26Teams._rate under the player's own edits; careers too. A ratings file
    imported before it is passed over, one imported since is used instead. To put a newer spreadsheet
    in: `tools/export.ps1 -Teams <teams.csv>`. Checked: exporting again gives all 36,289 rows the
    same; without a ratings file 8,281 values and 661 wages differ (worked out from birth dates,
    which aren't in teams.csv). Also on the v1.3.0 release page as a download.
  - The squads that come with the game are read at the start, not on the first visit to the career.
  - One place to import and export (owner: "too many areas ... it's confusing"): Extras > Import and
    export; Import tells teams.csv, a ratings file, the pack and the squads apart. Gone: Export and
    import teams, the buttons on Edit Teams, in the team editor (one team's CSV) and in Options, and
    the career menu's Import data once the pack is there.
  - Edit Teams: search for a team or a player (TeamSearch), Y / Ctrl+F; opens on his row.
- **1.3.0 (18 Dec; the owner's list after 1.2.29; the owner: "commit and release"):**
  - **The tests were wiping the player's options (old bug, fixed).** Settings.reload() (and the same
    in Teams, C26Teams, ClubStrength) called Godot's own Script.reload(), which put Settings.PATH back
    to the real settings.cfg: the pack, player file and market tests then deleted it and the menu test
    wrote test values into it. Renamed reread(). run_tests.ps1 now compares settings.cfg before and
    after, puts it back and fails if a test touched it. Careers, cups and replays weren't affected.
  - Report and ratings: the better figure in each row lit; CONTINUE / BACK filled. Managers and the
    right keeper kits on the line-ups, half time and report. The ball on the radar.
  - Squads sorted G, D, M, F and numbered by position (BestLineup.number_of), in the career too.
    The career had the Kanna problem for real: every club of the 92 had two starters in each other's
    line (squads made with shirts 2-5 as defenders, but the tactic files have a midfielder at 4).
    C26Market.seat puts them right; a saved career's own eleven once, when next opened.
  - International: African Finals; Russia out by default (teams/russia); quick results from
    the squads' overalls (World Finals: the stronger side wins 72%, draws 17%, 2.7 goals a match); a side
    that concedes heavily is likelier to show a red card (the card is fitted to the score, not drawn
    first); injuries and bans carry into the next tournament matches.
  - Menus: Practice and Arcade under Extras, QUIT under Career (yes / no), the ball from every side in
    several styles; Menu background PITCH / STADIUM (StadiumPage, drawn by v2; modern style).
  - Match (presentation; Options > MORE OPTIONS): referee holds up cards; evening matches
    (match/evening, off); highlights in the other view or both (match/highlights_view); LED adverts
    brighter, weighted, some scrolling all the way round; printed adverts elsewhere, worn or blank at
    tiny grounds; adverts in the home language; more flags, sizes by ground, national flags at
    internationals; shadows by ground size; referee never in a keeper's colour; saved-goals folder
    button (Replays > OPEN FOLDER). Curl shots on by default.
  - Grounds: a fourth, tiny size (under 9,000 seats, and some of the clubs rated under 60). 18 English
    clubs' real capacities weren't found under their short names (Stadiums.SHORT): Accrington's
    5,450 counted as 15,980.
  - Gameplay, off by default: bumpy pitches at small grounds (match/small_ground_bumps): the same
    bumps every time for a club, about 3 or 4 hops over the length of the pitch, turned 8 degrees at most; not in LAN matches.
  - Career > STADIUM (C26Stadium): 10, 25 or 50% more seats, paid at once, open next season, gate
    money from the extra seats at home matches, bigger and louder crowds. 1,200 a seat, 30 a ticket
    (a stand pays back in about 4 seasons at Accrington): v2's own figures, to judge.
  - New tests: grounds_probe (in run_tests.ps1), intl_scores_probe and lineup_probe (by hand).
    Screenshots: --show-card=1|2, --test-highlights, --menu-background=stadium.
  - Tests: 1031 checks, menu flow 204, world 17, grounds 263, v1 equivalence PASS. "FAIL run through"
    remains: it failed the same way before these changes (defenders stepping out don't stop more
    straight runs than the original's on that seed); to look at. run_tests.gd also wrote into the
    player's options; it now uses its own file.
  - Free kicks at goal (owner: "we should be able to aim and play with the colour bar and power and
    the shot is fast, plus you can curve it. Better players can shoot faster and have a better chance
    of scoring"): option match/free_kick_aim, "target" by default ("dots": the original's aim).
    v2_free_kick.gd: a mark in the goal (a front view of it on the screen), fire held fills the bar
    in a second, let go in the green; the stick curls it (no lift or dip from the stick). Shooting
    sets the pace (7.6-11 px an update; the original's hardest 8.4), the green's width, the stray
    (20-6.5 px), the dip that brings it down over the wall, the curl and the keeper's reach
    (17-10.5 px). The best shooter takes it. B / L: the original's aim, for a cross; first beyond
    330 px or at a tight angle. Player 2's kick is curled by player 2's stick. All figures v2's. tests/free_kick_probe.gd, aimed at a corner in the
    green, 48 kicks each: shooting 50 scores 10%, 70 33%, 90 65%; at the keeper, soft or too hard,
    hardly ever. Tests after it and the clock change: 1033 checks, menu flow 204, free kicks 11, v1
    equivalence PASS ("FAIL run through" as before). Not tried by hand, nor the aim itself over LAN.
    Pictures: --practice=free_kick --human-set-pieces --aim-hold.
  - The computer shoots from free kicks too (owner: "yes"), with the same option: always within 250 px,
    less often out to 330, its best shooter, the same kick (pace, stray, dip, curl, keeper's reach).
    Its own are its aim (anywhere in the goal) and its eye for the bar (FreeKick.computer,
    COMPUTER_SLIP). First figures scored about half; now about 7, 17 and 21 in 100 free kicks at
    shooting 50, 70 and 90 (96 at each end in free_kick_probe.gd, 4 checks; -- human / -- computer
    runs half of it). Off ("dots"): it passes, as the original's.
  - Tiny, run-down grounds for the listed clubs under 6,000 seats, whatever their rating (owner:
    "yes"): Stadiums.ground_level, TINY_SEATS; in the 2026/27 leagues Accrington, Crawley, Fleetwood and Salford. No English
    club had one: the rule wanted under 60 and a hash of the name, and only Newport (58) and York
    (59) were under 60. A career club that builds past 6,000 gets the ordinary small ground.
  - Tests after both: 1033 checks, menu flow 204, v1 equivalence PASS, "FAIL run through" as before.
  - the owner decided (18 Dec): the clock stops when the ball is out, "like original" (match/added_time
    now off by default; still in Options > Rules); bumps stay off by default; the old releases are
    kept; no Amiga 1200 version for now.
- **1.2.29 (17 Dec; the owner: "commit and release"):**
  - Small grounds' sound "cut off sharply" (owner: the save applause and goal): at -23 dB for 500
    people the background all but went, so each recorded one-shot ended in near silence. Now
    people_size by the 0.3rd power (-15 dB at 500, -7 at 5,000) and a one-shot's fade-out
    (RecordedCrowd.shot_out) 3 s in a small crowd, 1 s (SHOT_OUT) at a big ground. By reasoning,
    not heard: the owner to listen. Suggested he find small-crowd recordings (see below).
  - Crowd "a little more pixelated like the players": V2Crowd.SCALE 3 -> 2 picture pixels a pitch
    pixel, nearest filtering (was linear). 1 was tried: specks, not people. --crowd-px=N.
  - Small grounds' roofs rusty (owner: "to show they are poor or run down"): level 2 always a
    metal roof (sheet or club colour), weathered, rust_from 60 (72 elsewhere).
- **1.2.28 (17 Dec, the owner on the Deck; the owner: "commit and release"):**
  - Injured player's substitute: picking one did nothing and the panel stayed (the owner had to quit
    the game). choose_injury_sub() set the answer, but injury_sub_choice was only cleared at the
    flow's next update, and MatchView saw it still set before that update and opened the panel
    again, so the match never moved on. Cleared when answered now. Test: --pick-injury-sub-panel
    (the panel answered with the stick and fire, as a player would; run_tests.ps1 "injury
    substitute panel"). The flow-only test in run_tests.gd hadn't gone through the view.
  - Quit warning: Esc / Back in a match asks "QUIT THE MATCH?" (the match waits); fire (A) leaves,
    Esc, Back or B carries on (MatchView._quit_ask; --ask-quit=N --shot-on-quit for screenshots).
  - Shooting from the edge of the box in the middle with a bend, Mouland v Hull
    (long_shot_probe.gd [home] [away] [reach] d1,d2 h1,h2 [bend|bend=x]: the stick held h
    updates; Humber Tigers is in c26_first_division.tms). From 190-240 px, held 4-25 updates: the
    original's bend (default) 2 of 72, saved when short, wide from about 8 updates (0.16 s) on;
    with Curl shots (match/shot_bend, SHOT_BEND 2.5) 27 of 72. Stronger curl (3.5-5.5, tried
    against another side) only goes wide more.
    With the original's keeper reach too (reach 144, 12 px), 0 of 72: the original is as hard
    from the middle (v1 itself not run). Told the owner: try Curl shots; his call whether it should
    be on by default. (12 px a yard across the goal: the edge of the box is about 216 px.)
  - Crowds by ground size (owner: lower divisions "too full", Allan v Porfor "sound like a 50000
    seater stadium"): Stadiums.crowd() {capacity, attendance, share}: how full by capacity
    (FULL: 2,000 seats 18-40%, 5,000 22-50%, 10,000 35-70%, 25,000 60-90%, 40,000+ 80-100%;
    v2 figures, unverified), also the report's attendance. The drawn crowd is that share
    (was 93%+ everywhere since 28 Nov) and under 60% it is spread through the stand in groups
    (V2Crowd thin/patch), not packed at the front. Noise from the number of people
    (CrowdAtmosphere.people_size: 0.13 at 500, -23 dB; size_db floor -24, was -14), songs rarer,
    and the disks' crowd samples (roar, oooh) at 0.6 x that (SoundBank.crowd_db). Ground size
    from the home capacity (35,000+ big, 12,000+ middling, else small; MatchView
    _ground_size_level), was the human side's skill; the roof colour from the home side's kit.
    Allan: 680 of 3,000 (estimated capacity). Fans leaving when losing was already there
    (1.2.x, crowd_atmosphere leave). (The 21,470 "Hull" was another side: Humber Tigers is in the First Division file.)
  - To do: more kinds of ground (owner: "lots of different stadiums"): asked him which.
- **1.2.27 (17 Dec, the owner's list and screenshots; the owner: "commit and release"):**
  - Crowd "in the old format and not animated": on the wet, muddy and Wembley pitch pictures the
    crowd itself is drawn in #444455 (the normal pitch's #444477), the colour 1.2.24's tunnel
    filter scores as tunnel wall, so about 5 in 6 fans were dropped and the disks' crowd showed
    (logged with --log-crowd: 9,000 of 53,000 crowd pixels). That colour scores nothing now when
    it is over 3% of a stand band (TUNNEL_WALL_SHARE). The grass colours the finder skips are
    the picture's own (the two commonest at the centre), not the normal pitch's: snow had fans
    on the verge, dry lost two thirds. All seven surfaces, both views: 37,000-60,000 found.
  - LED board on the right upside down: both side boards read upwards, so the right one had its
    lettering's top to the pitch. A side board right of the picture's middle now reads downwards,
    its top to the stand (V2LedBoards._pic_w).
  - Highlights at full time drawn the second half's way round: a first-half goal went in at the
    wrong end. Each clip keeps the view's ends (_highlights[].swapped), put back afterwards.
  - Time on the ball in match time (on_ball_seconds: updates x 2700 / the half's updates).
  - Injured player's substitute: the human picks (MatchFlow.human_picks_injury_sub,
    injury_sub_choice / choose_injury_sub; MatchView opens the bench for his slot, "INJURY - n
    SUBSTITUTIONS LEFT"; B or U lets the game pick). Not in LAN or test runs
    (--pick-injury-sub for those). Player 2's side still picks by itself.
  - Ratings page: each player's head, G/D/M/F, and an arrow up (came on) or down (went off)
    with the minute (subs_log has "minute"; player_ratings has position, sub_on, sub_off).
    The player page redone: head, name, club, position (and ON/OFF minute), the rating in a box,
    then nine tiles (saves and goals against for keepers; minutes played). main.gd
    --match-screen=report --report-page=1/2 for screenshots.
  - Keeper rated 7.8 with one save: a clean sheet was +1.0 whatever he did. Now his share of the
    result is half, a clean sheet +0.2 and +0.15 a save (at most +1.0), and +0.2 a save (was
    0.25). That keeper: about 6.8.
  - Possession: owner 0 is no one, and opponents.owner >= 0 counted every loose ball, pass in
    flight and stoppage as the away side's. Now the side on the ball (keepers holding included),
    and a ball in flight stays with the side that last touched it.
  - Second legs: MatchFlow.second_leg (Cup.match_rule and C26Career.match_setup say so) and
    aggregate() / aggregate_text(): "AGGREGATE 3-2" on the half- and full-time screens (both
    styles) and the match report's title, "AGG 3-2" beside the score in play.
  - Long shots: tests/long_shot_probe.gd (the best shooter, only the keeper defending, 7
    aftertouches at 5 places inside the posts, 19-34 yards). With v2's keeper reach (18 px) 2
    of 140 went in, none past 19 yards; with the original's 12 px, 20. Now a shot the human kicks
    from 120 px (15 yards) or more has the keeper reach 10 px for an 85+ shooter, 12 for 70+,
    14 below (GoalSimulation.LONG_SHOT_REACH), until he touches it or anyone has the ball (75
    updates at most). Mouland: 27 of 140 (12 of 18 on target from 19 yards, 8 of 10 from 29;
    from 34 yards he still has time). Computer shots unchanged. the owner to judge in play.
  - Tests: injured player's substitute chosen, the aggregate, a quiet keeper's rating (1031
    checks). The run-through check fails, as it already does at 1.2.26 (1 of 4 runs through with
    defenders stepping out, 0 of 3 without): not from today's changes, still to look at.
  - Still to check from the photo: the original-style player page's head looked headless.
  - Also in 1.2.27, from 14 Dec after 1.2.26: the free-kick tap keeps its loft (stick up straight
    after the tap no longer raises it), v2_lob_flight cleared at a free kick and when a lob's touch
    ends, and the keeper's shadow between his legs (V2KeeperKits._between_legs).
- **1.2.26 (14 Dec, from the owner's play):**
  - Crowd clip levels by ear (recorded_crowd.gd CLIP_DB, with each change's history in its
    comment): bed_3, chant_5, chant_6 -18; bed_1, bed_4 +7; build-ups -1; the applause +4.
    bed_1 never plays its first 6 s (CLIP_SKIP).
  - Crowd back in the view across (owner: "they are the old crowds now"): 1.2.24's tunnel filter
    scored the view across's stands as tunnel (the same colours) and left about 6,000 fans of
    70,000, so the disks' crowd showed. The filter is for the upright view only now.
  - Free kicks could not be scored (owner: "impossible to score from", "you can't shoot fast"):
    over the wall the keeper's 18 px reach (v2) caught everything, and the original's 12 still
    caught shots into the corners (he tracks the ball along his line). With free_kick_aftertouch
    a human's direct free kick has the keeper reach 6 px (MatchFlow.FK_REACH 36) until anyone
    touches it or 75 updates pass. The dip is the original's times 2 again (LIFT_MAX), so a hard
    kick over the wall comes down under the bar. Tried in practice (--demo-fk): aim 5 right,
    loft 16-20, power 500-550, stick forward-right after 14 updates: goal; four of seven tried
    went in, straight at him saved.
- **1.2.25 (14 Dec, from the owner's play):**
  - Floodlight shadows removed (owner: "stadium flood light shadows remove"), with option
    match/floodlight_shadows.
  - Roofs (owner: "what has happened to the stadium roofs?", a photo): a roof in the club's
    colour with rust patches passed the crowd finder's 4-colour test, so fans (and empty seats)
    were drawn across it. The finder now skips each stand's roof (V2Ground.roofs). Checked with
    --roof=colour --weathered, before and after.
  - LED boards option is now a choice (owner: "an option for led adverts or not"): off, the big
    clubs' grounds (true, as before), every ground ("all").
  - Keeper rolls it out (option match/keeper_roll, on; the owner: "when the keeper has the ball he
    should be able to roll it out to a defender"): Simulation._v2_keeper_roll. While the human's
    keeper holds the ball, a press of fire passes it (the outfield pass, low hops under 10 px)
    to the team-mate the stick points at, or the nearest up the field; that press makes no slide
    or kick. Left alone he kicks long as before. tests/keeper_roll_probe.gd: 6 of 6 received.
  - Bend made realistic (owner, after the first recordings: "bending the ball needs to be
    realistic, not crazy bending/curving"): with boost above 1 (direct free kicks, and shots with
    option match/shot_bend, off) OriginalAftertouch turns the ball's path a little each update,
    the same all through the touch (spin: SPIN 24 x boost / 4096 rad an update, in whole
    numbers for LAN and replays), instead of the original's push that is strongest straight
    after the kick. A free kick curls at most about 23 degrees, a curled shot about 21. The dip
    is the original's times at most 1.5. Plain shots (option off) keep the original's bend.
    Tried in the match: from the practice free kick (456,236) the wall and a defender beside it
    (y 92-126, x 438-498) shut the low routes; over the wall (aim 25, loft 20, power 380, stick
    left) it dips and curls to the far post, and the keeper gets there. Pictures of the paths
    (old red, new green) and clips in build/recordings.
  - Free-kick aim colours need pace (owner: "I can only pass the ball to the keeper when it's a
    green line, no power"): on target but slow fades to white, green up to FK_FAST 50 updates to
    the line, white by FK_SLOW 110. Fast free kicks: loft about 5-10, power 450-550.
  - Demos for recording (owner: "can you record it so I can see you test?"): --demo-curl and
    --demo-fk (match_view.gd, with --smoke; --log-demo prints the ball), recorded with Godot's
    --write-movie and ffmpeg. Clips in build/recordings (not in git).
- **1.2.24 (14 Dec, from the owner's play):**
  - No fans and no crowd sound in any practice (owner: "no practice session should have fans
    ... no crowd sounds even when scoring"). The penalty practices keep four rows of empty seats.
    SoundBank.mute_crowd drops the disks' crowd samples too (the goal roar, score1, came through
    the Paula voices, not the Crowd bus). Test runs (smoke) still hear the crowd, as before.
  - Keeper sounds (owner: "when the keeper saves the ball or kicks it he has no sound fx"):
    MatchView._v2_sounds plays a kick thud from the keepers' events: clearance/rush_clear 25,
    contact/deflected/tipped 30, a throw ("pass") 32. Effects chosen by v2, not traced.
  - No fans on the players' tunnel (owner, photo): the crowd finder skips a pixel whose 7x7
    around scores 10 or more (#88aacc 1, #444455 3): the tunnel's roof and walls. At 7 it cut
    holes along the stands' diagonal rails.
- **1.2.23 (14 Dec, from the owner's play):**
  - Cameramen taken out (owner: "remove cameras"): v2_cameramen.gd and option match/cameramen gone.
  - Penalty practices (both): a small crowd. V2Ground seat_rows 4 and crowded (the seats
    speckled so MatchView's crowd test seats fans there; the terrace behind left plain: its stains
    and gangways read as crowd), _attendance 0.9, the crowd's sound on (CrowdAtmosphere.start_now:
    no kick-off to start it), so goals get their cheer. The other practices stay empty.
  - Set-piece aim and the change of ends (owner: free kicks "go wrong sometimes"): the stick was
    turned with the picture (right for running) while aiming a corner, free kick or throw-in too,
    so in the second half and at the bottom goal in practice up lowered the power (or loft) and
    left/right turned the aim the wrong way. MatchView now leaves the stick as pressed while
    MatchFlow.human_aiming(). Reasoned, not tested by a scripted run (scripted input never turns).
  - Free kicks, measured (tests: a ball flown from 456,236 at the top goal, yaw 0): the start is
    loft 25, power 400 (over the bar). Under the bar: loft 5 at power 400-550 (50-31 updates to
    the line), loft 10 at 300-550 (70-31), loft 15 at 250-450, loft 20+ only at 250-300 (slow
    lobs, 67-178 updates). Loft 0 never reaches the line. So a hard shot is loft 5-10 and power
    450-550. Controls (ModalAim/SetPieceAim.adjust): up/down power (8 a step, speeding up); fire
    held, up/down loft (1 a step, speeding up); a press of fire under 24 updates and let go
    shoots, so hold fire longer than half a second to change the loft without shooting.
  - LED boards remade (owner: "themed boards look bad ... they have a fine grid ... make up lots
    of adverts and animation"; photos): one LED a picture pixel with a dark grid one screen pixel
    wide between them; two made-up adverts alternating along the boards (12: holidays, pizzeria,
    sports maker, cola, film, band, game, bookshop, fashion, lager, mobile, energy drink), each a
    panel with an 8-frame animation drawn into small pictures when first shown, the next pair
    wiping across every 7 s; the club's welcome and the score between them; GOAL! over the whole
    board after a goal. Fonts 5x7 and 3x5. No real brands.
  - Stand shadows by ground (owner, 14 Dec, photos): V2Weather.ground_look(hash of the home
    club's name): reach x0.8-1.8, style plain, steps (3-5 roof sections of different reach, the
    steps slanting the sun's way) or bars (a see-through roof at 45% of the shade, its frame in
    slanting bars every 46 px). Tests: --shadow-style=, --shadow-reach=, --shadow-seed=.
- **1.2.22 (14 Dec):** (owner: "leave the capped penalty aim as it is for now": the original's
  uncapped run-up aim stays; no option.)
  - Corner aim colours (owner, 13 Dec; option match/corner_aim_colours, Rules, on): MatchFlow.corner_hint
    flies the aimed cross on and takes the point nearest a target (32 px in front of the penalty
    spot, towards goal) where it's at head height (28) or lower, until it first lands after
    flying over heads: within 16 px green; short or off line fades to white, past it to red,
    over a window of 14-40 px by the taker's passing. Probe (top-left, loft 30): green for aims
    100-104 at powers about 310-450; the original's starting aim 107 pale green.
  - Injured player flickering as he went off (owner): still down (OriginalInterruption in
    referee_wait), _tick_fallen kept him lying while the walk-off ran him, so he jumped from
    lying to running. Now he gets up first (the get-up animation), then hobbles off
    (MatchFlow._actor_of). Test switch --test-injury (every foul injures, the victim falls;
    OriginalFoulEvent.force_injury) with --test-restart=foul,...; it logs the victim's pose.
  - Free-kick practice "goes wrong sometimes" (owner): not reproduced. --log-practice (state
    changes, each kick's kind) and a scripted taker for --practice=free_kick: 35 kicks, all
    direct and the human's, each ending in a goal kick, a throw-in or the 200-update play-on.
    Need what he sees. Told him: a harder free kick is less loft (fire held + down) and more
    power (up); green only says it reaches the goal under the bar, a chip too.
  - run_tests: "17 resources still in use at exit" (3 times) is there on 1.2.21 too.
  - LED boards (owner, 13 Dec; option match/led_boards, Looks): V2LedBoards finds the board
    faces on the finished pitch picture (bands 9-18 px thick, 40+ long, in #ccccee/#444477/
    #88aacc; 4 in each view; about 0.4 s at the start) at a big club's ground (level 0, STADIUM;
    --led-boards forces it) and covers them with LED panels: WELCOME TO <home> scrolling in the
    home colour, the score, the clubs' colours chasing, GOAL! flashing in the scorers' colours
    for 6 s. Its own 3x5 font, 2 px a dot; along the side boards it reads upwards.
  - Cameramen (option match/cameramen): V2Cameramen, 46 px behind each goal line, four
    photographers either side of the goal and a TV camera on a tripod, the lens towards the
    pitch's middle; flashes for 4 s after a goal at that end. Not in practice.
  - Crowd flags (owner, 13 Dec): crowd.gdshader flag() takes a seed per seat: small, middling or
    big (a taller pole; all inside the slot's reach, so no extra cost), and halves, three stripes,
    a badge, or a band with the name (strokes). A club whose two colours are alike gets white
    (or black) as the second.
  - Floodlight shadows (option match/floodlight_shadows, with the stadium shadow on a sunny day,
    not at training): V2Weather.floodlight_polygons, four pylons 130 px behind the goal lines and
    a fifth of the width in from each side, shadows 540 x SUN long with the lamp head's grid; the
    near end's two cross the pitch in the sun.
  - Weather changes (owner, 13 Dec; option match/weather_changes, with match/weather): by the
    fixture's names (V2Weather.setup seed), about 30% of dry days get a shower part-way
    through (rain fades in over 4% of the match, the shadows fade out, 10-30% of the match long),
    about 36% of wet or snowy days stop. The rain's sound follows (RainSound.level). Presentation
    only: the pitch plays as it started (a wet pitch from a shower would be a gameplay option, if
    the owner wants it). Tests: --weather-seed=, --weather-at=<0-1>.
- **1.2.21 (14 Dec), from the owner's play:**
  - Practice: no kick-off; the first set piece straight away (MatchView: KICK_OFF at the first
    update goes to _practice_restart; no team sheet, no walk-out). Without a kick-off the clock
    never starts: set-piece practice has no time limit. After a goal, the next one straight away
    (not the walk back to places).
  - Penalty practices: only the taker and the keeper (MatchFlow._start_penalty sends the rest
    off, _hold_sent_off). flow.practice is now every practice's id (the checks are by name).
  - Practice menu: "Goal: top/bottom of the screen" (Settings match/practice_goal). The bottom
    goal is the same practice drawn half a turn round (MatchView._practice_flip, as at a change
    of ends; the stick turned with it). Practice never changes ends. --practice-bottom for tests.
  - Keeper kits: V2KeeperKits._shadow_under: kit-coloured green with nothing of the keeper below
    it, touching shadow below or on its left, and green joined to it along its row or above it,
    is shadow (the gap between the legs, the strip under a flat dive); not green held between
    black outline on both sides of its row (_outlined). All poses of both sheets checked in pink.
  - Training ground: the stand back, empty, no roof: its front wall, 2 rows of blue seats, a low
    back wall, bare concrete terraces behind (V2Ground._training); no animated crowd there (it
    took the bare terraces for crowd). The 13 Dec rough grass and fence are gone.
  - Penalties "broken on the Steam Deck": not reproduced. tests/penalty_probe.gd: 80 human kicks
    of every aim and press at the guessing keeper, 80 computer kicks at the human's: none stuck,
    no keeper left down. The match screen with --practice=penalty and scripted input: goals,
    saves, catches. But: the original's aim (SetPieces.penalty_steer, $1d950) adds one step of
    sideways speed for every update the stick is held in the run-up, with no limit: held
    through the run-up the ball crosses the line at x 325 or 586 (posts about 408-504), always
    wide. A tap aims inside the post. With the keeper now diving (1.2.20) and straight kicks
    caught when he stays in the middle, holding the stick means no goals. Asked the owner: a capped
    aim as an option? (A gameplay change: needs his agreement.)
  - Run-through check in run_tests.ps1 FAILs (original 0 of 3, defenders stepping out 1 of 4,
    seed 2): the same on the unchanged code (checked in a worktree of 9d9e881), not from this.
  - Recorded crowd, by ear (owner): RecordedCrowd.RECLASS plays cheer_3 as a chant, goal_2 and
    oooh_2 as applause, and leaves oooh_1 out (so the near miss is the generator's again);
    CLIP_DB gives each clip its own dB: beds 1, 2, 4 +3, bed 3 -8, build-ups -4, chants +3,
    chants 5 and 6 -8, chant 7 +6. The files keep their names (game/audio/crowd, not in git).
    Reclassified clips go after a kind's own, so applause_1 is still the shot applause.
- **1.2.20 (13 Dec):** penalty_guess (MatchFlow._keeper_guess): the computer keeper picks
  left/middle/right at the strike, right PENALTY_READ_POOR 0.33 ... GOOD 0.45 by skill/245, the
  ball's way by sideways/forward pace (< 0.12 middle); wrong = a save started the wrong way.
  Test (8 runner matches, team 0 penalties): off 31/86 scored, on 44/64 (keeper wrong 48).
- **1.2.19 (13 Dec), from the owner's play after 1.2.18:**
  - Ovr typeable in the team editor (empty = worked out) and read from the CSV "overall" column
    when it differs from the worked-out figure; skill or position edits still clear it
    (owner: "keep that"). Teams.diff/apply carry "overall".
  - TeamCsv.import_folder(): IMPORT reads every .csv in the Goals folder, oldest first.
  - Practice and Arcade go through the Single Match screen (heading "Practice: <kind>", back to
    the Practice menu). New practice "penalty_save" (the away side takes penalties).
  - Practice ground: V2Ground Kind.TRAINING (stands, wall and roof grass, a post-and-wire fence,
    the boards' light columns grassed over); crowd_atmosphere.empty mutes the Crowd bus; no
    touchline people, no stand shadow; the referee in a training top (Kits.player_sheet in
    TRACKSUIT_TOP/BOTTOM: the coat sheet left green patches on his poses). Trees and birds tried
    and taken out (owner: "look terrible").
  - Roofs: weathered (rust, puddles) on two in three sheet/colour roofs of middling and small
    grounds, skylights on a third of metal roofs, shadow_px 4-12 by club (all from the name).
  - Half-time CONTINUE: the default highlight compared with "continue"; the break's id is
    "resume". Lit in both menu styles now.
  - bed_2.ogg: 16.0-18.6 s cut (a child's scream, the owner); old file kept in crowd sounds/clips.
  - Free kicks (option free_kick_aftertouch): MatchFlow.free_kick_hint colours the aim dots
    white (short) / green (on, right power) / red (over), window FK_WINDOW_POOR 6 ...
    FK_WINDOW_GOOD 30 px by the taker's shooting; OriginalAftertouch.boost 2 for FK_TOUCH 35
    updates on a human's direct free kick (1 elsewhere: the original's), late changes count.
  - Practice set pieces: a stoppage that isn't the practice's own restart, or a kick-off, goes
    straight to the next one (owner: penalties led to corners). Free-kick spots moved out of
    the box (OriginalReferee.penalty: y < 216, x 192-720).
  - Replays: a new press of fire skips one (MatchView._replay_fire_was), not for saved replays.
  - Penalties: explained to the owner (hold fire for power, stick left/right during the run-up);
    offered an aim-first option if he wants it.
  - Still open: keeper practice throw-ins (owner: "has issues"; not reproduced in MatchRunner,
    need what he sees); keeper shadow (the owner to send a screenshot); free-kick aim line coloured
    by power and accuracy, harder for poor takers (owner, 13 Dec, next); weather changing during
    a match, crowd clothing by weather; LED boards for top clubs; cameramen behind the goals;
    floodlight shadows on sunny days; crowd flags varied in size, some with the team's badge
    and/or name (owner, 13 Dec); corners' aim dots coloured as free kicks' are (owner, 13 Dec).
    Practice: no kick-off at the start, straight into the chosen practice (owner, 13 Dec).
    Practice for volleys, first-time shots and bicycle kicks: balls fed in (crosses, cut-backs,
    chips) for the player to strike (owner, 13 Dec). Bicycle kicks aren't in the original or v2
    yet: a new move, an option.
- **1.2.18 built and committed (13 Dec), from the owner's play:**
  - Keeper rush: a keeper who has come out gathers the ball in his box (no catch roll; "rush_catch").
  - Keeper kits: a pose is 32 px wide when 6+ rows meet at the cell edge (V2KeeperKits.JOIN_ROWS):
    the yellow keeper's flat dives were half green. Some crouching side-on poses still unsure.
  - Referees in the career (C26Referees): one of the disk's 16 a match, the same one for a played
    match; his multipliers scale quick-result cards; season and career counts; STATS > REFEREES.
  - Menus: highlighted buttons white with an orange ring (ACCENT_HOVER white); half time lights
    CONTINUE; ModernList: up/down move between buttons when the table fits, the mouse moves the focus.
  - First-time shots: a tap as a moving ball comes to him (64 px) kept 24 updates (tap buffer).
  - Tired effects (option match/tired_effects, stronger tiring only): passes/shots stray up to 14
    degrees more below 0.8 energy, a 3-in-1000 chance a tiring step below 0.7 of pulling up
    injured, the computer subs a player below 0.72 after 60% of the match or one pulled up.
    tests/tired_probe.gd: 6 matches, 1 sub, 0 injuries, goals 7 v 6.
  - Fouls named the keeper: the computer's slide now keeps its victim for the referee (v2_ai_slide).
  - Practice menu (main menu > Practice): attack against the keeper alone (MatchFlow.practice
    "keeper": the other side's outfield players kept off as if sent off, you always kick off), and
    repeated penalties, free kicks, corners, throw-ins (MatchView._practice_restart; --practice=kind).
    A computer match in the keeper practice ran to full time, 5-0.
  - Rough play (option match/rough_play): tired players, and the "rough" half of the teams (by
    name) once 3+ down, slide in at the man on the ball (V2AiSlide._rough_slides). Forced 5 down:
    fouls 4 -> 8, slides 30 -> 38 over 4 matches.
  - Dugouts: a dashed technical area in front of each (V2Dugouts._technical_area).
- **1.2.17 built and committed** (owner, 13 Dec: "yeah ok"): the entry below, with "Keepers come
  out" off by default (the owner will try it; the last probe: goals 50 on / 49 off, saves 184 / 173,
  out about 70 times a match, no dives or catches yet). Bar: keeper skill 95 (skill is the
  keeping skill / 2; english.tms 88-96). Outside his box he kicks clear (owner: no handling
  outside the area). Stands redrawn on alternate frames (Deck at corners; F4 readout still
  wanted). Release notes docs/release-notes-v1.2.17.md; commands in docs/GITHUB.md.
- **After 1.2.16 (in 1.2.17):** the owner, 13 Dec: "we need to fix the foul sounds and near goal
  misses as I just missed the goal and the crowd did not instantly play a sound at all".
  - Fouls: the original's own tackles knock a player down through OriginalInterruption's fall
    animation (not the v2 slides' "fall:" event), so they had no cry. MatchFlow now watches
    every outfield player in play: the update one starts to fall, the cry (17/18) and the
    crowd's foul reaction (the other side as the fouler); at most one per 50 updates.
  - Near misses: the original's window ($175e6: within 84 px of the goal's middle, under 56
    high) left shots over the bar or a little wide silent. A shot (the stats' shot) now sends
    "shot" (the stadium crowd rises to level 0.75), and a ball over the end line within 170 px
    and under 110 high within 120 updates of a shot sends "wide": a smaller "oooh" (0.4).
    The original crowd style ignores both.
  - the owner: "oooh_2 is an applause": game/audio/crowd/oooh_2.ogg renamed applause_2.ogg (the
    applause at kick-offs and restarts; applause_1 stays the one after shots). Not in git.
  - New recording F5 (freesound_community-soccer-stadium-10-6709.mp3, the owner: "use for chants and
    in the background"): bed_2, bed_3, chant_4, chant_5, chant_6 in game/audio/crowd (not in git;
    CUTS.txt). Licence assumed Pixabay's (free in games, not to be shared on its own): unverified.
    Mistake: the cut first overwrote clips/bed_2, bed_3, chant_4 (older candidates); re-cut from
    F3/F4 by CUTS.txt's times; the new ones are in clips/new_6709/.
  - News panel: always ends with the window, the club's cups, its three stars and the budget
    (a new career's panel was empty).
  - Lists with columns (owner: "these menus are horrible"): ModernList.columns and row "cells"
    (position badges, rating chips, shirts, flags, strength bars); drop-downs (ModernList.drops:
    a button opens its options, chosen("id:n")); the view's own buttons (top_buttons) in a bar
    under the title. Done: country (flags), division, club (shirts, strength bars across the
    division), club preview, transfers, squad, club view, wish list, the career tables'
    division drop-down. The original style keeps its lines. ModernList takes InputEventAction
    too (screenshots' --press). Menu flow test: first row 0 with columns.
  - Best eleven (owner: "why are the best players not in the starting 11 ... man city only plays
    with 1 forward"): match/best_lineup.gd (BestLineup), option match/best_eleven (on): each
    side's best keeper, then outfield places filled best fit first (6 less a line out, 14 two),
    for each of the four tactics (slots from the .tac files' ten roles by mean depth: 4-4-2 has
    shirt 4 in midfield, 9 and 11 up front); the best total's tactic. Applied in
    OriginalAssets.side_team (not over a remembered PICK/VIEW line-up). City: Dios for
    Shamanov, Channi for Allon, Dora up front with Mouland, 4-4-2. A career starts with your
    club's best eleven too. Tests: the original's checks with it off; cvc and human pass
    probes OriginalAssets.as_filed. Only four formations exist (no 4-5-1).
  - Bans (owner: "a player got a 3 match ban ... but I could still play him"): he started on
    the bench but PICK/VIEW TEAMS let him back. OriginalAssets.unavailable (a career match's
    suspended and injured, per side): shown in red on the modern pick view; a swap putting one
    in the eleven is refused with the reason.
  - Free kick wall facing (the owner's screenshot): placed players are pinned with their facing too
    (_hold_pins). Not yet checked on screen.
  - Goal on the line, again (the owner on 1.2.16: "my keeper saved the shot but it went in, ball was
    not there and the net didn't move"): a keeper's contact, catch or clearance in the goal's
    update now makes it a save too (the probe's "came back out" goals).
  - Steam Deck: slower at corners (owner); not seen here (153 fps at a corner and zoomed out).
    The corner view zooms out, so more crowd and pitch are drawn; needs F4's readout on the Deck.
  - The disks' sounds for the owner to hear: written as WAVs to the save folder's export/v1_sounds
    (not in the repo), each at the pitch of its first effect (8287 Hz where none, assumed).
    the owner on them: nearclap on saves and near misses with the recorded applause, fading out
    (CrowdAtmosphere._nearclap, NEARCLAP_HOLD); no horn5 (the goal's horn gone); no chant10
    (out of CHANTS and the stadium "oooh"; the post's 41/42 play the clang 39/40 but for the
    original crowd style). "All the other sounds are good ... dynamic sounds due to events
    are great."
  - Keepers come out (option match/keeper_rush, off by default at first; on since 19 Dec, every keeper, weaker ones later and less far): OriginalKeeperActor.rush, _rush_at: an
    opponent on the ball running at goal within 170 px of the line (+ up to 50 for skill),
    within 130 of the middle, and no defender of his within 100 px either side between ball and
    goal; he chases it (Pursuit), grabs it within 12 px (catch_ball), dives across its path
    within RUSH_DIVE (owner: "he should try and dive or grab the ball"). keeper_rush_probe.gd
    compares on/off. First tries: 200 px and no defender test, 140 times a match and more goals;
    70 px cover, 110 a match, goals level.
  - Highlights (option match/highlights, on): each goal's clip kept (MatchView._keep_highlight,
    from 220 updates before to REPLAY_AFTER after); at full time they play at half speed one
    after another before the full-time screen; Enter next, Esc skips. Not in LAN or replays.
  - Leagues abroad (C26Europe.add_leagues): the 12 strongest other countries' top divisions,
    quick results on their own random numbers (the career's unchanged), in s.abroad; in the
    tables' drop-down. Older saves get them on loading, caught up to today.
  - Career pages in columns: stats (in form, best: club shirts, rating coloured), top scorers,
    clubs, deals, the player's skills as bars (no heading row: ModernList._headed needs a
    title); drop-downs for stats' view and division and scorers' competition. ModernList
    redraws during its entrance (buttons stopped 24 px low with no input).
  - Crowd: EMPTY 6% (was 3; the owner: "have the odd empty seat"). Fans leave a lost match
    (CrowdAtmosphere.leave): from 75% of the match a side 2+ goals behind loses 18% of its fans
    a goal past that (55% most), trickling; empty seats in the shader (leave uniform, each fan's
    random byte) and the crowd bus quieter by the home share gone. --leave=0.5 for screenshots.
  - Wall facing: still not seen on screen (the camera stays on the kicker).
  - The six new_001 clips in (owner: "good sounds"), by their shape: fading_cheer cheer_3,
    burst oooh_2, lumpy chant_7, rise_and_roar goal_2, rise_only buildup_2, murmur bed_4
    (game/audio/crowd, kept out of git; CUTS.txt).
  - Star control in grades (owner: "85+, 87 better, 90 and 90+ even better"):
    GoalSimulation.star_grade, STAR_TOUCH_SHIFT, STAR_PULL, STAR_RUN_ON; 90+ turns with the
    ball through 135 degrees. Grade 1 is the old star control.
- **1.2.16 built and committed** (owner, 13 Dec: "commit and release"): the entry below,
  docs/release-notes-v1.2.16.md, the commands in docs/GITHUB.md. Not pushed (the owner pushes).
  1028 checks, menu flow 188, world 17.
- **After 1.2.15 (in 1.2.16):** the owner, 13 Dec: "I've just created a new career and the
  menus are still the same, all basic". The career hub is now ui/modern/modern_career_hub.gd
  (ModernCareerHub, modern style; the original style keeps the list): header with the club's
  shirt, name, season line, budget and window; a banner in the club's colours (the brighter of
  its kit's two) with the last result (scorers, AET / pens) and the next match (TODAY when
  it's today), or the season's winners; panels: the division's table around the club with
  FORM boxes, NEWS (offer, unhappy, bans, injuries, loans, deals, the month's awards, in form,
  top scorer), FIXTURES (opponents' shirts, day, competition); the pages' buttons and the
  day's choices. Same ids as the list hub. Checked in screenshots mid-season and at the end.
  Still lists: SQUAD, TRANSFERS, TABLES, RESULTS, STATS, HISTORY and the player page.
  Same day, the owner's match report (not committed either):
  - Saves: the crowd's applause was late (the flow's saves count only went up when the keeper's
    save ended, then 0.9 s more). Now the "save" crowd event (at the keeper's touch) brings the
    oooh and applause at once (CrowdAtmosphere, SAVE_GAP 90 updates between two).
  - Fouls: no cry or boos when a player was brought down: they waited for the referee to give
    the foul, which comes late or not at all. The v2 slides (v2_slide, v2_ai_slide) now send
    "fall:side" when the tackle lands; MatchFlow plays the cry (effects 17/18) and the crowd's
    foul reaction then (last_fall_frame stops a second one when the foul is given within 75
    updates). The crowd's foul reaction is in all three styles now (original: whistles 33/34).
    Not checked against the original: which sample it plays 12 frames into the foul ($1854e).
  - Keeper kits at the line-up (the owner's screenshots): the standing keeper's shoulder shadow
    and a patch beside his head took the kit colour. V2KeeperKits: the shirt-above rule stops
    at the keeper's outline (black or skin just to the left) and the column rule only inside
    the row's outline. All poses of both sheets checked in pink.
  - Crowd: "you can't really hear the crowd from the wavs and there is a weird loop sound":
    the generator under the recordings down from 0.7 to 0.2 (REC_NOISE), the recordings up
    (bed 0.55-1.0 from 0.3-0.75, build-up 1.0, all +4 dB, RecordedCrowd.BOOST_DB). Not heard
    (no sound device here): the owner to say.
  - The ball vanishing at a goal: found with goal_probe.gd (which now also reports a ball that
    jumps in an update around a goal, or one never over the line): the ball crossed the line in
    the same update as the keeper caught it, so it was in his hands on the line and the goal
    counted (Blackburn v Manchester Red, seed 107). With the Off the bar option
    (match/bar_rebound, on by default) MatchFlow.after_tick now makes it a save ("held_on_line").
    Rerun: 0 odd. 1028 checks.
- **1.2.15 built and committed** (owner, 13 Dec: "commit and release"): the work below,
  docs/release-notes-v1.2.15.md, the commands in docs/GITHUB.md. Not pushed (the owner pushes).
  1028 checks, menu flow 188, world 17.
- **After 1.2.14:**
  - Menu music: the owner, 13 Dec: "remove that music it's so bad. I'll sort a wav". The generated
    loop is gone; MenuMusic now plays music/menu.wav (.ogg, .mp3) from the save folder, else
    res://audio/music/menu.* (game/audio/music/ gitignored like the crowd clips until its
    licence is known), else nothing. Loading a WAV from the save folder checked.
  - (10f) Loans, the wish list, players wanting to leave: career26/c26_moves.gd (C26Moves).
    Loan in from the player page (LOAN TO JAN in the summer window, LOAN TO MAY): substitutes
    and reserves only, not stars, a fee of 5% of his value (10% to May), an 80+ player won't
    drop a division. LOAN OUT on the squad page (to the club with the fewest players in your
    division or the one below; to January in summer, else to the end). Loaned players carry
    "loan" {from, until}: not for sale, kept out of computer deals and offers; January loans
    go back on the January window's first day, the rest at the season's end (C26Career.loans).
    WATCH / UNWATCH on a player page; WISH LIST on the transfer page finds each wherever he
    is now (C26Career.wishlist). Unhappy (C26Career.unhappy, each window's first day, at most
    2): a substitute rated 2+ over your eleven's average ("wants first-team football", over it
    once picked) or an 80+ player outside the top division ("wants a higher level"); shown on
    the hub, squad and player pages; his match ratings 0.5 lower. At other clubs about 1 in 6
    of the players too good for their club "want to leave" (player page): they agree terms
    with you, but the club may still refuse. 1028 checks.
  - (10a) The career's cups drawn as the World Finals's hub is: ui/modern/modern_cup.gd
    (ModernCup; modern style; CUPS on the career hub; LIST goes to the old list, DRAW back).
    A banner with the last match (yours first: large score, both sides' scorers, AGG / AET /
    PENS) and the next (round, leg, day), or the winners with a trophy; then the rounds of 32
    clubs or fewer, each split into halves either side of the final, every tie with both
    clubs' shirts (ModernStyle.kit_icon), the aggregate and penalties. Bigger rounds (the FA
    Cup's early ones) only in the list. No lines between rounds: the later rounds are drawn
    from the winners, not a fixed bracket. Play-offs keep the list. main.gd --c26-comp= for
    screenshots (checked: European Champions mid-season, English League Cup, a finished English Cup).
  - Fix: foreign clubs in Europe were far too weak (Madrid White strength 53 against North London Red's
    154: one ratio for the squad figures, while the English strengths rise much faster at the
    top). C26Europe.strength_for now averages the 4 career clubs with the nearest squad
    figures. Three seasons' finals: Catalonia Blue 3-1 Paris SG, Paris SG beat Munich Red, Ruhr Yellow beat
    Munich Red; English clubs won the Europa and Conference Leagues.
- **1.2.14 built and committed** (owner, 13 Dec: "please commit and release on github"):
  version 1.2.14, docs/release-notes-v1.2.14.md, the commands in docs/GITHUB.md. Not pushed
  (the owner pushes). 1025 checks, menu flow 188, world 17, v1 equivalence PASS.
- **1.2.13 built and committed** (owner: "commit and release to github"): version 1.2.13,
  docs/release-notes-v1.2.13.md, commands in docs/GITHUB.md. Not pushed (the owner pushes).

## Next (for 8 December)

- the owner to try: a career abroad (Career > New career > a country), the Import Data page.
- Career abroad, to judge: budgets and prize money (England's figures), the moves between divisions.

LAN friendly: in since 1.2.1 (see 7 December, evening). Still to do: substitutions over LAN;
a real network between two computers (owner).

the owner's list, still to check:
- the owner to try: a World Finals and the European Finals with his nation, a played knockout match to extra time
  and penalties.
- the owner to test 1.1.0 on the Steam Deck (docs/STEAM-DECK.md checklist).
- the owner to check: the players and clubs with his file (Options > Teams; Edit Teams shows ratings,
  values and wages); correct anything in the CSV and import it again.
- the owner to try: a snow match (orange ball, grass showing through slides), the grounds of a few
  clubs, the corner run-up, the scorers and MOTM on the fixtures pages.
- Restarts on v1's roster engine still wait for v1's match integration (v1 not changed from here).
- If computer v computer looks right: results played out in the career, as an option.
- Owner to judge: the 10-yard walls; club strengths; the rating and MOTM weights.
