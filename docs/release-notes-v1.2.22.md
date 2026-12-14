# Goals! 1.2.22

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

## New in 1.2.22

**Grounds**
- LED boards at the big clubs' grounds: a welcome to the home ground, the score, the clubs'
  colours, and GOAL! flashing in the scorers' colours. Option in Looks.
- Photographers and a TV camera behind each goal, facing the pitch; the flashes go off after a
  goal at that end. Option in Looks.
- Floodlight pylons cast long shadows across the pitch on sunny days (with the stadium shadow).
  Option in Looks.

**Crowd**
- Flags in the crowd come in three sizes and four designs: halves, stripes, a badge, or the
  club's name on a band.

**Weather**
- The weather can change during a match: a passing shower on a dry day (the sun goes in), or
  rain or snow stopping part-way through. It's the same each time for the same fixture. The
  pitch plays as it started. Option in Looks ("Weather changes during a match", with Weather on).

**Set pieces**
- Corner aim colours: the aim dots at your corners turn green when the cross drops into the
  box, white when short or off line, red when too long. Better passers get a wider green zone.
  Option in Rules.
- Tip for free kicks: for a harder shot, hold fire and pull the stick down to flatten it, then
  push up (without fire) for more power. Green only means it reaches the goal under the bar, so
  a soft chip can be green too.

**Fixes**
- An injured player going off no longer flickers: he gets up first, then hobbles off.

## Known issues

- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- Free-kick practice "goes wrong sometimes": not found yet in testing.
