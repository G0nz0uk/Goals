# Goals! 1.3.22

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

## New in 1.3.22

**Your goalkeeper**
- In a career, an outfield player can no longer be swapped into goal while a goalkeeper is fit to play. A career saved with one there gets
  its best fit goalkeeper back when it's opened.

**Players in and out**
- IN AND OUT, on the SQUAD and TRANSFERS pages, lists everyone who joined and left your club, with the other club, the fee or loan, and
  what you spent and received. Earlier seasons are there too.

**Latest scores at half time**
- In a career match, LATEST SCORES at half time shows how the day's other matches stand, your own division first, with the scorers. The
  final results follow on from them.

**Your job**
- Going through a bad run, the papers name managers who could take your job. It's only talk.
- A new career starts with a lower reputation, 60 of 100 at the very strongest club, so you have to earn World Class. Careers already
  started keep theirs.
- After the board's warning, a manager with a good reputation gets more matches to put things right (up to 8), and an unknown one fewer (3).

**On the pitch**
- The board behind the top goal was half hidden and never an LED one on dry, wet, muddy and Wembley pitches, in the up-and-down view. Fixed.
- Marcos Senesi has dark hair; Lucas Bergvall and Antonin Kinsky are blond.

**LAN**: both players need the same version, so both need 1.3.22.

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
