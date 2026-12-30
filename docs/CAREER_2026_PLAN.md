# Career mode 2026/27: review and implementation plan

1 December 2026. For the owner's approval before any code changes.

## 1. What was reviewed

- **The data.** The brief names `C:\goal!-port\data\football\2026-27\`. That folder doesn't exist, and
  there are no CSVs anywhere under `C:\goal!-port`. The review used the same five files from
  `Downloads\Goal_English_Football_2026-27.zip`: `Teams.csv`, `League_Rules.csv`, `Cup_Rules.csv`,
  `Cup_Rounds.csv` and `README_football.txt`. They were read in the session scratchpad and have
  not been copied into either project.
  - In any case, `C:\goal!-port` is v1, which v2 never writes to.
- **The documentation.** v1's `AGENTS.md`, `CLAUDE.md`, `docs/ROADMAP.md` (items 3, 4 and 6) and
  `NOTES.md`. Also the existing career code: `career.gd`, `league.gd`, `data/career_rules.json`,
  and the career screens in `ui/main.gd`.
- **v2 has no AGENTS.md of its own.** Its rules are in `CLAUDE.md`.

## 2. The data

| File | Contents | State |
|---|---|---|
| Teams.csv | 116 clubs, with `team_id`, `team_name`, `country`, `division`, `tier` and `season` | Clean: no duplicates, all 2026/27. First Division 20; Second Division, Third Division, Fourth Division and Non-League Premier 24 each |
| League_Rules.csv | Per division: clubs, matches, points, automatic promotion, play-off places and winners, relegation places, notes | Mostly confirmed (section 3) |
| Cup_Rules.csv | English Cup, English League Cup, English League Trophy, English Trophy, English Super Cup: who is eligible, format | Plausible; needs entrants from outside the five divisions |
| Cup_Rounds.csv | Rounds, entry rounds, legs, and how a draw is settled | Partly confirmed; several values say "verify" |
| README | Sources (footballpyramids.com, thefa.com, premierleague.com, efl.com); says the cup rules are starting assumptions | — |

There are no players, stadiums, ratings or kits, so v2 makes those (section 5, B).

**A second possible source** (owner, 1 Dec):
[OpenFootballBase-Data](https://github.com/florentfougeres/OpenFootballBase-Data). Release 1.38.0
is dated 1 Dec 2026. It is built from Wikipedia, Wikidata and OpenFootball.

| | |
|---|---|
| **Squads** | Real squads per season, with player name, shirt number, position (GK/DF/MF/FW) and nationality, but only for the **First Division** (2000/01–2026/27) and **Second Division** (2010/11–2026/27). Nothing for Third Division, Fourth Division or the Non-League Premier |
| **Clubs** | 44,983 clubs with stadium, capacity, colours (`colors_hex`) and city |
| **Other** | No ratings. Ages from birth dates where exact |
| **Format** | Parquet in a release archive. Godot can't read Parquet, so a one-off converter (Python with pyarrow, run by you on your copy) would turn it into JSON first |
| **Licence** | The data is **CC BY-SA 4.0**: attribution, and anything made from it must carry the same licence. The code is MIT. Club logos are excluded |

**A third source** (owner, 1 Dec): `Downloads\OpenSWOS-World-2627 (2).zip`, the OpenSWOS mod
"World 2026-27" by the SWOS 96/97 Mod (Davide Lorigliola and its contributors). It was listed and
partly read in the session scratchpad, not copied into the project.

| | |
|---|---|
| **Files** | `teams/<COUNTRY>.json` for 112 countries and regions, `competitions/leagues.json` (league structures: clubs, rounds, points, promoted/relegated, play-off places), `bteams.json`, `stadiums.json`, `national_teams.json`, and SWOS binary `data/TEAM.nnn` |
| **England** | 92 clubs, which are exactly the First Division (20), Second Division, Third Division and Fourth Division (24 each). **No Non-League Premier** |
| **Per club** | Name, two kits (SWOS shirt type and colours), coach, and 16 players plus extras |
| **Per player** | Name, shirt number, position (SWOS 0–7), nationality, and seven ratings from 0 to 15: `passing`, `velocity` (shot power), `heading`, `tackling`, `control`, `speed`, `finishing`. Plus `price`; goalkeepers have no outfield ratings |
| **Licence** | None stated. The squads and ratings are the mod team's work. The roadmap said OpenSWOS is only a format reference. Using it as your own runtime import, never in the repo or a release, is the same footing as the game disks |

It covers four of the five divisions with everything Goal! needs: names, numbers, positions,
ratings and kits. The Non-League Premier still comes from your CSV, with made-up squads.

**Mapping SWOS ratings to Goal! skills.** This is v2's choice, to be tuned in play:

| Goal! skill | From |
|---|---|
| pace | `speed` |
| aerial | `heading` |
| passing | `passing` |
| shooting | `finishing` and `velocity` |
| contact (tackling) | `tackling` |
| ball skills | `control` |
| keeping | goalkeepers' `price` |
| stamina, resilience | from the position and `price` |

Each is scaled from 0–15 to Goal!'s byte ranges (docs/formats.md). Kits use the nearest of the
original's 16 kit colours.

The roadmap already notes that real player names need care in anything distributed. Kept as your
own import (like the game disks), it is fine for your own use. It could give real squads for the
top two divisions, the clubs' colours for kits and stadium names. v2 would still make up the squads
for the other three divisions and the placeholder clubs.

## 3. The rules against the governing bodies

Checked on 1 December 2026, partway through the season.

- **Confirmed:** an official source, or two or more independent reports, say so.
- **Reported:** secondary sources only. It needs the official handbook before release.

| Rule in the data | Result | Source |
|---|---|---|
| Non-League Premier: 24 clubs (as listed) | **Confirmed**: same 24 clubs; joined from Fourth Division: Barrow, Harronese Town; from Non-League North: AFC Colde, Kidderminster; from Non-League South: Porthorg, Borncherth | Wikipedia 2026–27 Non-League Premier; FA allocations, 14 May 2026 |
| Second Division six-team play-off, new for 2026/27 | **Confirmed**. Approved at the EFL general meeting, 5 March 2026. 3rd and 4th go straight to the semi-finals. 5th v 8th and 6th v 7th play one-off eliminators at the higher-placed club. Two-legged semi-finals, final at Wembley | EFL statement (via Derbyshire White), Sky Sports, Sports Mole |
| Second Division semi-final pairings | **Not confirmed.** No source says which eliminator winner meets 3rd and which meets 4th. Plan: the lower-placed winner plays 3rd, as in today's play-offs; configurable | — |
| Third Division play-off 3–6, Fourth Division 4–7 | Unchanged from earlier seasons; no 2026/27 change reported | Sports Mole (no change outside the Second Division) |
| Non-League Premier: 1 up, play-off 2–7 (2 and 3 to the semi-finals, 4 v 7 and 5 v 6 in the quarter-finals, single matches) | **Confirmed**: the table marks 1st as promoted, 2nd–3rd as play-off semi-finals, 4th onwards as quarter-finals | Wikipedia (season table) |
| Non-League Premier relegation 21–24 (four clubs) | **Doubtful.** The season's table marks only 22–24 for relegation, which is three clubs. Last season four went down. Keep it configurable and confirm with the Non-League Premier | Wikipedia (season table, 28 Nov) |
| First Division tie-breaks: points, goal difference, goals scored, head-to-head points, head-to-head away goals, play-off | **Confirmed** (same as 2025/26; no change found) | First Division relegation FAQ 2025/26, FourFourTwo |
| Non-League Premier tie-breaks | **Not in the data.** The season table gives points, goal difference, goals scored, **matches won**, head-to-head. Add to the rules | Wikipedia (season table) |
| EFL tie-breaks | **Not verified.** Needs the EFL regulations | — |
| English Cup: extra time and penalties from the first round proper | **Reported**: no replays in any round in 2026/27, extra time then penalties | bet365, Mirror (2025/26) |
| English Cup qualifying rounds | The data says "replay rules: verify". Reports say no replays anywhere in 2026/27; the official rules document isn't online in a readable form | thefa.com (round dates only) |
| English Cup round dates | **Confirmed**: Extra Preliminary 8 Aug 2026 … First Round 7 Nov, Third Round 9 Jan 2027, Final 22 May 2027 | thefa.com round dates |
| English Cup entry rounds (tiers 3–4 in Round 1, tiers 1–2 in Round 3, tier 5 in Qualifying 4, tier 6 in Qualifying 2) | Matches the long-standing format; not confirmed for 2026/27 | — |
| English League Cup: penalties after 90 minutes up to the quarter-finals; semi-finals over two legs; extra time only after the second leg; final extra time then penalties | **Reported** (Express & Star, 2026/27); the semi-final staying two legs is confirmed by FourFourTwo | Express & Star (could not be read directly: 403), FourFourTwo |
| English League Cup: European entrants join in Round 3, First Division non-European in Round 2, preliminary round if needed | **Reported** | FourFourTwo, Sky Sports |
| English League Trophy: 16 groups of four (North/South), one academy side per group, top two through; 3 points a win, 1 a draw plus a shoot-out bonus point | **Confirmed** for 2026/27; academy sides play all group games away | Wikipedia 2026–27 English League Trophy |
| English League Trophy knockouts: penalties, final extra time then penalties | Long-standing rule; not confirmed for 2026/27 | Wikipedia English League Trophy (general) |
| English Super Cup: champions v English Cup winners, runners-up if the same club; penalties if level | Long-standing; not checked for 2026/27 | — |

**Conclusion.** The data is a sound starting point.

- **Two corrections:**
  - Non-League Premier relegation: three or four places, to be confirmed.
  - Non-League Premier tie-breaks: add matches won.
- **One gap:** the Second Division semi-final pairings.
- **Three items need the official regulations before a release:** the English Cup rules document, the
  EFL regulations and the English League Cup rules.

All of these will be data, so a correction is an edit to a file, not to code.

## 4. Extra clubs the competitions need

| Need | Why | How many | Proposal |
|---|---|---|---|
| Tier 6: Non-League North and South | Non-League Premier relegation and promotion (two up from each, three or four down) | 48 clubs (24 + 24) | A supplied list (the FA allocations give the real names); until then, v2 reserve clubs with neutral names ("Northern Club 1"), clearly marked as placeholders |
| English Cup qualifying | 743 entrants; tiers 5–9 and below enter in the qualifying rounds | About 630 clubs below tier 5 | Phase 1: start the English Cup at Qualifying Round 4. 24 Non-League Premier clubs + 40 tier-6 clubs = 64 → 32 winners join the 48 Third Division/Two clubs in Round 1, giving 80 as in the real competition. Later, optional: a supplied list for the earlier rounds |
| English Trophy | Tiers 5–8 | Several hundred | Phase 1: Non-League Premier + tier 6 from Round 3, with qualifiers drawn from the tier-6 pool; or leave the English Trophy out until a list is supplied |
| English League Trophy academy sides | 16 invited Under-21 sides | 16 | 2026/27 list (confirmed): **North** Birmingham Claret, Merseyside Blue, Yorkshire White, Merseyside Red, Manchester Blue, Tyneside, Nottingham Red, Wearside; **South** North London Red, West London Bees, Sussex Blue, West London Blue, South London Eagles, West London White, Suffolk Blue, North London White. Data: the parent club's id plus "U21", a weaker made-up squad, all group games away. In later seasons, chosen by rule from First Division/Second Division clubs with category 1 academies (configurable list) |
| European entrants (English League Cup Round 3) | Who plays in Europe | 7 or so | From last season's final table and cup winners (a rule in the data); for 2026/27, a list in the data |
| English Super Cup | Last season's champions and English Cup winners | 2 | In the data for 2026/27, then from the career's own results |
| Non-League Premier promotion to Fourth Division each season | Two up, two down | — | Already in the 116 |

## 5. Implementation plan

Principles, all from CLAUDE.md and AGENTS.md:
- The original game mode, its physics, controls, computer play and the faithful recreation are not touched.
- The career is a separate mode reached from the menu. Nothing in it changes a single match
  played from the original screens.
- Competition rules are data per season, never code.
- Your dataset stays outside the repository and is imported at runtime, like the game disks:
  copied into `user://` from wherever you keep it. It goes in the repo only if you decide so.
- Tests (`tools/run_tests.ps1`) run after every step.

### A. Computer v computer play (needed for "automatic simulation of AI matches")

1. Simulation: side 0 can be run by the original's computer team code (a second OutfieldTeam
   for side 0, its keeper on the computer's routine). The human path is unchanged when side 0
   is J.
2. MatchFlow: each set piece that waits for the human (kick-off, throw-in, corner, free kick,
   penalty, goal kick, the keeper's penalty choice) takes the computer's route for a computer
   side.
3. The single-match J/C switches work (C v C can be watched).
4. Headless runner: one fixture without drawing (about 1.8 s a match measured), deterministic
   from a seed; run in a thread so the screens stay responsive.
5. Option: results played out or quick (quick_result kept for speed).

Tests: C v C plays a full match with no input; the same seed gives the same score; J v C is
unchanged (the existing match, replay and trace tests).

### B. The 2026/27 pack and generated squads

1. Import screen: choose the zip or folder; check the five files (columns, counts, ids unique,
   divisions match the rules); copy into `user://packs/england-2026-27/`.
2. Squads from OpenSWOS (if approved, decision 8): read `teams/ENGLAND.json` from your copy of
   the mod. Match its 92 clubs to `Teams.csv`: its names are short ("MANCHESTER RED", "HUDDERSFIELD"), so
   a name table with a check that every club is matched. Convert players, positions, ratings and
   kits as in section 2. A later "update squads" import replaces squads without touching a career's
   tables.
3. Made-up squads for the rest (the Non-League Premier, placeholders): per club, the same every time
   (seeded from `team_id`): 16 players with v2 names,
   positions for the club's formation, shirt numbers, skills scaled by tier, pace (the
   original's formula), and a kit from a hash, with no clash with other clubs in its division.
   Stored as v2 team data the match already reads (TeamFile-compatible), editable in the team
   editor.
4. Placeholder clubs for section 4, marked as placeholders and replaced when a list is supplied.

Tests: the import rejects bad files with a clear message; squads are identical across runs; all
116 clubs load in a match.

### C. Competition rules as data

`user://packs/<pack>/rules/<season>.json`, built from the CSVs and editable:
- **divisions:** clubs, rounds (home and away), points, tie-break order (a list:
  `points, goal_difference, goals_scored, wins, head_to_head_points, head_to_head_away_goals,
  playoff`), automatic promotion, play-off positions and format, relegation.
- **play-offs:** a list of stages. Each has pairings (`[5, 8]`, `[6, 7]`), byes (`[3, 4]`), legs,
  home rule ("higher placed") and settlement (`extra_time_penalties` and so on). This covers the
  new Second Division format, the Third Division and Two formats and the Non-League Premier quarter-finals.
- **cups:** rounds with entry tiers or a named entrant list, legs, settlement, draw rules
  (regionalised or seeded where stated) and group stages (the English League Trophy's bonus point).
- **next season:** how a season's results produce the next one: promotions, relegations,
  European places, English Super Cup.

### D. The career engine

- **Calendar:** one season as dated match days: league rounds plus cup rounds on the real dates
  where known (English Cup dates confirmed; others from the data).
- **Fixtures:** the existing round robin (home and away, no club twice in a match day), extended
  to 24-club divisions and spread over the calendar.
- **Tables** by the season's tie-break list, head-to-head included.
- **Play-offs and cups** run from the rules: draws seeded by the rules, two-legged ties with
  aggregate settlement, and the match's existing extra time and shoot-outs (done today, traced
  from the original) for the player's matches.
- **Computer v computer:** played out (A) or quick.
- **Season rollover:** promotion, relegation and play-off winners move; feeder and placeholder
  clubs fill tier 6; next season's rules file is the same one copied, unless a new one is
  supplied.
- **History:** per season, the final tables, play-off and cup winners, and the player's results.
  Viewable from the career menu.
- **Saving:** `user://career/<slot>.json` after every match day; several slots; versioned so later
  changes can load old saves.

Tests:
- fixture generation (each pair meets twice, home and away; no clashes);
- table ordering for every tie-break, with hand-made cases;
- play-off brackets for each division;
- cup draws (entry by round, two legs, settlement);
- a whole season simulated quickly, with rollover counts (20/24/24/24/24 kept);
- saving and loading round trips.

### E. Screens

These follow the existing original-style screens:
- career start (pack, club);
- match day (your fixture, other results);
- tables;
- play-off brackets;
- cup draws and results;
- history;
- save and load.

### Progress

- 1 Dec: C and D are done with quick results (scripts/career26, data/career26_rules.json).
- 1 Dec: B is done: squads from OpenSWOS (c26_squads.gd).
- 1 Dec, owner: "skip national leagues". The Non-League Premier is an unplayed pool, and the English Cup
  starts at Round 1.
- 2 Dec, owner: the pack and OpenSWOS zips are baked into his own builds (game/data/football,
  git-ignored; C26Bundled imports them on first use). Still never in the repository.
- 2 Dec: E is done (screens; the player's matches in the real match, cup ties with
  aggregate extra time and penalties).
- Next: A.

### Order of work

1. C and D with quick results.
2. B.
3. E.
4. A (the biggest).
5. Results played out.

The career works early with quick results; playing matches out replaces quick results when A is
done.

## 6. Decisions for the owner

**Owner, 1 Dec: build with the proposals below.** That means:
- Non-League Premier relegation 4, as the data has it;
- lower eliminator winner v 3rd;
- placeholder lower clubs;
- English Cup from Qualifying Round 4;
- English Trophy left out at first;
- CSVs kept out of the repo;
- the old career kept.

All of them are settings to change later. The OpenSWOS squads are approved too (8).


1. **Non-League Premier relegation:** three or four (the data says four; the season table shows three).
2. **Second Division semi-final pairings:** lower eliminator winner v 3rd (proposed)?
3. **Lower-tier clubs:** placeholders now, or will you supply tier-6 (and lower) club lists?
4. **English Cup:** start at Qualifying Round 4 (proposed), or all rounds once a list exists?
5. **English Trophy:** include from the start with tier-6 placeholders, or leave it out at first?
6. **The pack in the repository:** keep the CSVs out (proposed, the README names outside sources),
   or add them?
7. **Existing v2 career** (Goal!'s own teams): keep it beside the 2026/27 career (proposed).
8. **Squad source.** **Decided (owner, 1 Dec): the OpenSWOS zip can be used**, as your own runtime
   import.
   - Proposed: OpenSWOS World 2026-27 for the 92 EFL clubs, as your own import (it reverses the
     roadmap's "OpenSWOS only a format reference": please confirm).
   - Made-up squads for the Non-League Premier and the placeholder clubs.
   - OpenFootballBase not needed then, except perhaps stadium names and capacities.

## Sources

- [EFL statement on the Championship play-offs (Derby County)](https://www.dcfc.co.uk/news/2026/03/efl-news-sky-bet-championship-play-off-format-change-confirmed-from-202627)
- [Sky Sports: play-offs expansion confirmed](https://www.skysports.com/football/news/12040/13515549/championship-play-offs-efl-confirms-expansion-from-four-to-six-teams-from-2026-27-season-onwards)
- [Sports Mole: six-team format explained](https://www.sportsmole.co.uk/football/championship-promotion-race/news/championship-playoffs-expansion-explained-and-what-it-means_593234.html)
- [Wikipedia: 2026–27 National League](https://en.wikipedia.org/wiki/2026%E2%80%9327_National_League)
- [The FA: National League System allocations 2026-27](https://www.thefa.com/news/2026/may/14/nls-club-allocations-2026-27)
- [Wikipedia: 2026–27 EFL Trophy](https://en.wikipedia.org/wiki/2026%E2%80%9327_EFL_Trophy)
- [The FA: FA Cup round dates 2026-27](https://www.thefa.com/competitions/thefacup/round-dates)
- [bet365: FA Cup first round replays](https://news.bet365.com/en-gb/article/will-fa-cup-first-round-matches-go-to-a-replay/2026110615380476811)
- [Premier League: 2025/26 relegation FAQ](https://www.premierleague.com/en/news/4657245/202526-premier-league-relegation-faq)
- [FourFourTwo: tie-breaks](https://www.fourfourtwo.com/competition/what-happens-if-tottenham-hotspur-and-west-ham-united-finish-level-on-points-and-goal-difference)
- [FourFourTwo: Carabao Cup changes for European clubs](https://www.fourfourtwo.com/news/explained-efl-to-accommodate-european-clubs-with-carabao-cup-changes)
- [Express & Star: EFL Cup rules for level ties](https://expressandstar.com/sport/football/west-bromwich-albion/extra-time-or-penalties-efl-cup-rules-for-first-round-ties-that-finish-level-8841265) (blocked to automated reading; summary from search)
