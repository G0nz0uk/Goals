# Goals! 1.2.27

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

## New in 1.2.27

**Fixes**
- The animated crowd is back on the wet, muddy and Wembley pitches. There most of it had gone,
  leaving the original crowd. The snow and dry pitches find their crowd properly too.
- The LED advertising boards on the right-hand side now read the right way up.
- The full-time highlights show each goal going in at the end it was scored at.
- Possession is counted properly. Before, every loose ball and pass in flight counted for the
  away side.
- A keeper's rating now depends on what he did: a clean sheet with one save is about 6.8, not
  7.8.
- Free kicks: pushing the stick up straight after the shooting tap dips the ball instead of
  lifting the loft, and a lobbed pass before the free kick no longer stops it dipping.
- The keeper's shadow between his legs no longer flickers to kit colour.

**Changes**
- Long shots can be scored. From 15 yards or more out the keeper's reach is shorter, the more so
  the better the shooter (only with match tuning "v2", the default). With Haaland about 1 shot in
  5 goes in from 19 to 29 yards; from 34 yards the keeper still gets there. The computer's long
  shots are unchanged.
- When one of your players is injured, you choose who comes on (B or U lets the game choose).
- The ratings page shows each player's head, position, and an arrow with the minute he came on
  or went off. The player page is redone, with time on the ball in match time.
- In a second leg the aggregate score shows at half time, full time, on the match report and
  beside the score during play.

## Known issues

- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- A few fans may still sit on the dark wall just below the tunnel.
- Player 2's side still picks its own injury substitute.
