# Goals! 1.2.28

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

## New in 1.2.28

**Fixes**
- Choosing an injured player's substitute works. In 1.2.27 picking a player did nothing and the
  menu stayed up, so the match couldn't go on.

**Changes**
- Leaving a match (Esc, or Back on a pad) asks "QUIT THE MATCH?" first: fire (A) leaves, Esc,
  Back or B carries on.
- Smaller crowds at smaller grounds. How full a ground is goes with its size (a big stadium
  80-100%, a small ground a quarter to a half), with empty seats and the fans in groups through
  the stand. The match report's attendance is the same figure.
- The crowd is as loud as the number of people there: a few hundred are much quieter than a full
  big stadium and sing less often, and the goal roar is quieter at a small ground too.
- The size of the ground goes with the home club's capacity (before, with the human side's
  players), and its roof colour with the home side's kit.

**Tip:** to curl a shot from the edge of the box into a corner, turn on "Curl shots" (Options,
Rules). With the original game's curl, a shot from the middle bends only if the stick is held for
about a tenth of a second: shorter and the keeper saves it, longer and it goes wide.

## Known issues

- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- A few fans may still sit on the dark wall just below the tunnel.
- Player 2's side still picks its own injury substitute.
