# Goals! 1.2.5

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

## What's new since 1.2.4

- **The original's crowd.** A low murmur from the kick-off that rises as play nears a goal,
  gasps the moment a keeper makes a save and when a shot just misses (with the horn when it
  was from close in), the "oooh" off the woodwork, and a chant now and then, as the original
  does it. No cheer at the kick-off, and nothing before the whistle. Crowd sounds are no
  longer cut off by kicks and whistles. Options > Sound > Crowd: "v2" brings back the earlier
  crowd.
- **Keepers tip the ball away.** Now on by default: a hard, wide shot may be tipped round the
  post, a high one over the bar, and some onto the post or the bar. Options > Rules turns it
  off for the original's saves.
- **The opponent on the ball is named** at the top of the screen, as your own players are.
- **Heads and stars on Pick/View Teams.** Each player's head, in his own looks and the team's
  shirt, by his name (modern menus). Players rated 85 and over have a star: bronze, silver at
  87, gold at 89; at 90 and over it turns and glints.
- **The formation moves.** On the Pick/View Teams pitch a ball goes round and the players move
  to where the tactic sends them, so you see each player's area (with menu animation on).
- **Wages:** keepers earn less than outfield players of the same rating, and clubs below the
  top division pay less.
- **Sound effects as the original plays them.** Each effect now runs through all its parts as
  the original's sound driver does: samples loop for their set time, and pitch and volume
  sweep through every stage. The crowd's whistles after a save last five seconds and fade,
  chants swell and carry on, and the murmur drifts.
- **The computer takes its free kicks.** It now passes them. Before, in the game itself (not
  in testing), the pass was never made and the taker ran off with the ball.
- **Kick-off passes** go to the team-mate in the direction you push, or to the nearest one with
  the stick centred.
- **A moment to see the save:** when a keeper's save goes out for a corner, play waits a little
  longer before the corner.
- **Longer goal celebrations** (Options > Rules, on by default).
- **Into the tunnel:** at half and full time the players walk into the tunnel and fade into the
  dark, and come out of it for the second half, instead of vanishing at the edge of the stand.
- **Player ratings** on a second page of the match report: everyone's rating for the match,
  with the man of the match starred. Keepers now get credit for saves.
- **Single Match: play away.** Set the home side to C and the away side to J, and you play the
  away team with player 1's controls.
- **Match report:** CONTINUE works with fire, Enter or a pad button in the modern menus.
- **Shirt numbers** on players' backs are off by default (Options > Looks turns them on).
- The title screen: "GOALS! 1.2.5 · A FAN-MADE PORT".

## Known

- LAN: no substitutions yet; the away player sees the pitch from the home end.
