# Goals! 1.2.20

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

## New in 1.2.20

- **Penalty keepers guess.** The computer's keeper no longer waits to see where your penalty
  goes. As the kick is struck he picks left, right or the middle; better keepers pick the right
  way a little more often. Pick wrong and he dives the wrong way (or stands still), so a
  well-taken penalty usually scores. In a test, 69% of penalties went in, against 36% with the
  original's keeper. An option in Rules ("Penalty keepers guess"), on by default.

## Also new (1.2.19, not released on its own)

**Practice**
- Practice and Arcade Challenge now use the Single Match screen to pick the teams, instead of
  the old "Choose teams" screen.
- New: **Saving penalties**, where the other side takes penalties at your keeper.
- In the set-piece practices, a ball going out or a goal goes straight to the next kick
  (no corners or kick-offs), and the free kicks are all outside the box.
- Practice is played on a training pitch: no stands, no crowd, no advertising boards, just a
  fence round the grass. The referee is a coach in a training top.

**Free kicks**
- The aim dots change colour as you aim a free kick at goal: white if it's too short, green
  when it's on target with the right power, red when it's too powerful and over the bar,
  blending smoothly from one to the next. A good free-kick taker has a wide green zone, a poor
  one a much narrower one.
- Bending and dipping a free kick is easier: the stick has twice the effect, for longer. Both
  are an option in Rules ("Free-kick bend and dip"), on by default.

**Replays**
- Press the kick button to skip a replay (at full time, on to the next goal's highlight).

**Grounds**
- Some older, smaller grounds have rusty metal roofs with puddles on them, and some metal roofs
  have glass skylights.
- The roofs' shadows on the stands vary from ground to ground.

**Sound**
- A child's scream taken out of one of the background crowd recordings.

**Menus**
- At half time, CONTINUE is now highlighted straight away (it wasn't, in 1.2.18).

**Editing teams**
- A player's overall rating (Ovr) can now be typed into in Edit Teams, and in the spreadsheet's
  "overall" column. Changing any of his skills or his position still works it out again from
  his skills.
- IMPORT on the Export and import teams page now reads every .csv file in your Goals folder,
  so you can share a whole set of edited teams, or the full export, in one go.

## Known issues

- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- A couple of crouching keeper poses may still show a little green in a coloured kit.
