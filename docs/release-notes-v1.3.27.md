# Goals! 1.3.27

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

## New in 1.3.27

**Make your own tactics: put your players where you want them**
- Two pitches show your team: one for when you have the ball, one for when the other side has it. Drag a player with the mouse, or pick him up with the pad, and put him where you want him. That's where he'll head for in the match.
- Want your winger tight to the line in attack and back helping his full-back in defence? You can now.
- Press **MOVE PLAYERS** on Pick/View Teams, on the career's Team & Tactics page, or under Team Changes at half time. You can keep four tactics of your own, and they work over LAN too.
- Corners, free kicks and other restarts stay as in the tactic you started from, and the goalkeeper can't be moved.

**Career**
- Squad: click a player to see his skills, this season's figures and his past seasons. Team & Tactics there sets your team for every match.
- Selling and loans are under Transfers > Your Squad.
- Click the table or the fixtures on the front page to open the full page. Fixtures (new) shows the whole season and the cup rounds to come.
- Left and right now move between Exit, Play Match and Quick Result.
- From 2028 the African Finals is played in January, and the players picked for it, yours too, miss their clubs' matches until their country is out. To turn it off, use "African Finals in the winter" in Options.

**Matches**
- Good goalkeepers come out earlier.
- Fewer injuries, and seldom two in one side.
- The line about the wall and the stick at a free kick is gone. The stick still sets the wall.
- Van Helle is a little faster, and he and Mickmard are blond.

**Fixed**
- Continue at full time could open the match report again, or seem to do nothing while the result was saved.
- A corner could jump straight into the goalkeeper's arms, and a goal kick's ball could stay on its spot.
- Goals saved since 1.3.24 with the staff clapping didn't open again. They do now.

**LAN**: both players need the same version, so both need 1.3.27.

## Known issues

- Evening matches have not been tried on a Steam Deck yet: say if they run slowly.
- The closer dribbling has been measured in tests, not yet played by hand: say if it makes the game too easy.
- Most of 1.3.24's changes to play have been tried in tests and computer matches more than by hand: say if goals are now too few or too many.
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
- January is a guess for the African Finals of 2028 and later: its dates weren't known when this was made. How long players are away is made up too.
- The game may now and then crash as it closes. It has only been seen in automatic tests, and no saves were harmed.
- Player 2's side still picks its own injury substitute.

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
