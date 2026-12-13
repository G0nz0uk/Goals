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

## Known issues

- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- A couple of crouching keeper poses may still show a little green in a coloured kit.
