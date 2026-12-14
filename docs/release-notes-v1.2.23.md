# Goals! 1.2.23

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

## New in 1.2.23

**Set pieces**
- Fixed: in the second half, and when practising at the bottom goal, the aim controls for free
  kicks, corners and throw-ins worked backwards (up lowered the power, left and right turned the
  aim the wrong way). The stick now works the same at both ends.
- How to hit a fast free kick: the kick starts at loft 25 and power 400, which goes over the
  bar. Hold fire for more than half a second and push the stick down to lower the loft to about
  5-10. Let go of fire (nothing happens after a long hold), push up for full power, aim with
  left/right, then tap fire quickly to shoot. It reaches the goal about twice as fast as a chip.

**Practice**
- Both penalty practices now have a small crowd: four rows of seats, no roof. The crowd's
  sound is on, so goals get a cheer.

**Grounds**
- LED boards remade: a fine grid between the LEDs, and 12 made-up adverts (holidays, a
  pizzeria, sportswear, cola, a film, an album, a game, books, fashion, lager, a phone network,
  an energy drink), each with a little animation. Two alternate along the boards, with a new
  pair wiping across every few seconds; the club's welcome and the score in between; GOAL!
  after a goal. None are real brands.
- Each ground has its own stand shadow: how far it reaches, and its shape: a straight edge, a
  stepped edge from roof sections of different heights, or a see-through roof with its frame
  casting slanting bars of shade.
- The photographers and TV camera behind the goals are gone, with their option.

## Known issues

- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- Please report if free kicks still go wrong; the reversed controls above were the likely cause.
