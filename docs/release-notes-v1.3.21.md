# Goals! 1.3.21

A fan-made port of Goal! (Amiga, 1993) for Windows, Linux and the Steam Deck, written by
Claude (Anthropic's AI) using Claude Code, with additions of its own. Unofficial: not made or
endorsed by the original game's authors or publishers. Made for one person's own use, but
anyone with their own Goal! disks is welcome to use it. It needs your own Goal! disks (WHDLoad
.lha/.zip, ADF images or an .hdf): nothing from the original game is in these files.

## Downloads

- **Goal-v2.exe**: Windows (64-bit).
- **Goal-v2.x86_64**: Linux and the Steam Deck. Make it executable (Properties > Permissions >
  "Is executable", or `chmod +x Goal-v2.x86_64`), then on the Deck add it to Steam as a
  non-Steam game (see docs/STEAM-DECK.md).

## New in 1.3.21

**More leagues to buy from and sell to**
- Ten more countries in the transfer lists: Austria, Belgium, Croatia, Czechia, Greece, Norway, Poland, Scotland, Sweden and Switzerland.
- The second divisions of Spain, Germany, Italy and France (SPAIN 2 and so on), for clubs with less to spend.
- Careers already started have them too. A long drop-down list is now in columns, so all of it fits on the page.

**Adverts in the local language**
- At a ground abroad all the boards are in the home club's language, in Spanish, French, German, Italian, Portuguese, Dutch, Swedish, Danish,
  Norwegian, Polish, Czech, Croatian, Turkish and Greek (in our letters). Other countries still have English ones.
- That goes for European away matches too: the boards and the fans used to go by your own country.

**Half time**
- TEAM CHANGES shows a picture of the tactic: where each player stands going forward, and where he drops back to without the ball. Point at
  another tactic with the mouse to see it before you choose it.

**LAN**: both players need the same version, so both need 1.3.21.

## Also new, from 1.3.20

**LAN**
- The player who joins can kick properly: most of their taps on fire did nothing, so the ball stuck to the player's feet.
- Much less waiting over Wi-Fi: one lost packet no longer holds up everything after it.
- The delay between the two computers is always shown in the top right corner ("LAN 12 MS").

**New tactics** (Options > Rules turns them off)
- 5-3-2 SWEEPER: a midfielder drops behind the back four. 4-4-2 WIDE: the wingers stay out by the touchlines and further up.
  4-2-4 WINGS: the wingers join the forwards, and come back when the other side has the ball.
- Computer teams still play only the original's four tactics.

**Assistant** (Options > Rules turns him off)
- Before a match and at half time he can suggest a tactic, and at half time substitutions. Agree to what you like. He isn't there in LAN or
  two-player matches.

**Career**
- Too many injured? Under-21s come up when you have fewer than 14 fit players or no fit goalkeeper. They're made up. Keep the good ones for
  good from their PLAYER page; the rest go when the season ends.
- NOT FOR SALE, on the squad page and a player's page: no club bids for him or asks to borrow him. Choosing a player on the squad page
  says which clubs are watching him.
- Own goals in your players' stats (past seasons show "-").
- YOUR SEASON GRAPH on the TABLES page: your place in the table after each match.
- Other clubs' budgets are no longer shown, and the countries in the transfer lists no longer say ABROAD.

**Matches**
- Fewer injuries from fouls: about a third as many. Options > Rules has the original's rate.
- Match ratings: everyone loses half a point for losing by three, and a point for losing by four or more.
- The home team is always named first, also when you play away.

**Put right**
- Changing tactic during a match did nothing. It works now.
- A defender could be given an own goal without touching the ball.
- Players hurt through tiredness were missing from the match report.
- At the other side's free kicks, corners and throw-ins, the name at the top was your player's, not the taker's.
- Two own goals by one player now read "(5 OG, 22 OG)".

## Also new, from 1.3.19

**Menus that move a little**
- The menu backgrounds have small animations in places: stars twinkle and the odd one shoots across the sky, clouds drift, the sun glows,
  birds fly over, cameras flash in the big grounds, and some scenes have their own (northern lights, fireworks, rain with lightning,
  snow, the sea glinting, chimney smoke, a city's lights). Options > Menu animation turns them off.

**Substitutions show ratings**
- The substitution panel now shows each player's overall rating, and for those on the pitch their fitness and their rating in this game.
  When your player is hurt and you choose who comes on, you see the substitutes' ratings.

**More adverts**
- About 40 more advertisers on the big grounds' boards and 30 more local firms on the smaller grounds' painted boards. Every name is made up.
- A small ground keeps a few regular sponsors, but most of its boards change from one match to the next. Before, a ground had the same
  boards every time.

**Put right**
- A throw-in or goal kick that dropped at its taker's own feet couldn't be played by anyone. The taker can't play it twice (the rule
  in Options > Rules), and nobody else was near. Now, once the ball has lain still beside him for a little under a second, he may play it.

## Also new, from 1.3.18

**Sharing saved goals**
- Save a goal while its replay is on (S, or X on a pad), then Replays > OPEN FOLDER and send the .replay file to a friend. It's small and isn't
  a video: they need Goals! and their own disks.
- Drop a .replay file on the game's window, at the menus, to watch it. S or X keeps it on the Replays page. Several dropped at once are all added.
- The file now has your teams' names, kits and players in it, so a career goal looks the same on a friend's computer. Nothing from the original
  disks goes in it.

**Put right**
- A career goal was shown with the wrong teams on the Replays page.
- A second-half goal was shown the other way round from how you saw it.
- After watching a replay, Single Match had the replay's teams instead of yours.

Your friend needs 1.3.18 or later too: an earlier version opens the file, but shows a career goal with the wrong teams. Dropping a file has not been
tested on Linux yet.

## Also new, from 1.3.17

**LAN friendly finds games by itself** (Extras > LAN friendly)
- When someone on your network is hosting, their game appears in a list: choose it to join, with no address to type.
- Save friends: type an address once, give it a name and press SAVE FRIEND. The list then says when that friend is hosting. This is meant for
  friends elsewhere too, with your computers joined by an app such as Tailscale.
- A game on another version is listed but can't be joined, and says why.
- STOP HOSTING, a message when nobody answers, and one when the other player leaves before the start.
- While you are hosting and waiting, computers that ask are told your teams, the game's version and your computer's name.

If Windows asks about the firewall, allow the game (UDP ports 24680 and 24681). Both players need the same version, and 1.3.16 or earlier isn't found.

## Also new, from 1.3.16

**Fixed** (found by another long test, with Options set at random and LAN matches between two copies of the game)
- LAN matches went out of step at the first goal: the two computers then showed different matches.
- LAN: "The other player has left" could appear while a player was still looking at the team sheet.
- Some matches ran very slowly with Best eleven and the team sheet both turned off.
- A career club could be left without a goalkeeper. You can't sell, list or lend your only one now, and a club that has none gets one from
  its youth team in the summer.
- The Manager and History pages didn't open properly after going down out of the last league with Non-league turned off.
- The half-time and full-time pages called your team HOME in away matches.

## Also new, from 1.3.15

**Fixed** (found by playing hundreds of seasons, leagues, cups and tournaments, and whole matches from kick-off to full time)
- Leaving a match with Esc could spoil a career, league, cup or tournament: the next match you played, even a friendly, was recorded as
  the result of the one you left. The match now stays to be played, and you go back to its page.
- A penalty shoot-out after two legs started with one side ahead, because the first leg's goals weren't counted.
- A player who scored and was later substituted lost his goals to the substitute, in the match report and the career's top scorers.
- Two players of the same name in one team shared goals, cards and ratings. The second is now called "II".
- A career squad short of players could start two or three goalkeepers.
- Teams could still be in the same colour after changing kit, such as Newcastle all in white at Tottenham.

A result already recorded wrongly in a career can't be put right.

## Also new, from 1.3.14

**Picking your team**
- PICK PLAYERS shows the starting eleven on the left, in green, and on the right the substitutes, in gold, with anyone not in the squad
  below them. The career's squad page has the same three groups.

**Match ratings**
- Defenders and midfielders get more for passes, tackles and assists, and a goal is worth a little less to a forward, so the scorers no
  longer always come out on top. Cards cost a player too.
- Assists are counted, in the matches you play and in the other results.

**Players' and clubs' figures** (career)
- Stats > Your players: your players from the best average rating to the worst, with goals, assists, tackles, passes and clean sheets.
- HISTORY on a player's page: his matches, goals, assists and average rating, season by season.
- Stats > Your season, or SEASON on any club's page: home and away records, runs, best players, and a graph of the club's place in the
  table after each match. You can look back at your own earlier seasons.
- The lists of the best players can be shown by position.

**Awards** (career)
- The Ballon d'Or, each October, for the season before and the summer's tournament. The first is in October of your second season.
- Player and manager of the month come out when the month is over, and past seasons' awards can be looked up.
- The manager of the season is the one who did best against what his squad promised, not always the champions'.

**Crowds**
- Good clubs with small grounds fill them, and a big club's visit brings more people: Brentford v Tottenham is all but sold out.

**Fixed**
- Right-clicking a player in PICK PLAYERS could show another player's statistics.
- In the original menu style, the text under a list covered its last row.

Careers you've already started carry on and get all of this. Seasons finished before 1.3.14 have no assists or tackles.

## Also new, from 1.3.13

**Who's watching your players** (career)
- A player's page says which clubs are watching him ("WATCHED BY ASTON VILLA, LEEDS UNITED AND 3 MORE"), the squad marks him
  INTEREST, and the career page names the most watched in and just before a window. A bid for him comes from a club watching him.

**Selling, as in real life** (Options > Teams > Transfer talks)
- SELL shows what he's worth and what we'd ask. Set your own price, higher or lower, then put him on the transfer list. Lower it
  later if nobody bids.
- A bid for a player you hadn't listed: accept it, turn it down, or ASK FOR more (CHANGE ASK picks the price). The club may come
  back nearer your price, and others watching him may bid too, until the window shuts.
- Loans: choose to January, to the end of the season, or either. Clubs say how much of his wages they'd pay (all, half or none);
  ask for more and they may come back paying more. You pay the rest of his wages while he's away.
- The player page says what his agent asks for: how many years and at what wage.
- You can't sign a player whose wages your club couldn't pay to the end of the season.

## Also new, from 1.3.12

**Transfers that take time** (career; Options > Teams > Transfer talks, off for deals at once as before)
- SELL puts a player on the transfer list, LOAN OUT on the loan list. On his page you see what he's worth and set your asking
  price, with how keen clubs will be.
- Over the window clubs may bid, usually under your price. Turn a bid down and the club may come back with more, or not at all.
  Price him too high and nobody comes.
- Clubs that would play a player on the loan list ask for him.
- Your bids are answered after the day's matches: accepted, or turned down with the price they'd take, which you can pay.

**Contracts when you buy**
- A player says how long a contract he wants. FEWER YEARS and MORE YEARS change your offer: longer costs more a week, and so does
  going against his wish. Too far from it and he won't sign.

**Rivals** (Options > Teams > Rivals)
- Derby rivals, such as Arsenal and Tottenham, hardly ever sell or lend each other players.
- A player who leaves a club won't join its rivals for a season or two; later on he might, as memories fade.

**New signings**
- A player who has just joined a club won't talk about leaving or be lent out. One signed in January stays until the next January.

## Also new, from 1.3.11

**Quicker career menus**
- The career's pages open and move at once: the career page and most others drew far more slowly than they should have.
- The first look at the transfers no longer stands still for a second: the leagues abroad load while you're on the career page.

**Easier with a joypad**
- In a list, going down past the last row (or up past the first) moves on to the buttons there, and back takes you to the row you left.
- Left and right stay within one row of buttons; LB and RB go a page up or down.
- One push of the stick moves one step (it could jump several).
- After a choice the highlight stays where it was, and coming back to the career page puts it on the button you left by.
- The highlighted row is easier to see, and a line at the foot of the lists says what the buttons do.

**Fixed**
- Two players with the same name at one club shared their bans and injuries. In new careers the second is called "II".
- A player who has only just joined a club no longer says he wants to leave it.

Careers from earlier versions carry on as before (25 of them tried, from 1.3.4 on).

## Also new, from 1.3.10

**Fixed**
- A very good player's page could say both that he wants to leave his club and that he wouldn't leave it. He stays, and now it only says so.
- "Wouldn'T", "Won'T" and "Don'T" in the menus are now "Wouldn't", "Won't" and "Don't".

Careers you've already started get both fixes straight away.

## Also new, from 1.3.9

**After a goal**
- The fans who ran down to the boards are gone: they were too easily taken for stewards. Paper is still thrown from the stand, and you can
  turn that off in Options.

**Contracts and free players** (careers with contracts)
- Very good players no longer go a season without a club, or sign for a small club for next to nothing.
- The free players at the start of a new career are no longer as good as your first team.
- Nobody signs a new contract for less than he is paid now, and a player's page says how long he would sign for.

**World Cup, Euros and Africa Cup of Nations**
- Injured and banned players no longer score, get booked or win man of the match in results you don't play.
- A match's injuries are still in its report after you save and load.

**Leagues abroad**
- A club's second team can't play in the same division as its first team, or above it, and isn't in the national cup.
- Relegated clubs in France, Germany, Italy and Spain go into a regional division near them. The lowest divisions can change in size for it.
- In divisions with an odd number of clubs, nobody has more than three home or away matches in a row.
- Clubs near the bottom of a country's lowest division get enough prize money to cover a normal squad's wages. Many ran into debt before.
- New careers: the smallest clubs start with enough money for their first season's wages, and no player is in both a club's first and
  second teams.

Careers you've already started get the fixture, second-team and regional fixes from their next season.

## Also new, from 1.3.8

**Start at the bottom** (2026/27 career, England)
- The National League, National League North and National League South are now played in full: tables, play-offs, promotion and
  relegation. You can take a job at any of their 72 clubs and try to climb to the Premier League.
- Their players are part-timers on small wages, and the clubs sign only free players. Money comes from your league place, the
  gate and the cups: a good FA Cup run can pay for a better team.
- The FA Cup starts with the third qualifying round, so these clubs have to earn their place in the first round.

**The bottom abroad too** (new careers)
- France, Germany, Italy, the Netherlands and Spain now have their divisions down to the fourth level: France's Ligue 3 and National 1,
  the five Regionalligas, Serie C and D, the Tweede and Derde Divisie, and the Primera and Segunda Federacion. Take a job at any of
  their clubs, go up and down, and play in the national cup.
- Italy's clubs have their own players; the others' are made up. Some groups are short of a few clubs, and there are no play-offs.

**Contracts** (new careers in every country)
- Every player has a contract, from one to five years. The longer it has left, the dearer he is.
- When it ends he can leave for nothing, so offer the players you want to keep a new one in time. They will ask for better wages.
- Transfers > **Free players** lists those without a club. They can join at any time of the season for a signing-on fee.
- You can release a player by paying part of what is left of his contract.
- Most clubs won't sell a first-team player in January, and those who do want more for him.

**Finding players** (2026/27 career)
- Transfers > **View clubs**: look through the clubs a division at a time, the leagues abroad too. Choose a club to see its players with their
  ages and prices, then a player to see him and make a bid. Typing a club's name in the search finds the club as well as its players.
- A player's page shows all eight of his skills at the top. Free players have a page too.
- Transfers > **Skills & filters**: look for players by any skill, such as pace of 180 or more, and by age, or sort the list by a skill. The
  list then shows those skills. Both look through the leagues abroad as well.

**Menus**
- Hold up or down on the D-pad, the stick or the keyboard and the list keeps moving, faster after a moment.

**Steam Deck**
- Corners and crosses at big grounds should run more smoothly, most of all by the curved corner stands, which took the most work to draw in
  1.3.7. The crowd there now takes under a fifth of the work, and the goal nets less too. The pictures are the same.
  It was measured on a PC, not on a Deck, so please say how it runs.

**Fixed**
- Stewards don't celebrate goals.
- Money in other countries suits the country. Small Scottish clubs ran into debt whatever they did, and clubs in small countries like
  Wales were paid the Premier League's prize money.
- League tables in a career show again who goes up, who is in the play-offs and who goes down: the colours were missing.
- League fixtures take turns at home and away. Before, a club could have ten or more home matches in a row.

Careers you've already started stay as they are, without contracts or the new divisions. The fixes do reach them, the fixtures
from their next season. Options > Teams and career turns either of the new things off for new careers.

## Also new, from 1.3.7

**Stadiums**
- Stands behind both goals at every ground, and corners where the fans follow the bend. Most big clubs have a curve, some grounds go
  straight across, and some smaller ones are open there. In a career you can fill in a corner, and you see it in your matches.
- Small non-league grounds: a few rows of seats, the odd broken one, and round them car parks (cars, the odd van or
  minibus), changing rooms and trees.
- The stands go by the size of the ground: three full tiers from 60,000 seats, two from 35,000, one below that. Some small clubs and
  reserve sides no longer have a giant's stadium by mistake.
- Less rust on many of the old roofs.
- The main stand's shadow is one clean shape that stays on the grass.

**Non-league clubs**
- The FA Cup's first round has clubs from the sixth and seventh tiers, and the cups of seven other countries have their small clubs too.
  Their players are made up.
- The National League and the two tiers below it can be picked for single matches and for your own leagues and cups.

**Pitches**
- About half the non-league pitches are green. The others are worn, muddy, or muddy only in the goalmouths and the centre circle. All
  have a few small bumps.
- Only non-league pitches have bumps. The option for bumpy pitches at small league grounds is gone.
- The ball feels it: it skids when wet, bare patches are hard and quick when dry, and wet mud is slow. You can turn this off in Options. It is always off in LAN
  matches.

**Crowd and sound**
- Non-league grounds are quiet, with birds in the background, a little chatter and some applause. There are no big-crowd sounds.
- When you hear applause, you see most of the crowd clapping.
- A louder goal cheer at small grounds, and the odd "boo" in the middle of a game is gone.
- You can add your own music for the menus: Options > More options > Sound.

A career you've already started gets the small clubs in its cups from its next season. The Welsh cup's need a new career.

## Also new, from 1.3.6

- The menus show a pixel-art stadium, a different one each time you start the game. Options > Menu background has the other choices. If
  you have already chosen a background, yours stays.

## Also new, from 1.3.5

- The players' goal celebrations are back as they were before 1.3.3: no waving arms or jumping drawn over the players, and three
  team-mates run with the scorer instead of six.

## Also new, from 1.3.4

**Fixed:** on the very first run, after you imported your disks, no match worked until the game was restarted.

**Your job as manager** (2026/27 career)
- Good seasons raise your reputation, and bigger clubs in the same country may ask you to manage them, in August or January.
- A long bad run brings a warning and then the sack. Relegation can cost you your job too. Out of work, you wait for a club to ask.

**Summer tournaments**
- The World Cup, the Euros and the Africa Cup of Nations are played between seasons, with every score and group table to look at.

**Players**
- Real ages where they could be found. Each summer young players improve, older ones fade and retire, and youth players come through.
- Players who hardly play can lose rating and value. The career shows you who has improved and who needs games.

**Money and transfers**
- Clubs pay wages every week, and the budgets suit the size of the club.
- You and the other clubs can buy from and sell to the eight strongest leagues abroad.
- The best players rarely join a rival, clubs hold on to their stars, and the biggest clubs go for the best players.
- New seats are dearer and rarer: none in your first two seasons, nor within five seasons of the last.

**Leagues and Europe**
- The strongest clubs abroad are now as strong as they should be, in their own leagues and in the European cups.

Each big change has a switch in Options > Teams and career. Careers you've already started carry on, but the new club strengths only come in
a new career.

## Known issues

- The career's changes have been tested over many seasons of quick results and with matches played by a script, but hardly by hand: say if anything looks wrong.
- Leagues abroad have no play-offs. Scotland's and Wales's lower divisions are not in the game yet, only their clubs in the cups.
- The contract lengths and the non-league players are made up, and so are the figures of players in leagues abroad (from the real scores).
- Where clubs abroad play, and how high second teams may go, are from memory, so a few may be wrong.
- If you change clubs in mid-season, your record counts the new club's whole season.
- Aiming a free kick at a post or the bar and trying to curl or dip it has been reported to get stuck. If it happens, say what was on
  the screen.
- For a LAN match, both players need the same version. 1.3.19 was laggy between a PC and a Steam Deck. 1.3.20's changes have been tested between two
  copies on one PC with a made-up poor Wi-Fi link, not yet between two computers or over Tailscale.
- The new tactics were tried in computer matches only, so they may do better or worse with you playing.
- The game may now and then crash as it closes. It has only been seen in automatic tests, and no saves were harmed.
- 1.3.7 slowed down on the Steam Deck at corners and crosses. 1.3.8 and later should be better, but have not been tried on a Deck yet.
- Player 2's side still picks its own injury substitute.

- A career lets you put an outfield player in goal without a warning. Check who has shirt 1 in SQUAD.

## Credits

- The original Goal! (1993) was created by [Dino Dini](https://en.wikipedia.org/wiki/Dino_Dini%27s_Goal)
  and published by Virgin Games.
- Crowd recordings from Freesound, cut, layered, faded and changed in volume and speed for the game:
  - [Football-crowd-near-miss-from-freekick](https://freesound.org/s/196464/),
    [Football-crowd-GOAL](https://freesound.org/s/196461/) and
    [Football-crowd-Cheer+Jeers](https://freesound.org/s/196463/) by paulw2k, and
    [Crowd reactions in little stadium Nantes France MS](https://freesound.org/s/778329/) by
    YannSauvin: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  - [Football Crowd - Near miss Ooh 3 - Southampton Vs Hull at Saint Mary's Stadium](https://freesound.org/s/237682/)
    by Quistard: [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
  - [City Park ambience Casinotuin Ht 190610_0025](https://freesound.org/s/608893/) by
    [klankbeeld](https://freesound.org/people/klankbeeld/):
    [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  - [Efx gol](https://freesound.org/s/182799/) by audiosmedia,
    [Crowd screaming GOAL during the soccer game Mexico-Holland](https://freesound.org/s/241630/) by
    felix.blume, [noise#01](https://freesound.org/s/39733/) by huubjeroen and
    [Ambiance_Countryside (Brids, Farming, Wind)_Binaural](https://freesound.org/s/627061/) by KaleidacousticsAudio: public domain (CC0).
- Other crowd recordings: sound effects obtained from ZapSplat (https://www.zapsplat.com).
- The 2026/27 squads: World 2026-27 by Davide Lorigliola ([SWOS 96/97 Mod](https://github.com/aminta/swos-9697-mod)), converted by
  Ben Baker for [OpenSWOS](https://github.com/benbaker76/OpenSWOS); [their notes and sources](https://worldofswos.com/static/openswos/README.txt).
- Players' birth years: [Wikidata](https://www.wikidata.org), public domain (CC0).
