# Goals! 1.3.34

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

## New in 1.3.34

**Man of the match**
- A player who scores three or more is now man of the match if his team wins or draws, even if someone else is rated higher. It counts in the matches you play and in a career's other results.
- If two players manage it, the one with more goals gets it. Matches already played keep the award they had.

**Added time on the clock**
- The clock now runs on when the ball is out, and the time comes back as 45+1, 45+2. It was there before, but off. Each half lasts as long as it did.
- If you'd rather the clock stopped, as in the original: Options > Rules and cards > "Added time on the clock". If you've changed that setting yourself, it stays as you left it.

**The crowd**
- The crowd no longer goes "ooh" at shots well wide. The limit is now about 6 yards from the post; it was about 11.

New in 1.3.33, if you missed it: more shots and saves off the woodwork, and goalkeepers with their own skin colour. See [that version's notes](https://github.com/G0nz0uk/Goals/blob/master/docs/release-notes-v1.3.33.md).

Careers you've already started carry on. If yours is from before 1.3.31, read [that version's notes](https://github.com/G0nz0uk/Goals/blob/master/docs/release-notes-v1.3.31.md) too: your owners now take a
share of the money each summer, and there's a switch for it in Options > Teams and career.

**LAN**: both players need the same version, so both need 1.3.34.

## Known issues

- The new shots and tips off the woodwork have been measured in computer matches, not yet played by hand: say if there are too many or too few.
  There were about one in ten fewer goals in 120 computer matches with them on, though some of that may be chance.
- Goalkeepers' hair is always black in a match, whatever it is in the menus.
- The finances, the owners and the other clubs' boards have been tested over many seasons by scripts, in 55 countries, but not yet played by hand. Say if managers change too often, or
  the owners take too much. All their figures are made up.
- In some small leagues abroad, the lower Dutch divisions above all, many clubs are short of money every season.
- The changing weather, the heated pitches and the new building work have been tested by scripts, not yet played by hand.
- Some ground sizes are from memory, and about 180 small clubs' are guesses. Say if one looks wrong.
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
- UEFA hasn't published all the rules of the Nations Series from 2028/29, so who goes up, down and through then is made up, and so is the draw for the play-offs.
- The Nations Series and the board's new memory have been tested over many seasons by a script, but hardly by hand.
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
- Ground sizes: mostly from [Wikipedia](https://en.wikipedia.org)'s league pages and lists of stadiums, December 2026.
- Players' birth years: [Wikidata](https://www.wikidata.org), public domain (CC0).
