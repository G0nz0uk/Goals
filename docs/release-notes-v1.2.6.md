# Goals! 1.2.6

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

## What's new since 1.2.5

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
- **Skills count for more** (Options > Rules, on by default): passes stray with the passer's
  passing skill (85+ players' passes go where they're aimed, weak passers' less so), shooting
  skill matters more for accuracy, and the best shooters hit it harder. In the original every
  pass is exact, whoever makes it.
- **Penalties:** the taker waits at the spot for about three seconds and the referee whistles
  before he can take it (Options > Rules; off is the original's half second).
- **The crowd from the start:** the murmur starts as the teams walk out, as in the original,
  and carries on after goals (before, it started at kick-off and fell silent after each goal).
- **Amiga stereo:** channels 0 and 3 on the left, 1 and 2 on the right, as an Amiga plays them
  (Options > Sound: 100%, 70% as WinUAE, 40% or mono). Samples also play crisper, without
  smoothing, as Paula plays them.
- **Goal celebrations are back:** with longer celebrations on, the scorer's name and the replay
  had moved past the end of the celebration.
- **Team rating badges** on Pick/View Teams and the team sheet before kick-off, and **flags** on
  the team sheet.
- **Clearances:** the computer's long kicks and clearances (match tuning) stray less and never
  back towards their own goal (fewer daft corners and own goals).
- **Haaland is blond:** fair-haired players from the 2026/27 data are always blond (one in six
  had been made ginger, which looks brown).
- **Shirt numbers** on players' backs are off by default (Options > Looks turns them on).
- **Heads and stars on the team sheet** before kick-off, in both menu styles, and each player
  looks the same on the menus as on the pitch.
- The title screen: "GOALS! 1.2.6 · A FAN-MADE PORT".

## Known

- LAN: no substitutions yet; the away player sees the pitch from the home end.
