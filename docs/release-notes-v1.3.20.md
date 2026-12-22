# Goals! 1.3.20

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

## New in 1.3.20

**LAN**
- The player who joins can kick properly: most of their taps on fire did nothing, so the ball stuck to the player's feet.
- Much less waiting over Wi-Fi: one lost packet no longer holds up everything after it.
- The delay between the two computers is always shown in the top right corner ("LAN 12 MS").
- **Both players need 1.3.20**: it can't play LAN with an earlier version.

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
