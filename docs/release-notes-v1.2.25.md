# Goals! 1.2.25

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

## New in 1.2.25

**Ball bending**
- Free kicks now curl in a smooth, realistic arc (about 23 degrees at most) instead of hooking
  round. The dip is gentler too.
- New option "Curl shots" (Rules, off): a shot bends the same way as a free kick when you hold
  the stick to one side after shooting. Off, shots bend as in the original.
- Free-kick aim colours: green now also needs pace. A shot that would only roll slowly to the
  keeper fades to white. For a hard shot use loft about 5-10 and power 450-550.

**Keepers**
- Your keeper can roll the ball out: while he holds it, press fire to pass it along the ground
  to the team-mate you point the stick at (or the nearest one up the field). Leave it and he
  kicks it long as before. Option in Rules ("Keeper rolls it out", on).

**Grounds**
- Fixed: at clubs with a roof in their own colours and rust patches, fans were drawn all over
  the roof.
- LED advertising boards are now a choice in Looks: off, the big clubs' grounds, or every
  ground.
- The floodlight shadows have been removed.

## Known issues

- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- A few fans may still sit on the dark wall just below the tunnel.
