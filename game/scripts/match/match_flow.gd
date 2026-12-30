class_name MatchFlow
extends RefCounted
## v2 match flow around v1's simulation.
##
## Original parts:
##  - clock: v1's OriginalMatchClock kernel ($17f00, verified against the CPU), started like
##    the original: elapsed = period length, deadline 0 ($150f6, $1537a).
##  - period lengths: the match-length table in master.dex (SPS $2811c / SR $2658c):
##    3000, 9000, 15000, 30000, 60000 updates per half = the menu's 2*1 ... 2*20 minutes.
##  - lines, posts, nets and goals: v1's OriginalBallBoundaries across the whole pitch (status
##    1 touchline, 2 end line, 3 top goal, 4 bottom goal), via the simulation's v2 hook. The
##    human side attacks the top goal (the opposing keeper starts at y 6).
##  - messages: the game's own words (text.eng, InGameMessages): THROW-IN TO, CORNER TO,
##    GOAL-KICK, GOAL!, HALF TIME, FULL TIME.
##  - sound requests: the clock's end-of-period whistle [3, 8]; goal [2, 0] and [3, 1] as
##    OriginalGoalEvent requests them.
## v2 simplifications until v1 integrates the original sequences:
##  - kick-offs: positions are the original's kick-off cells from each side's tactic file
##    (cell 150 kicking, 151 receiving; v1 OriginalTactics.state_target, $142fe), so the
##    receiving side waits outside the centre circle and two forwards stand at the spot. The
##    kick-off whistle [3, 7] sounds and the clock stays stopped until the kick, as in
##    OriginalKickoffEvent. v2 holds every player but the kicker in place until the ball
##    moves (the original's kicker routine, OriginalKickoffActor, runs on v1's roster engine).
##  - after a goal, play runs on without your controls (the ball goes into the net); the
##    scorer celebrates as in the original (_celebrate_tick). The side that conceded kicks off.
##  - corners, goal kicks and throw-ins run the original taker routines (see _start_corner,
##    _start_goal_kick, _start_throw_in); the other players are placed rather than walked.
##    Free kicks and penalties still use the simplified restart (_do_restart).
##  - half time freezes; there is no change of ends.

const DURATIONS := 0x2811c       # 5 x u32, updates per half
const SPEEDS := 0x2811c + 20     # 5 x u16, match speed option (150 200 250 300 320)
const LENGTH_NAMES := ["2*1", "2*3", "2*5", "2*10", "2*20"]  # menu text (text.eng, Options)
## The original's goal event ($18ec0, v1 OriginalGoalEvent): 6 updates, the cheer, 100 more,
## the scorer credit ("SCORER - NAME"), 100 more, the action replay request, 50 more, then the
## ball goes to the centre. Session 7 (owner, 26 Nov): GOAL 0 s, SCORER 2.2 s, replay 4.3 s.
const CELEBRATE := 256
const SCORER_AFTER := 106
const REPLAY_AT := 206
## The automatic replay shows the goal from this many updates before it to this many after
## (session 7: about 6 s before to 1 s after, at normal speed; measured, unverified).
const REPLAY_BEFORE := 300
const REPLAY_AFTER := 60
## "KICK-OFF" shows from the start of the kick-off for about 3.6-3.8 s (session 7 frames
## 866-896 and 1872-1898, measured; unverified), whether or not the ball has been kicked.
const KICK_OFF_MESSAGE := 185
const OUT_PAUSE := 60            # v2: 1.2 s before a restart
## v2 (owner, 8 Dec): "when the keeper tips the ball out for a corner ... let there be more of a
## pause so you can appreciate the keeper save": a corner off a keeper's touch in the last
## SAVE_RECENT updates waits SAVE_PAUSE more. "After scoring it should wait with the players
## celebrating longer": option match/long_celebration adds celebrate_extra updates of
## celebration after the scorer's name, before the replay. v2's figures.
const SAVE_PAUSE := 90
const SAVE_RECENT := 100
const LONG_CELEBRATION := 150
var celebrate_extra := 0
var _keeper_touch_frame := -1000
## Half and full time (session 7 frames 2340-2386): "HALF TIME", every player jogs off to the
## tunnel on the left at the halfway line with the camera there (about 4.6 s), a short black,
## then the match screen. v2 opens the screen over the pitch after the walk-off (owner likes it
## over the pitch). Measured, unverified: the walk-off length.
const WALK_OFF := 320  # was 230: players on the far side were still on the pitch (owner, 28 Nov)
const SCREEN_AFTER := WALK_OFF
const HALF_PAUSE := WALK_OFF + 50  # scripted runs (no screen): the second half starts after this

const WIDE_OOH := 118.0   # px from the goal's middle (a post's outside is 52, a yard 11)
enum State { PLAY, GOAL, OUT, HALF_TIME, FULL_TIME, KICK_OFF, CORNER, GOAL_KICK, THROW_IN, FOUL, FREE_KICK, PENALTY, WALK_OUT }

const CornerKick = preload("res://scripts/original_corner_kick.gd")
const ModalAim = preload("res://scripts/original_modal_aim.gd")
const SetPieceAim = preload("res://scripts/original_set_piece_aim.gd")
const CornerActor = preload("res://scripts/original_corner_actor.gd")
## v2 corner timing (updates). The original waits 50 after the whistle, 50 more while the
## players walk to their cells, 5 on the spot; its taker then walks back, waits 37 and runs up.
## v2 places the players at once, so it waits these instead (approximate, not measured).
const CORNER_SETUP := 40
const CORNER_AI_WAIT := 37
const GoalKickActor = preload("res://scripts/original_goal_kick_actor.gd")
const Thrower = preload("res://scripts/original_thrower.gd")
const ThrowSupport = preload("res://scripts/original_throw_support.gd")
const Pursuit = preload("res://scripts/original_pursuit.gd")
const Formation = preload("res://scripts/original_formation.gd")
## v2 safety net: a goal kick or throw-in still waiting after this many updates (e.g. the
## computer finds nobody free to throw to for 30 s) falls back to the simplified restart.
const SET_PIECE_LIMIT := 1500
const FoulEvent = preload("res://scripts/original_foul_event.gd")
const FoulActor = preload("res://scripts/original_foul_actor.gd")
## Sent-off players are kept here, off the pitch, as the original leaves them ($12eb2).
const SENT_OFF_X := -10000
## Walk-out (session 1 frames 424-446): both teams come out of the tunnel on the left at the
## halfway line and line up along it, the away side above, the home side below, keepers at the
## left end, about 18 px apart; "PLAYER 1 V COMPUTER", then "FIRST HALF" once lined up; then
## they run to their places. Positions measured from the frames; speeds and waits are v2's.
const WALK_ROWS := [712, 681]      # y of the home and away rows
const WALK_X0 := 13
const WALK_GAP := 18
const WALK_SPEED := 200
const WALK_HOLD := 100             # updates lined up before running to places
const WALK_LIMIT := 900            # v2 safety net
## Once everyone is on his kick-off cell the original waits 100 more updates before the
## kick-off ($18ec0 goal event: "wait_settled" until nobody moves, then _wait(100) to
## "kickoff_return"; session 1 frames 566-578 show the kickers standing at the spot ~2-3 s).
const KICK_OFF_READY := 100
const SetPieces = preload("res://scripts/original_set_pieces.gd")
const PenaltyActor = preload("res://scripts/original_penalty_actor.gd")
const PenaltyKeeper = preload("res://scripts/original_penalty_keeper.gd")
## The penalty keeper's choice ($19202, v1's OriginalPenaltyKeeper), installed when the computer
## strikes a penalty at the human's goal ($1e054 kick_return): up to 25 updates for a push or a
## press, then the stick read on the next update picks the save: none or down a low save where
## he stands, up a standing high save, left or right a dive (up-ish high, down-ish low). The
## keeper then makes that save ($19548/$196b0/$197c8 through OriginalKeeperActor's "save"). Until
## then he waits (PENALTY_WAIT, a mode his step leaves alone). v2 joins it here; the computer's
## own keeper keeps his normal routine (its "normal"/"projection" routes aren't joined).
const PENALTY_WAIT := "v2_penalty_wait"
## v2 option match/penalty_pause (owner, 8 Dec: "penalties are taken far too quick ... he needs
## to stand there for a while then the referee whistles to shoot"): the taker stands at the spot
## PENALTY_STAND updates (the original: 25) and the referee whistles before he can take it.
const PENALTY_STAND := 150
var penalty_pause := false
## v2 option match/throw_retake (owner, 8 Dec: "he threw it and it just spun on the spot and no
## player could get the ball"): a weak throw-in aimed along the line can drop just outside the
## pitch (x -2 to -9 on the left touchline). The boundary stays "out" from the throw (status 1,
## $9fbe only flags a touchline when the status is 0), so no new throw-in comes, and the human's
## player couldn't reach it (v1's laboratory keeps him 6 px inside the lines). As the laws say (a throw that doesn't enter the field is retaken),
## the same side throws again when the ball is still out THROW_RETAKE updates after the release.
## Off: the original's behaviour. v2 rule; the original's own handling of this case is untraced.
const THROW_RETAKE := 50
var throw_retake := false
## v2 option match/free_kick_distance (owner, 11 Dec: "Fouls: no 10 yards or delay to take
## kick"). v2's free kicks away from goal (the original's $1ce3a body for a human isn't traced)
## gave the human the ball at his feet at once with nobody moved back, and left the human's
## players wherever they stood for the computer's. With this on: at every free kick the side
## not taking it is moved out to TEN_YARDS from the ball (the wall excepted) and held there;
## the human's indirect free kick waits FK_PAUSE updates with the taker at the ball (the
## computer's already wait 55 + 25), and after it the other side is kept TEN_YARDS away until
## the ball is played (it moves 3 px) or FK_GUARD updates pass. Off: as before. v2's rule and
## figures; TEN_YARDS is the scale of the ten-yard wall option (144 px about 14 yards).
var free_kick_distance := false
## v2 (owner, 13 Dec): a human's direct free kick gets FK_TOUCH updates of aftertouch at
## FK_BOOST strength (OriginalAftertouch.boost): easier to bend and dip. v2's figures.
var free_kick_aftertouch := false
var corner_aim_colours := false   # v2 option: corner aim dots coloured (corner_hint)
const FK_BOOST := 2.0
const FK_TOUCH := 35
## v2 (owner, 14 Dec: "free kicks are impossible to score from"): v2's keepers save within 18 px
## (KEEPER_REACH 324, squared; owner 7 Dec: too many goals), which also caught every free kick
## that cleared the wall. For a human's direct free kick (with free_kick_aftertouch) the keeper
## reaches only 6 px (FK_REACH 36; the original 12 still caught corner shots), until anyone touches the ball or FK_SCREENED
## updates pass: the wall hides the kick from him. v2's choice.
const FK_REACH := 36
const FK_SCREENED := 75
var _fk_screened := 0
## v2 option match/free_kick_aim "target" (owner, 18 Dec): free kicks at goal with a mark in the goal
## and a power bar (v2_free_kick.gd). The lob button changes to the original's aim, for a cross or a
## pass, and back; from far out or a tight angle that comes first. The side's best shooter takes it.
## The computer shoots too, by the same rules (owner, 18 Dec); off, it passes as the original's does.
var free_kick_target := false
const FreeKick = preload("res://scripts/match/v2_free_kick.gd")
var input_lob := [false, false]      # this update's lob button, by side
## v2 (owner, 11 Dec: "WC and Euro presentation needs ramping up"): what the match is, as the
## walk-out shows it first ("WORLD FINALS FINAL", Tournament.occasion); "" for none.
var occasion := ""
const OCCASION_TICKS := 75        # updates the occasion shows before the names (while they walk out)
const TEN_YARDS := 105
const FK_PAUSE := 55
const FK_GUARD := 250
## v2 option match/no_double_touch (owner, 18 Dec: "you can't throw the ball and the same player can run
## with it, it has to be another player. same for the opposition. same for a free kick"): the taker of
## a throw-in or free kick, on either side, may not play the ball again until someone else has (the laws
## of the game; unverified whether the original had it: its taker only waits ten updates). A free kick
## your player takes from his feet is played from the spot: he turns there, and can't run with it.
var no_double_touch := false
var _taken := {}                   # {side, slot, frame}: the taker barred since that frame
var _fk_hold := {}                 # {slot, spot, frame}: your taker at the ball until he plays it
var _fk_guard := {}                # {spot, team, ticks} while the other side is kept back
var _thrown := {}                  # the last throw-in, until the ball comes onto the pitch
var _penalty_keeper := {}
const DirectActor = preload("res://scripts/original_free_kick_direct_actor.gd")
const DirectShot = preload("res://scripts/original_free_kick_direct_shot.gd")
const FreeKickAIWait = preload("res://scripts/original_free_kick_direct_ai_wait.gd")
const FreeKickAIShot = preload("res://scripts/original_free_kick_ai_shot.gd")

var duration := 15000
var half := 1
## Options SINGLE MATCH (options.men ids 50-52, A5-$4c5c; traced 1 Dec): 0 normal, 1 extra time,
## 2 extra time then penalties. At match start ($deee) it sets bits 0 (and 1) of the match flags
## A5-$2f10. At full time with the scores level and bit 0 ($1533e), extra time: two periods of a
## third of the half's length each (-$2f0e / 3), ends changed and the kick-off passed over before
## each ($15386); after them, still level and bit 1 ($154a8), penalties. v2: half 3 and 4 are
## the extra-time periods; the break before each is short (no walk-off or match screen: the
## original's screen there, $1054c, isn't traced), "EXTRA TIME" is v2's message.
## v2 only (2026/27 career, not in the original): 3 is penalties straight after full time.
var extra := 0
## v2 only (2026/27 career): goals each side carries in from a tie's earlier leg, so extra time
## and penalties come when the aggregate is level. [0, 0] everywhere else (the original).
var carried := [0, 0]
## v2 (owner, 17 Dec: "second legs' scores should show up in the match score screens"): this is a
## tie's second leg (or later), so the screens show the aggregate (aggregate()).
var second_leg := false
## v2 only (the Cup's two legs with away goals): the side playing away in this match (-1: away
## goals don't count) and the away goals each side carries from the first leg.
var away_side := -1
var carried_away := [0, 0]
## Tiring (the original's $17e1e-$17e8a, OriginalFatigue): a cursor goes round the 22 players,
## one step per update over a cycle of the half's updates / 120 ($15108: -$2f0e / $78), so each
## player has 120 steps a half whatever the match length. A player still at 150 or more loses
## current speed x (100 - stamina) x 4 sixteenths-of-a-pixel... (16.16) of his top speed: those
## who run most, and the low-stamina ones, slow down; nothing restores it. v2 steps it with the
## match clock (unverified: the original's loop may also run while the clock is stopped).
## fatigue = false turns it off (tests that compare with v1's captures).
var fatigue := true
## v2 option (owner, 7 Dec: "players should get tired in games based on their fitness"): the
## original's loss (current speed x (100 - stamina) x 4) taken this many times at each turn. 1: the
## original, which stops at a top speed of 150, so a player loses only 1-5% in a match. Above 1
## (v2, TIRING_STRONGER; unverified figures) the floor is TIRED_FLOOR of his top speed at the
## start instead, so those who run most and have least stamina slow down plainly by the end.
## Speed lost stays lost; a substitute is fresh.
var fatigue_rate := 1
const TIRING_STRONGER := 2
const TIRED_FLOOR := 0.6
## v2 (stronger tiring only): each player's tired top speed (side * 11 + slot -> speed), put back
## after the kick-off reset, which builds the players afresh at their starting speeds (as v1
## does; whether the original keeps a player's tiredness over a kick-off isn't traced).
var _tired := {}
var _fatigue_cursor := 0
## v2 option match/tired_effects (owner, 13 Dec: "The more players get tired the more they slow
## down, if very low they have a small chance of getting injured so they should be subbed before
## then. Also if very tired they make mistakes"), with stronger tiring only. A player's energy is
## his top speed now against his top speed at the start (as the tired bar over him). v2's figures,
## unverified:
##  - below TIRED_MISTAKES his passes and shots stray, up to TIRED_STRAY degrees more either way at
##    the floor (TIRED_FLOOR);
##  - below TIRED_INJURY, each of his tiring steps (120 a half) has TIRED_INJURY_CHANCE in 1000 of
##    him pulling up injured (a hurt player: 40 slower, the red cross);
##  - the computer takes off a player pulled up injured, or one below TIRED_SUB once
##    TIRED_SUB_FROM of the match is gone, one at each stoppage (the human makes his own). 22 Dec (owner: "the other
##    team got very tired until they had no health bar left, but they made no subs"): only throw-ins and plain restarts
##    counted as stoppages, and a match can have two of those; now corners, goal kicks, free kicks, goals and half time too.
var tired_effects := false
## v2 (C26Fitness): each side's {NAME: energy} of players who start tired from the match before, bench included.
var start_energy: Array = [{}, {}]
var _sub_news: Array = []   # the computer's changes made while another message has the screen: said once play is on
## v2 practice (owner, 13 Dec: the Practice menu): "keeper" = your team against the other side's
## keeper alone (its outfield players are kept off the pitch as if sent off; you always kick off;
## restarts that would go to the keeper's side go to yours, except his goal kicks). The set-piece
## practices are driven by MatchView (practice_restart).
var practice := ""
## v2 option match/rough_play (OutfieldTeam.rough_on, V2AiSlide._rough_slides): which sides go in
## harder when well behind: about half the teams, the same ones every match (from the name).
var rough_play := false
## v2 option match/derbies (Derbies): how fierce the fixture is (0: no derby), and what sort of game it is today: 0
## fine, 1 more fouls, 2 lots, from the match's own toss, wind and seed, so both computers in a LAN game agree.
var derby := 0.0
var derby_seed := 0
var derby_mood := -1


func _rough_setup(model: GoalSimulation) -> void:
	if derby_mood < 0:
		derby_mood = Derbies.mood(derby, hash([derby_seed, toss_winner, wind.x, wind.y]))
	for side in 2:
		var team = model.home_cpu if side == 0 else model.opponents   # OutfieldTeam
		if team == null:
			continue
		team.rough_on = rough_play
		team.derby = derby_mood
		team.rough = posmod(hash(["rough", String(names[side])]), 2) == 0
		team.behind = maxi(score[1 - side] - score[side], 0)
const TIRED_MISTAKES := 0.8
const TIRED_STRAY := 14
const TIRED_INJURY := 0.7
const TIRED_INJURY_CHANCE := 3
const TIRED_SUB := 0.76
const TIRED_SUB_FROM := 0.5
var tired_stray: Array = []   # side * 11 + slot -> extra degrees
var _tired_hurt := {}
var _fatigue_fraction: Array = []
var _fatigue_model: GoalSimulation


func _level() -> bool:
	if score[0] + int(carried[0]) != score[1] + int(carried[1]):
		return false
	if away_side < 0:
		return true
	# Away goals (the Cup's "2 AG" legs): each side's away goals, this match's away side's now.
	return int(carried_away[0]) + (score[0] if away_side == 0 else 0) == int(carried_away[1]) + (score[1] if away_side == 1 else 0)
## Seconds of football each period shows on the clock, and where it starts.
const PERIOD_SECONDS := [2700, 2700, 900, 900]
const PERIOD_START := [0, 2700, 5400, 6300]
const EXTRA_BREAK := 150
var _short_break := false
## The penalty shoot-out (traced 1 Dec, SR $1e13a-$1e252): shoot-out mode A5-$4d0, five kicks
## each (A5-$2b6), round A5-$2ac from 1. The first team kicks, then the second; each team's
## taker is its next slot in turn (1-10, the keeper never; a counter 1-16 that only slots 1-10
## match, $1e10a), skipping anyone off the pitch; "PENALTY n" and the team's name ($bc). The
## goals go on the match score. Decided ($1e22e) when the gap >= max(5 - round, 0) + 2 after
## the first team's kick, + 1 after the second's: sudden death from the fifth round.
## v2: each kick is the penalty set piece; it is over when the ball is in the net or out, the
## keeper holds it, or SHOOTOUT_WAIT updates pass; the next follows SHOOTOUT_PAUSE later. Each
## team shoots at the goal it attacks (which end the original uses isn't traced).
const SHOOTOUT_KICKS := 5
const SHOOTOUT_REACH := 144   # the original's keeper reach (squared px), for shoot-out kicks
const SHOOTOUT_WAIT := 150
const SHOOTOUT_PAUSE := 75
var _shootout := {}
var _shootout_due := false
var clock := {}
var score := [0, 0]
## Sides as the original's messages name them ("GOAL! - COMPUTER", "THROW-IN TO PLAYER 1").
var names := ["PLAYER 1", "COMPUTER"]
var toss_winner := 0
var message_timer := 0           # >0: message clears after this many ticks of play
var _sticky_message := false     # the message names a substitution: restarts keep it
## The original's Replays option ("auto" default): the match view replays each goal when
## replay_due is set, from goal_frame - REPLAY_BEFORE to goal_frame + REPLAY_AFTER.
var auto_replay := true
var replay_due := false
var goal_frame := -1
var message := ""
var finished := false
var state := State.PLAY
var sounds: Array = []
var goals: Array = []            # [{side, half, elapsed, scorer (match slot, -1 none), scorer_side}]
## The last player to touch the ball: [side, match slot] (v2 bookkeeping for SCORER).
var last_toucher := [-1, -1]
var last_man := [-1, -1]   # v2 (28 Dec): each side's last man on the ball, for the names at the top (MatchView._side_name)
## v2 (7 Dec: computer v computer matches had a keeper's own goal in about half of them): a shot
## that goes in off the keeper is the shooter's goal, as in football's records; the original
## gives it to the last player on the ball. _before_keeper: who had it before a keeper touched it.
var shooter_credit := true
## v2 (owner, 7 Dec: "lots of yellow cards"): the original's card draw ($18af4) books about 20%
## of fouls and sends off nearly 30% (a red draw, or a warning then a card) in a match of up to 5
## minutes a half. card_scale divides the chance of each draw [red, yellow, warning]: FEWER_CARDS
## (Options match/cards "fewer") gives about 13% yellow and 3% red; [1, 1, 1] is the original's.
## Injuries keep the original's chance. v2 figures (worked out over the 16 referees).
const FEWER_CARDS := [20, 3, 3]
var card_scale: Array = [1, 1, 1]
## v2 (owner, 22 Dec: "every foul resulted in an injured player"): in matches of up to 5 minutes a half the original's draw ($18bae)
## hurts the man fouled 13 to 37 times in 100, by the side he's hit from and the fouler's aggression. FEWER_INJURIES (Options
## match/injuries "fewer") divides that; 1 is the original's. v2 figure. 23 Dec (owner: "the game had too many injuries, we had 2"): 6, it was
## 3; and once a side has had a man hurt, by a foul or tiredness, FEWER_SECOND times fewer again for that side.
const FEWER_INJURIES := 6
const FEWER_SECOND := 5
var injury_scale := 1
## The side named and scored first (OriginalAssets.first_side: the home team), for the messages.
var first := 0
var _before_keeper := [-1, -1]
var touch_trail: Array = []
## v2 (owner, 7 Dec: "lots of own goals ... sometimes the defender gets in the way too and
## confuses the keeper"): a goal the defenders only touched in the last DEFLECTION_WINDOW updates
## after an attacker had it (a deflection, or a defender and the keeper getting in each other's
## way) is the attacker's, with shooter_credit on. v2 figure.
const DEFLECTION_WINDOW := 50


## The attacker (side's [side, slot]) a goal at `frame` came off, or [] when the defenders had it longer.
func deflected_from(side: int, frame: int) -> Array:
	for i in range(touch_trail.size() - 1, -1, -1):
		var t: Array = touch_trail[i]
		if int(t[0]) == side:
			return [side, int(t[1])] if int(t[1]) > 0 and frame - int(t[3]) <= DEFLECTION_WINDOW else []
	return []
var restarts: Array = []         # [{kind, team, spot}] (for tests and stats)
var _timer := 0
var _restart := {}
var kicking_team := 0            # 0 home, 1 away
## Set by the view in play (not in scripted runs): half time waits on the match screen until
## resume_after_screen(), as the original waits for CONTINUE.
var hold_for_screen := false
## The match's wind (16.16, set by the view from the match screen). The original puts it on
## the ball at kick-offs and restarts ($9e3c -> A5-$184c/-$1848); zero means calm.
var wind := Vector2i.ZERO
## The match referee's four bytes (Referees): foul threshold, then red / yellow / warning
## multipliers ($1646c). Empty: v1's captured defaults. Live play has no fouls yet (ROADMAP 8).
var referee: Array = []
## Player names by side and match slot (0 = keeper), for FOUL: messages; set by the view.
var player_names: Array = [[], []]
## v2 substitutions (option match/substitutions). The original's foul sequence has a
## substitution gate (the victim's team field $66, $1880a): with it above 0, a serious injury
## waits ("injury_pending") for a substitution before the restart. What sets $66 and how the
## original's player then picks the substitute isn't traced: v2 takes $66 as "substitutes left"
## (assumed) and brings on the bench player in the injured player's position (else the first
## on the bench). The human side can also bring a player on at any stoppage (MatchView, key U).
## SUBS_ALLOWED and BENCH (the first five squad numbers from 12, as named substitutes in the
## early nineties) are v2 choices. squads[side]: the team's players (TeamFile.Player), on_pitch:
## who plays in each match slot now (shirts 1-11 at the start), subs_used per side.
const SUBS_ALLOWED := 3
const BENCH := 5
const SUB_WAIT := 100      # updates "X IS INJURED" shows before the substitute comes on
## v2 option match/injury_subs (owner, 12 Dec: "when a player gets injured the team doesn't sub him
## off, normally you see the walk or hobble off the pitch and a new player from the squad comes
## on"): a hurt player (the original's minor injury, who plays on slower) is replaced too, and
## either kind first hobbles off to the nearest touchline (at his injured speed, WALK_OFF_MAX
## updates at most); the substitute comes on there and runs to his place when play restarts.
## Off: the original's (serious injuries only, swapped where he lies).
var injury_subs := false
var test_injury := false   # tests (MatchView --test-injury): every foul injures
const WALK_OFF_MAX := 300
var substitutions := false
## v2 (17 Dec): the human (side 0) picks the injured player's substitute; MatchView sets it (not
## in LAN or test runs) and answers injury_sub_choice {side, slot} with choose_injury_sub().
var human_picks_injury_sub := false
var injury_sub_choice := {}
var squads: Array = [[], []]
var on_pitch: Array = [[], []]
## Who has which of the tactic's ten roles (slot from 0 -> role from 0; empty: each his own, as at the kick-off), the tactic that was
## for, and those a person moved to another line by swapping two men (slot -> TeamFile position), kept for the next tactic.
var seats: Array = [[], []]
var _seats_for := [-1, -1]
var _put_in: Array = [{}, {}]
var subs_used := [0, 0]
var subs_log: Array = []   # {side, slot, off, on}: MatchView redoes that player's look
## Penalty spots by the side taking it (home attacks the top goal): $1ddf2 puts the ball at
## x 456, y 136 or 1256.
const PENALTY_SPOTS := [Vector2(456, 136), Vector2(456, 1256)]
## v2 (owner, 7 Dec: the report's SAVES and SHOTS ON GOAL showed "-"): saves made by each side's
## keeper. A save opens when the keeper goes into his save; it counts when it ends with the ball
## still in play or out for a corner, and doesn't when the ball goes in or out for a goal kick
## (a shot wide). Shots on goal: a side's goals (own goals aside) and the other keeper's saves.
## v2's measure: the original's own counting isn't traced. Penalties and shoot-outs aside.
var saves := [0, 0]
## For the crowd (crowd_atmosphere.gd), as they happen, read and cleared by the match view each
## update: ["save"] when a keeper making a save touches the ball (the original's $1a0ac/$1a132
## whistles), ["near_miss", close] when the ball goes over an end line near the goal ($175e6:
## within x 372-540, under 56 high; close: the last kick was taken within 144 px of that goal's
## centre). kick_at: where the ball was at the last change of who touched it (the original's
## A5-$1844, the place of the last kick).
var crowd_events: Array = []
var _falling := {}             # v2: each outfield player's fall animation last update (instance id -> bool)
var last_fall_frame := -1000   # v2: the last tackle that knocked a player down (its cry and the crowd already went)
var kick_at := Vector2(456, 696)
var _save_open := [false, false]
var possession := [0, 0]         # ticks of play with each side on the ball (match report)
## The player's stick (0 = up, clockwise; -1 none) and fire, set by the view before each
## update; used where the flow itself takes input (the corner aim).
var input_direction := -1
var input_fire := false
## v2 two players (7 Dec): the away side is player 2's (player2), with player 2's stick and fire.
## Player 2 takes the away side's kick-offs, corners, throw-ins, direct free kicks and penalties,
## and faces player 1's penalties in goal; goal kicks and indirect free kicks stay the computer's.
var player2 := false
var input2_direction := -1
var input2_fire := false


## Whether a person takes this side's set pieces.
func human_side(team: int) -> bool:
	return not scripted and (team == 0 or (team == 1 and player2))


func _dir_of(team: int) -> int:
	return input2_direction if team == 1 else input_direction


func _fire_of(team: int) -> bool:
	return input2_fire if team == 1 else input_fire

## Scripted runs (tests): the computer takes the human side's corners too.
var scripted := false
var _corner := {}
## Settings match/corner_runup (owner, 6 Dec): the taker walks back behind the flag, waits and
## runs up to the ball (the original's taker, $1ca78, v1's port OriginalCornerActor). Off: v2's
## earlier corner, the taker standing at the ball.
var corner_runup := true
## Settings match/corner_walk (7 Dec, NOTES "players walking to their places at corners"): the
## players walk from where they were to their corner cells (team states 1/2) while the taker gets
## ready, as after a goal (_places_step), instead of being put there. In the original they run to
## their state targets under the team states; its exact routine isn't traced, so the walk is v2's
## (unverified). Off: everyone is placed at once.
var corner_walk := true
const CORNER_ARRIVED := 24.0     # px from his cell: there (corner_walk)
const CORNER_WAIT_MAX := 250     # updates the taker waits at most for them
var _aim: RefCounted
var _set_piece := {}               # goal kick / throw-in in progress
## Discipline and injuries through the match ($18af4/$18bae state; see _foul). Per side
## (0 home, 1 away): each player's foul pressure ($1a0) and card points ($1a2) and resilience
## ($18a, lowered by injuries); the team's fouls ($74), yellow cards ($7a) and dismissals ($78);
## warnings, injuries, players sent off and injured players' reduced speeds.
var discipline := {}
## v2, for the 2026/27 career: each injury in the match, {side, name, serious}.
var injury_log: Array = []
## v2 (owner, 6 Dec: results with "yellow or red cards"): every card shown, {side, name, minute, red}.
var card_log: Array = []
var _foul_state := {}
## Set by the view in play (not in scripted runs): each half starts with the walk-out.
var walk_out := false
## MatchView turns the pitch round for the second half (it changes ends) unless --fixed-ends.
## Then the tunnel, on the screen's left, is on the world's right (owner, 29 Nov: "when the
## players came on for the second half they ran from the right side over the stand ... they
## should always come from the tunnel"). The walk-out and walk-off use the turned-round places.
var swap_ends := true
## v2 option match/ball_stops_at_stand (owner, 28 Nov: "if the ball goes into the crowd it runs
## through as if the crowd or stadium don't exist"). See _ball_at_stand().
var ball_stops_at_stand := false
## v2 option match/kickoff_aim_held (owner, 29 Nov: "can't turn to face a team-mate to pass" at
## the kick-off). The original's aim ($133fa, verified by v1's 32 kick-off traces) takes the
## stick afresh every update and goes back to the long ball forward as soon as it's let go, and
## a fire press held from before the taker reaches the ball kicks straight away with the starting
## aim (the long ball forward). With this on, the aim stays on the last direction pushed during the
## kick-off, and fire only counts once the taker has had one update to take the aim. The kick
## itself (the original's 8 kicks a side, SR tables A5-$3d98/-$3dc8) is unchanged.
var kickoff_aim_held := false
## v2 option match/kickoff_pass (owner, 6 Dec: "you can't pass to a team-mate at the kick-off; he
## does a sliding kick and you can run off with the ball"). The original (checked, $132ca-$134c8,
## v1 OriginalKickoffActor): the human's short kick-offs are the table's soft taps, nearly square,
## not aimed at anyone, and control stays with the taker, so the man beside him treats the ball as
## loose (a tackle or slide) and the taker can run on to it again. With the option on, a short
## kick-off (table power 150 or less) becomes an ordinary pass ($13faa pass_to, as fire held with
## the stick) to the nearest team-mate within one direction of the tap, who is given control when
## it reaches him (check_pass_reception); with no one there the tap is kept. Long kicks unchanged.
var kickoff_pass := false
var _ko_aim := -1                 # last stick direction pushed during this kick-off
var _ko_wait := 0                 # updates the kick-off has waited for player 2
var _ko_aiming := 0               # updates the taker has spent aiming
var _walk := {}
var _screen_done := false
var _break_ticks := 0
var _pins: Array = []            # [movement, Vector2i position] held during a kick-off
var _kicker: OriginalLocomotion
## The original kicker routine ($132ca-$134c8, v1 OriginalKickoffActor): he walks onto the ball;
## the computer kicks one of the eight table kicks at random; the human brakes, aims with the
## stick (left/right: a soft tap of about 1.5 px an update to the man beside him; forward or
## no stick: a hard kick upfield) and kicks with fire. Owner, 26 Nov: v2 just booted it.
var _ko_actor: OriginalKickoffActor
var _ko_index := -1              # kicker's slot in players[] or opponents.actors[]
var _ko_held := 20000
var _ko_was_fire := false


static func durations() -> Array:
	return OriginalBinary.values(DURATIONS, "s32", 5)


static func speeds() -> Array:
	return OriginalBinary.values(SPEEDS, "u16", 5)


func _init(length_option := 2) -> void:
	var d := durations()
	duration = int(d[clampi(length_option, 0, 4)]) if d.size() == 5 else 15000
	_start_period()


func _start_period() -> void:
	clock = {"sound_timer": 0, "sound_channel": 0, "sound_sample": 0, "update_counter": 0,
		"clock_enabled": 1, "elapsed_counter": period_length(), "deadline": 0}


## Updates in this period: a half, or a third of one in extra time (-$2f0e / 3, $15376).
func period_length(which := -1) -> int:
	return duration if (half if which < 0 else which) <= 2 else maxi(duration / 3, 1)


## True while the player's controls should drive the match.
func controls_active() -> bool:
	return state == State.PLAY or (state == State.KICK_OFF and kicking_team == 0)


## Call once when the match starts. As in the original, a toss decides: the winner chooses
## ends ("PLAYER 1 WINS TOSS"), the other side kicks off; the winner kicks off the second half.
## (Observed: with PLAYER 1 winning, COMPUTER kicked off.) Ends are fixed in v2 for now.
func start(model: GoalSimulation, winner := -1) -> void:
	toss_winner = winner if winner >= 0 else randi() % 2
	kicking_team = 1 - toss_winner
	_start_tired(model)
	if walk_out:
		_start_walk_out(model)
	else:
		_kick_off(model)


## Call once per tick before model.tick(). False means: don't advance the simulation.
func before_tick(model: GoalSimulation) -> bool:
	sounds.clear()
	_fatigue_model = model
	_count_stoppage()
	if not _shootout.is_empty() and state not in [State.PENALTY, State.FULL_TIME]:
		return _shootout_tick(model)
	match state:
		State.FULL_TIME:
			_break_ticks += 1
			if _break_ticks <= WALK_OFF:
				_walk_off_tick(model)
			return false
		State.KICK_OFF:
			_count_message()
			_kick_off_tick(model)
			return false  # the clock waits for the kick (OriginalKickoffEvent clears clock_enabled)
		State.HALF_TIME:
			if _short_break:
				_timer -= 1
				if _timer <= 0:
					_short_break = false
					if _shootout_due:
						_shootout_due = false
						_begin_shootout(model)
						return false
					half += 1
					_start_period()
					# The kick-off passes over every period ($15386): half 3 as half 1, half 4 as 2.
					kicking_team = toss_winner if half == 4 else 1 - toss_winner
					_return_to_places(model)
				return false
			if HALF_PAUSE - _timer < WALK_OFF:
				_walk_off_tick(model)
			if hold_for_screen and not _screen_done and HALF_PAUSE - _timer >= SCREEN_AFTER:
				return false  # the match screen is up
			_timer -= 1
			if _timer <= 0:
				half = 2
				_start_period()
				kicking_team = toss_winner  # the toss winner kicks off the second half
				_quiet_subs(model)
				_quiet_subs(model)
				if walk_out:
					_start_walk_out(model)
				else:
					_return_to_places(model)
			return false
		State.GOAL, State.OUT:
			_timer -= 1
			if state == State.GOAL:
				_goal_hold(model)
			if state == State.GOAL and _timer == CELEBRATE + celebrate_extra - SCORER_AFTER and not goals.is_empty() and int(goals[-1].scorer) >= 0:
				message = "SCORER - %s" % _player_name(int(goals[-1].get("scorer_side", goals[-1].side)), int(goals[-1].scorer))
			if state == State.GOAL and _timer == CELEBRATE - REPLAY_AT and auto_replay:
				replay_due = true
			# The clock runs on through the goal (session 7: 1:03 to 1:00 before the replay);
			# only the kick-off event stops it.
			if state == State.GOAL and _step_clock():
				return false
			if _timer <= 0:
				if state == State.GOAL:
					_quiet_subs(model)
					_return_to_places(model, true)
					return false
				elif _restart.kind == "corner":
					_start_corner(model)
					return false
				elif _restart.kind == "goal_kick":
					_start_goal_kick(model)
					return false
				elif _restart.kind == "throw_in":
					_start_throw_in(model)
					return false
				else:
					_do_restart(model)
			return true  # play runs on (no player input) while the message shows
		State.CORNER:
			_corner_tick(model)
			return false  # everyone waits on their corner cell until the kick
		State.GOAL_KICK:
			_goal_kick_tick(model)
			return false
		State.THROW_IN:
			_throw_in_tick(model)
			return false
		State.FOUL:
			_foul_tick(model)
			return false
		State.WALK_OUT:
			_walk_out_tick(model)
			if _walk.get("after_goal", false) and _step_clock():
				return false  # after a goal the clock runs until the kick-off (session 7)
			return false
		State.FREE_KICK:
			_free_kick_tick(model)
			return false
		State.PENALTY:
			_penalty_tick(model)
			return false
	_count_message()
	if message == "" and not _sub_news.is_empty():
		_show(String(_sub_news.pop_front()), 150)
	if _step_clock():
		return false
	return true


## v2 option match/added_time (NOTES "added time in played matches"): the original's clock stops at
## every stoppage (out of play, set pieces, fouls), so the half is all playing time. Shown as real
## football's: the clock shown runs on through stoppages, and the time it would have lost comes
## back at the end of the half as added time (45+1, 45+2 ...), with "ADDED TIME +n" on the board.
## The half still ends when the original's clock runs out: only the clock shown changes.
## The option was off by default from 18 Dec (owner: the clock stops at a stoppage, "like original"), and is on again from 26 Dec (the owner).
var added_time := false
var _stopped := 0               # updates the clock stood still this half (while it was running)
var _added_shown := false


func _count_stoppage() -> void:
	if int(clock.get("clock_enabled", 0)) != 0 and state in [State.OUT, State.CORNER, State.GOAL_KICK, State.THROW_IN, State.FOUL, State.FREE_KICK, State.PENALTY]:
		_stopped += 1


func _count_message() -> void:
	if message_timer > 0:
		message_timer -= 1
		if message_timer == 0:
			message = ""
			_sticky_message = false


## A restart clears the message, unless it says who came on (owner, 13 Dec: an injured computer
## player went off and "came back on": the "X ON FOR Y" message was wiped at once by the free
## kick, so the substitute looked like the same man). It then stays for its own message_timer.
func _clear_message() -> void:
	if _sticky_message and message_timer > 0 and message.begins_with("SUB: "):
		return
	_sticky_message = false
	message = ""


## One update of the match clock; true when the period ended (half or full time begins).
func _step_clock() -> bool:
	_fatigue_step()
	clock = OriginalMatchClock.step(clock)
	sounds.append_array(clock.sounds)
	if added_time and not _added_shown and added_minutes() > 0:
		_added_shown = true
		_show("ADDED TIME +%d" % added_minutes(), 150)
	if clock.end_period:
		_stopped = 0                # a new half: its own stoppages
		_added_shown = false
	if clock.end_period:
		if half == 1:
			_half_time_rest()
			state = State.HALF_TIME
			message = "HALF TIME"
			_timer = HALF_PAUSE
		elif (half == 2 and extra in [1, 2] and _level()) or half == 3:
			state = State.HALF_TIME
			message = "EXTRA TIME"
			_short_break = true
			_timer = EXTRA_BREAK
		elif ((half == 4 and extra == 2) or (half == 2 and extra == 3)) and _level():
			state = State.HALF_TIME
			message = "PENALTIES"
			_short_break = true
			_shootout_due = true
			_timer = EXTRA_BREAK
		else:
			state = State.FULL_TIME
			message = "FULL TIME"
			finished = true
			_break_ticks = 0
		_walk = {}
		return true
	return false


## An accepted foul by a slide of either side (v2_slide.gd, v2_ai_slide.gd) runs the original
## foul sequence $1854e-$189e8 (v1's OriginalFoulEvent, 128 original traces): the clock
## stops, two 12-update waits, the fouler protests ($12da4, OriginalFoulActor) while the
## referee waits 100 updates, then the $18af4 discipline draw with the match referee's
## multipliers: a warning, a yellow card or a red card (the fouler walks off, $12eb2, and
## stays off). Then the $18bae injury check on the victim: a minor injury ("IS HURT") costs
## him 40 of speed (not below 150) and 40 resilience, a serious one ("IS INJURED") leaves him
## at speed 140. Finally $18a0a picks a free kick or a penalty. Messages are the game's own
## (text.eng $a2-$a6, $b3/$b4): "FOUL: X ON Y", "X-YELLOW CARD!", "Y IS HURT".
## v2 parts: free kicks and penalties use the simplified restart (no wall or penalty routine
## yet); no substitutions (the substitution gate $66 is passed as 0); the other players stand
## still during the sequence; which injury message goes with which injury is assumed.
## Discipline denominator: A5-$308 = max(updates per half / 150, 100) ($18c0e; its input
## register at the call $15104 is assumed to be the match length, unverified).
func _foul(model: GoalSimulation) -> void:
	var f: Dictionary = model.v2_slide.foul
	var fouler_side := int(f.get("fouler_side", 0))
	var team := 1 - fouler_side       # the free kick goes to the side fouled
	var fouler := int(f.get("fouler", 1))
	var victim := int(f.get("victim", 1))
	model.clear_ai_slides()
	if model.frame - last_fall_frame > 75:
		crowd_events.append(["foul", fouler_side])   # v2: the crowd boos and whistles (presentation only), unless it did at the tackle
	_init_discipline(model)
	var d := discipline
	var multipliers: Array = [int(referee[1]), int(referee[2]), int(referee[3])] if referee.size() == 4 else [0, 0, 0]
	var ev := FoulEvent.new()
	ev.force_injury = test_injury
	ev.injury_scale = injury_scale * (FEWER_SECOND if injury_scale > 1 and _hurt_already(team) else 1)
	ev.ball = model.ball_motion
	ev.random = model.shooting
	ev.victim_side = 0 if team == 1 else 1   # v1 sides: 0 = away (top), 1 = home
	ev.foul_position = f.get("position", Vector2i(456, 696))
	ev.victim_resilience = int(d.resilience[team][victim])
	ev.aerial_skill = int(_sample(model, fouler_side).aerial_skills[fouler])   # fouler's $184
	var victim_mover := _mover(model, team, victim)
	ev.victim_maximum_speed = victim_mover.maximum_speed if victim_mover else 235
	if test_injury and victim_mover:   # tests: he's down, as after a real tackle
		var tva = _actor_of(model, victim_mover)
		if tva != null and tva.interruption.mode == "normal":
			tva.interruption.begin("fall")
	ev.victim_team_field_66 = subs_left(team) if substitutions and not bench(team).is_empty() else 0
	ev.yellow_cards = int(d.yellow[fouler_side])
	ev.dismissals = int(d.dismissals[fouler_side])
	ev.minor_injuries = int(d.minor[team])
	ev.serious_injuries = int(d.serious[team])
	ev.discipline = {"fouls": int(d.fouls[fouler_side]), "pressure": int(d.pressure[fouler_side][fouler]),
		"points": int(d.points[fouler_side][fouler]), "direction": int(f.get("direction", 0)),
		"denominator": maxi(duration / 150, 100), "card_denominators": card_scale.map(func(s): return maxi(duration / 150, 100) * maxi(int(s), 1)), "multipliers": multipliers}
	var mover := _mover(model, fouler_side, fouler)
	var actor := FoulActor.new()
	actor.mode = "hold"
	actor.desired_direction = mover.direction
	_foul_state = {"event": ev, "actor": actor, "mover": mover, "fouler_side": fouler_side, "fouler": fouler,
		"team": team, "victim": victim, "victim_mover": victim_mover}
	state = State.FOUL
	message = "FOUL: %s ON %s" % [_player_name(fouler_side, fouler), _player_name(team, victim)]
	message_timer = 0


func _foul_tick(model: GoalSimulation) -> void:
	var ev: OriginalFoulEvent = _foul_state.event
	var actor = _foul_state.actor
	var m: OriginalLocomotion = _foul_state.mover
	var fs: int = _foul_state.fouler_side
	var team: int = _foul_state.team
	# The ball and fallen players carry on; the fallen victim stays down while the referee
	# deals with it ($1b21c referee wait, released with the victim control flag).
	model.ball_motion.tick()
	_tick_fallen(model, ev.victim_control)
	ev.fouler_x = m.fixed_position.x >> 16
	var previous_action := ev.fouler_action
	var previous_mode := ev.mode
	var injuries := ev.minor_injuries + ev.serious_injuries
	if ev.mode not in ["restart", "injury_pending"]:
		ev.step()
	if ev.fouler_action != previous_action:
		match ev.fouler_action:
			"protest", "send_off": actor.begin(ev.fouler_action, m)
			"formation": actor.stand(m)   # v2: he stands where he is until the restart
	if actor.mode != "inactive":
		actor.step(m)
		actor.animate(m)
	var fouler_name := _player_name(fs, int(_foul_state.fouler))
	if previous_mode == "judge":
		match int(ev.discipline.result):
			1:
				message = fouler_name + "-WARNING!"
				discipline.warnings[fs] += 1
			2:
				message = fouler_name + "-YELLOW CARD!"
				card_log.append({"side": fs, "name": fouler_name, "minute": goal_minute({"half": half, "elapsed": period_length() - int(clock.elapsed_counter)}), "red": false})
			3:
				if ev.fouler_action == "send_off":
					message = fouler_name + "-RED CARD!"
					discipline.sent_off[fs].append(int(_foul_state.fouler))
					card_log.append({"side": fs, "name": fouler_name, "minute": goal_minute({"half": half, "elapsed": period_length() - int(clock.elapsed_counter)}), "red": true})
	if ev.minor_injuries + ev.serious_injuries > injuries:
		var victim := int(_foul_state.victim)
		if injury_subs and ev.mode == "restart" and substitutions and subs_left(team) > 0 and not bench(team).is_empty() and victim > 0:
			ev.mode = "injury_pending"   # a hurt player is replaced too (v2)
		message = "%s %s" % [_player_name(team, victim), "IS HURT" if ev.serious_injuries == int(discipline.serious[team]) else "IS INJURED"]
		injury_log.append({"side": team, "name": _player_name(team, victim), "serious": ev.serious_injuries != int(discipline.serious[team])})
		discipline.speeds[team][victim] = ev.victim_maximum_speed
		if _foul_state.victim_mover:
			_foul_state.victim_mover.maximum_speed = ev.victim_maximum_speed
	if ev.mode == "injury_pending":
		# v2: the substitute comes on after SUB_WAIT, then the sequence picks the restart.
		_foul_state["sub_wait"] = int(_foul_state.get("sub_wait", 0)) + 1
		if int(_foul_state.sub_wait) < SUB_WAIT:
			return
		var victim := int(_foul_state.victim)
		var vm: OriginalLocomotion = _foul_state.get("victim_mover")
		if injury_subs and vm != null and int(_foul_state.sub_wait) < SUB_WAIT + WALK_OFF_MAX:
			# v2 (owner, 14 Dec: "when a player was injured he flashed/glitched as he went off"):
			# he gets up first. Still down, _tick_fallen kept setting his lying pose (and its
			# anchor) every update while the walk set a running one: the two took turns.
			var va = _actor_of(model, vm)
			if va != null and va.interruption.mode != "normal":
				if va.interruption.mode != "getting_up":
					va.interruption._get_up(vm)
				return
			if va != null:
				va.interruption.anchor = Vector2i(8, 17)   # the get-up's anchor otherwise stays
			var here := Vector2i(vm.fixed_position.x >> 16, vm.fixed_position.y >> 16)
			if not _foul_state.has("exit"):
				_foul_state["exit"] = Vector2i(-12 if here.x < 456 else 924, here.y)
				message = "%s GOES OFF INJURED" % _player_name(team, victim)
				message_timer = 0
			var delta: Vector2i = _foul_state.exit - here
			if delta.length() > 3.0:
				var step := _places_step(vm, delta)
				vm.tick_direction(step.y, step.x)
				return
			vm.speed_fixed = 0
		var choice = null
		if human_picks_injury_sub and team == 0 and human_side(0) and subs_left(0) > 0 and not bench(0).is_empty():
			# v2 (owner, 17 Dec: "a player came on automatically, I should be able to choose who
			# comes on"): the match waits here while MatchView's panel asks who comes on.
			if not _foul_state.has("chosen"):
				injury_sub_choice = {"side": team, "slot": victim}
				return
			choice = _foul_state.chosen
			injury_sub_choice = {}
			if choice == null or not bench(team).has(choice):
				choice = pick_substitute(team, victim)
		else:
			choice = pick_substitute(team, victim)
		if choice != null and substitute(model, team, victim, choice) and injury_subs and vm != null and _foul_state.has("exit"):
			# v2: the substitute comes on from the halfway line on that touchline, not where the
			# injured player went off (that looked like him coming back).
			var ex: Vector2i = _foul_state.exit
			_place(vm, Vector2i(ex.x, 696), 2 if ex.x < 456 else 6)
		ev._finish_restart()
	if ev.mode == "restart":
		_finish_foul(model)


func _finish_foul(model: GoalSimulation) -> void:
	var ev: OriginalFoulEvent = _foul_state.event
	var fs: int = _foul_state.fouler_side
	var team: int = _foul_state.team
	var fouler: int = _foul_state.fouler
	var d := discipline
	d.fouls[fs] = int(ev.discipline.fouls)
	d.pressure[fs][fouler] = int(ev.discipline.pressure)
	d.points[fs][fouler] = int(ev.discipline.points)
	d.yellow[fs] = ev.yellow_cards
	d.dismissals[fs] = ev.dismissals
	d.resilience[team][int(_foul_state.victim)] = ev.victim_resilience
	d.minor[team] = ev.minor_injuries
	d.serious[team] = ev.serious_injuries
	var restart_kind := ev.restart if ev.restart != "" else "free_kick"
	_restart = {"kind": restart_kind, "team": team,
		"spot": PENALTY_SPOTS[team] if restart_kind == "penalty" else Vector2(ev.foul_position)}
	restarts.append(_restart)
	_foul_state = {}
	_hold_sent_off(model)
	if restart_kind == "penalty":
		_start_penalty(model)
	else:
		_start_free_kick(model)


## Fallen players get up through their own interruption routine while play is stopped.
## The outfield actor (either side) moving `m`, or null.
func _actor_of(model: GoalSimulation, m: OriginalLocomotion):
	for a in model.player_actors + model.opponents.actors:
		if a.movement == m:
			return a
	return null


## v2 (owner, 22 Dec: "there is no pause ... I should be able to pass the ball"): the taker of a restart is up. The nearest
## man to a foul is often the one fouled, still down: he could not play the ball, so it was loose at once (_hold_taker).
func _on_his_feet(model: GoalSimulation, m: OriginalLocomotion) -> void:
	var a = _actor_of(model, m)
	if a == null or a.interruption.mode == "normal":
		return
	a.interruption.mode = "normal"
	a.interruption.animation = "normal"
	a.interruption.action_state = 0
	a.interruption.timer = 0
	a.interruption.anchor = Vector2i(8, 17)
	m.phase = 0
	m.speed_fixed = 0


func _tick_fallen(model: GoalSimulation, control_counter: int) -> void:
	for i in model.player_actors.size():
		var a: OriginalOutfieldActor = model.player_actors[i]
		if a.interruption.mode != "normal":
			a.interruption.tick_action(a.movement, true, control_counter)
			a.interruption.animate(a.movement, a.desired_direction, 0)
	for a in model.opponents.actors:
		if a.interruption.mode != "normal":
			a.interruption.tick_action(a.movement, true, control_counter)
			a.interruption.animate(a.movement, a.desired_direction, 0)


func _init_discipline(model: GoalSimulation) -> void:
	if not discipline.is_empty():
		return
	discipline = {"pressure": [], "points": [], "resilience": [], "speeds": [], "fouls": [0, 0], "yellow": [0, 0],
		"dismissals": [0, 0], "warnings": [0, 0], "minor": [0, 0], "serious": [0, 0], "sent_off": [[], []]}
	for side in 2:
		var zeros := []
		zeros.resize(11)
		zeros.fill(0)
		discipline.pressure.append(zeros.duplicate())
		discipline.points.append(zeros.duplicate())
		var unset := []
		unset.resize(11)
		unset.fill(-1)
		discipline.speeds.append(unset)
		var res: Array = _sample(model, side).get("resilience_skills", [])
		discipline.resilience.append(res.duplicate() if res.size() == 11 else zeros.duplicate())


func _sample(model: GoalSimulation, side: int) -> Dictionary:
	return model.sample if side == 0 else model.opponents.sample


func _fatigue_step() -> void:
	var model := _fatigue_model
	if not fatigue or model == null or model.opponents == null:
		return
	if _fatigue_fraction.size() != 22:
		_fatigue_fraction.resize(22)
		_fatigue_fraction.fill(0)
	_fatigue_cursor = OriginalFatigue.next_actor(_fatigue_cursor, maxi(duration / 120, 1))
	if _fatigue_cursor > 21:
		return
	var side := _fatigue_cursor / 11
	var slot := _fatigue_cursor % 11
	var stamina: Array = _sample(model, side).get("stamina_skills", [])
	if slot >= stamina.size():
		return
	var mv := _mover(model, side, slot)
	if mv == null:
		return
	var fixed := (mv.maximum_speed << 16) | int(_fatigue_fraction[_fatigue_cursor])
	var after := OriginalFatigue.maximum_after_update(fixed, mv.speed_fixed, int(stamina[slot]))
	if fatigue_rate > 1:
		var start: Array = _sample(model, side).get("maximum_speeds", [])
		var floor_speed := int(float(start[slot]) * TIRED_FLOOR) if slot < start.size() else 0
		var loss := ((mv.speed_fixed >> 16) & 65535) * maxi(100 - int(stamina[slot]), 0) * 4 * fatigue_rate
		after = maxi(fixed - loss, floor_speed << 16)
		_tired[_fatigue_cursor] = after >> 16
	mv.maximum_speed = after >> 16
	_fatigue_fraction[_fatigue_cursor] = after & 0xffff
	if fatigue_rate > 1 and tired_effects:
		_tired_effects(model, side, slot, mv)


func _hurt_already(side: int) -> bool:
	return injury_log.any(func(e): return int(e.side) == side)


func _tired_effects(model: GoalSimulation, side: int, slot: int, mv: OriginalLocomotion) -> void:
	var start: Array = _sample(model, side).get("maximum_speeds", [])
	if slot >= start.size() or int(start[slot]) <= 0:
		return
	var energy := float(mv.maximum_speed) / float(start[slot])
	var key := side * 11 + slot
	var f := clampf((TIRED_MISTAKES - energy) / (TIRED_MISTAKES - TIRED_FLOOR), 0.0, 1.0)
	_set_stray(model, side, slot, roundi(TIRED_STRAY * f))
	if slot > 0 and energy < TIRED_INJURY and not _tired_hurt.has(key) and not sent_off(side).has(slot) \
			and not (injury_scale > 1 and _hurt_already(side)) \
			and posmod(hash(["tired", model.frame, key]), 1000) < TIRED_INJURY_CHANCE:
		_tired_hurt[key] = true
		_init_discipline(model)
		var speed := maxi(mv.maximum_speed - 40, 110)
		mv.maximum_speed = speed
		_tired[key] = speed
		discipline.speeds[side][slot] = speed
		injury_log.append({"side": side, "name": _player_name(side, slot), "serious": false})
		_show("%s PULLS UP INJURED" % _player_name(side, slot), 150)


## The extra stray for a tired player, where his kicks read it (GoalSimulation for the human's
## passes and shots, OutfieldTeam for the computer's).
func _set_stray(model: GoalSimulation, side: int, slot: int, degrees: int) -> void:
	if tired_stray.size() != 22:
		tired_stray.resize(22)
		tired_stray.fill(0)
	tired_stray[side * 11 + slot] = degrees
	if side == 0:
		if model.v2_tired_stray.size() != 11:
			model.v2_tired_stray.resize(11)
			model.v2_tired_stray.fill(0)
		model.v2_tired_stray[slot] = degrees
	for team in ([model.home_cpu] if side == 0 else [model.opponents]):
		if team == null:
			continue
		if team.tired_errors.size() != 11:
			team.tired_errors.resize(11)
			team.tired_errors.fill(0)
		team.tired_errors[slot] = degrees


## _tired_subs while another message has the screen (a goal, half time): said once play is on.
func _quiet_subs(model: GoalSimulation) -> void:
	var before := subs_log.size()
	var was := [message, message_timer, _sticky_message]
	_tired_subs(model)
	if subs_log.size() > before:
		for e in subs_log.slice(before):
			_sub_news.append("SUB: %s ON FOR %s" % [String(e.on.name).to_upper(), String(e.off.name).to_upper() if e.off else "?"])
		message = was[0]
		message_timer = was[1]
		_sticky_message = was[2]


## Those who start the match tired (start_energy): their top speed is held down from the first update, as if tired in this match.
func _start_tired(model: GoalSimulation) -> void:
	if fatigue_rate <= 1:
		return
	for side in 2:
		var start: Array = _sample(model, side).get("maximum_speeds", [])
		for slot in mini(on_pitch[side].size(), start.size()):
			var e := float(start_energy[side].get(String(on_pitch[side][slot].name).to_upper(), 1.0))
			if e < 1.0:
				_tired[side * 11 + slot] = int(float(start[slot]) * maxf(e, TIRED_FLOOR))


## v2 option match/computer_tactics (the owner, 27 Dec: computer teams "change tactics at half time or late on, depending on the score"):
## at half time and at the stoppages after it, a side the computer plays takes one of the original's four tactics by the score (the
## aggregate in a second leg). Not in the original, whose teams keep one tactic all match. The figures are v2's.
const CHASE_LATE := 0.7      # of normal time gone (63 minutes): behind, everyone forward
const HOLD_LATE := 0.75      # (68 minutes): a goal or two ahead, a man more at the back
const BEATEN := 4            # this far behind: stop the goals
var computer_tactics := false
var _tactic_first := [-1, -1]   # the one each side began with
var _tactic_now := [-1, -1]


## The tactic (TeamFile.TACTICS: 0 4-2-4, 1 4-3-3, 2 4-4-2, 3 5-3-2) for a side that began with `first`, `diff` goals ahead, `gone` (0-1) of the match played.
static func tactic_for(first: int, diff: int, gone: float) -> int:
	if gone < 0.5 or diff == 0:
		return first
	if diff <= -BEATEN:
		return 3
	if diff < 0:
		return 0 if gone >= CHASE_LATE or first == 1 else mini(first, 1)
	return 3 if gone >= HOLD_LATE and diff <= 2 else first


func _computer_tactics(model: GoalSimulation) -> void:
	if not computer_tactics or practice != "":
		return
	for side in 2:
		var t := OriginalAssets.side_team(side)
		if human_side(side) or t == null:
			continue
		if _tactic_first[side] < 0:
			_tactic_first[side] = TacticList.valid(t.default_tactic)
			_tactic_now[side] = _tactic_first[side]
		var total := aggregate()
		var want := tactic_for(_tactic_first[side], int(total[side]) - int(total[1 - side]), progress())
		if want != _tactic_now[side] and set_tactic(model, side, want):
			_tactic_now[side] = want
			_sub_news.append("%s GO %s" % [t.name.to_upper(), TacticList.name_of(want)])


## A side's tactic changed during a match; false without the disks' tactic file. Everyone keeps to his own line where he can (22 Dec): a
## slot can be a midfielder's in one tactic, a defender's in another.
func set_tactic(model: GoalSimulation, side: int, ti: int) -> bool:
	var roles := TacticList.role_lists(ti)
	if roles.size() < 10:   # ten roles (22 Dec: this said 11, so a change of tactic during a match did nothing)
		return false
	seats[side] = seats_in(side, ti, _seats_for[side])
	_seats_for[side] = ti
	roles = Assistant.by_seats(roles, seats[side])
	if side == 1:
		model.opponents.roles = roles
	else:
		model.formation.roles = roles
		if model.home_cpu != null:
			model.home_cpu.roles = roles
	return true


## Who would have which role in tactic ti (now: the one being played).
func seats_in(side: int, ti: int, now: int) -> Array:
	if ti == now:
		return seats[side] if not seats[side].is_empty() else range(10)
	return Assistant.seats(ti, range(1, 11).map(func(k): return int(_put_in[side].get(k, on_pitch[side][k].position)) if k < on_pitch[side].size() else 2))


## Two men change places on the pitch in tactic ti, the one being played (the owner, 29 Dec: "I should be able to highlight a player swap
## with another"). No substitution is used, and names, numbers, skills and energy stay with each man.
func swap_places(model: GoalSimulation, side: int, a: int, b: int, ti: int) -> bool:
	if a == b or a < 1 or b < 1 or a > 10 or b > 10 or sent_off(side).has(a) and sent_off(side).has(b):
		return false
	var now := seats_in(side, ti, ti).duplicate()
	var was: int = now[a - 1]
	now[a - 1] = now[b - 1]
	now[b - 1] = was
	seats[side] = now
	_seats_for[side] = ti
	var lines := BestLineup.lines_of(ti)
	for slot in [a, b]:
		if lines.size() == 10:
			_put_in[side][slot] = int(lines[now[slot - 1]]) + 1
	return set_tactic(model, side, ti)


## At a stoppage: the computer's side takes off its player pulled up injured, or its most tired
## one (tired_effects).
func _tired_subs(model: GoalSimulation) -> void:
	_computer_tactics(model)
	if not tired_effects or fatigue_rate <= 1 or not substitutions:
		return
	for side in 2:
		if human_side(side) or subs_left(side) == 0 or bench(side).is_empty():
			continue
		var worst := -1
		var worst_energy := 2.0
		for slot in range(1, on_pitch[side].size()):
			if sent_off(side).has(slot):
				continue
			var e := float(condition(side, slot).energy)
			if _tired_hurt.has(side * 11 + slot):
				e = -1.0
			elif e >= TIRED_SUB or progress() < TIRED_SUB_FROM:
				continue
			if e < worst_energy:
				worst_energy = e
				worst = slot
		if worst > 0:
			var choice = pick_substitute(side, worst)
			if choice != null and substitute(model, side, worst, choice):
				_tired_hurt.erase(side * 11 + worst)
				_set_stray(model, side, worst, 0)


## A player by side (0 home, 1 away) and match slot (0 = keeper, 1-10 outfield).
func _mover(model: GoalSimulation, side: int, slot: int) -> OriginalLocomotion:
	if slot <= 0:
		return model.v2_keeper.movement if side == 0 else model.opposing_keeper.movement
	if side == 0:
		return model.players[slot - 1] if slot - 1 < model.players.size() else null
	return model.opponents.actors[slot - 1].movement if slot - 1 < model.opponents.actors.size() else null


## Sent-off players stay off the pitch (x -10000, as $12eb2 leaves them); injured players keep
## their reduced speed. Applied after every update and after model.reset() at kick-offs.
func _hold_sent_off(model: GoalSimulation) -> void:
	if discipline.is_empty():
		return
	for side in 2:
		for slot in discipline.sent_off[side]:
			var m := _mover(model, side, int(slot))
			if m == null:
				continue
			m.fixed_position = Vector2i(SENT_OFF_X, 696) * 65536
			m.speed_fixed = 0
			if side == 0 and model.controlled_index == int(slot) - 1:
				var best := INF
				for i in model.players.size():
					var dist: float = model.players[i].position_pixels().distance_to(model.ball)
					if not discipline.sent_off[0].has(i + 1) and dist < best:
						best = dist
						model.controlled_index = i
				model.movement = model.players[model.controlled_index]
				model.has_ball = false
		for slot in 11:
			var speed: int = discipline.speeds[side][slot]
			var mv := _mover(model, side, slot)
			if speed >= 0 and mv:
				mv.maximum_speed = speed


## v2 (owner, 7 Dec: "if injured show a small white square and red cross above their head and if
## they are low on energy ... a small indicator"): a player's state for the marks above heads.
## injured: hurt in a foul and playing on at reduced speed (discipline.speeds); energy: his top
## speed now over his top speed at the start (or when he came on), 1.0 fresh. Presentation only.
func condition(side: int, slot: int) -> Dictionary:
	var out := {"injured": false, "energy": 1.0}
	if not discipline.is_empty() and slot < (discipline.speeds[side] as Array).size() and int(discipline.speeds[side][slot]) >= 0:
		out.injured = true
	var start: Array = _sample(_fatigue_model, side).get("maximum_speeds", []) if _fatigue_model else []
	var mv := _mover(_fatigue_model, side, slot) if _fatigue_model else null
	if mv and slot < start.size() and int(start[slot]) > 0:
		out.energy = clampf(float(mv.maximum_speed) / float(start[slot]), 0.0, 1.0)
	return out


## v2 (stronger tiring; owner, 7 Dec: "they should get some health back at half time too"): at
## half time each player gets HALF_TIME_REST of the top speed he has lost back (v2's figure,
## unverified).
const HALF_TIME_REST := 0.5

func _half_time_rest() -> void:
	if fatigue_rate <= 1 or _fatigue_model == null:
		return
	for key in _tired.keys():
		var side := int(key) / 11
		var start: Array = _sample(_fatigue_model, side).get("maximum_speeds", [])
		var slot := int(key) % 11
		if slot < start.size():
			_tired[key] = int(_tired[key]) + int(round((int(start[slot]) - int(_tired[key])) * HALF_TIME_REST))
			var mv := _mover(_fatigue_model, side, slot)
			if mv:
				mv.maximum_speed = maxi(mv.maximum_speed, int(_tired[key]))
			if _fatigue_fraction.size() == 22:
				_fatigue_fraction[int(key)] = 0


func _keep_tired(model: GoalSimulation) -> void:
	for key in _tired:
		var mv := _mover(model, int(key) / 11, int(key) % 11)
		if mv and mv.maximum_speed > int(_tired[key]):
			mv.maximum_speed = int(_tired[key])


func subs_left(side: int) -> int:
	return maxi(SUBS_ALLOWED - int(subs_used[side]), 0)


## The named substitutes not yet used: the first BENCH squad numbers from 12, in order.
func bench(side: int) -> Array:
	var out := []
	var players: Array = squads[side]
	var sorted := players.filter(func(p): return int(p.shirt) >= 12)
	sorted.sort_custom(func(a, b): return int(a.shirt) < int(b.shirt))
	for p in sorted.slice(0, BENCH):
		if not on_pitch[side].has(p) and not subs_log.any(func(e): return e.side == side and e.off == p):
			out.append(p)
	return out


## v2: the human's answer to injury_sub_choice: the bench player to bring on (null: the usual
## pick, the same position first).
func choose_injury_sub(incoming) -> void:
	if not injury_sub_choice.is_empty() and not _foul_state.is_empty():
		_foul_state["chosen"] = incoming
		# Answered: cleared now, not at the flow's next update (1.2.27 bug, the owner on the Deck: the
		# view saw the question still there before that update and opened the panel again, so
		# fire seemed to do nothing and the match never went on).
		injury_sub_choice = {}


## v2: the bench player for the player in this slot: the same position (G/D/M/F) first.
func pick_substitute(side: int, slot: int) -> Variant:
	var b := bench(side)
	if b.is_empty() or subs_left(side) == 0:
		return null
	var off = on_pitch[side][slot] if slot < on_pitch[side].size() else null
	for p in b:
		if off != null and int(p.position) == int(off.position):
			return p
	if slot > 0:   # not the spare goalkeeper outfield while there is anyone else
		for p in b:
			if int(p.position) != 0:
				return p
	return b[0]


## v2: `incoming` (a bench player) takes over match slot `slot` of `side`: his name, his skills
## (the match sample, as OriginalAssets.sample_from loads them) and his full speed. The player
## going off can't come back. No player off the pitch (sent off) or in goal is replaced.
func substitute(model: GoalSimulation, side: int, slot: int, incoming) -> bool:
	if slot <= 0 or slot >= on_pitch[side].size() or sent_off(side).has(slot) or subs_left(side) == 0 or not bench(side).has(incoming):
		return false
	var off = on_pitch[side][slot]
	on_pitch[side][slot] = incoming
	_put_in[side].erase(slot)
	player_names[side][slot] = String(incoming.name).to_upper()
	subs_used[side] += 1
	subs_log.append({"side": side, "slot": slot, "off": off, "on": incoming, "minute": minute(), "energy": float(condition(side, slot).energy)})
	var sample: Dictionary = _sample(model, side)
	var keys := {"stamina_skills": 1, "resilience_skills": 2, "aerial_skills": 3, "passing_skills": 4,
		"shooting_skills": 5, "contact_skills": 6, "keeping_skills": 7}
	for k in keys:
		if sample.has(k) and slot < (sample[k] as Array).size():
			sample[k][slot] = int(incoming.skills[keys[k]]) >> 1
	var speed := TeamFile.max_speed(DefenderPace.in_match(incoming, OriginalAssets.side_spec(side)), OriginalAssets.effective_speed(int(sample.get("speed_setting", OriginalAssets.DEFAULT_SPEED))))
	if sample.has("maximum_speeds"):
		sample.maximum_speeds[slot] = speed
		sample.maximum_speeds_fixed[slot] = speed << 16
	var m := _mover(model, side, slot)
	if m:
		m.maximum_speed = speed
	if _fatigue_fraction.size() == 22:
		_fatigue_fraction[side * 11 + slot] = 0  # fresh legs
	_tired.erase(side * 11 + slot)
	var fresh := float(start_energy[side].get(String(incoming.name).to_upper(), 1.0))
	if fatigue_rate > 1 and fresh < 1.0:   # not over the last match either
		_tired[side * 11 + slot] = int(float(speed) * maxf(fresh, TIRED_FLOOR))
	if slot == 0:  # a keeper coming on keeps goal with his own keeping
		var k: OriginalKeeperActor = model.v2_keeper if side == 0 else model.opposing_keeper
		k.skill = int(incoming.skills[7]) >> 1
	if not discipline.is_empty():
		discipline.speeds[side][slot] = -1
		discipline.resilience[side][slot] = int(incoming.skills[2]) >> 1
		discipline.pressure[side][slot] = 0
		discipline.points[side][slot] = 0
	message = "SUB: %s ON FOR %s" % [player_names[side][slot], String(off.name).to_upper() if off else "?"]
	message_timer = 150
	_sticky_message = true
	return true


func sent_off(side: int) -> Array:
	return discipline.sent_off[side] if not discipline.is_empty() else []


## Who scored a goal: the name kept with it. 21 Dec (the full test matches): the scorers' lines and the career's top scorers took
## whoever has the scorer's place now, so once he was substituted his goals were the substitute's.
func scorer_name(g: Dictionary) -> String:
	var kept := String(g.get("name", ""))
	return kept if kept != "" else _player_name(int(g.get("scorer_side", g.side)), int(g.scorer))


func _player_name(side: int, slot: int) -> String:
	var names: Array = player_names[side]
	return String(names[slot]) if slot >= 0 and slot < names.size() else names_fallback(side)


func names_fallback(side: int) -> String:
	return names[side]


## True once the HALF TIME or FULL TIME message has shown long enough for the match screen.
func screen_due() -> bool:
	if not hold_for_screen:
		return false
	if state == State.HALF_TIME:
		return not _short_break and not _screen_done and HALF_PAUSE - _timer >= SCREEN_AFTER
	return state == State.FULL_TIME and _break_ticks >= SCREEN_AFTER


## CONTINUE on the half-time screen: the second half kicks off.
func resume_after_screen() -> void:
	_screen_done = true
	_timer = 1


## Figures for the match report: key -> [home, away]. Only what v2 counts.
func report_stats() -> Dictionary:
	var out := {"corners": [0, 0], "throw_ins": [0, 0], "goal_kicks": [0, 0], "fouls": [0, 0], "penalties": [0, 0]}
	var keys := {"corner": "corners", "throw_in": "throw_ins", "goal_kick": "goal_kicks"}
	for r in restarts:
		if keys.has(r.kind):
			out[keys[r.kind]][int(r.team)] += 1
		elif r.kind in ["free_kick", "penalty"]:
			out.fouls[1 - int(r.team)] += 1  # given against the other side
			if r.kind == "penalty":
				out.penalties[int(r.team)] += 1
	# No foul yet: no cards or injuries (7 Dec: they showed "-" until the first foul).
	out["yellow_cards"] = [0, 0]
	out["red_cards"] = [0, 0]
	# All of them: discipline has the fouls' only, not a tired player's (22 Dec: the report left those out).
	out["injuries"] = [0, 1].map(func(k): return injury_log.filter(func(e): return int(e.side) == k).size())
	if not discipline.is_empty():
		out["yellow_cards"] = discipline.yellow.duplicate()
		out["red_cards"] = discipline.dismissals.duplicate()
	out["saves"] = saves.duplicate()
	var shots := [saves[1], saves[0]]
	for g in goals:
		if not bool(g.get("shootout", false)) and int(g.get("scorer_side", g.side)) == int(g.side):
			shots[int(g.side)] += 1
	out["shots"] = shots
	if substitutions:
		out["substitutions"] = subs_used.duplicate()
	var total: int = possession[0] + possession[1]
	if total > 0:
		var home := roundi(100.0 * possession[0] / total)
		out["percentage"] = [home, 100 - home]
	return out


## The tie's aggregate, [side 0, side 1]: the earlier leg's goals and this match's (extra time
## too, not the shoot-out's kicks).
func aggregate() -> Array:
	var out := [int(carried[0]), int(carried[1])]
	for g in goals:
		if not bool(g.get("shootout", false)):
			out[int(g.side)] += 1
	return out


## "AGGREGATE 3-2" in a second leg, else "".
func aggregate_text() -> String:
	if not second_leg:
		return ""
	var a := aggregate()
	return "AGGREGATE %d-%d" % [a[first], a[1 - first]]


## Call after model.tick(): reacts to the boundary events of this tick.
func after_tick(model: GoalSimulation) -> void:
	if _fk_screened > 0:
		_fk_screened -= 1
		var touched := not (model.keeper_events.is_empty() and model.v2_home_keeper_events.is_empty()) or model.has_ball or (model.opponents_enabled and model.opponents.owner > 0)
		if _fk_screened == 0 or touched or state != State.PLAY:
			_fk_screened = 0
			model.v2_reach_override = 0
			model.aftertouch.dip_ticks = 0
	sounds.append_array(model.v2_sounds)
	model.v2_sounds.clear()
	var events: Array = model.v2_events.duplicate()
	model.v2_events.clear()
	# v2, with the option match/bar_rebound (owner, 13 Dec: "the ball disappeared once it crossed
	# the goal line, no net moved"; goal_probe.gd found it): the ball crosses the line in the same
	# update as the keeper catches it, so it's in his hands on the line and the goal still counts.
	# With the option on, a ball the keeper holds as it crosses is a save: no goal, play on.
	# After 1.2.16 (owner: "my keeper saved the shot but it went in, ball was not there and the
	# net didn't move"): the same for a keeper who touches it in that update (a parry back out:
	# goal_probe.gd's "came back out" goals had the keeper's contact in the goal's update).
	var keeper_touch := false
	for k in ["contact", "caught", "clearance"]:
		keeper_touch = keeper_touch or k in model.keeper_events or k in model.v2_home_keeper_events
	if model.v2_bar_rebound and "goal" in events and (keeper_touch or model.opposing_keeper.holds_ball() or model.v2_keeper.holds_ball()):
		events.erase("goal")
		events.append("held_on_line")
		model.v2_boundary.status = 0
	# v2 (owner, 13 Dec: no cry or boos as a player was fouled, or late): a player knocked down by
	# a tackle cries out (ouch, effects 17-18) and the crowd reacts at once, whether or not the
	# referee gives the foul (presentation only).
	for e in events:
		if String(e).begins_with("fall:"):
			sounds.append([1, 17 + model.frame % 2])
			crowd_events.append(["foul", int(String(e).substr(5))])
			last_fall_frame = model.frame
	# The original's own tackles knock a player down through his fall animation (OriginalInterruption),
	# not the v2 slides: the same cry and crowd reaction the moment one starts to fall (owner, 13 Dec,
	# after 1.2.16: "we need to fix the foul sounds"). One a second at most (a slide's fall is both).
	if state == State.PLAY:
		var fell := -1
		var teams := [model.player_actors, model.opponents.actors if model.opponents_enabled else []]
		for side in 2:
			for a in teams[side]:
				var down: bool = a.interruption.animation == "fall"
				var key: int = a.get_instance_id()
				if down and not bool(_falling.get(key, false)) and fell < 0:
					fell = 1 - side   # the other side made the tackle
				_falling[key] = down
		if fell >= 0 and model.frame - last_fall_frame > 50:
			sounds.append([1, 17 + model.frame % 2])
			crowd_events.append(["foul", fell])
			last_fall_frame = model.frame
	_hold_sent_off(model)
	_keep_tired(model)
	if state == State.KICK_OFF:
		_hold_kick_off(model)
		return
	if state == State.GOAL:
		_celebrate_tick(model)
		_goal_return(model)
	if state == State.OUT and ball_stops_at_stand:
		_ball_at_stand(model)
	if not _penalty_keeper.is_empty():
		_penalty_keeper_tick(model)
	if state != State.PLAY:
		_free_taker(model)
		_stats_stop()
		return
	if "foul" in events:
		_fk_guard = {}
		_free_taker(model)
		_foul(model)
		return
	if not _fk_guard.is_empty():
		_guard_free_kick(model)
	_track_toucher(model)
	_taker_rule(model)
	_track_stats(model)
	_track_heat(model)
	_track_saves(model, events)
	if not _thrown.is_empty():
		_thrown.ticks += 1
		if int(model.v2_boundary.status) != 1 or "goal" in events or "end_line" in events:
			_thrown = {}
		elif int(_thrown.ticks) >= THROW_RETAKE:
			_retake_throw(model)
			return
	# 17 Dec (owner: "possession % is wrong"): owner 0 is no one, and was counted as the away
	# side's ball (>= 0), so the away side had every loose ball, every pass in flight and every
	# stoppage. Now the side on the ball (as the players' figures see it), and a ball in flight or
	# loose stays with the side that touched it last.
	var poss_side := -1
	if model.has_ball or (model.home_cpu != null and model.home_cpu.owner > 0) or model.v2_keeper.holds_ball():
		poss_side = 0
	elif model.opponents_enabled and (model.opponents.owner > 0 or model.opposition_keeper_holds()):
		poss_side = 1
	elif int(_stat_prev[0]) >= 0:
		poss_side = int(_stat_prev[0])
	if poss_side >= 0:
		possession[poss_side] += 1
	# A penalty until anyone but the keeper plays the ball, or the taker strikes it again.
	if not _penalty_kick.is_empty() and ((int(last_toucher[1]) > 0 and [int(last_toucher[0]), int(last_toucher[1])] != [int(_penalty_kick.side), int(_penalty_kick.slot)] and model.frame - int(_penalty_kick.frame) > 2)
			or (model.last_kick_frame > int(_penalty_kick.frame) + 2 and int(last_toucher[1]) > 0)):
		_penalty_kick = {}
	if "goal" in events:
		var side := 0 if int(model.v2_boundary.status) == 3 else 1
		if in_shootout():
			side = int(_shootout.team)   # one goal for both sides' kicks
		score[side] += 1
		kicking_team = 1 - side  # the side that conceded kicks off
		_init_walk_targets(model)  # everyone heads back to these during the goal (_goal_return)
		# The scorer: the last player on the ball. If he's on the other side it's an own goal:
		# the bar still says "SCORER - NAME" (no OG) and the report lists him under the side
		# that got the goal as "NAME(1 OG)" (session 6, Ferguson's own goal; report frame 12214).
		var scorer_side := int(last_toucher[0])
		var scorer := int(last_toucher[1]) if scorer_side >= 0 else -1
		if shooter_credit and scorer == 0 and scorer_side != side and int(_before_keeper[0]) == side and int(_before_keeper[1]) > 0:
			scorer_side = side
			scorer = int(_before_keeper[1])
		elif shooter_credit and scorer_side != side:
			var attacker := deflected_from(side, model.frame)
			if not attacker.is_empty():
				scorer_side = side
				scorer = int(attacker[1])
		var pen: bool = not _penalty_kick.is_empty() and int(_penalty_kick.side) == side and scorer_side == side and scorer == int(_penalty_kick.slot)
		goals.append({"side": side, "assist": assist_of(side, scorer) if scorer >= 0 and scorer_side == side and not pen and not in_shootout() else "", "half": half, "shootout": in_shootout(), "elapsed": period_length() - int(clock.elapsed_counter),
			"scorer": scorer, "scorer_side": scorer_side if scorer >= 0 else side,
			"name": _player_name(scorer_side, scorer) if scorer >= 0 else "", "trail": touch_trail.duplicate(true), "frame": model.frame,
			"penalty": pen})
		_penalty_kick = {}
		sounds.append([2, 0])
		sounds.append([3, 1])
		state = State.GOAL
		message = "GOAL! - %s" % names[side]
		_timer = CELEBRATE + celebrate_extra
		goal_frame = model.frame
		_start_celebration(model, side, scorer_side, scorer)
	elif "touchline" in events or "end_line" in events:
		if "end_line" in events and absf(model.ball.x - 456.0) < 84.0 and (model.ball_motion.height_fixed >> 16) < 56:
			var line_y := 0.0 if model.ball.y < 696.0 else 1392.0
			crowd_events.append(["near_miss", kick_at.distance_squared_to(Vector2(456.0, line_y)) < 20736.0])
		elif "end_line" in events and absf(model.ball.x - 456.0) < WIDE_OOH and (model.ball_motion.height_fixed >> 16) < 110 \
				and model.frame - int(_last_shot.get("frame", -1000)) < 120:
			# v2 (owner, 13 Dec: "I just missed the goal and the crowd did not play a sound at all"):
			# a shot over the bar or a little wide, outside the original's near-miss window, gets
			# a smaller "oooh" from the stadium and v2 crowds (the original style ignores it). 26 Dec (the owner agreed): up to
			# about 6 yards wide of a post, was 11.
			crowd_events.append(["wide"])
		_restart = restart_for(model.v2_boundary, model.last_touch_side, "touchline" in events)
		if practice == "keeper" and int(_restart.team) == 1 and _restart.kind != "goal_kick":
			_restart = _restart.duplicate()
			if _restart.kind == "throw_in":
				_restart.team = 0
			else:   # a corner to the keeper's side: your keeper's goal kick
				var left: bool = Vector2(_restart.spot).x < 456
				_restart = {"kind": "goal_kick", "team": 0, "exit": Vector2i(_restart.spot), "spot": Vector2(348.0 if left else 564.0, 1326.0)}
		state = State.OUT
		_timer = OUT_PAUSE
		if _restart.kind == "corner" and model.frame - _keeper_touch_frame < SAVE_RECENT:
			_timer += SAVE_PAUSE   # a moment to see the save
		if in_shootout():
			return  # a missed shoot-out kick: no restart (and none counted in the report)
		restarts.append(_restart)
		# A keeper's save that went out: for a corner it was a save; for a goal kick, wide.
		for k in 2:
			if _save_open[k] and _restart.kind == "corner":
				saves[k] += 1
			_save_open[k] = false
		match _restart.kind:
			"throw_in": message = "THROW-IN TO %s" % names[_restart.team]
			"corner": message = "CORNER TO %s" % names[_restart.team]
			_: message = "GOAL-KICK"


## v2: once the ball is out of play (state OUT, before the restart moves it), it meets what is
## round the pitch instead of running on through it. Measured on the v2 grounds' pictures (no
## running track): the advertising boards down the sides from 19 px outside the touchline, the
## stands' front wall from about 34 px; the boards behind each goal line from 36 px, grass
## behind them. A ball below BOARD_HIGH bounces back off the boards with a little of its pace;
## a higher one goes over and drops dead among the fans (sides) or on the grass (ends).
## Assumed, not measured: the boards' height and the bounce. The original's ball runs on (it
## has a running track and the restart comes anyway); this changes only the ball's look
## between going out and the restart, not the restart.
const SIDE_BOARDS := 19
const SIDE_STAND := 34
const END_BOARDS := 36
const END_STOP := 48
const BOARD_HIGH := 6
func _ball_at_stand(model: GoalSimulation) -> void:
	var b := model.ball_motion
	var at := Vector2i(b.position_fixed.x >> 16, b.position_fixed.y >> 16)
	var height := b.height_fixed >> 16
	if at.y > -4 and at.y < 1396 and at.x > 384 and at.x < 528:
		return  # at the goal: the net and frame are v2_goal_frame's
	var v := b.velocity_fixed
	var axes := [[at.x, -SIDE_BOARDS, 912 + SIDE_BOARDS, -SIDE_STAND, 912 + SIDE_STAND, 0],
		[at.y, -END_BOARDS, 1392 + END_BOARDS, -END_STOP, 1392 + END_STOP, 1]]
	for a in axes:
		var p: int = a[0]
		var axis: int = a[5]
		var speed: int = v.x if axis == 0 else v.y
		var out_low := p < int(a[1]) and speed < 0
		var out_high := p > int(a[2]) and speed > 0
		if not (out_low or out_high):
			continue
		if height < BOARD_HIGH:
			# Off the boards: back with a quarter of its pace.
			if axis == 0:
				v.x = -v.x / 4
				b.position_fixed.x = (int(a[1]) if out_low else int(a[2])) << 16
			else:
				v.y = -v.y / 4
				b.position_fixed.y = (int(a[1]) if out_low else int(a[2])) << 16
		elif p < int(a[3]) or p > int(a[4]):
			# Over the boards: it stops in the crowd (or on the grass behind the goal).
			v = Vector2i.ZERO
			b.vertical_velocity_fixed = mini(b.vertical_velocity_fixed, 0)
			if axis == 0:
				b.position_fixed.x = (int(a[3]) if p < int(a[3]) else int(a[4])) << 16
			else:
				b.position_fixed.y = (int(a[3]) if p < int(a[3]) else int(a[4])) << 16
	b.velocity_fixed = v


## Everyone on the pitch for the walk-out, as [side, slot, movement, keeper actor or null].
func _everyone(model: GoalSimulation) -> Array:
	var out := [[0, 0, model.v2_keeper.movement, model.v2_keeper], [1, 0, model.opposing_keeper.movement, model.opposing_keeper]]
	for i in model.players.size():
		out.append([0, i + 1, model.players[i], null])
	for i in model.opponents.actors.size():
		out.append([1, i + 1, model.opponents.actors[i].movement, null])
	return out


## After a goal: the ball goes to the centre spot and everyone runs back to his kick-off cell
## (the original's goal event sets team states 5/6 at the goal), then waits KICK_OFF_READY.
func _return_to_places(model: GoalSimulation, after_goal := false) -> void:
	state = State.WALK_OUT
	message = ""
	_celebration = {}
	_dead_ball(model, Vector2(456, 696))
	if after_goal:
		# The goal event's "centre" step drops the ball on the spot from 32 px up ($18ec0:
		# height 32 << 16, no velocity), so it bounces there while the teams walk back (also
		# seen in the Mega Drive version; owner, 26 Nov).
		model.ball_motion.height_fixed = 32 << 16
	_init_walk_targets(model)
	_walk = {"phase": "places", "timer": 0, "ticks": 0, "after_goal": after_goal}


func _start_walk_out(model: GoalSimulation) -> void:
	state = State.WALK_OUT
	message = "%s V %s" % [names[first], names[1 - first]]
	if occasion != "":
		message = occasion   # the names come after (_walk_out_tick)
	_dead_ball(model, Vector2(456, 696))
	model.clear_ai_slides()
	_init_walk_targets(model)
	for p in _everyone(model):
		var side: int = p[0]
		var slot: int = p[1]
		var m: OriginalLocomotion = p[2]
		if sent_off(side).has(slot):
			continue
		var line := Vector2i(WALK_X0 + slot * WALK_GAP, WALK_ROWS[side])
		m.fixed_position = _tunnel_side(line - Vector2i(300, 0)) * 65536
		m.direction = 6 if tunnel_right() else 2
		m.speed_fixed = 0
		m.phase = 0
	_walk = {"phase": "in", "timer": 0, "ticks": 0}


## The kick-off cells everyone runs to after the line-up (the same cells _kick_off uses).
func _init_walk_targets(model: GoalSimulation) -> void:
	var home_state := 5 if kicking_team == 0 else 6
	var away_state := 6 if kicking_team == 0 else 5
	_walk_targets = {}
	for i in model.players.size():
		_walk_targets[model.players[i]] = OriginalTactics.state_target(model.formation.roles, i + 1, 0, 1, home_state, 456)
	for i in model.opponents.actors.size():
		_walk_targets[model.opponents.actors[i].movement] = OriginalTactics.state_target(model.opponents.roles, i + 1, 0, 0, away_state, 456)
	_walk_targets[model.v2_keeper.movement] = Vector2i(456, 1386)
	_walk_targets[model.opposing_keeper.movement] = Vector2i(456, 6)

var _walk_targets := {}


func _walk_out_tick(model: GoalSimulation) -> void:
	_walk.ticks += 1
	if occasion != "" and int(_walk.ticks) == OCCASION_TICKS and _walk.phase == "in" and not _walk.get("after_goal", false):
		message = "%s V %s" % [names[first], names[1 - first]]
	if _walk.get("after_goal", false):
		model.ball_motion.tick()  # the dropped ball bounces on the centre spot
	var settled := true
	for p in _everyone(model):
		var side: int = p[0]
		var slot: int = p[1]
		var m: OriginalLocomotion = p[2]
		if sent_off(side).has(slot):
			continue
		var here := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16)
		var to_places: bool = _walk.phase in ["places", "ready"]
		var target: Vector2i = _walk_targets.get(m, here) if to_places else _tunnel_side(Vector2i(WALK_X0 + slot * WALK_GAP, WALK_ROWS[side]))
		var delta := target - here
		var ahead := -delta.x if tunnel_right() else delta.x   # still to walk out along the line
		var direction := m.direction
		var speed := 0
		if _walk.phase == "ready":
			direction = 4 if side == 1 else 0   # facing play, as _kick_off places them
		elif _walk.phase == "places":
			var step := _places_step(m, delta)
			speed = step.x
			direction = step.y
		elif ahead > 1:
			speed = WALK_SPEED
			direction = 6 if tunnel_right() else 2
		elif _walk.phase == "in":
			m.fixed_position = target * 65536
			direction = 0 if tunnel_right() else 4   # lined up facing the camera (frame 445)
		if speed != 0:
			settled = false
		if p[3] != null:
			m.tick(Vector2(OriginalLocomotion.VECTORS[direction]) / 1000.0, speed == 0, speed)
			p[3].pose = m.pose
			p[3].anchor = Vector2i(8, 17)
			p[3].desired_direction = direction
		else:
			m.tick_direction(direction, speed)
		if speed == 0 and not to_places:
			m.fixed_position = target * 65536   # on his spot in the line
			m.speed_fixed = 0
	match _walk.phase:
		"in":
			if settled:
				_walk.phase = "lined_up"
				_walk.timer = WALK_HOLD
				message = "FIRST HALF" if half == 1 else "SECOND HALF"
		"lined_up":
			_walk.timer -= 1
			if _walk.timer <= 0:
				_walk.phase = "places"
		"places":
			if settled or int(_walk.ticks) > WALK_LIMIT:
				_walk.phase = "ready"
				_walk.timer = KICK_OFF_READY
				if message in ["FIRST HALF", "SECOND HALF"]:
					message = ""  # session 7: gone while they stand waiting
		"ready":
			_walk.timer -= 1
			if _walk.timer <= 0:
				_walk = {}
				_kick_off(model)
	if int(_walk.get("ticks", 0)) > WALK_LIMIT + KICK_OFF_READY and state == State.WALK_OUT:
		_walk = {}
		_kick_off(model)


## v2's run to the kick-off cells (the original's own off-ball request, $14398, crawls at speed
## 10 inside its braking distance, which looked like jogging on the spot, and stops up to 8 px
## short, so players jumped onto their cells at the kick-off). Speed eases with distance
## (about speed/64 px an update), the heading only changes when the cell is more than 35
## degrees off it (no 7/0 flicker), and within 3 px the player stands exactly on his cell.
## Returns Vector2i(speed, direction).
func _places_step(m: OriginalLocomotion, delta: Vector2i) -> Vector2i:
	var d := Vector2(delta).length()
	if d < 3.0 or (m.speed_fixed == 0 and d < 6.0):
		m.fixed_position += delta * 65536
		m.speed_fixed = 0
		return Vector2i(0, m.direction)
	var direction := m.direction
	var heading := Vector2(sin(direction * PI / 4.0), -cos(direction * PI / 4.0))
	if absf(heading.angle_to(Vector2(delta))) > deg_to_rad(35.0) or d < 6.0:
		direction = OriginalBallControl.direction_sector(delta)
	return Vector2i(clampi(int(d * 3.0), 48, m.maximum_speed), direction)


## Half and full time: everyone heads for the tunnel mouth (the left touchline at halfway, in
## his walk-out row), walks straight on into the tunnel and is gone (the view stops drawing
## him past TUNNEL_IN). v2: owner, 28 Nov, "they go round in circles": each used to stop on
## his own point beside the tunnel, and turning no tighter than the player can, he orbited it;
## players on the far side ran out of time on the pitch. Now they jog while far from the
## tunnel, walk the last stretch, and never stop short of it.
const TUNNEL_IN := -40
const WALK_JOG := 340
func _walk_off_tick(model: GoalSimulation) -> void:
	if model == null:
		return
	for p in _everyone(model):
		var side: int = p[0]
		var slot: int = p[1]
		var m: OriginalLocomotion = p[2]
		if sent_off(side).has(slot):
			continue
		var here := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16)
		var mouth := _tunnel_side(Vector2i(0, WALK_ROWS[side]))
		var delta := mouth - here
		var speed := WALK_SPEED
		var direction := 2 if tunnel_right() else 6  # through the tunnel mouth: straight on
		var out_x := (912 - here.x) if tunnel_right() else here.x   # how far from the tunnel side
		if out_x <= TUNNEL_IN - 40:
			speed = 0  # inside the tunnel, out of sight
			direction = m.direction
		elif out_x > 8 and delta.length_squared() > 576:
			direction = OriginalBallControl.direction_sector(delta)
			if delta.length_squared() > 250 * 250:
				speed = WALK_JOG
		if p[3] != null:
			m.tick(Vector2(OriginalLocomotion.VECTORS[direction]) / 1000.0, speed == 0, speed)
			p[3].pose = m.pose
			p[3].anchor = Vector2i(8, 17)
			p[3].desired_direction = direction
		else:
			m.tick_direction(direction, speed)


## True while a player is out of sight in the tunnel: going off at half or full time, or still
## coming out for the walk-out. Out of sight from the front of the stand (owner, 29 Nov:
## "players are running over the stadium and crowd ... and not coming out of the tunnel": they
## were drawn from 300 px out, over the stand).
## v2 (owner, 8 Dec: "players don't go down the stadium tunnel, they just disappear"): a player
## is drawn TUNNEL_DEPTH px into the tunnel, darker the further in (tunnel_shade), and out of
## sight beyond; coming out for the walk-out, the same the other way.
const TUNNEL_DEPTH := 40

func in_tunnel(m: OriginalLocomotion) -> bool:
	return _tunnel_depth(m) > TUNNEL_DEPTH


## How dark to draw a player going into or coming out of the tunnel: 0 (on the pitch) to 1.
func tunnel_shade(m: OriginalLocomotion) -> float:
	return clampf(_tunnel_depth(m) / float(TUNNEL_DEPTH), 0.0, 1.0)


## How far into the tunnel a player is (px past the front of the stand), 0 if not in it.
func _tunnel_depth(m: OriginalLocomotion) -> float:
	var x := m.fixed_position.x >> 16
	if x <= SENT_OFF_X / 2:
		return 0.0
	if tunnel_right():
		x = 912 - x
	if x >= -SIDE_STAND:
		return 0.0
	if not (state in [State.HALF_TIME, State.FULL_TIME] or (state == State.WALK_OUT and _walk.get("phase", "") == "in")):
		return 0.0
	return float(-SIDE_STAND - x)


## True when the tunnel is on the world's right: the second half, ends changed.
## v2: the referee leads the teams out (MatchView, option match/referee_on_pitch; owner, 7 Dec:
## "the referee isn't there at kick-off and only appears once the ball is played"). While they
## walk out and stand in line: one place ahead of the line, between the two rows, walking and
## facing as the keepers at its back do. {} at other times, when he keeps up with play (he runs
## to his kick-off place with the teams). v2's choice of place.
func referee_walk(model: GoalSimulation) -> Dictionary:
	if state != State.WALK_OUT or not String(_walk.get("phase", "")) in ["in", "lined_up"]:
		return {}
	var k: OriginalLocomotion = model.v2_keeper.movement
	var ahead := 12 * WALK_GAP   # the keeper is slot 0, the line's last place slot 11
	var y := (WALK_ROWS[0] + WALK_ROWS[1]) / 2.0
	return {"at": Vector2((k.fixed_position.x >> 16) + (-ahead if tunnel_right() else ahead), 1392.0 - y if tunnel_right() else y),
		"facing": k.direction, "moving": (k.speed_fixed >> 16) != 0}


func tunnel_right() -> bool:
	return swap_ends and half % 2 == 0


## A walk-out or walk-off place (worked out for the first half) for this half: turned round with
## the pitch in the second half, so it is in the same place on the screen.
func _tunnel_side(p: Vector2i) -> Vector2i:
	return Vector2i(912 - p.x, 1392 - p.y) if tunnel_right() else p


## Where the camera looks during the walk-out (the tunnel side), or null.
func camera_focus() -> Variant:
	# From the scorer's credit ("SCORER - NAME") the camera follows him celebrating: the goal
	# event's "credit" step sets focus_player ($18ec0); the Mega Drive version does the same
	# (owner's recording, 26 Nov).
	if state == State.GOAL and not _celebration.is_empty() and _timer <= CELEBRATE + celebrate_extra - SCORER_AFTER:
		var m: OriginalLocomotion = _celebration.movement
		return Vector2i(m.position_pixels().round())
	# v2: the camera follows a sent-off player to the touchline ($12eb2 walks him to (0, 696)
	# then off; owner, 28 Nov: "the sent-off player didn't walk off": he did, off camera).
	if state == State.FOUL and not _foul_state.is_empty() and String(_foul_state.actor.mode).begins_with("exit"):
		var off: OriginalLocomotion = _foul_state.mover
		if off.fixed_position.x > (SENT_OFF_X / 2) * 65536:
			return Vector2i(maxi(off.fixed_position.x >> 16, 0), off.fixed_position.y >> 16)
	if state in [State.HALF_TIME, State.FULL_TIME]:
		return _tunnel_side(Vector2i(96, 696))  # the walk-off: the tunnel side
	if state == State.WALK_OUT and _walk.get("phase", "") in ["in", "lined_up"]:
		return _tunnel_side(Vector2i(96, 696))
	return null


## Who touched the ball last this update: the human side's player on the ball, a computer
## player's touch, kick, pass or header, or either keeper.
## Your sliding, heading or overhead-kicking player touched the ball this update. (22 Dec, owner: "my defender somehow got an own
## goal for it, he was near but didn't score it": aerial.last_contact stays set after a first touch, so every later slide counted
## as one, missed or not.)
static func _slid_on_ball(model: GoalSimulation) -> bool:
	return (model.v2_slide.aerial.active and "contact" in model.v2_slide.aerial.events) or model.v2_slide.touched


func _track_toucher(model: GoalSimulation) -> void:
	if model.has_ball or model.trapped:
		last_toucher = [0, model.controlled_index + 1]
	elif model.v2_mate_on_ball >= 0:
		last_toucher = [0, model.v2_mate_on_ball + 1]   # a loose ball, while the player slides
	elif model.home_cpu != null and model.home_cpu.owner > 0:
		last_toucher = [0, model.home_cpu.owner]  # computer v computer: the home side's owner
	elif model.opponents.owner > 0:
		last_toucher = [1, model.opponents.owner]
	for e in model.home_events:
		if e.kind in ["contact", "acquired", "kick", "pass", "header"] and int(e.get("player", 0)) > 0:
			last_toucher = [0, int(e.player)]
	for e in model.opponent_events:
		if e.kind in ["contact", "acquired", "kick", "pass", "header"] and int(e.get("player", 0)) > 0:
			last_toucher = [1, int(e.player)]
	if "contact" in model.keeper_events or "clearance" in model.keeper_events or "caught" in model.keeper_events:
		last_toucher = [1, 0]
	if model.v2_keeper.holds_ball():
		last_toucher = [0, 0]
	if _slid_on_ball(model):
		last_toucher = [0, model.players.find(model.v2_slide.movement) + 1]
	for slide in [model.v2_home_slide, model.v2_ai_slide]:   # the computer's slides
		if slide.enabled and slide.hit > 0 and model.frame - int(slide.hit_frame) <= 1:
			last_toucher = [0 if slide == model.v2_home_slide else 1, int(slide.hit)]
			slide.hit = 0
	if int(last_toucher[0]) >= 0 and int(last_toucher[1]) >= 0:
		last_man[int(last_toucher[0])] = int(last_toucher[1])
	if int(last_toucher[1]) == 0 and int(_last_counted[1]) != 0:
		_before_keeper = _last_counted.duplicate()
	# Who touched it in turn (tests and own-goal credit): [side, slot, first frame, last frame, how].
	if last_toucher[0] >= 0 and (touch_trail.is_empty() or touch_trail[-1][0] != last_toucher[0] or touch_trail[-1][1] != last_toucher[1]):
		var how := ""
		for e in (model.home_events if int(last_toucher[0]) == 0 else model.opponent_events):
			if int(e.get("player", 0)) == int(last_toucher[1]):
				how = String(e.kind)
		touch_trail.append([int(last_toucher[0]), int(last_toucher[1]), model.frame, model.frame, how])
		kick_at = model.ball
		if touch_trail.size() > 6:
			touch_trail.pop_front()
	elif not touch_trail.is_empty():
		touch_trail[-1][3] = model.frame
	if last_toucher != _last_counted and int(last_toucher[0]) >= 0 and int(last_toucher[1]) >= 0:
		_last_counted = last_toucher.duplicate()
		var key := "%d|%s" % [int(last_toucher[0]), _player_name(int(last_toucher[0]), int(last_toucher[1]))]
		touch_counts[key] = int(touch_counts.get(key, 0)) + 1


# ---- v2: each player's figures (owner, 11 Dec: "ratings to include time on ball and successful
# passes"; "at the end of the match ... if you click on one it shows even more stats") ----
# Not in the original. Counted from what the match flow sees, in open play only:
#   on_ball: updates he had the ball (the side's owner within 16 px of it, or a keeper holding it);
#   passes: passes he played: the human's pass, the computer's "pass" event, and any kick that
#     isn't a shot (in Goal! a tap towards a team-mate is how most passes are played); passes_ok:
#     those where the next player to touch the ball was a team-mate (a pass followed by a
#     stoppage counts as not completed);
#   shots: kicks that aren't passes, from within SHOT_RANGE px of the goal he attacks, the ball
#     leaving at SHOT_SPEED or more towards that goal (one a player in 15 updates);
#   won: times he took the ball off the other side without them having kicked it away
#     (tackles, blocks, picking up a loose dribble) and his side still had it WON_HOLD updates
#     later; lost: the times it was taken off him.
# A touch is the side's player on the ball (within 16 px), a touch, kick, pass or header event,
# a keeper's touch, or a slide's: not the computer side's "owner", which moves to the receiver
# as soon as a pass is played (12 Dec: every computer pass counted as completed).
# v2's own definitions and figures.
const SHOT_RANGE := 420
const SHOT_SPEED := 5.0      # px an update: a shot leaves faster than this (a dribble touch doesn't)
var _last_shot := {}
var player_stats := {}       # "side|NAME" -> {on_ball, passes, passes_ok, shots, won, lost}
var _release := {}           # the last pass or shot played and not yet ended: {key, side, shot}
var _stat_prev := [-1, -1]   # who touched the ball last, as these figures see it
var _contest := {}           # the ball just taken by the other side: {who, from, frame}
const WON_HOLD := 10         # updates the other side must keep it for it to count as won


func _stat(key: String) -> Dictionary:
	if not player_stats.has(key):
		player_stats[key] = {"on_ball": 0, "passes": 0, "passes_ok": 0, "shots": 0, "won": 0, "lost": 0}
	return player_stats[key]


func _stat_key(who: Array) -> String:
	return "%d|%s" % [int(who[0]), _player_name(int(who[0]), int(who[1]))]


## The pass in flight ended: to = who touched the ball next ([] for a stoppage).
func _pass_end(to: Array) -> void:
	if not _release.is_empty() and not bool(_release.get("shot", false)):
		var st := _stat(String(_release.key))
		st.passes += 1
		if not to.is_empty() and int(to[0]) == int(_release.side) and _stat_key(to) != String(_release.key):
			st.passes_ok += 1
	_release = {}


## Play stopped (out, a foul, a goal): a pass in flight wasn't completed.
func _stats_stop() -> void:
	_pass_end([])
	_stat_prev = [-1, -1]
	_contest = {}


## Where each side has played (v2_heatmap.gd), for the half-time and full-time pages.
var heat = preload("res://scripts/match/v2_heatmap.gd").new()


func _track_heat(model: GoalSimulation) -> void:
	if state != State.PLAY or model.frame % heat.EVERY != 0:
		return
	var who := int(last_toucher[0])
	if who >= 0 and int(last_toucher[1]) > 0 and (model.ball.y < 696.0) == (who == 0):
		heat.attacks[who][clampi(int(model.ball.x) / 304, 0, 2)] += 1.0
	for side in 2:
		var movers := _side_movers(model, side)
		var off := sent_off(side)
		for i in movers.size():
			if not off.has(i + 1):
				var at: Vector2 = movers[i].position_pixels()
				heat.add(side, at, int(last_toucher[0]) == side and int(last_toucher[1]) == i + 1 and at.distance_squared_to(model.ball) < 24.0 * 24.0)


func _track_stats(model: GoalSimulation) -> void:
	# Who has the ball now.
	var owner := []
	if model.v2_keeper.holds_ball():
		owner = [0, 0]
	elif model.opposition_keeper_holds():
		owner = [1, 0]
	elif model.has_ball or model.trapped:
		owner = [0, model.controlled_index + 1]
	elif model.home_cpu != null and model.home_cpu.owner > 0 and model.players[model.home_cpu.owner - 1].position_pixels().distance_to(model.ball) <= 16.0:
		owner = [0, model.home_cpu.owner]
	elif model.opponents.owner > 0 and model.opponents.actors[model.opponents.owner - 1].movement.position_pixels().distance_to(model.ball) <= 16.0:
		owner = [1, model.opponents.owner]
	if not owner.is_empty():
		_stat(_stat_key(owner)).on_ball += 1
	# This update's touches in order: [who, release] (release: "pass", "kick" or "").
	var touches := []
	if not owner.is_empty():
		touches.append([owner, ""])
	if "contact" in model.keeper_events or "clearance" in model.keeper_events or "caught" in model.keeper_events:
		touches.append([[1, 0], ""])
	if "contact" in model.v2_home_keeper_events or "clearance" in model.v2_home_keeper_events or "caught" in model.v2_home_keeper_events:
		touches.append([[0, 0], ""])
	if _slid_on_ball(model):
		touches.append([[0, model.players.find(model.v2_slide.movement) + 1], ""])
	for side in 2:
		for e in (model.home_events if side == 0 else model.opponent_events):
			if e.kind in ["contact", "acquired", "kick", "pass", "header"] and int(e.get("player", 0)) > 0:
				touches.append([[side, int(e.player)], String(e.kind) if e.kind in ["pass", "kick"] else ""])
	# The human's kick or pass (the simulation's frame has already moved on by one).
	if model.home_cpu == null and model.last_kick_frame == model.frame - 1 and model.last_touch_side == 1 \
			and model.pass_kind in ["original_recipient", "shot", "chip"] and not ("clearance" in model.v2_home_keeper_events):
		touches.append([[0, model.controlled_index + 1], "pass" if model.pass_kind == "original_recipient" else "kick"])
	# One touch an update counts (the last, as last_toucher), and any pass or kick released.
	var counted := []
	for i in touches.size():
		if String(touches[i][1]) != "" or i == touches.size() - 1:
			counted.append(touches[i])
	for t in counted:
		var who: Array = t[0]
		var kind: String = t[1]
		if who != _stat_prev:
			if int(_stat_prev[0]) >= 0:
				if not _release.is_empty() and String(_release.key) == _stat_key(_stat_prev):
					_pass_end(who)
				elif int(who[0]) != int(_stat_prev[0]):
					if not _contest.is_empty() and int(_contest.from[0]) == int(who[0]):
						_contest = {}   # straight back to the side that had it: nothing won
					else:
						_contest = {"who": who.duplicate(), "from": _stat_prev.duplicate(), "frame": model.frame}
			_stat_prev = who.duplicate()
		if kind == "":
			continue
		var key := _stat_key(who)
		if kind == "kick":
			var mover: OriginalLocomotion = _side_movers(model, int(who[0]))[int(who[1]) - 1]
			var v := Vector2(model.ball_motion.velocity_fixed) / 65536.0
			var goal_way := -1.0 if _goal_y(int(who[0])) == 0 else 1.0
			if absf(mover.position_pixels().y - _goal_y(int(who[0]))) <= SHOT_RANGE and v.length() >= SHOT_SPEED and v.y * goal_way > 0.0:
				if not (_last_shot.get("key", "") == key and model.frame - int(_last_shot.get("frame", -100)) < 15):
					_stat(key).shots += 1
					_last_shot = {"key": key, "frame": model.frame, "side": int(who[0])}
					crowd_events.append(["shot", int(who[0])])   # v2: the crowd rises as a shot goes in
				_release = {"key": key, "side": int(who[0]), "shot": true}
				continue
		# A pass, or a kick that isn't a shot. (The same player playing it again before anyone
		# else touched it: the first one isn't counted.)
		_release = {"key": key, "side": int(who[0])}
	# The ball won: still with the side that took it WON_HOLD updates later.
	if not _contest.is_empty() and model.frame - int(_contest.frame) >= WON_HOLD:
		if int(_stat_prev[0]) == int(_contest.who[0]):
			_stat(_stat_key(_contest.who)).won += 1
			_stat(_stat_key(_contest.from)).lost += 1
		_contest = {}


# ---- v2: player ratings and the man of the match (owner, 6 Dec) ----
# Not in the original, which rates no one. MatchRating's rule, on what the match flow sees; 3.0 to
# 10.0, one decimal place.
var touch_counts := {}      # "side|NAME" -> times on the ball
var _last_counted := [-1, -1]

## A player's position (TeamFile G/D/M/F), -1 unknown.
func position_of(side: int, name: String) -> int:
	for p in squads[side]:
		if String(p.name).to_upper() == name:
			return int(p.position)
	return -1


## Goals he made (see assist_of).
func assists_by(side: int, name: String) -> int:
	return goals.filter(func(g): return not bool(g.get("shootout", false)) and int(g.side) == side and String(g.get("assist", "")) == name).size()


## The match's length against the usual one (2*3), for MatchRating: a long match has more passes and tackles in it.
func length_scale() -> float:
	var d := durations()
	return clampf(float(d[1]) / maxf(duration, 1.0), 0.05, 2.0) if d.size() == 5 else 1.0


## Who made the goal just scored: the team-mate on the ball before the scorer, "" if nobody. Another player's touch between them
## of up to DEFLECTION updates (a deflection, or a keeper's save he puts in) doesn't matter; the other side winning
## the ball does. Nor does a keeper's own long kick make one (one goal in ten came from one). Penalties and own goals have none.
const DEFLECTION := 6
func assist_of(side: int, scorer: int) -> String:
	var i := touch_trail.size() - 1
	while i >= 0 and not (int(touch_trail[i][0]) == side and int(touch_trail[i][1]) == scorer):
		i -= 1
	var between := 0
	while i > 0:
		i -= 1
		var t: Array = touch_trail[i]
		if int(t[0]) == side and int(t[1]) == scorer:
			continue
		if int(t[0]) == side:
			return _player_name(side, int(t[1])) if int(t[1]) > 0 else ""
		if int(t[3]) - int(t[2]) > DEFLECTION or between > 0:
			return ""
		between += 1
	return ""


## [{side, name, rating, goals}] for everyone who played, best first.
func player_ratings() -> Array:
	var goals90 := [0, 0]
	for g in goals:
		if not bool(g.get("shootout", false)):
			goals90[int(g.side)] += 1
	var seen := {}
	for side in 2:
		for n in player_names[side]:
			seen["%d|%s" % [side, n]] = true
	for key in touch_counts:
		seen[key] = true
	var out := []
	for key in seen:
		var side := int(String(key).get_slice("|", 0))
		var name := String(key).substr(String(key).find("|") + 1)
		var scored := 0
		var own := 0
		var pens := 0
		for g in goals:
			if bool(g.get("shootout", false)) or String(g.get("name", "")) != name or int(g.get("scorer_side", -1)) != side:
				continue
			if int(g.side) == side:
				scored += 1
				pens += int(bool(g.get("penalty", false)))
			else:
				own += 1
		var st: Dictionary = player_stats.get(key, {"on_ball": 0, "passes": 0, "passes_ok": 0, "shots": 0, "won": 0, "lost": 0})
		# 21 Dec (owner: "defenders and midfields should get points for passing, tackling and assists"): MatchRating, by position.
		var diff: int = goals90[side] - goals90[1 - side]
		var names: Array = player_names[side]
		var is_keeper := not names.is_empty() and String(names[0]) == name
		var position := position_of(side, name)
		var made := assists_by(side, name)
		var yellow := card_log.filter(func(c): return int(c.side) == side and String(c.name) == name and not bool(c.red)).size()
		var red := card_log.any(func(c): return int(c.side) == side and String(c.name) == name and bool(c.red))
		var long := length_scale()
		var rating := MatchRating.of(0 if is_keeper else (position if position > 0 else 2), {"goals": scored, "assists": made, "own": own,
			"passes": int(st.passes_ok), "missed": int(st.passes) - int(st.passes_ok), "won": int(st.won), "lost": int(st.lost), "shots": int(st.shots),
			"saves": int(saves[side]) if is_keeper else 0, "against": goals90[1 - side], "result": signi(diff), "margin": diff, "yellow": yellow, "red": red,
			"extra": minf(float(touch_counts.get(key, 0)) * long, 40.0) * 0.01 + minf(float(st.on_ball) / 50.0 * long, 60.0) * 0.005}, long)
		out.append({"side": side, "name": name, "rating": snappedf(rating, 0.1), "goals": scored, "assists": made,
			"own_goals": own, "penalties": pens,
			"yellow": yellow, "red": red, "touches": int(touch_counts.get(key, 0)), "on_ball": int(st.on_ball),
			"on_ball_seconds": int(st.on_ball) * PERIOD_SECONDS[0] / maxi(duration, 1), "passes": int(st.passes),
			"passes_ok": int(st.passes_ok), "shots": int(st.shots), "won": int(st.won), "lost": int(st.lost),
			"keeper": is_keeper, "saves": int(saves[side]) if is_keeper else 0})
	# 17 Dec (owner: "you should see who was subbed on or off ... add the players' positions"):
	# each player's position (TeamFile G/D/M/F, -1 unknown) and the minute he came on or off.
	for e in out:
		e["position"] = position_of(int(e.side), String(e.name))
		# His energy at the end, or as he went off (owner, 22 Dec), with stronger tiring.
		var at_slot: int = player_names[int(e.side)].find(String(e.name))
		if fatigue_rate > 1 and at_slot >= 0:
			e["energy"] = float(condition(int(e.side), at_slot).energy)
		for sub in subs_log:
			if int(sub.side) != int(e.side):
				continue
			if sub.on != null and String(sub.on.name).to_upper() == String(e.name):
				e["sub_on"] = int(sub.get("minute", 0))
			if sub.off != null and String(sub.off.name).to_upper() == String(e.name):
				e["sub_off"] = int(sub.get("minute", 0))
				if fatigue_rate > 1:
					e["energy"] = float(sub.get("energy", 1.0))
	out.sort_custom(func(a, b): return a.rating > b.rating or (a.rating == b.rating and (a.goals > b.goals or (a.goals == b.goals and a.name < b.name))))
	var best := _motm_index(out)
	for i in out.size():
		out[i].motm = i == best
	return out


## Saves (see saves): side 0's keeper is the simulation's v2_keeper, side 1's its opposing_keeper.
const SHOT_HELD := 90   # updates after a shot in which the keeper's touch is his stopping it
func _track_saves(model: GoalSimulation, events: Array) -> void:
	if "goal" in events:
		var scored := 0 if int(model.v2_boundary.status) == 3 else 1
		_save_open[1 - scored] = false
		return
	var keepers := [model.v2_keeper, model.opposing_keeper]
	var touched := [model.v2_home_keeper_events, model.keeper_events]
	for k in 2:
		var mode := String(keepers[k].mode)
		if (mode == "save" or _save_open[k]) and ("contact" in touched[k] or "caught" in touched[k]):
			crowd_events.append(["save"])
		elif ("contact" in touched[k] or "caught" in touched[k]) and int(_last_shot.get("side", -1)) == 1 - k and model.frame - int(_last_shot.frame) < SHOT_HELD:
			# v2 (owner, 18 Dec: "no applause when the keeper saves my shot"): a shot he gathers without
			# a dive. For the crowd with the new recordings only; not counted as a save in the stats.
			crowd_events.append(["shot_held"])
		if "contact" in touched[k]:
			_keeper_touch_frame = model.frame
		if mode == "save":
			_save_open[k] = true
		elif _save_open[k] and mode != "recovery" and not ("goal" in events or "touchline" in events or "end_line" in events):
			saves[k] += 1
			_save_open[k] = false


## The man of the match, {side, name, rating}, or {} before anyone has played.
## v2 (owner, 12 Dec: "MOTM awards usually always go to a player on the winning team"): the best
## rated player on the winning side (a shoot-out's winners too), unless someone on the losing
## side was rated MatchRating.LOSER_MARGIN or more above him; a draw: the best rated. A hat-trick comes first,
## unless his side lost (26 Dec). v2's own rule (MatchRating.motm).
func man_of_the_match() -> Dictionary:
	var r := player_ratings()
	var i := _motm_index(r)
	return r[i] if i >= 0 else {}


## The man of the match's place in player_ratings' list (best first), or -1.
func _motm_index(r: Array) -> int:
	return MatchRating.motm(r, -1 if int(score[0]) == int(score[1]) else (0 if int(score[0]) > int(score[1]) else 1))


## The penalty just struck, {side, slot, frame}, or {}: a goal from it is marked "penalty" (owner, 19 Dec: "it
## needs to show here that they were 2 penalties").
var _penalty_kick := {}


## Each side's scorers as the match report lists them: "NAME(goals)", two to a line, in the
## order they first scored (session 4 frame 6600: "S.BOOTH(3) E.JESS(1" / "P.TEN CAAT(1)").
## Own goals go under the side that got them as "NAME(1 OG)" (session 6 frame 12214:
## "G.FERGUSON(1 OG) L.RICHARDSON(1) E.JESS(5)"). Unverified: "(2 OG)" for two own goals.
func scorers_text(side: int) -> String:
	# v2 (owner, 26 Nov): the minute of each goal, "S.BOOTH (34)", "K.CAMPBELL (12, 40)",
	# "A.MCLEISH (44 OG)"; the original shows each scorer's count, "S.BOOTH(1)". One scorer a
	# line while they fit the box's two lines, else two a line.
	var order: Array = []
	var minutes := {}
	for g in goals:
		if int(g.side) != side or int(g.get("scorer", -1)) < 0 or bool(g.get("shootout", false)):
			continue  # v2: shoot-out goals count on the score but aren't listed as scorers
		var from := int(g.get("scorer_side", side))
		var key := [from, scorer_name(g)]
		if not minutes.has(key):
			order.append(key)
			minutes[key] = []
		# OG at each minute, as PEN (22 Dec: "(5, 22 OG)" was two own goals and read as one).
		minutes[key].append(str(goal_minute(g)) + (" PEN" if bool(g.get("penalty", false)) else "") + ("" if from == side else " OG"))
	var entries := order.map(func(k): return "%s (%s)" % [k[1], ", ".join(minutes[k])])
	if entries.size() <= 2:
		return "\n".join(entries)
	var lines := []
	for i in range(0, entries.size(), 2):
		lines.append("  ".join(entries.slice(i, i + 2)))
	return "\n".join(lines)


## The football minute of a goal (1-45 in the first half, 46-90 in the second), from the
## updates played in its half.
## How far through normal time the match is, 0 at kick-off to 1 at full time (1 in extra time
## and shoot-outs). For the crowd leaving a lost match (CrowdAtmosphere.leave).
func progress() -> float:
	if half > 2:
		return 1.0
	var done := 1.0 - float(clock.elapsed_counter) / maxf(float(period_length()), 1.0)
	return clampf((float(half - 1) + clampf(done, 0.0, 1.0)) / 2.0, 0.0, 1.0)


func goal_minute(g: Dictionary) -> int:
	var h := clampi(int(g.get("half", 1)), 1, 4)
	var length: int = PERIOD_SECONDS[h - 1] / 60
	return mini(clampi(int(g.get("elapsed", 0)), 0, period_length(h)) * length / maxi(period_length(h), 1) + 1, length) + PERIOD_START[h - 1] / 60


## Which restart, for whom, and where. team 0 = home (human, attacks the top goal), 1 = away.
## last_touch_side: 1 = the human side touched last, 0 = the opponents (GoalSimulation).
## v2 (throw_retake): the throw-in didn't come onto the pitch; the same side throws again from
## the same place, with the usual pause and message.
func _retake_throw(model: GoalSimulation) -> void:
	var exit: Vector2i = _thrown.exit
	_restart = {"kind": "throw_in", "team": int(_thrown.team), "exit": exit,
		"spot": Vector2(4.0 if exit.x < 456 else 908.0, clampf(exit.y, 8.0, 1384.0)), "retake": true}
	_thrown = {}
	state = State.OUT
	_timer = OUT_PAUSE
	restarts.append(_restart)
	message = "THROW-IN TO %s" % names[_restart.team]


static func restart_for(boundary: Dictionary, last_touch_side: int, touchline: bool) -> Dictionary:
	var exit: Vector2i = boundary.get("exit_position", Vector2i(456, 696))
	var last_team := 0 if last_touch_side == 1 else 1
	var left := exit.x < 456
	if touchline:
		return {"kind": "throw_in", "team": 1 - last_team, "exit": exit,
			"spot": Vector2(4.0 if left else 908.0, clampf(exit.y, 8.0, 1384.0))}
	var top := exit.y < 696
	var defending := 1 if top else 0   # the away side defends the top goal
	if last_team == defending:
		return {"kind": "corner", "team": 1 - defending,
			"spot": Vector2(6.0 if left else 906.0, 6.0 if top else 1386.0)}
	return {"kind": "goal_kick", "team": defending, "exit": exit,
		"spot": Vector2(348.0 if left else 564.0, 66.0 if top else 1326.0)}


func _kick_off(model: GoalSimulation) -> void:
	_rough_setup(model)
	if practice == "keeper":
		kicking_team = 0
		_init_discipline(model)
		discipline.sent_off[1] = range(1, 11)
	model.clear_ai_slides()
	model.reset()
	model.ball_motion.wind_fixed = wind
	model.v2_slide.referee_busy = 0
	_clear_boundary(model)
	model.v2_keeper = OriginalKeeperActor.new(1)
	model.keeper_attributes(model.v2_keeper, 0)
	_hold_sent_off(model)
	state = State.KICK_OFF
	_show("KICK-OFF", KICK_OFF_MESSAGE)  # from the start of the kick-off (session 7)
	sounds.append([3, 7])
	model.has_ball = false
	model.passing_target = -1
	model.ball = Vector2(456, 696)
	model.ball_velocity = Vector2.ZERO
	_pins.clear()
	_kicker = null
	# Original kick-off cells: team state 5 kicking, 6 receiving. The human side is side 1
	# (bottom half); the opponents are side 0 (state_target mirrors their cells).
	var home_state := 5 if kicking_team == 0 else 6
	var away_state := 6 if kicking_team == 0 else 5
	var best := INF
	for i in model.players.size():
		var m: OriginalLocomotion = model.players[i]
		_place(m, OriginalTactics.state_target(model.formation.roles, i + 1, 0, 1, home_state, 456), 0)
		if kicking_team == 0 and m.position_pixels().distance_to(model.ball) < best:
			best = m.position_pixels().distance_to(model.ball)
			_kicker = m
			model.controlled_index = i
			model.movement = m
	for i in model.opponents.actors.size():
		var m: OriginalLocomotion = model.opponents.actors[i].movement
		_place(m, OriginalTactics.state_target(model.opponents.roles, i + 1, 0, 0, away_state, 456), 4)
		if kicking_team == 1 and m.position_pixels().distance_to(model.ball) < best:
			best = m.position_pixels().distance_to(model.ball)
			_kicker = m
	model.last_touch_side = 1 if kicking_team == 0 else 0
	_ko_actor = OriginalKickoffActor.new()
	_ko_actor.side = 1 if kicking_team == 0 else 0   # table side: 1 attacks up the screen (home)
	_ko_actor.controlled = human_side(kicking_team)
	_ko_actor.desired_direction = _kicker.direction if _kicker else 0
	_ko_index = (model.players.find(_kicker) if kicking_team == 0 else model.opponents.actors.map(func(a): return a.movement).find(_kicker))
	_ko_held = 20000
	_ko_was_fire = false
	_ko_aim = -1
	_ko_aiming = 0
	_ko_wait = 0


## One update of the kick-off: everyone else holds his cell; the kicker runs the original
## kicker routine until he strikes the ball, then play starts.
func _kick_off_tick(model: GoalSimulation) -> void:
	for pin in _pins:
		if pin[0] != _kicker:
			pin[0].fixed_position = pin[1]
			pin[0].speed_fixed = 0
	if _ko_actor == null or _kicker == null:
		state = State.PLAY
		return
	# Player 2's kick-off: say so (owner, 22 Dec: "the other team is not kicking off", with the away side left on PLAYER 2).
	_ko_wait += 1
	if kicking_team == 1 and _ko_actor.controlled and _ko_wait > KICK_OFF_MESSAGE:
		message = "PLAYER 2 TO KICK OFF: PRESS FIRE"
		message_timer = 2
	var k_fire := _fire_of(kicking_team)
	var k_dir := _dir_of(kicking_team)
	if k_fire:
		_ko_held = 0 if not _ko_was_fire else mini(_ko_held + 1, 20000)
	_ko_was_fire = k_fire
	var to_ball := Vector2i(model.ball_motion.position_fixed.x >> 16, model.ball_motion.position_fixed.y >> 16) - Vector2i(_kicker.fixed_position.x >> 16, _kicker.fixed_position.y >> 16)
	var aim := k_dir
	var fire := k_fire
	if kickoff_aim_held:
		if k_dir >= 0:
			_ko_aim = k_dir
		aim = _ko_aim
		_ko_aiming = _ko_aiming + 1 if _ko_actor.mode == "aim" else 0
		fire = fire and _ko_aiming > 0
	_ko_actor.tick_action(model.ball_motion, _kicker, model.aftertouch, model.shooting,
		aim if _ko_actor.controlled else -1, fire and _ko_actor.controlled, _ko_held,
		to_ball.length_squared(), 0, false)
	if not _ko_actor.struck:
		_ko_actor.animate(_kicker)
		return
	sounds.append_array(_ko_actor.sounds)
	if kicking_team == 0 and kickoff_pass and _ko_actor.controlled:
		_kick_off_pass(model, int(_ko_actor.selected_direction), aim)
	elif kicking_team == 1 and kickoff_pass and _ko_actor.controlled:
		_kick_off_pass_away(model, int(_ko_actor.selected_direction), aim)
	model.ball_motion.wind_fixed = wind  # $9e3c
	model.last_kick_frame = model.frame
	if kicking_team == 0:
		# The press that took the kick-off is used up: let go, it isn't a tap for a slide (owner,
		# 7 Dec: "when i kick off and press fire the player slid tackles for miles") or a shot.
		if _ko_actor.controlled:
			model.use_press()
		else:
			model.v2_slide.consume_press()
		last_toucher = [0, _ko_index + 1]
		model.player_contact_cooldowns[_ko_index] = 10
		model.contact_cooldown = 10
		model.last_touch_side = 1
		model.has_ball = false
	else:
		last_toucher = [1, _ko_index + 1]
		model.opponents.actors[_ko_index].cooldown = 10
		model.last_touch_side = 0
	_bar_taker(model, kicking_team, _ko_index + 1)
	_ko_actor = null
	_pins.clear()
	state = State.PLAY  # "KICK-OFF" keeps its time from the start of the kick-off


## kickoff_pass: the human's short kick-off as a pass to the team-mate it was meant for.
## 8 Dec (owner: "passing to the player near you at kick off is difficult"): the team-mate is
## looked for in the direction the stick was pushed (before: the tap's own direction, which the
## original's table makes nearly square, so often no one was within 45 degrees of it); with the
## stick centred, the nearest team-mate. Within KICKOFF_PASS_REACH px.
const KICKOFF_PASS_REACH := 240

func _kick_off_pass(model: GoalSimulation, selected: int, stick := -1) -> void:
	var table: Array = OriginalKickoffActor.Tables.KICKS[0]
	if int(table[selected * 3 + 2]) > 150:
		return
	var v := model.ball_motion.velocity_fixed
	var way := OriginalBallControl.direction_sector(Vector2i(v.x >> 8, v.y >> 8))
	if stick >= 0:
		way = stick
	var from := Vector2i(_kicker.fixed_position.x >> 16, _kicker.fixed_position.y >> 16)
	var best := -1
	var best_d := 1 << 30
	for i in model.players.size():
		var m: OriginalLocomotion = model.players[i]
		if m == _kicker or sent_off(0).has(i + 1):
			continue
		var d := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16) - from
		var off := absi(posmod(OriginalBallControl.direction_sector(d) - way + 4, 8) - 4)
		var dist := d.length_squared()
		if (off <= 1 or stick < 0) and dist > 16 * 16 and dist < KICKOFF_PASS_REACH * KICKOFF_PASS_REACH and dist < best_d:
			best = i
			best_d = dist
	if best < 0:
		return
	var mate: OriginalLocomotion = model.players[best]
	if OriginalBallControl.pass_to(model.ball_motion, _kicker.fixed_position, mate.fixed_position, 0, 0):
		model.passing_target = best
		model.receive_timer = 100
		model.pass_kind = "original_recipient"

		model.aftertouch.remaining = 0


## The same for player 2's kick-off (19 Dec): he can't play his own kick-off again (_bar_taker), so it has to reach
## someone: a team-mate, who waits for it as for any pass.
func _kick_off_pass_away(model: GoalSimulation, selected: int, stick := -1) -> void:
	var table: Array = OriginalKickoffActor.Tables.KICKS[0]
	if int(table[selected * 3 + 2]) > 150:
		return
	var from := Vector2i(_kicker.fixed_position.x >> 16, _kicker.fixed_position.y >> 16)
	var best: OriginalOutfieldActor = null
	for strict in [true, false]:   # the way he pushed, else the nearest
		var best_d := KICKOFF_PASS_REACH * KICKOFF_PASS_REACH
		for i in model.opponents.actors.size():
			var a: OriginalOutfieldActor = model.opponents.actors[i]
			if a.movement == _kicker or sent_off(1).has(i + 1):
				continue
			var d := Vector2i(a.movement.fixed_position.x >> 16, a.movement.fixed_position.y >> 16) - from
			var off := absi(posmod(OriginalBallControl.direction_sector(d) - stick + 4, 8) - 4)
			if (stick < 0 or off <= 1 or not strict) and d.length_squared() > 256 and d.length_squared() < best_d:
				best = a
				best_d = d.length_squared()
		if best != null:
			break
	if best != null and OriginalBallControl.pass_to(model.ball_motion, _kicker.fixed_position, best.movement.fixed_position, 0, 0):
		best.receive_countdown = 100
		model.aftertouch.remaining = 0


func _place(m: OriginalLocomotion, at: Vector2i, facing: int) -> void:
	# A sent-off player stays where _hold_sent_off keeps him (x SENT_OFF_X): set pieces and
	# kick-offs put him back on his cell otherwise (owner, 28 Nov: "seemed back on at the
	# kick-off"; a corner placed him in the box). Set pieces only start outside the foul
	# sequence, so his walk off is over by then.
	if m.fixed_position.x < (SENT_OFF_X / 2) * 65536:
		return
	m.fixed_position = at * 65536
	m.speed_fixed = 0
	m.direction = facing
	m.pose = facing   # standing that way: nobody is moved, so redrawn, while a set piece waits (18 Dec)
	_pins.append([m, m.fixed_position, facing])


## Until the ball is played, everyone but the kicker stays on their kick-off cell.
func _hold_kick_off(model: GoalSimulation) -> void:
	if model.ball.distance_to(Vector2(456, 696)) > 3.0:
		state = State.PLAY  # "KICK-OFF" keeps its time from the start of the kick-off
		_pins.clear()
		return
	for pin in _pins:
		var m: OriginalLocomotion = pin[0]
		if m != _kicker:
			m.fixed_position = pin[1]
			m.speed_fixed = 0


func _clear_boundary(model: GoalSimulation) -> void:
	_thrown = {}
	model.v2_boundary = {"status": 0, "exit_position": Vector2i.ZERO, "hit_timer": 0}
	model.v2_events.clear()


## Corner, from v1's ports of the original: the ball on the corner spot ($176c0 "settled
## return": x 4/908, y 4/1388), both teams on their corner cells (team states 1 kicking and 2
## defending, $1e8ae/$18c7e callbacks; OriginalTactics.state_target cells 144-147), then the
## taker kicks: the human aims with the original's modal routine ($1e3a8-$1e604: left/right
## aim, up/down power, up/down with fire held loft, a short press kicks), the computer with
## its automatic plan ($1cc22); the kick is the original impulse ($1e3c0) with 25 updates of
## aftertouch for the human. v2 places the players instead of walking them there. With
## corner_runup the taker then does as the original's ($1ca78-$1cbdc, OriginalCornerActor): he
## walks back to a point behind the flag (x -24/936, y -24/1416), waits 37 updates and runs at
## the ball until he is within 9 pixels; then the human aims (the modal routine) or the
## computer kicks at once with its plan. v2 keeps its own kick bookkeeping (_corner_kick).
func _start_corner(model: GoalSimulation) -> void:
	_tired_subs(model)
	state = State.CORNER
	_clear_message()
	var team: int = int(_restart.team)
	var left: bool = _restart.spot.x < 456
	var top: bool = _restart.spot.y < 696
	var spot := Vector2i(4 if left else 908, 4 if top else 1388)
	var exit_x := 0 if left else 912
	_free_taker(model)
	_free_ball(model)
	model.ball = Vector2(spot)
	model.ball_velocity = Vector2.ZERO
	model.ball_motion.height_fixed = 0
	model.ball_motion.vertical_velocity_fixed = 0
	model.ball_motion.wind_fixed = Vector2i.ZERO  # $9e32 during the set piece
	model.passing_target = -1
	model.trapped = false
	model.has_ball = false
	model.opponents.owner = -1
	_pins.clear()
	model.clear_ai_slides()
	var home_state := 1 if team == 0 else 2
	var away_state := 2 if team == 0 else 1
	var before := {}
	for m in model.players + model.opponents.actors.map(func(a): return a.movement):
		before[m] = m.fixed_position
	for i in model.players.size():
		_place(model.players[i], OriginalTactics.state_target(model.formation.roles, i + 1, 0, 1, home_state, exit_x), 0)
	for i in model.opponents.actors.size():
		model.opponents.actors[i].owner = -1
		_place(model.opponents.actors[i].movement, OriginalTactics.state_target(model.opponents.roles, i + 1, 0, 0, away_state, exit_x), 4)
	# The taker: the kicking side's player nearest the flag, just outside the corner facing in.
	var movers: Array = model.players if team == 0 else model.opponents.actors.map(func(a): return a.movement)
	var idx := _nearest(movers.map(func(m): return m.position_pixels()), Vector2(spot))
	var taker: OriginalLocomotion = movers[idx]
	var outward := Vector2(-1 if left else 1, -1 if top else 1)
	taker.fixed_position = Vector2i((Vector2(spot) + outward * 7.0) * 65536.0)
	taker.direction = (3 if left else 5) if top else (1 if left else 7)
	taker.speed_fixed = 0
	for pin in _pins:
		if pin[0] == taker:
			pin[1] = taker.fixed_position
	if team == 0:
		model.controlled_index = idx
		model.movement = taker
	_corner = {"team": team, "spot": spot, "taker": taker, "index": idx, "timer": CORNER_SETUP,
		"human": human_side(team), "held": 20000}
	if corner_runup:
		var actor := CornerActor.new()
		actor.controlled = true       # stop at the kick: v2 aims or plans it (_corner_tick)
		actor.exit_position = Vector2i(exit_x, 0 if top else 1392)
		actor.desired_direction = taker.direction
		_corner.runup = actor
		_pins = _pins.filter(func(p): return p[0] != taker)
	if corner_walk:
		# Everyone but the taker walks to his cell from where he was (_corner_tick).
		_corner.walk = {}
		for pin in _pins:
			var m: OriginalLocomotion = pin[0]
			if m == taker or not before.has(m):
				continue
			_corner.walk[m] = Vector2i(pin[1].x >> 16, pin[1].y >> 16)
			m.fixed_position = before[m]
		_pins = _pins.filter(func(p): return not (_corner.walk as Dictionary).has(p[0]))
	if _corner.human:
		_aim = ModalAim.new()
		_aim.begin(CornerKick.human_parameters(spot))
	sounds.append([3, 6])  # $176c0: whistle as the corner starts


func _corner_tick(model: GoalSimulation) -> void:
	for k: OriginalKeeperActor in [model.opposing_keeper, model.v2_keeper]:
		k.walk_home(model.ball_motion)
	for pin in _pins:
		pin[0].fixed_position = pin[1]
		pin[0].speed_fixed = 0
	var walking := 0
	for m in _corner.get("walk", {}):
		var here := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16)
		var step := _places_step(m, (_corner.walk[m] as Vector2i) - here)
		m.tick_direction(step.y, step.x)
		if Vector2(here).distance_to(Vector2(_corner.walk[m])) > CORNER_ARRIVED:
			walking += 1
	# The taker waits for them (at most CORNER_WAIT_MAX updates), then goes on as before.
	if walking > 0 and int(_corner.get("waited", 0)) < CORNER_WAIT_MAX:
		_corner.waited = int(_corner.get("waited", 0)) + 1
		return
	if _corner.has("runup"):
		var actor = _corner.runup
		if actor.mode != "modal":
			var taker: OriginalLocomotion = _corner.taker
			var d := Vector2i(taker.fixed_position.x >> 16, taker.fixed_position.y >> 16) - Vector2i(_corner.spot)
			actor.tick_action(model.ball_motion, taker, model.aftertouch, model.shooting, d.length_squared(), false)
			actor.animate(taker)
			if actor.mode != "modal":
				return
			taker.speed_fixed = 0
			_corner.timer = 0  # the run-up took the original's wait: aim or kick now
	if _corner.timer > 0:
		_corner.timer -= 1
		if _corner.timer == 0 and not _corner.human:
			_corner.timer = -CORNER_AI_WAIT
		return
	if _corner.timer < 0:
		_corner.timer += 1
		if _corner.timer < 0:
			return
	if _corner.human:
		# Fire duration for the modal accept: a short press and release takes the kick.
		var c_fire := _fire_of(int(_corner.team))
		if c_fire:
			_corner.held = 1 if int(_corner.held) >= 20000 or not _corner.get("was_fire", false) else int(_corner.held) + 1
		_aim.step(_dir_of(int(_corner.team)), c_fire, int(_corner.held))
		_corner.was_fire = c_fire
		if _aim.complete:
			_corner_kick(model, _aim.selection())
	else:
		var plan := CornerKick.automatic_plan(_corner.spot, model.shooting)
		_corner_kick(model, Vector3i(int(plan.angle), int(plan.loft), int(plan.power)))


func _corner_kick(model: GoalSimulation, selection: Vector3i) -> void:
	var impulse := SetPieceAim.impulse(selection.x, selection.y, selection.z)
	model.ball_motion.velocity_fixed = impulse.velocity
	model.ball_motion.vertical_velocity_fixed = int(impulse.vertical_velocity)
	model.ball_motion.wind_fixed = wind  # $9e3c
	var team: int = _corner.team
	last_toucher = [team, int(_corner.index) + 1]
	if team == 0:
		model.aftertouch.remaining = 25
		model.aftertouch.boost = 1.0
		model.aftertouch.shot_direction = 6 if (model.ball_motion.velocity_fixed.x >> 16) < 0 else 2
		model.aftertouch.cutoff = 0
		if not scripted:
			model.use_press()
		model.player_contact_cooldowns[_corner.index] = 10
		model.contact_cooldown = 10
		model.last_touch_side = 1
	else:
		model.opponents.actors[_corner.index].cooldown = 10
		model.last_touch_side = 0
	model.last_kick_frame = model.frame
	sounds.append([3, 28])  # $1cb48 kick sound
	model.v2_slide.referee_busy = 0
	_bar_taker(model, team, int(_corner.index) + 1)
	_pins.clear()
	_aim = null
	_corner = {}
	state = State.PLAY


## True while a human aims a corner, free kick or throw-in (the modal aim: the stick is power,
## loft and turn, not a direction on the field).
func human_aiming() -> bool:
	if state == State.CORNER and _aim != null and bool(_corner.get("human", false)):
		return true
	return state in [State.THROW_IN, State.FREE_KICK] and _set_piece.get("aim") != null


## The v2 free kick being aimed at goal (v2_free_kick.gd), or null; side: only that side's.
func free_kick_shot(side := -1):
	if state != State.FREE_KICK or _set_piece.get("shot") == null or not bool(_set_piece.get("shooting", false)) or int(_set_piece.timer) > 0:
		return null
	return _set_piece.shot if side < 0 or int(_set_piece.team) == side else null


## Who takes the set piece being taken, [side, slot] (slot -1: not chosen yet); [] in play. For the name at the top (22 Dec: it was
## your own player's while the other side took a free kick, a corner or a throw-in, as if he were the taker).
func set_piece_taker() -> Array:
	if state == State.CORNER and _corner.has("index"):
		return [int(_corner.team), int(_corner.index) + 1]
	if state in [State.THROW_IN, State.FREE_KICK, State.PENALTY, State.GOAL_KICK] and _set_piece.has("team"):
		return [int(_set_piece.team), 0 if String(_set_piece.get("kind", "")) == "goal_kick" else int(_set_piece.get("index", -2)) + 1]
	return []


## True when the taker can change between shooting and the original's aim.
func free_kick_switch() -> bool:
	return state == State.FREE_KICK and _set_piece.get("shot") != null


func _shooting_skill(model: GoalSimulation, team: int, index: int) -> int:
	var skills: Array = model.shooting_skills if team == 0 else model.opponents.sample.shooting_skills
	return clampi(int(skills[index + 1]), 0, 100) if index + 1 < skills.size() else 60


## How tired a player is for a free kick: 0 fresh, 1 at the tired floor (TIRED_FLOOR).
func _tiredness(team: int, index: int) -> float:
	return clampf((1.0 - float(condition(team, index).energy)) / (1.0 - TIRED_FLOOR), 0.0, 1.0)


func _wall_spots(model: GoalSimulation, team: int) -> Array:
	var out := []
	var movers := _side_movers(model, 1 - team)
	for i in movers.size():
		if not sent_off(1 - team).has(i + 1):
			out.append(movers[i].position_pixels())
	return out


## The human corner or throw-in aim's four preview marks (original: eight ball updates
## apart), or [].
func aim_preview(model: GoalSimulation) -> Array:
	if free_kick_shot() != null:
		return _set_piece.shot.preview(model.ball_motion, _goal_y(int(_set_piece.team)), _wall_spots(model, int(_set_piece.team)))
	if state == State.CORNER and _aim != null and int(_corner.get("timer", 1)) == 0:
		return _aim.preview(model.ball_motion)
	if state in [State.THROW_IN, State.FREE_KICK] and _set_piece.get("aim") != null:
		return _set_piece.aim.preview(model.ball_motion)
	return []


## v2 (owner, 13 Dec: "make the dotted line red if too powerful, white if too short and green if
## it's roughly on target and the correct power ... the colours should smoothly blend. If the
## player is bad at free kicks it's much harder to find the right colour, very good much
## easier"): the aim dots' colour at a human's direct free kick, or a clear colour. The aimed
## kick is flown on (no aftertouch, no wall) to the goal line: never reaching it is short;
## crossing it is measured against the crossbar (28 px up) and the posts (x 412-500,
## original_ball_boundaries.gd). Power error: how far short (px before the line) or how high
## over the bar, over a window that grows with the taker's shooting (FK_WINDOW_*): white ...
## green ... red. Wide of the posts fades the green back to white. A hint only: the kick is the
## original's. Option free_kick_aftertouch (with the stronger bend and dip). v2's figures.
const FK_FAST := 50
const FK_SLOW := 110
const FK_WINDOW_POOR := 6.0
const FK_WINDOW_GOOD := 30.0
const FK_GREEN := Color(0.35, 1.0, 0.35)
const FK_RED := Color(1.0, 0.25, 0.2)
func free_kick_hint(model: GoalSimulation) -> Color:
	if free_kick_shot() != null:
		var shot = _set_piece.shot
		return shot.colour(shot.power()) if shot.held > 0 else Color.WHITE
	if not free_kick_aftertouch or state != State.FREE_KICK or _set_piece.get("aim") == null:
		return Color(0, 0, 0, 0)
	var team := int(_set_piece.get("team", 0))
	var skill := 60
	if team == 0 and int(_set_piece.get("index", -1)) + 1 < model.shooting_skills.size():
		skill = int(model.shooting_skills[int(_set_piece.index) + 1])
	var window := lerpf(FK_WINDOW_POOR, FK_WINDOW_GOOD, clampf(skill / 100.0, 0.0, 1.0))
	var sel: Vector3i = _set_piece.aim.selection()
	var impulse := SetPieceAim.impulse(sel.x, sel.y, sel.z)
	var b := OriginalBallMotion.new()
	for key in ["position_fixed", "height_fixed", "gravity", "bounce_multiplier", "friction_shift", "wind_fixed"]:
		b.set(key, model.ball_motion.get(key))
	b.velocity_fixed = impulse.velocity
	b.vertical_velocity_fixed = int(impulse.vertical_velocity)
	var line := float(_goal_y(team))
	var towards := -1.0 if line < 696.0 else 1.0
	var error := 0.0   # < 0 short, > 0 over
	var wide := 0.0
	var crossed := false
	var took := 0
	for i in 200:
		took = i
		var before := float(b.position_fixed.y) / 65536.0
		b.tick()
		var y := float(b.position_fixed.y) / 65536.0
		if (y - line) * towards >= 0.0:
			var x := float(b.position_fixed.x) / 65536.0
			var h := float(b.height_fixed) / 65536.0
			error = maxf(0.0, h - 24.0)        # over the bar (a little under it still counts as on)
			wide = maxf(0.0, maxf(414.0 - x, x - 498.0))
			crossed = true
			break
		if absf(y - before) < 0.05 and b.height_fixed <= 0:
			error = -absf(line - y)            # stopped short
			break
	if not crossed and error == 0.0:
		error = -window * 3.0
	var v := clampf(error / window, -1.0, 1.0)
	# v2 (owner, 14 Dec: "I can only pass the ball to the keeper when it's a green line, no
	# power"): green needs pace too. On target but slow to get there fades to white: green up
	# to FK_FAST updates to the line, white by FK_SLOW (measured: a hard low shot from 25 yards
	# takes 31-50, a chip 67-217).
	if crossed and error == 0.0:
		v = -clampf(float(took - FK_FAST) / float(FK_SLOW - FK_FAST), 0.0, 1.0)
	var c := FK_GREEN.lerp(Color.WHITE, -v) if v < 0.0 else FK_GREEN.lerp(FK_RED, v)
	return c.lerp(Color.WHITE, clampf(wide / window, 0.0, 1.0)) if v <= 0.5 else c


## v2 (owner, 13 Dec: "corners' aim dots coloured as free kicks' are"): the aim dots' colour at
## a human's corner, or a clear colour. The aimed cross is flown on (no aftertouch) and measured
## where an attacker could meet it nearest a target spot (CORNER_TARGET px in front of the
## penalty spot, towards the goal): green within CORNER_ROOM px of it, fading to white when it's
## in reach only before the target (short, or off line) and to red when only past it (too long),
## over a window that grows with the taker's passing (CORNER_WINDOW_*). Tried (14 Dec, from the
## top-left corner, loft 30): green for aims 100-104 at powers about 310-450; the original's
## starting aim (107) shows pale green. A hint only: the kick is the original's. Option
## corner_aim_colours. v2's figures.
const CORNER_WINDOW_POOR := 14.0
const CORNER_WINDOW_GOOD := 40.0
const CORNER_TARGET := 32.0
const CORNER_HEAD := 28.0
const CORNER_ROOM := 16.0     # this near the target is all green
func corner_hint(model: GoalSimulation) -> Color:
	if not corner_aim_colours or state != State.CORNER or _aim == null or _corner.is_empty():
		return Color(0, 0, 0, 0)
	var team := int(_corner.team)
	var skill := 60
	var idx := int(_corner.get("index", -1)) + 1
	if team == 0 and idx > 0 and idx < model.passing_skills.size():
		skill = int(model.passing_skills[idx])
	var window := lerpf(CORNER_WINDOW_POOR, CORNER_WINDOW_GOOD, clampf(skill / 100.0, 0.0, 1.0))
	var spot := Vector2(model.ball_motion.position_fixed) / 65536.0   # the ball, at the corner
	var pen: Vector2 = PENALTY_SPOTS[0] if spot.y < 696.0 else PENALTY_SPOTS[1]
	var target := pen + Vector2(0.0, -CORNER_TARGET if spot.y < 696.0 else CORNER_TARGET)
	var sel: Vector3i = _aim.selection()
	var impulse := SetPieceAim.impulse(sel.x, sel.y, sel.z)
	var b := OriginalBallMotion.new()
	for key in ["position_fixed", "height_fixed", "gravity", "bounce_multiplier", "friction_shift", "wind_fixed"]:
		b.set(key, model.ball_motion.get(key))
	b.velocity_fixed = impulse.velocity
	b.vertical_velocity_fixed = int(impulse.vertical_velocity)
	# Where an attacker can meet it: the nearest point to the target with the ball at head height
	# or lower, until it first lands after flying over heads (a lob that then rolls in isn't a
	# cross). A ball that's never in reach counts as dropping where it first lands.
	var drop := spot
	var best := INF
	var high := false
	for i in 300:
		b.tick()
		var h := float(b.height_fixed) / 65536.0
		var at := Vector2(b.position_fixed) / 65536.0
		if h > CORNER_HEAD:
			high = true
		elif i > 0 and at.distance_to(target) < best:
			best = at.distance_to(target)
			drop = at
		if high and b.height_fixed <= 0:
			break
	# How far from the target it's in reach: before it (short, white) or past it (long, red).
	var past := spot.distance_to(drop) > spot.distance_to(target)
	var error := drop.distance_to(target) - CORNER_ROOM
	error = maxf(error, 0.0) * (1.0 if past else -1.0)
	var v := clampf(error / window, -1.0, 1.0)
	return FK_GREEN.lerp(Color.WHITE, -v) if v < 0.0 else FK_GREEN.lerp(FK_RED, v)


## The thrower's anchor while his throw animation plays (the view draws him with it), or null.
func set_piece_anchor(m: OriginalLocomotion) -> Variant:
	if state == State.GOAL and _celebration.get("movement") == m and _celebration.mode == "dance":
		return Vector2(_celebration.anchor)
	if state == State.THROW_IN and _set_piece.get("movement") == m and _set_piece.actor.animation == "throw":
		return Vector2(_set_piece.actor.anchor)
	return null


## Ball still, out of anyone's possession, calm ($9e32) while a set piece is set up.
## The ball is nobody's for a restart (22 Dec, the owner: the other side's corner went at once into the keeper's arms, and a goal
## kick left the ball "spinning on the spot" to the end of the half). A keeper can still gather the ball as it goes out; he went on
## holding it, so a corner jumped into his hands as it was kicked, and a ball he holds is frozen (gravity 0, $9bf8), so a goal kick
## didn't move, nor would it for anyone. tests/restart_probe.gd.
func _free_ball(model: GoalSimulation) -> void:
	model.ball_motion.gravity = 0x0d84
	for k: OriginalKeeperActor in [model.opposing_keeper, model.v2_keeper]:
		k.let_go()


func _dead_ball(model: GoalSimulation, at: Vector2) -> void:
	model.clear_ai_slides()
	_free_taker(model)
	_free_ball(model)
	model.ball = at
	model.ball_velocity = Vector2.ZERO
	model.ball_motion.height_fixed = 0
	model.ball_motion.vertical_velocity_fixed = 0
	model.ball_motion.wind_fixed = Vector2i.ZERO
	model.passing_target = -1
	model.trapped = false
	model.has_ball = false
	model.opponents.owner = -1
	for a in model.opponents.actors:
		a.owner = -1
	_pins.clear()


## v2 (owner, 13 Dec, a free kick: "the player wall ... they should be facing the kicker"): a
## placed player keeps the facing he was given (the wall: towards the ball) while he waits.
func _hold_pins() -> void:
	for pin in _pins:
		pin[0].fixed_position = pin[1]
		pin[0].speed_fixed = 0
		if pin.size() > 2:
			pin[0].direction = int(pin[2])


## no_double_touch: the taker has played it; no one's turn but another's. slot 0: the keeper, from a goal
## kick. Corners, goal kicks and kick-offs too since the owner's "yes" (18 Dec), a throw-in and free kick at first.
func _bar_taker(model: GoalSimulation, side: int, slot: int) -> void:
	if not no_double_touch:
		return
	model.v2_barred = [side, slot]
	if slot == 0:   # a goal kick
		(model.v2_keeper if side == 0 else model.opposing_keeper).barred = true
	_taken = {"side": side, "slot": slot, "frame": model.frame}


func _free_taker(model: GoalSimulation) -> void:
	model.v2_barred = [-1, -1]
	model.v2_keeper.barred = false
	model.opposing_keeper.barred = false
	_taken = {}
	_fk_hold = {}


## no_double_touch, each update of play: the taker is free once anyone else has touched the ball.
func _taker_rule(model: GoalSimulation) -> void:
	if not _fk_hold.is_empty():
		_hold_taker(model)
	elif not _taken.is_empty() and model.frame > int(_taken.frame) and _another_touched(model, int(_taken.side), int(_taken.slot)):
		_free_taker(model)
	elif not _taken.is_empty() and _at_takers_feet(model):
		_free_taker(model)


## v2 (owner, 21 Dec: "sometimes throw ins drop at the feet and you can't get the ball", "just happened on a goal kick
## too"): a throw or kick that drops at the taker's own feet, barred, with nobody else near, was nobody's ball. Once it
## has lain loose and nearly still within AT_FEET px of him for AT_FEET_TICKS updates, he may play it again.
const AT_FEET := 24
const AT_FEET_TICKS := 40
func _at_takers_feet(model: GoalSimulation) -> bool:
	var side := int(_taken.side)
	var slot := int(_taken.slot)
	var at: Vector2i
	if slot == 0:
		var k = model.v2_keeper if side == 0 else model.opposing_keeper
		at = Vector2i(k.movement.fixed_position.x >> 16, k.movement.fixed_position.y >> 16)
	elif side == 0:
		at = Vector2i((model.players[slot - 1] as OriginalLocomotion).position_pixels())
	else:
		var mv = model.opponents.actors[slot - 1].movement
		at = Vector2i(mv.fixed_position.x >> 16, mv.fixed_position.y >> 16)
	var b := model.ball_motion
	var ball := Vector2i(b.position_fixed.x >> 16, b.position_fixed.y >> 16)
	var still: bool = (b.height_fixed >> 16) <= 4 and Vector2(b.velocity_fixed).length() < 65536.0 * 0.6
	if still and (ball - at).length_squared() <= AT_FEET * AT_FEET:
		_taken.feet = int(_taken.get("feet", 0)) + 1
	else:
		_taken.feet = 0
	return int(_taken.feet) >= AT_FEET_TICKS


## Someone other than that player touched the ball this update (a pass on its way to a team-mate is no
## touch, though the computer's side already calls him the ball's owner).
func _another_touched(model: GoalSimulation, side: int, slot: int) -> bool:
	if model.last_touch_side != (1 if side == 0 else 0) or model.v2_keeper.holds_ball() or model.opposing_keeper.holds_ball():
		return true
	for e in model.keeper_events + model.v2_home_keeper_events:
		if e in ["contact", "clearance", "caught"]:
			return true
	if side == 0 and model.home_cpu == null:
		if (model.has_ball or model.trapped) and model.controlled_index + 1 != slot:
			return true
		var sliding: bool = _slid_on_ball(model)
		return sliding and model.players.find(model.v2_slide.movement) + 1 != slot
	for e in (model.home_events if side == 0 else model.opponent_events):
		if e.kind in ["contact", "acquired", "kick", "pass", "header"] and int(e.get("player", 0)) != slot:
			return true
	return false


## no_double_touch: your taker with a free kick at his feet (_do_restart) stays at the ball, turning as
## the stick says, until he shoots, passes or lobs it; he can't dribble away with it.
func _hold_taker(model: GoalSimulation) -> void:
	var idx := int(_fk_hold.slot) - 1
	if model.last_kick_frame >= int(_fk_hold.frame) and model.last_touch_side == 1:
		_fk_hold = {}
		_bar_taker(model, 0, idx + 1)
		return
	var m: OriginalLocomotion = model.players[idx]
	if model.last_touch_side != 1 or model.controlled_index != idx or model.player_actors[idx].interruption.mode != "normal":
		_fk_hold = {}   # someone got to it first
		return
	var spot: Vector2 = _fk_hold.spot
	model.ball = spot
	model.ball_velocity = Vector2.ZERO
	model.ball_motion.height_fixed = 0
	model.ball_motion.vertical_velocity_fixed = 0
	m.fixed_position = Vector2i((spot - m.facing_vector().normalized() * 8.0) * 65536.0)
	m.speed_fixed = 0
	m.phase = 0
	m.pose = m.direction
	model.player = m.position_pixels()
	model.facing = m.facing_vector()
	model.pose = m.pose
	model.has_ball = true


## Back to play after a goal kick or throw-in: wind back on the ball ($9e3c), referee free.
func _end_set_piece(model: GoalSimulation, team: int) -> void:
	if _set_piece.has("index"):
		last_toucher = [team, int(_set_piece.index) + 1]
	elif _set_piece.get("kind", "") == "goal_kick":
		last_toucher = [team, 0]
	model.ball_motion.wind_fixed = wind
	model.v2_slide.referee_busy = 0
	model.last_touch_side = 1 if team == 0 else 0
	model.last_kick_frame = model.frame
	model.v2_dead_ball = model.frame
	if team == 0 and not scripted:
		model.use_press()
	if _set_piece.get("kind", "") in ["throw_in", "free_kick"]:
		_bar_taker(model, team, int(_set_piece.index) + 1)
	elif _set_piece.get("kind", "") == "goal_kick":
		_bar_taker(model, team, 0)
	_pins.clear()
	_set_piece = {}
	_aim = null
	state = State.PLAY


## Goal kick, from v1's ports: the match root $183b6 puts the kicking side on team state 3 and
## the other on 4 (OriginalTactics.state_target cells 148/149); the keeper's routine $1a1b0
## (OriginalGoalKickActor) walks to the six-yard line, places the ball at x 348/564, y 66/1326,
## waits 50 updates, runs up and clears with the original kernel; the human keeper's kick gets
## 25 updates of aftertouch. The other players are placed on their cells, not walked.
func _start_goal_kick(model: GoalSimulation) -> void:
	_tired_subs(model)
	state = State.GOAL_KICK
	_clear_message()
	var team := int(_restart.team)
	var exit: Vector2i = _restart.get("exit", Vector2i(_restart.spot))
	var exit_x := -1 if exit.x < 456 else 913
	_dead_ball(model, Vector2(clampi(exit.x, 0, 912), -1 if team == 1 else 1393))
	var home_state := 3 if team == 0 else 4
	var away_state := 4 if team == 0 else 3
	for i in model.players.size():
		_place(model.players[i], OriginalTactics.state_target(model.formation.roles, i + 1, 0, 1, home_state, exit_x), 0)
	for i in model.opponents.actors.size():
		_place(model.opponents.actors[i].movement, OriginalTactics.state_target(model.opponents.roles, i + 1, 0, 0, away_state, exit_x), 4)
	var keeper: OriginalKeeperActor = model.v2_keeper if team == 0 else model.opposing_keeper
	keeper.mode = "normal_entry"
	keeper.save_caught = false
	keeper.distribution_active = false
	var actor := GoalKickActor.new()
	actor.side = 1 if team == 0 else 0
	actor.controlled = team == 0 and not scripted
	actor.exit_x = exit_x
	actor.desired_direction = keeper.movement.direction
	_set_piece = {"kind": "goal_kick", "team": team, "keeper": keeper, "actor": actor, "ticks": 0}


func _goal_kick_tick(model: GoalSimulation) -> void:
	_hold_pins()
	var keeper: OriginalKeeperActor = _set_piece.keeper
	var actor = _set_piece.actor
	var m: OriginalKeeperLocomotion = keeper.movement
	var d := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16) - Vector2i(model.ball_motion.position_fixed.x >> 16, model.ball_motion.position_fixed.y >> 16)
	actor.tick_action(model.ball_motion, m, model.aftertouch, model.shooting, d.length_squared(), false)
	actor.animate(m)
	keeper.pose = m.pose
	keeper.anchor = Vector2i(8, 17)
	sounds.append_array(actor.sounds)
	_set_piece.ticks += 1
	if actor.struck:
		keeper.mode = "normal_entry"
		keeper.cooldown = actor.cooldown
		keeper.desired_direction = actor.desired_direction
		keeper.requested_speed = 0
		_end_set_piece(model, int(_set_piece.team))
	elif int(_set_piece.ticks) > SET_PIECE_LIMIT:
		_set_piece = {}
		_do_restart(model)


## Throw-in, from v1's ports: the touchline root $1c876 (whistle; team states 50/51), the
## thrower $1c3f6 (OriginalThrower) on the line facing the pitch; after 5 + 75 updates the human
## aims with the original modal routine (left/right aim, up/down power, up/down with fire held
## loft, a short press throws), the computer after 5 + 50 picks a free team-mate
## ($1c838 throw_choice) and throws to him; the $1245e throw animation carries the ball in his
## hands until release. Players near the ball take the supporting positions of $1c696/$1c766
## (60 px out for the throwing side, 132 px for the other), the rest their formation cells;
## v2 places them instead of walking them. Assumptions: the thrower is the throwing side's
## player nearest the ball (the original's selected role isn't traced), and the attacking
## support test uses the player's own x distance where the original reuses the scheduler's.
func _start_throw_in(model: GoalSimulation) -> void:
	_tired_subs(model)
	_rough_setup(model)
	state = State.THROW_IN
	_clear_message()
	var team := int(_restart.team)
	var left: bool = _restart.spot.x < 456
	var exit_y := clampi(int(_restart.get("exit", Vector2i(_restart.spot)).y), 0, 1391)
	var exit := Vector2i(-1 if left else 912, exit_y)
	_dead_ball(model, Vector2(0 if left else 912, exit_y))
	var sector := OriginalTactics.ball_sector(Vector2i(clampi(exit.x, 0, 911), exit_y) * 65536)
	var sides := [
		{"movers": model.players, "roles": model.formation.roles, "side": 1},
		{"movers": model.opponents.actors.map(func(a): return a.movement), "roles": model.opponents.roles, "side": 0}]
	var thrower_index := -1
	for t in 2:
		var movers: Array = sides[t].movers
		var nearest := _nearest(movers.map(func(m): return m.position_pixels()), Vector2(exit))
		if t == team:
			thrower_index = nearest
			nearest = -1
			var best := INF
			for i in movers.size():
				var dist: float = movers[i].position_pixels().distance_to(Vector2(exit))
				if i != thrower_index and dist < best:
					best = dist
					nearest = i
		var attacking := t == team
		for i in movers.size():
			if t == team and i == thrower_index:
				continue
			var m: OriginalLocomotion = movers[i]
			var target := OriginalTactics.target(sides[t].roles, i + 1, sector, int(sides[t].side))
			var here := Vector2i(m.position_pixels())
			var support := i == nearest or (((here.x - exit.x) * (here.x - exit.x) < 3600) if attacking else (target - exit).length_squared() < 17424)
			if support:
				target = ThrowSupport.radius_point(exit, target, 60 if attacking else 132)
				target = Vector2i(clampi(target.x, 60, 852), clampi(target.y, 60, 1332))
			_place(m, target, int(Formation.word_bearing(target, exit).direction))
	var thrower: OriginalLocomotion = sides[team].movers[thrower_index]
	thrower.fixed_position = Vector2i(-8 if left else 920, clampi(exit_y, 32, 1360)) * 65536
	thrower.direction = 2 if left else 6
	thrower.speed_fixed = 0
	thrower.phase = 0
	var actor := Thrower.new()
	actor.exit_position = exit
	actor.controlled = human_side(team)
	actor.desired_direction = thrower.direction
	if team == 0:
		model.controlled_index = thrower_index
		model.movement = thrower
	_set_piece = {"kind": "throw_in", "team": team, "actor": actor, "movement": thrower, "index": thrower_index,
		"exit": exit, "ball_direction": thrower.direction, "ticks": 0, "aim": null, "held": 20000, "was_fire": false}
	sounds.append([3, 6])  # $1c876: whistle


func _throw_in_tick(model: GoalSimulation) -> void:
	_hold_pins()
	var actor = _set_piece.actor
	var m: OriginalLocomotion = _set_piece.movement
	var team: int = _set_piece.team
	_set_piece.ticks += 1
	if actor.mode == "modal":
		# The original modal loop: the match stands still while the human aims.
		if _set_piece.aim == null:
			_set_piece.aim = ModalAim.new()
			_set_piece.aim.begin(actor.modal_parameters)
		var t_fire := _fire_of(team)
		if t_fire:
			_set_piece.held = 1 if int(_set_piece.held) >= 20000 or not _set_piece.was_fire else int(_set_piece.held) + 1
		_set_piece.was_fire = t_fire
		_set_piece.aim.step(_dir_of(team), t_fire, int(_set_piece.held))
		if not _set_piece.aim.complete:
			return
		var selection: Vector3i = _set_piece.aim.selection()
		var impulse := SetPieceAim.impulse(selection.x, selection.y, selection.z)
		_set_piece.ball_direction = int(Pursuit.ball_metrics(impulse.velocity).direction)
		_set_piece.aim = null
		actor.tick_action(model.ball_motion, m, int(_set_piece.ball_direction), false, selection)
	else:
		var context := {} if actor.controlled else _throw_context(model, team, int(_set_piece.index))
		actor.tick_action(model.ball_motion, m, int(_set_piece.ball_direction), false, null, context)
		sounds.append_array(actor.sounds)
		for request in actor.receiver_requests:
			var role := int(request.index)
			if role <= 0:
				continue
			if team == 0:
				model.passing_target = role - 1
				model.receive_timer = int(request.receive_timer)
				model.player_contact_cooldowns[role - 1] = int(request.cooldown)
				model.pass_kind = "throw_in"
			else:
				model.opponents.owner = role
				model.opponents.actors[role - 1].receive_countdown = int(request.receive_timer)
				model.opponents.actors[role - 1].cooldown = int(request.cooldown)
	if actor.mode != "modal":
		actor.animate(model.ball_motion, m)
	if actor.mode in ["contact_wait", "normal_start"]:
		var index: int = _set_piece.index
		var exit: Vector2i = _set_piece.exit
		if team == 0:
			model.player_contact_cooldowns[index] = 10
			if model.controlled_index == index:
				model.contact_cooldown = 10
		else:
			model.opponents.actors[index].cooldown = maxi(int(actor.cooldown), 10)
		m.phase = 0
		_end_set_piece(model, team)
		# Released: status 1 until the ball comes back in over the line, as $1c3f6 sets it.
		model.v2_boundary = {"status": 1, "exit_position": exit, "hit_timer": 0}
		model.v2_events.clear()
		_thrown = {"team": team, "exit": exit, "ticks": 0} if throw_retake else {}
	elif int(_set_piece.ticks) > SET_PIECE_LIMIT:
		m.fixed_position = Vector2i(m.position_pixels().clamp(Vector2(6, 6), Vector2(906, 1386))) * 65536
		_set_piece = {}
		_do_restart(model)


## The computer thrower's view of both teams ($1c838 inputs), by role (0 = keeper).
func _throw_context(model: GoalSimulation, team: int, thrower_index: int) -> Dictionary:
	var ball := Vector2i(model.ball_motion.position_fixed.x >> 16, model.ball_motion.position_fixed.y >> 16)
	var home: Array = [model.v2_keeper.movement] + model.players
	var away: Array = [model.opposing_keeper.movement]
	for a in model.opponents.actors:
		away.append(a.movement)
	var own: Array = home if team == 0 else away
	var other: Array = away if team == 0 else home
	return {"self_index": thrower_index + 1, "goal_y": 0 if team == 0 else 1391,
		"teammates": _throw_rows(own, ball), "opponents": _throw_rows(other, ball)}


static func _throw_rows(list: Array, ball: Vector2i) -> Array:
	var out := []
	for role in list.size():
		var mv: OriginalLocomotion = list[role]
		var at := Vector2i(mv.fixed_position.x >> 16, mv.fixed_position.y >> 16)
		out.append({"active": true, "action_state": 0, "role": role, "distance_squared": (at - ball).length_squared(),
			"position_fixed": mv.fixed_position, "position": at, "speed_fixed": mv.speed_fixed, "direction": mv.direction})
	return out


## The kicking side's v1 pitch side (0 attacks the bottom goal) and the goal it attacks.
static func _pitch_side(team: int) -> int:
	return 1 if team == 0 else 0


static func _goal_y(team: int) -> int:
	return 0 if team == 0 else 1391


func _side_movers(model: GoalSimulation, team: int) -> Array:
	return model.players if team == 0 else model.opponents.actors.map(func(a): return a.movement)


func _side_roles(model: GoalSimulation, team: int) -> Array:
	return model.formation.roles if team == 0 else model.opponents.roles


## The kicking side's nearest player to the ball, not sent off (v2: the original's kicker
## role A5 value isn't traced).
func _taker(model: GoalSimulation, team: int, spot: Vector2) -> int:
	var movers := _side_movers(model, team)
	var best := -1
	for i in movers.size():
		if sent_off(team).has(i + 1):
			continue
		if best < 0 or movers[i].position_pixels().distance_to(spot) < movers[best].position_pixels().distance_to(spot):
			best = i
	return maxi(best, 0)


## Free kick, from v1's ports of $1d404 (OriginalFreeKickEvent) and its taker routines. Within
## 420 px of the goal ($1d3ce) it is direct: attackers on team state 9, defenders on 10, and a
## wall ($1d2e8): 5 players 144 px out for a human defending side, 4-6 players 120-167 px out
## for the computer. A human defending side then sets the wall with the stick ($1d61e, v1's
## OriginalSetPieces.wall_input; timer 300 from v1's $1d404 port): left/right takes a player
## out or puts one in (0-7, on a new push only), up/down moves it (depth from the ball 120-204,
## repeating while held); no fire shortcut. v2: the wall moves the way the stick is pushed, in
## pitch terms whichever end the human defends; the original adds depth on N as read from the
## joystick (unverified how that looked on screen). The taker stands at the ball; after
## 5 + 50 updates the human aims with the modal routine (parameters $1cffc) and shoots with 25
## updates of aftertouch ($1d104); the computer waits 25 and passes to a free team-mate
## ($1cf86). Further out it is indirect: the human taker has the ball at his feet (v2's simple
## restart; the original's $1ce3a body for a human isn't traced) and the computer waits 25 and
## passes. Players are placed, not walked.
func _start_free_kick(model: GoalSimulation) -> void:
	var team := int(_restart.team)
	var foul := Vector2i(_restart.spot)
	var side := _pitch_side(team)
	var goal_y := _goal_y(team)
	var direct := SetPieces.direct_free_kick(foul, goal_y)
	var human := human_side(team) and (direct or team == 0)   # player 2's indirect free kicks: the computer's pass
	if not direct and human and not free_kick_distance:
		_do_restart(model)
		return
	_tired_subs(model)
	state = State.FREE_KICK
	_clear_message()
	_dead_ball(model, Vector2(foul))
	if not direct and human:
		# free_kick_distance: the taker waits at the ball, the other side 10 yards back.
		_push_back(model, 1 - team, Vector2(foul), [])
		var waiting: OriginalLocomotion = _side_movers(model, team)[_taker(model, team, Vector2(foul))]
		_on_his_feet(model, waiting)
		var back := (Vector2(456, 696) - Vector2(foul)).normalized() * 10.0
		_place(waiting, Vector2i((Vector2(foul) - back).round()), posmod(roundi(atan2(back.x, -back.y) / (PI / 4.0)), 8))
		_set_piece = {"kind": "free_kick_wait", "team": team, "timer": FK_PAUSE, "wall": {}, "aim": null}
		sounds.append([3, 6])
		return
	var idx := _taker(model, team, Vector2(foul))
	var aimed := free_kick_target and direct and human
	var computer_shot := false
	if free_kick_target and direct and FreeKick.suits(Vector2(foul), goal_y):
		var best := idx
		for i in _side_movers(model, team).size():   # the best shooter (the nearest, among equals)
			if not sent_off(team).has(i + 1) and _shooting_skill(model, team, i) > _shooting_skill(model, team, best):
				best = i
		computer_shot = not human and FreeKick.computer_shoots(Vector2(foul), goal_y, _shooting_skill(model, team, best), model.shooting)
		if aimed or computer_shot:
			idx = best
	var wall_input := {}
	if direct:
		var sector := OriginalTactics.ball_sector(foul * 65536)
		for t in 2:
			var movers := _side_movers(model, t)
			for i in movers.size():
				if sent_off(t).has(i + 1) or (t == team and i == idx):
					continue
				var target := OriginalTactics.state_target(_side_roles(model, t), i + 1, sector, _pitch_side(t),
					9 if t == team else 10, foul.x, -1, t != team)
				_place(movers[i], target, int(Formation.word_bearing(target, foul).direction))
		var defenders := 1 - team
		var wall_rows := []
		for role in range(1, 11):
			wall_rows.append({"role": role, "active": not sent_off(defenders).has(role), "stack_high_word": 1})
		var params := SetPieces.wall_parameters(defenders == 0 and not scripted, model.shooting)
		var wall := SetPieces.wall(foul, goal_y, wall_depth(int(params.depth)), int(params.count), wall_rows)
		var movers := _side_movers(model, defenders)
		var in_wall := []
		for row in wall.targets:
			var m: OriginalLocomotion = movers[int(row.index)]
			_place(m, row.target, int(Formation.word_bearing(row.target, foul).direction))
			in_wall.append(int(row.index))
		if free_kick_distance:
			_push_back(model, defenders, Vector2(foul), in_wall)
		if defenders == 0 and not scripted:
			# Where each defender stands when not in the wall (team state 10), for rebuilds.
			var home_cells := []
			for i in movers.size():
				if not sent_off(0).has(i + 1):
					home_cells.append([i, OriginalTactics.state_target(_side_roles(model, 0), i + 1, sector, _pitch_side(0), 10, foul.x, -1, true)])
			wall_input = params.merged({"timer": 300, "last_direction": -1, "finished": false})
			wall_input["rows"] = wall_rows
			wall_input["cells"] = home_cells
			wall_input["foul"] = foul
			wall_input["goal_y"] = goal_y
	var taker: OriginalLocomotion = _side_movers(model, team)[idx]
	_on_his_feet(model, taker)
	var behind := (Vector2(foul) - Vector2(456, goal_y)).normalized() * 8.0
	if aimed or computer_shot:   # v2: to one side of the ball, which is drawn over the players, not on his back
		behind = behind * 1.25 + Vector2(-behind.y, behind.x) * 1.25
	taker.fixed_position = Vector2i((Vector2(foul) + behind) * 65536.0)
	taker.direction = 0 if side == 1 else 4
	taker.speed_fixed = 0
	# Drawn facing the ball and the goal behind it (owner, 18 Dec: "player not facing the ball").
	taker.pose = posmod(roundi(atan2(-behind.x, behind.y) / (PI / 4.0)), 8)
	for pin in _pins:
		if pin[0] == taker:
			_pins.erase(pin)
			break
	if team == 0:
		model.controlled_index = idx
		model.movement = taker
	if direct and (free_kick_target or free_kick_distance):
		_keeper_home(model, 1 - team)
	if free_kick_distance and not direct:
		_push_back(model, 1 - team, Vector2(foul), [])
	_set_piece = {"kind": "free_kick", "team": team, "index": idx, "movement": taker, "direct": direct,
		"human": human, "timer": 55, "aim": null, "held": 20000, "was_fire": false, "ticks": 0,
		"ai_wait": FreeKickAIWait.new(), "ai_shot": FreeKickAIShot.new(), "wall": wall_input}
	if computer_shot:
		_set_piece.computer_shot = FreeKick.new()
		_set_piece.computer_shot.skill = _shooting_skill(model, team, idx)
		_set_piece.computer_shot.tired = _tiredness(team, idx)
		_set_piece.computer_shot.keeper = (model.opposing_keeper if team == 0 else model.v2_keeper).skill
	if aimed:
		_set_piece.shot = FreeKick.new()
		_set_piece.shot.skill = _shooting_skill(model, team, idx)
		_set_piece.shot.tired = _tiredness(team, idx)
		_set_piece.shot.keeper = (model.opposing_keeper if team == 0 else model.v2_keeper).skill
		_set_piece.shot.seed = hash([model.frame, foul.x, foul.y])
		_set_piece.shooting = FreeKick.suits(Vector2(foul), goal_y)
	sounds.append([3, 6])


## v2 (owner, 18 Dec: "why is the keeper not in the goal?"): at a free kick at goal the keeper is on
## his line, as at a penalty, not where the foul caught him.
func _keeper_home(model: GoalSimulation, side: int) -> void:
	var k: OriginalKeeperActor = model.v2_keeper if side == 0 else model.opposing_keeper
	var top := _goal_y(1 - side) < 696
	k.mode = "normal_entry"
	k.save_caught = false
	_place(k.movement, Vector2i(456, 6 if top else 1386), 4 if top else 0)
	k.pose = 560 + k.movement.direction
	k.movement.pose = k.pose


## free_kick_distance: the players of `side` nearer the ball than TEN_YARDS (except those in
## `skip`, the wall) move straight out to TEN_YARDS, kept on the pitch, and are held there.
func _push_back(model: GoalSimulation, side: int, ball: Vector2, skip: Array) -> void:
	var movers := _side_movers(model, side)
	for i in movers.size():
		if i in skip or sent_off(side).has(i + 1):
			continue
		var m: OriginalLocomotion = movers[i]
		var off: Vector2 = m.position_pixels() - ball
		if off.length() >= TEN_YARDS:
			continue
		var away := off.normalized() if off.length() > 0.5 else (Vector2(456, 696) - ball).normalized()
		var to := (ball + away * TEN_YARDS).clamp(Vector2(6, 6), Vector2(906, 1386))
		var facing := posmod(roundi(atan2(-away.x, away.y) / (PI / 4.0)), 8)
		_place(m, Vector2i(to.round()), facing)


## free_kick_distance, after the human's indirect free kick: the other side kept TEN_YARDS from
## the ball until it is played.
func _guard_free_kick(model: GoalSimulation) -> void:
	_fk_guard.ticks = int(_fk_guard.ticks) + 1
	var spot: Vector2 = _fk_guard.spot
	if model.ball.distance_to(spot) > 3.0 or int(_fk_guard.ticks) > FK_GUARD:
		_fk_guard = {}
		return
	var side := 1 - int(_fk_guard.team)
	var movers := _side_movers(model, side)
	for i in movers.size():
		var m: OriginalLocomotion = movers[i]
		var off: Vector2 = m.position_pixels() - spot
		if off.length() < TEN_YARDS and not sent_off(side).has(i + 1):
			var away := off.normalized() if off.length() > 0.5 else (Vector2(456, 696) - spot).normalized()
			m.fixed_position = Vector2i(((spot + away * TEN_YARDS).clamp(Vector2(6, 6), Vector2(906, 1386)) * 65536.0).round())
			m.speed_fixed = 0


## $1d61e: one update of the human's wall setting; the wall is rebuilt when it changes.
func _wall_input_tick(model: GoalSimulation, sp: Dictionary) -> void:
	var w: Dictionary = sp.wall
	# The original adds depth (from the ball towards the goal) on N. The human defends the
	# bottom goal, so v2 swaps N and S: the wall goes the way the stick is pushed.
	var d := input_direction
	if d == 0 or d == 4:
		d = (d + 4) & 7
	var next := SetPieces.wall_input(w, d, true)
	for k in next:
		w[k] = next[k]
	if w.rebuild:
		var movers := _side_movers(model, 0)
		var moved := {}
		for cell in w.cells:
			moved[movers[int(cell[0])]] = true
		_pins = _pins.filter(func(pin): return not moved.has(pin[0]))
		for cell in w.cells:
			_place(movers[int(cell[0])], cell[1], int(Formation.word_bearing(cell[1], w.foul).direction))
		var wall := SetPieces.wall(w.foul, int(w.goal_y), wall_depth(int(w.depth)), int(w.count), w.rows)
		for row in wall.targets:
			var m: OriginalLocomotion = movers[int(row.index)]
			_pins = _pins.filter(func(pin): return pin[0] != m)
			_place(m, row.target, int(Formation.word_bearing(row.target, w.foul).direction))
	if w.finished:
		sp.timer = maxi(int(sp.timer), 5)   # $1d61e ends with a 5-update wait (v1: _wait(5, ...))


## v2 option (owner, 5 Dec: "the player walls on free kicks didn't seem right"): the original
## stands the wall `depth` pixels from the ball, 144 for the human's (120-204 as he sets it) and
## 120-168 for the computer's: about 14 yards (11-16) by the goal's 84 pixels for 8 yards. With
## Settings match/wall_distance "ten_yards" the distance is scaled by 105/144, so the human's
## starting wall is 10 yards away (the computer's 8-11); the original's numbers still drive the
## setting and the random pick. Unverified against the original's footage which is right; the
## traced placement is kept for "original" (default).
static func wall_depth(depth: int) -> int:
	if str(Settings.get_value("match", "wall_distance")) == "ten_yards" or "--wall-ten-yards" in OS.get_cmdline_user_args():
		return roundi(depth * 105.0 / 144.0)
	return depth


## The human's wall while he sets it: [players in it, updates left], or [] at other times.
func wall_setting() -> Array:
	if state != State.FREE_KICK or _set_piece.is_empty() or (_set_piece.wall as Dictionary).is_empty() or _set_piece.wall.finished:
		return []
	return [int(_set_piece.wall.count), int(_set_piece.wall.timer)]


## The v2 free kick struck (v2_free_kick.gd), with the stick's curl and the kick's own dip to follow.
## computer: FreeKick.computer()'s bar and curl, or {} for a human's.
func _strike_free_kick(model: GoalSimulation, shot, team: int, computer := {}) -> void:
	var p: int = computer.get("power", shot.power())
	model.v2_dead_ball = model.frame
	var k: Dictionary = shot.kick(model.ball_motion, _goal_y(team), _wall_spots(model, team), p, model.shooting,
		float((model.opposing_keeper if team == 0 else model.v2_keeper).movement.position_pixels().x))
	DirectShot.finish(model.ball_motion, model.aftertouch, k.velocity, int(k.vertical))
	model.v2_lob_flight = false
	model.automatic_aftertouch = not computer.is_empty()   # the computer's own curl, not the player's stick
	model.automatic_aftertouch_direction = int(computer.get("curl", -1))
	model.aftertouch.boost = shot.curl()
	model.aftertouch.curl_only = true
	model.v2_player2_touch = team == 1 and computer.is_empty()
	model.aftertouch.remaining = FK_TOUCH
	model.aftertouch.dip = int(k.dip)
	model.aftertouch.dip_ticks = int(k.ticks)
	if model.v2_reach_override == 0:
		model.v2_reach_override = shot.keeper_reach(p)
		_fk_screened = FK_SCREENED
	if team == 0:
		model.player_contact_cooldowns[int(_set_piece.index)] = 10
		model.contact_cooldown = 10
	else:
		model.opponents.actors[int(_set_piece.index)].cooldown = 10
	sounds.append([3, 28])
	_end_set_piece(model, team)


func _free_kick_tick(model: GoalSimulation) -> void:
	_hold_pins()
	var sp := _set_piece
	if sp.get("kind", "") == "free_kick_wait":
		sp.timer -= 1
		if int(sp.timer) <= 0:
			var fk_team: int = sp.team
			_set_piece = {}
			_pins.clear()
			_do_restart(model)
			_fk_guard = {"spot": Vector2(_restart.spot), "team": fk_team, "ticks": 0}
			if fk_team == 0:
				model.use_press()
		return
	var m: OriginalLocomotion = sp.movement
	var team: int = sp.team
	sp.ticks += 1
	if not (sp.wall as Dictionary).is_empty() and not sp.wall.finished:
		_wall_input_tick(model, sp)
		return
	if int(sp.timer) > 0:
		sp.timer -= 1
		return
	if sp.human:
		if sp.get("shot") != null and input_lob[team]:
			sp.shooting = not sp.shooting
			sp.aim = null
			sp.held = 20000
			sp.was_fire = true
			sp.shot.held = 0
			return
		if sp.get("shot") != null and sp.shooting:
			sp.shot.step(_dir_of(team), _fire_of(team))
			if sp.shot.done:
				_strike_free_kick(model, sp.shot, team)
			return
		if sp.aim == null:
			sp.aim = ModalAim.new()
			sp.aim.begin(DirectShot.aim_parameters(_pitch_side(team)))
		var f_fire := _fire_of(team)
		if f_fire and not sp.was_fire:
			sp.loft_at_press = int(sp.aim.state.elevation)
		if f_fire:
			sp.held = 1 if int(sp.held) >= 20000 or not sp.was_fire else int(sp.held) + 1
		sp.was_fire = f_fire
		sp.aim.step(_dir_of(team), f_fire, int(sp.held))
		if not sp.aim.complete:
			return
		var selection: Vector3i = sp.aim.selection()
		# v2, with free_kick_aftertouch (owner, 14 Dec: "hit fire and straight after hit up, it
		# does not dip, it goes even higher"): the stick pushed up for the dip while fire is still
		# down on the shooting tap raised the loft (fire held + up is loft, the original's aim). A
		# tap that shoots keeps the loft it started with.
		if free_kick_aftertouch and sp.has("loft_at_press"):
			selection.y = int(sp.loft_at_press)
		var impulse := SetPieceAim.impulse(selection.x, selection.y, selection.z)
		DirectShot.finish(model.ball_motion, model.aftertouch, impulse.velocity, int(impulse.vertical_velocity))
		# Not a lob (owner, 14 Dec: "every shot is going high, what ever I do"): the flag was left
		# from the human's last kick, so after a lobbed pass the stick forward couldn't dip it.
		model.v2_lob_flight = false
		if free_kick_aftertouch:
			model.aftertouch.boost = FK_BOOST
			model.aftertouch.remaining = FK_TOUCH
			if model.v2_reach_override == 0:
				model.v2_reach_override = FK_REACH   # the wall hides it from the keeper
				_fk_screened = FK_SCREENED
		model.player_contact_cooldowns[int(sp.index)] = 10
		model.contact_cooldown = 10
		sounds.append([3, 28])
		_end_set_piece(model, team)
		return
	# Computer taker: $1ce3a wait (25), then the $1cf86 pass to a free team-mate.
	if not sp.ai_wait.step(model.ball_motion, m):
		sp.ai_wait.animate(m)
		return
	if sp.get("computer_shot") != null:
		var keeper = model.opposing_keeper if team == 0 else model.v2_keeper
		var choice: Dictionary = sp.computer_shot.computer(model.ball_motion, _goal_y(team), _wall_spots(model, team), keeper.movement.position_pixels().x, model.shooting)
		_strike_free_kick(model, sp.computer_shot, team, choice)
		return
	var context := _throw_context(model, team, int(sp.index))
	if no_double_touch and sp.ai_shot.mode == "retry":
		sp.no_one = int(sp.get("no_one", 0)) + 1
		if int(sp.no_one) > NO_ONE_FREE:
			_pass_anyway(sp.ai_shot, context.teammates, m, int(sp.index) + 1)
	var passed: bool = sp.ai_shot.step(model.ball_motion, m, context.teammates, context.opponents, _goal_y(team), int(sp.index) + 1)
	sp.ai_shot.animate(m)
	if passed:
		var role: int = sp.ai_shot.owner_index
		if role > 0:
			if team == 0:
				model.passing_target = role - 1
				model.receive_timer = 100
				model.pass_kind = "free_kick"
			else:
				model.opponents.owner = role
				model.opponents.actors[role - 1].receive_countdown = 100
		if team == 0:
			model.player_contact_cooldowns[int(sp.index)] = 10
		else:
			model.opponents.actors[int(sp.index)].cooldown = 10
		sounds.append([3, 28])
		_end_set_piece(model, team)
	elif int(sp.ticks) > SET_PIECE_LIMIT:
		_set_piece = {}
		_do_restart(model)


## no_double_touch: the computer's taker looks for a free man every 25 updates, but v2 holds everyone in
## place meanwhile, so with all of them marked he stood there for SET_PIECE_LIMIT (30 s) and then ran on
## with the ball himself (found by taker_probe.gd, 18 Dec). After NO_ONE_FREE updates he passes to the
## nearest team-mate 50 px off or more. v2's.
const NO_ONE_FREE := 75
func _pass_anyway(shot, mates: Array, m: OriginalLocomotion, me: int) -> void:
	var here := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16)
	var best := 0x7fffffff
	for role in range(1, mates.size()):
		var d: int = (Vector2i(mates[role].position) - here).length_squared()
		if role != me and d >= 2500 and d < best and int(mates[role].position.x) > -1000:
			best = d
			shot.selected_index = role
	if best < 0x7fffffff:
		shot.desired_direction = Formation.word_bearing(here, Vector2i(mates[shot.selected_index].position)).direction
		shot.mode = "turn"


## Penalty, from v1's ports: $1ddf2 puts the ball on the spot (height 12) and both teams on
## state 56; the taker ($1d7fa, OriginalPenaltyActor) stands behind the ball and after 25
## updates runs up: the human presses and releases fire (the hold sets the height, 5-25) and
## steers with the stick; the computer picks its own height and side ($1d95c). The strike is
## $1d950 with aftertouch (the computer's automatic). v2: everyone else is placed outside the
## area; the human's keeper makes the save picked with the stick after the kick ($19202,
## PenaltyKeeper), the computer's faces it with his normal routine; the taker is the nearest
## player.
## v2 (owner, 12 Dec: "they should use one goal for the penalty shootout and not both"): every
## kick at the goal the home side attacked (PENALTY_SPOTS[0], opposing_keeper's). For the away
## side's kicks that keeper plays the home keeper (shootout_swap): his skill and speed, his kit
## (MatchView), the human's choice of save; a goal counts for the side kicking.
var shootout_swap := false

func _begin_shootout(model: GoalSimulation) -> void:
	_shootout = {"round": 1, "team": 0, "next": [0, 0], "wait": 0, "dead": 0}
	_shootout_kick(model)


func _shootout_kick(model: GoalSimulation) -> void:
	var team: int = _shootout.team
	var c: int = _shootout.next[team]
	for k in 10:
		c = c % 10 + 1
		if not sent_off(team).has(c):
			break
	_shootout.next[team] = c
	_shootout.wait = 0
	_shootout.dead = 0
	shootout_swap = team == 1
	model.keeper_attributes(model.opposing_keeper, 0 if shootout_swap else 1)
	# v2 (12 Dec): the original's save reach (144) for shoot-out kicks. v2 tuning's wider reach
	# (GoalSimulation.KEEPER_REACH, for open play) saved nearly every penalty: 1 goal in 18 kicks.
	model.v2_reach_override = SHOOTOUT_REACH
	_restart = {"kind": "shootout", "team": team, "spot": PENALTY_SPOTS[0]}
	model.ball = PENALTY_SPOTS[0]
	_start_penalty(model, c - 1)
	message = "PENALTY %d %s" % [int(_shootout.round), names[team]]
	message_timer = 0


## One update between shoot-out kicks: the kick runs until the ball is dead, then the next.
func _shootout_tick(model: GoalSimulation) -> bool:
	if state == State.PLAY:
		_shootout.wait = int(_shootout.wait) + 1
		var held := model.opposing_keeper.holds_ball() or model.v2_keeper.holds_ball()
		# v2 (12 Dec): a kick saved or blocked back out past the spot is over too (it used to play
		# on, both teams chasing it, for up to SHOOTOUT_WAIT).
		var back_out := int(_shootout.wait) > 10 and model.ball.y > PENALTY_SPOTS[0].y + 24.0
		if not held and not back_out and int(_shootout.wait) < SHOOTOUT_WAIT:
			return true
		state = State.OUT  # the kick is over; wait, then the next
		_timer = SHOOTOUT_PAUSE
		if "--log-shootout" in OS.get_cmdline_user_args():
			print("SHOOTOUT kick team %d: ball (%d,%d) h %d, held %s, wait %d" % [int(_shootout.team), model.ball.x, model.ball.y, model.ball_motion.height_fixed >> 16, held, int(_shootout.wait)])
	_shootout.dead = int(_shootout.dead) + 1
	if int(_shootout.dead) < SHOOTOUT_PAUSE:
		if not (model.opposing_keeper.holds_ball() or model.v2_keeper.holds_ball()):
			model.v2_ball_only_tick()   # v2: on into the net (or out of play), not frozen on the line
		return false
	if shootout_decided(shootout_gap(), int(_shootout.round), int(_shootout.team) == 0):
		_shootout = {}
		shootout_swap = false
		model.keeper_attributes(model.opposing_keeper, 1)
		model.v2_reach_override = 0
		state = State.FULL_TIME
		message = "FULL TIME"
		finished = true
		_break_ticks = 0
		_walk = {}
		return false
	if int(_shootout.team) == 1:
		_shootout.round = int(_shootout.round) + 1
	_shootout.team = 1 - int(_shootout.team)
	_shootout_kick(model)
	return false


## The shoot-out's lead so far: with the first leg's goals, as it's level only with them (21 Dec: a second leg lost 0-1 after a
## 1-0 began its shoot-out a goal apart, and could end with nobody ahead).
func shootout_gap() -> int:
	return absi(int(score[0]) + int(carried[0]) - int(score[1]) - int(carried[1]))


## $1e22e: over when the gap is at least the rounds left after this one, + 2 after the first
## team's kick (the second still has this round's), + 1 after the second's.
static func shootout_decided(gap: int, round: int, first_just_kicked: bool) -> bool:
	return gap >= maxi(SHOOTOUT_KICKS - round, 0) + (2 if first_just_kicked else 1)


## True during the penalty shoot-out.
func in_shootout() -> bool:
	return not _shootout.is_empty()


func _start_penalty(model: GoalSimulation, chosen := -1) -> void:
	var team := int(_restart.team)
	var side := _pitch_side(0 if in_shootout() else team)   # the shoot-out: all at one goal
	state = State.PENALTY
	message = "PENALTY"
	_dead_ball(model, Vector2(model.ball))
	var setup := SetPieces.penalty_setup(model.ball_motion, side, 0)
	var spot := Vector2(model.ball)
	var sector := OriginalTactics.ball_sector(model.ball_motion.position_fixed)
	var idx := _taker(model, team, spot) if chosen < 0 else chosen
	if practice in ["penalty", "penalty_save"]:
		# the owner, 14 Dec: "practise penalties ... not need for other team to be on the pitch, just
		# the keeper and player": everyone else kept off as if sent off (_hold_sent_off).
		_init_discipline(model)
		discipline.sent_off[1 - team] = range(1, 11)
		discipline.sent_off[team] = range(1, 11).filter(func(s): return s != idx + 1)
		_hold_sent_off(model)
	var top := spot.y < 696
	for t in 2:
		var movers := _side_movers(model, t)
		for i in movers.size():
			if sent_off(t).has(i + 1) or (t == team and i == idx):
				continue
			var target := OriginalTactics.target(_side_roles(model, t), i + 1, sector, _pitch_side(t))
			if target.x >= 180 and target.x <= 732 and (target.y < 236 if top else target.y > 1156):
				target.y = 236 if top else 1156   # v2: outside the area and its arc
			_place(movers[i], target, 0 if top else 4)
	var keeper: OriginalKeeperActor = model.opposing_keeper if top else model.v2_keeper
	# v2 (12 Dec): a free ball again. A keeper who caught the last shoot-out kick never throws it
	# out, so its integration stayed frozen ($9bf8, gravity 0) and the next kick, struck, didn't
	# move: a miss every time a kick followed a catch.
	model.ball_motion.gravity = 0x0d84
	for k in [model.opposing_keeper, model.v2_keeper]:
		if k.holds_ball():
			k.mode = "normal_entry"
			k.save_caught = false
	keeper.mode = "normal_entry"
	keeper.save_caught = false
	keeper.movement.fixed_position = Vector2i(456, 6 if top else 1386) * 65536
	keeper.movement.speed_fixed = 0
	# v2 (28 Dec, the owner: "during a penalty the keeper was facing the wrong way"): he stood as he last had, his back to the
	# taker if he had been running back. He isn't moved until the kick, so his picture is set here too.
	keeper.movement.direction = 4 if top else 0
	keeper.movement.phase = 0
	keeper.desired_direction = keeper.movement.direction
	keeper.requested_speed = 0
	keeper.pose = 560 + keeper.movement.direction
	keeper.movement.pose = keeper.pose
	keeper.anchor = Vector2i(8, 17)
	var taker: OriginalLocomotion = _side_movers(model, team)[idx]
	taker.fixed_position = Vector2i(456, 170 if top else 1221) * 65536
	taker.direction = 0 if top else 4
	taker.speed_fixed = 0
	if team == 0:
		model.controlled_index = idx
		model.movement = taker
	var actor := PenaltyActor.new()
	actor.side = side
	actor.controlled = human_side(team)
	actor.prepare(taker)
	actor.mode = "ready"   # placed: the $1d7fa walk to the mark is done
	_set_piece = {"kind": "penalty", "team": team, "index": idx, "movement": taker, "actor": actor,
		"timer": PENALTY_STAND if penalty_pause else 25, "held": 0, "ticks": 0, "camera": setup.camera_target}
	sounds.append([3, 6])


func _penalty_tick(model: GoalSimulation) -> void:
	_hold_pins()
	var sp := _set_piece
	var actor = sp.actor
	var m: OriginalLocomotion = sp.movement
	var team: int = sp.team
	model.ball_motion.tick()   # the ball drops from height 12 onto the spot
	model.ball_motion.velocity_fixed = Vector2i.ZERO
	sp.ticks += 1
	if int(sp.timer) > 0:
		sp.timer -= 1
		if int(sp.timer) == 0:
			actor.begin_take()
			message = ""
			if penalty_pause:
				sounds.append([3, 6])   # the referee's whistle: take it
		return
	var p_fire := _fire_of(team)
	sp.held = int(sp.held) + 1 if p_fire else (int(sp.held) if actor.mode == "release" else 0)
	var d := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16) - Vector2i(model.ball_motion.position_fixed.x >> 16, model.ball_motion.position_fixed.y >> 16)
	actor.tick_action(model.ball_motion, m, model.aftertouch, model.shooting, p_fire, int(sp.held), _dir_of(team), d.length_squared())
	actor.animate(m)
	if actor.struck:
		if "--log-shootout" in OS.get_cmdline_user_args():
			print("PENALTY struck: team %d after %d updates" % [team, int(sp.ticks)])
		_penalty_kick = {"side": team, "slot": int(sp.index) + 1, "frame": model.frame}
		model.v2_dead_ball = model.frame
		if team == 0:
			model.player_contact_cooldowns[int(sp.index)] = actor.cooldown
			model.contact_cooldown = actor.cooldown
		else:
			model.opponents.actors[int(sp.index)].cooldown = actor.cooldown
			model.automatic_aftertouch = actor.automatic_direction >= 0
			model.automatic_aftertouch_direction = actor.automatic_direction
		sounds.append([3, 28])
		_end_set_piece(model, team)
		if team == 1 and not scripted:
			# The human faces the kick: the original hands his keeper the $19202 choice (in the
			# shoot-out, the keeper in the one goal, playing the human's).
			var k: OriginalKeeperActor = model.opposing_keeper if shootout_swap else model.v2_keeper
			_penalty_keeper = {"choice": PenaltyKeeper.new(), "keeper": k, "team": 0}
			k.mode = PENALTY_WAIT
		elif team == 0 and human_side(1):
			# Player 2 faces player 1's penalty in the away goal.
			_penalty_keeper = {"choice": PenaltyKeeper.new(), "keeper": model.opposing_keeper, "team": 1}
			model.opposing_keeper.mode = PENALTY_WAIT
		elif team == 0 and penalty_guess:
			_keeper_guess(model, model.v2_keeper if shootout_swap else model.opposing_keeper)
	elif int(sp.ticks) > SET_PIECE_LIMIT:
		if "--log-shootout" in OS.get_cmdline_user_args():
			print("PENALTY not taken: team %d actor mode %s, taker (%d,%d) dir %d, ball (%d,%d) d2 %d" % [team, actor.mode, m.fixed_position.x >> 16, m.fixed_position.y >> 16, m.direction, model.ball.x, model.ball.y, d.length_squared()])
		_set_piece = {}
		_do_restart(model)


## v2 (owner, 13 Dec: "why do the keepers always guess the correct way. In real life keepers
## normally have to guess diving left or right or staying in the middle"): the original's
## computer keeper waits for the kick and follows the ball. With penalty_guess he picks left,
## middle or right as it is struck: the right way PENALTY_READ_POOR ... PENALTY_READ_GOOD of the
## time by his skill (else one of the other two), and his usual save follows only if he picked
## right; the wrong way, he dives (or stands) there. The ball's way: its sideways pace against
## its pace towards goal, under PENALTY_MIDDLE is the middle. Deterministic (a hash of the
## frame and score, not the match's random numbers). v2's figures.
var penalty_guess := false
const PENALTY_READ_POOR := 0.33
const PENALTY_READ_GOOD := 0.45
const PENALTY_MIDDLE := 0.12
func _keeper_guess(model: GoalSimulation, k: OriginalKeeperActor) -> void:
	var v := model.ball_motion.velocity_fixed
	if v.y == 0:
		return
	var ratio := float(v.x) / absf(float(v.y))
	var way := 0 if absf(ratio) < PENALTY_MIDDLE else (1 if ratio > 0.0 else -1)   # -1 left, 1 right (pitch x)
	var read := lerpf(PENALTY_READ_POOR, PENALTY_READ_GOOD, clampf(float(k.skill) / 245.0, 0.0, 1.0))
	var roll := float(posmod(hash([model.frame, score[0], score[1], "penalty guess"]), 10000)) / 10000.0
	var guess := way
	if roll >= read:
		var others := [-1, 0, 1]
		others.erase(way)
		guess = others[0] if roll < read + (1.0 - read) / 2.0 else others[1]
	last_penalty_guess = [guess, way]
	if guess == way:
		return   # the original's save: he reads the ball as before
	# As _penalty_keeper_tick sets up a chosen save, the wrong way.
	k.save_caught = false
	k.movement.speed_fixed &= 65535
	k.requested_speed = 0
	k.animation.phase = 0
	if guess == 0:
		k.save_kind = "high_standing"
		k.lateral = 0
	else:
		k.save_kind = "low_diving"
		k.lateral = 196608 * guess
		k.desired_direction = (3 if k.side == 0 else 1) if guess > 0 else (5 if k.side == 0 else 7)
	k.mode = "save"
var last_penalty_guess := []   # [guess, way] of the last computer keeper's guess (tests)


## True while the human's keeper waits for the stick at a penalty (MatchView shows a hint).
func penalty_keeper_waiting() -> bool:
	return not _penalty_keeper.is_empty()


func _penalty_keeper_tick(model: GoalSimulation) -> void:
	var keeper: OriginalKeeperActor = _penalty_keeper.keeper
	var choice = _penalty_keeper.choice
	if state != State.PLAY or keeper.mode != PENALTY_WAIT:
		if keeper.mode == PENALTY_WAIT:
			keeper.mode = "normal_entry"
		_penalty_keeper = {}
		return
	var k_team := int(_penalty_keeper.get("team", 0))
	choice.step(keeper.side, true, _dir_of(k_team), _fire_of(k_team), 0, 0)
	if choice.mode != "selected":
		return
	# As OriginalKeeperActor._start_save sets up a save.
	keeper.save_kind = choice.route
	keeper.save_caught = false
	keeper.lateral = choice.lateral
	keeper.movement.speed_fixed &= 65535
	keeper.requested_speed = 0
	keeper.animation.phase = 0
	if choice.lateral != 0:
		keeper.desired_direction = choice.desired_direction
	elif choice.route == "high_standing":
		var b := Vector2i(model.ball_motion.position_fixed.x >> 16, model.ball_motion.position_fixed.y >> 16)
		keeper.desired_direction = OriginalBallControl.direction_sector(b - Vector2i(keeper.movement.position_pixels()))
		keeper.movement.direction = keeper.desired_direction
	if choice.route == "low":
		keeper.timer = 50
		keeper.control_counter = 50
	keeper.mode = "save"
	_penalty_keeper = {}


## v2 simplified restart: ball on the spot, the nearest player of that team beside it.
func _do_restart(model: GoalSimulation) -> void:
	_tired_subs(model)
	model.ball_motion.wind_fixed = wind  # $9e3c after the set piece
	model.v2_slide.referee_busy = 0
	state = State.PLAY
	_clear_message()
	message_timer = 0
	var spot: Vector2 = _restart.spot
	_free_taker(model)
	_free_ball(model)
	var inward := (Vector2(456, 696) - spot).normalized()
	var direction := posmod(roundi(atan2(inward.x, -inward.y) / (PI / 4.0)), 8)  # 0 = up, clockwise
	model.ball = spot
	model.ball_velocity = Vector2.ZERO
	model.ball_motion.height_fixed = 0
	model.ball_motion.vertical_velocity_fixed = 0
	model.passing_target = -1
	model.trapped = false
	model.clear_ai_slides()
	if int(_restart.team) == 0:
		var idx := _nearest(model.players.map(func(m): return m.position_pixels()), spot)
		var p: OriginalLocomotion = model.players[idx]
		_on_his_feet(model, p)
		p.fixed_position = Vector2i((spot - inward * 10.0) * 65536.0)
		p.direction = direction
		p.speed_fixed = 0
		model.controlled_index = idx
		model.movement = p
		model.has_ball = true
		model.last_touch_side = 1
		if no_double_touch and not scripted and String(_restart.kind) in ["throw_in", "free_kick"]:
			model.last_kick_frame = mini(model.last_kick_frame, model.frame - 1)
			_fk_hold = {"slot": idx + 1, "spot": spot, "frame": model.frame}
	else:
		var actors: Array = model.opponents.actors
		var idx := _nearest(actors.map(func(a): return a.movement.position_pixels()), spot)
		var m: OriginalLocomotion = actors[idx].movement
		_on_his_feet(model, m)
		m.fixed_position = Vector2i((spot - inward * 10.0) * 65536.0)
		m.direction = direction
		m.speed_fixed = 0
		model.has_ball = false
		model.last_touch_side = 0
		# Keep the human side back from the ball (v2's stand-in for the original distance rule).
		for p in model.players:
			var offset: Vector2 = p.position_pixels() - spot
			if offset.length() < 48.0:
				var away := offset.normalized() if offset.length() > 0.1 else inward
				p.fixed_position = Vector2i((spot + away * 48.0).clamp(Vector2(6, 6), Vector2(906, 1386)) * 65536.0)
	_clear_boundary(model)


static func _nearest(points: Array, spot: Vector2) -> int:
	var best := 0
	for i in points.size():
		if (points[i] as Vector2).distance_to(spot) < (points[best] as Vector2).distance_to(spot):
			best = i
	return best


func _show(text: String, ticks: int) -> void:
	message = text
	message_timer = ticks


## The match clock. "match" (v2 default, owner's choice): football time, 0:00-45:00 in the first
## half and 45:00-90:00 in the second, the half's updates scaled to 45 minutes.
## "original": time left in real time as the original shows it (5:00 for 2*5, 50 updates a
## second), counting from the kick-off.
func clock_text(style := "match") -> String:
	var left := maxi(int(clock.get("elapsed_counter", duration)), 0)
	if style == "original":
		var seconds := left / 50
		return "%d:%02d" % [seconds / 60, seconds % 60]
	var h := clampi(half, 1, 4)
	var length := period_length()
	var done := clampi(length - left, 0, length)
	if added_time and half <= 4:
		var shown := done + _stopped
		if shown > length:
			# Added time: "45+2" (the minute of added time being played).
			var over: int = (shown - length) * PERIOD_SECONDS[h - 1] / maxi(length, 1)
			return "%d+%d" % [(PERIOD_START[h - 1] + PERIOD_SECONDS[h - 1]) / 60, over / 60 + 1]
		done = shown
	var played: int = done * PERIOD_SECONDS[h - 1] / maxi(length, 1) + PERIOD_START[h - 1]
	return "%d:%02d" % [played / 60, played % 60]


## The added time to come, in whole minutes (at least 1), when the clock shown reaches the end of
## the half; 0 before then (added_time).
func added_minutes() -> int:
	var h := clampi(half, 1, 4)
	var length := period_length()
	var done := clampi(length - int(clock.get("elapsed_counter", length)), 0, length)
	if not added_time or done + _stopped < length or _stopped <= 0:
		return 0
	return maxi(1, ceili(float(_stopped) * PERIOD_SECONDS[h - 1] / maxf(length, 1) / 60.0))


## Match minute (no longer shown; the original shows time remaining).
func minute() -> int:
	var h := clampi(half, 1, 4)
	var done := period_length() - int(clock.get("elapsed_counter", period_length()))
	return clampi(done * (PERIOD_SECONDS[h - 1] / 60) / maxi(period_length(), 1), 0, PERIOD_SECONDS[h - 1] / 60) + PERIOD_START[h - 1] / 60


## Goal celebration: the scorer's own routine (SPS $14b5c, SR $131b0), which the goal event
## gives him when he is on the side that scored ($18ec0; an own goal's scorer gets none).
## It picks a celebration, ($18e ^ $190 ^ $191) & 3 of his record or, when that is 0, a random
## 1-3; 2 and 3 only when he faces straight along an axis (direction bit 0 clear), otherwise
## he just runs on. Each celebration (SPS $14216 / $142b8 / $1435a) steps its phase by $30 an
## update through 8 frames (about 43 updates), in one of two facings ((direction + 2) & 7) >> 2,
## with poses and anchors from A5-$40cc / -$406c / -$400c, while he slides on along his
## direction at the speed he had. Then he runs normally (-$7d34) for a random 25-124 updates
## and picks again. v2: the other players keep v2's goal-state play rather than the original's
## formation return ($2355a); keepers don't celebrate (their sheets have no such poses).
## Unverified: what record bytes $18e/$190/$191 hold (v2 picks at random), and the -$6bea
## direction remap (taken as off). The horizontal view shows these poses unturned.
const CELEBRATIONS := [-0x40cc, -0x406c, -0x400c]   # A5 offsets: 16 poses, 16 anchor pairs
var _celebration := {}
var _celebration_rng := 0

## v2 option match/celebration "fans" (owner, 7 Dec: "the scorer and some team-mates run towards
## their own fans"): the scorer first runs to his side's fans (fan_spot, set by MatchView, which
## knows where each side's supporters sit on the screen), then celebrates there as above;
## FAN_MATES of his nearest team-mates run with him and stand round him. Everyone walks back
## for the kick-off as before, so play after the goal is the same. Off: the original's.
## Not in the original; the numbers are v2's choices.
var celebrate_to_fans := false
var fan_spot: Callable          # (side, scorer's position: Vector2i) -> Vector2i, simulation pixels
const FAN_MATES := 3            # 6 in 1.3.3 and 1.3.4; put back (the owner: "they look terrible")
const FAN_ARRIVED := 20.0       # px from his spot: he has arrived
const FAN_MATE_OFFSETS := [Vector2i(-22, 10), Vector2i(22, 10), Vector2i(0, 24)]


static func celebration_frame(kind: int, direction: int, phase: int) -> Array:
	var address: int = OriginalBinary.A5 + CELEBRATIONS[kind]
	var index: int = (((direction + 2) & 7) >> 2) * 8 + (mini(phase, 0x7ff) >> 8)
	var pose: int = OriginalBinary.values(address + index * 2, "s16", 1)[0]
	var anchor: Array = OriginalBinary.values(address + 32 + index * 4, "s16", 2)
	return [pose, Vector2i(anchor[0], anchor[1])]


func _start_celebration(model: GoalSimulation, side: int, scorer_side: int, scorer: int) -> void:
	_celebration = {}
	if scorer <= 0 or scorer_side != side:
		return
	var m := _mover(model, side, scorer)
	if m == null:
		return
	_celebration_rng = (goals.size() * 7919 + int(clock.elapsed_counter)) & 0xffff
	_celebration = {"movement": m, "mode": "choose", "timer": 0, "kind": 0, "phase": 0,
		"anchor": Vector2i(8, 21)}
	if celebrate_to_fans and fan_spot.is_valid():
		var here := Vector2i(m.position_pixels().round())
		var spot: Vector2i = fan_spot.call(side, here)
		_celebration.mode = "to_fans"
		_celebration.target = spot
		# His nearest team-mates (not the keeper, not anyone sent off) go with him.
		var mates := []
		for p in _everyone(model):
			var o: OriginalLocomotion = p[2]
			if int(p[0]) != side or p[3] != null or o == m or sent_off(side).has(int(p[1])):
				continue
			mates.append([Vector2(o.position_pixels()).distance_squared_to(Vector2(here)), o])
		mates.sort_custom(func(a, b): return a[0] < b[0])
		var with := {}
		for k in mini(FAN_MATES, mates.size()):
			with[mates[k][1]] = (spot + FAN_MATE_OFFSETS[k] * (1 if spot.y < 696 else -1)).clamp(Vector2i(10, 10), Vector2i(902, 1382))
		_celebration.mates = with


## After a goal nobody plays the ball until the kick-off, and everyone but the celebrating
## scorer heads back to his kick-off cell (the original's goal event sets team states 5/6 at
## once, $18ec0; owner, 26 Nov: players ran into the net and kicked the ball). The simulation
## still runs the ball and keepers; v2 holds every outfield player's touch with a cooldown and
## replaces the AI's move with its own walk back (_places_step) after each update.
var _goal_saved: Array = []
var _goal_ball: Array = []


func _goal_hold(model: GoalSimulation) -> void:
	if model == null:
		return
	model.has_ball = false
	model.trapped = false
	model.passing_target = -1
	model.contact_cooldown = maxi(model.contact_cooldown, 2)
	for i in model.player_contact_cooldowns.size():
		model.player_contact_cooldowns[i] = maxi(int(model.player_contact_cooldowns[i]), 2)
	for a in model.opponents.actors:
		a.cooldown = maxi(a.cooldown, 2)
	var b := model.ball_motion
	_goal_ball = [b.position_fixed, b.velocity_fixed, b.height_fixed, b.vertical_velocity_fixed, model.last_kick_frame]
	_goal_saved = []
	for p in _everyone(model):
		var m: OriginalLocomotion = p[2]
		var running: bool = not _celebration.is_empty() and m == _celebration.movement and _celebration.mode in ["to_fans", "run"] and _celebration.has("target")
		if p[3] != null or (not _celebration.is_empty() and m == _celebration.movement and not running):
			continue  # keepers play on; the scorer celebrates (on his run to the fans, he is moved below)
		if sent_off(int(p[0])).has(int(p[1])):
			continue  # stays off: the walk back would bring him on (_goal_return)
		_goal_saved.append([m, m.fixed_position, m.speed_fixed, m.direction, m.phase, m.pose, m.turn_delay])


func _goal_return(model: GoalSimulation) -> void:
	for saved in _goal_saved:
		var m: OriginalLocomotion = saved[0]
		m.fixed_position = saved[1]
		m.speed_fixed = saved[2]
		m.direction = saved[3]
		m.phase = saved[4]
		m.pose = saved[5]
		m.turn_delay = saved[6]
		var here := Vector2i(m.fixed_position.x >> 16, m.fixed_position.y >> 16)
		var target: Vector2i = _walk_targets.get(m, here)
		if not _celebration.is_empty() and _celebration.has("target"):
			if m == _celebration.movement:
				target = _celebration.target
			elif (_celebration.mates as Dictionary).has(m):
				target = _celebration.mates[m]
		var step := _places_step(m, target - here)
		m.tick_direction(step.y, step.x)
	_goal_saved = []
	# Keepers don't play the ball either (the goal event gives them $1a31e, not their
	# goalkeeping): if one took it this update, put the ball back and give him a fresh actor.
	if not _goal_ball.is_empty() and (model.opposing_keeper.holds_ball() or model.v2_keeper.holds_ball() or model.last_kick_frame != int(_goal_ball[4])):
		var b := model.ball_motion
		b.position_fixed = _goal_ball[0]
		b.velocity_fixed = _goal_ball[1]
		b.height_fixed = _goal_ball[2]
		b.vertical_velocity_fixed = _goal_ball[3]
		model.last_kick_frame = int(_goal_ball[4])
		for which in ["opposing_keeper", "v2_keeper"]:
			var old: OriginalKeeperActor = model.get(which)
			if old.holds_ball():
				var fresh := OriginalKeeperActor.new(0 if which == "opposing_keeper" else 1)
				fresh.movement = old.movement
				fresh.skill = old.skill  # his own keeping (GoalSimulation.keeper_attributes)
				model.set(which, fresh)
	_goal_ball = []


## v2's stand-in for the original's random number ($21cc2): a small LCG, deterministic per goal.
func _celebration_random(n: int) -> int:
	_celebration_rng = (_celebration_rng * 25173 + 13849) & 0xffff
	return _celebration_rng % n


func _celebrate_tick(model: GoalSimulation) -> void:
	if _celebration.is_empty():
		return
	var c := _celebration
	var m: OriginalLocomotion = c.movement
	if c.mode == "to_fans":
		# Running to the fans (moved in _goal_return); there, he celebrates.
		if Vector2(m.position_pixels()).distance_to(Vector2(c.target)) > FAN_ARRIVED:
			return
		c.mode = "choose"
	if c.mode == "run":
		c.timer -= 1
		if c.timer >= 0:
			return
		c.mode = "choose"
	if c.mode == "choose":
		var choice := 1 + _celebration_random(3)
		if choice != 1 and m.direction & 1:
			_start_run(c)
			return
		c.kind = choice - 1
		c.phase = 0
		c.mode = "dance"
		c.direction = m.direction
		c.speed = m.speed_fixed >> 16
		c.position = m.fixed_position
	# Dance: the original's routine owns him; v2's AI step this update is undone.
	m.direction = c.direction
	m.speed_fixed = c.speed << 16
	var frame := celebration_frame(c.kind, c.direction, c.phase)
	m.pose = frame[0]
	c.anchor = frame[1]
	c.position += OriginalLocomotion.VECTORS[c.direction] * int(c.speed)
	m.fixed_position = c.position
	c.phase += 0x30
	if c.phase >= 0x800:
		_start_run(c)


func _start_run(c: Dictionary) -> void:
	c.mode = "run"
	c.timer = 25 + _celebration_random(100)
