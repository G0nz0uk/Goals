# Goals! 1.3.7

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

## New in 1.3.7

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
- The English Cup's first round has clubs from the sixth and seventh tiers, and the cups of seven other countries have their small clubs too.
  Their players are made up.
- The Non-League Premier and the two tiers below it can be picked for single matches and for your own leagues and cups.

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
- After a goal the stewards and police stand and face the crowd instead of running after the fans at the boards.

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
- The World Finals, the European Finals and the African Finals are played between seasons, with every score and group table to look at.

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

- The career's changes have been tested over many seasons of quick results, but hardly played by hand: say if anything looks wrong.
- The clubs promoted from the Non-League Premier are drawn at random, and leagues abroad have no play-offs.
- If you change clubs in mid-season, your record counts the new club's whole season.
- Aiming a free kick at a post or the bar and trying to curl or dip it has been reported to get stuck. If it happens, say what was on
  the screen.
- For a LAN match, both players need the same version.
- The new stands, pitches and crowd have only been tried on Windows so far: say if the Steam Deck or Linux is slow or looks wrong.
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
