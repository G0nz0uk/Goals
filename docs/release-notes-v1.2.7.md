# Goals! 1.2.7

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

## What's new since 1.2.6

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

## Known

- LAN: no substitutions yet; the away player sees the pitch from the home end.
