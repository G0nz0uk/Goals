# Notes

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
- OriginalAssets maps v1's s1*/s2* sheets to real teams (--home=/--away=, default Aberdeen v
  Arsenal; the away side switches to its second kit when the main colour groups clash).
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
  (Aberdeen), so team choice changes kits and names, not abilities.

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
