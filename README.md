# Goals!

A fan-made port of Goal! (Amiga, 1993) for Windows, Linux and the Steam Deck, with today's teams and a career.

It was written by Claude, Anthropic's AI, using Claude Code. It is unofficial: not made, endorsed or supported by the original
game's authors or publishers. It was made for my own use, but anyone with their own copy of Goal! is welcome to use it.

![A Merseyside Red corner, in a big stadium](docs/images/match.png)

![A Fourth Division match at Humber Mariners](docs/images/league-two.png)

![A non-league match on a muddy village ground](docs/images/non-league.png)

## What's in it

- **The original's football**, with a modern look or the old one.
- **Your own tactics:** put each player where you want him, with the ball and without it.
- **A 2026/27 career:** transfers, contracts, cups, Europe and job offers, from non-league to the top.
- **Leagues and cups** of your own, or a country's: the English Cup, or England's divisions with promotion and relegation.
- **Tournaments:** the World Finals, the European Finals, the African Finals and the Nations Series.
- **Two players** on one computer, or over LAN.
- **A team editor** for every team and player. The clubs, leagues, cups and players have names of the game's own;
  [use yours](docs/EDITING-TEAMS.md) if you like, one at a time or from a spreadsheet.

![The career page, with Munich Red](docs/images/career.png)

![Move players: put each player where you want him, in attack and in defence](docs/images/move-players.png)

![The World Finals, with Spain](docs/images/world-cup.png)

## What you need

**Your own copy of Goal! for the Amiga** (v1.1, both disks): `.adf` disk images, a WHDLoad install (`.lha`, `.lzh` or `.zip`) or an `.hdf`. None of the
original game is included. It is read from your disks on your own computer, and never uploaded or shared.
[Which files work](docs/INSTALL.md)

## Install

Download the newest version from the [Releases page](https://github.com/G0nz0uk/Goals/releases).

- **Windows:** double-click `Goal-v2.exe`. If Windows warns that it doesn't know the program: More info > Run anyway.
- **Linux:** make `Goal-v2.x86_64` executable (`chmod +x Goal-v2.x86_64`) and run it.
- **Steam Deck:** use the Linux file and add it to Steam: [step by step](docs/STEAM-DECK.md).

The first time, put your Goal! files in Downloads and press **Find my Goal! files**.

**A new version:** put the new file in place of the old one (on Linux and the Deck, make it executable again). Your saves are kept.

## Controls

![What each button of the pad does in a match](docs/images/controller.png)

| | Pad | Keyboard |
|---|---|---|
| Run | left stick or d-pad | arrow keys or W A S D |
| Shoot, pass, tackle | A | Space or K |
| Chip or lob | B | L |
| Through ball (an option, off to begin with) | X | J |
| Bicycle kick (an option, off to begin with) | Y | I |
| Substitutions and tactics | Start | U |
| Replay | Y | Enter |
| Leave the match | View | Esc |

## Help

- [How to play](docs/HOW-TO-PLAY.md): every control and move, two players and LAN
- [The career](docs/CAREER.md)
- [Editing teams and players](docs/EDITING-TEAMS.md)
- [Installing: more help](docs/INSTALL.md)
- [For developers](docs/DEVELOPERS.md)

**Something wrong in the game?** [Report it](https://github.com/G0nz0uk/Goals/issues/new), and say what you were doing and which version you have.

**A player or team out of date?** [Send a correction](https://github.com/G0nz0uk/Goals/issues/new?template=team-or-player-correction.yml).
Corrections are checked, and the ones accepted go into a later version.

## Credits

- The original Goal! (1993) was created by [Dino Dini](https://en.wikipedia.org/wiki/Dino_Dini%27s_Goal)
  and published by Virgin Games. Neither has any part in this port.
- Written by Claude (Anthropic's AI) using Claude Code: a fan-made, unofficial port of Goal!
  (Amiga, 1993).
- The 2026/27 squads in the builds: World 2026-27 by Davide Lorigliola
  ([SWOS 96/97 Mod](https://github.com/aminta/swos-9697-mod)), converted by Ben Baker for
  [OpenSWOS](https://github.com/benbaker76/OpenSWOS); ratings and changes since by this game's owner. As
  [their notes](https://worldofswos.com/static/openswos/README.txt) say, they draw on Transfermarkt (squads, values,
  coaches), the EA SPORTS FC ratings (skills), Wikipedia's contributors (kits,
  [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)) and Wikidata (CC0).
- Ground sizes: mostly from [Wikipedia](https://en.wikipedia.org)'s league pages and lists of stadiums, December 2026.
- Players' birth years: [Wikidata](https://www.wikidata.org), public domain (CC0).
- Captains: [premierleague.com](https://www.premierleague.com), [bundesliga.com](https://www.bundesliga.com), [Khel Now](https://khelnow.com) (the 2026 World Cup's) and
  [Wikipedia](https://en.wikipedia.org)'s 2026/27 season pages, December 2026.
- More crowd recordings in the builds, from Freesound, cut, layered, faded and changed in volume and speed for the game:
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
- The menu music in the builds was supplied by the owner of this repository. It isn't in the repository itself.
- Crowd recordings in the builds: sound effects obtained from ZapSplat (https://www.zapsplat.com).
  Their licence doesn't allow sharing the sound files themselves, so they are only inside the
  builds, not in this repository; built from source, the game uses its own generated crowd.

## Licence

The code in this repository is under the [MIT licence](LICENSE): use it, change it and share it, as long as you keep the notice.

It doesn't cover, and gives no rights to:

- The original Goal!: its name, graphics, sounds, data and code belong to their owners. None of its files are here.
- The squads, ratings, crowd recordings and music in the released builds. They have terms of their own: see Credits.
