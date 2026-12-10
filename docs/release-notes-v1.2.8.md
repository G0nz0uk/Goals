# Goals! 1.2.8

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

## What's new since 1.2.7

- **Levels that make the game harder, not just faster** (Options > Rules > Levels, v2 by
  default). In the original the level is only the match speed, so Pro and Ace are frantic. With
  v2's levels the speeds stay close together and slower (Novice 195 to Ace 245, where the
  original goes from 150 to 320), and a higher level makes the computer chase and decide better
  and pass more accurately. Players' pace and skills still make good teams quicker and better.
  "Original" keeps the original's speeds.
- **Career level** (Options > Rules): career matches can now be played at any level (Semi-Pro
  by default, as before).
- **Throw-ins that don't come onto the pitch are taken again** (Options > Rules, on by
  default). A weak throw aimed along the line could drop just outside the pitch and stay there:
  the ball was still out of play from the throw, so no new throw-in came, and your player
  couldn't reach it. Now, if the ball hasn't come onto the pitch a second after the throw, the
  same side throws again. Off keeps the original's behaviour.
- **Sound at the right speed.** Since 1.2.6 every sound (kicks, whistles, the goal roar and the
  crowd) played at a quarter of its speed, two octaves low, like slow motion. Fixed.
- **A stadium crowd** (Options > Sound > Crowd: Stadium, the new default). The original's crowd
  is still underneath (the murmur that builds near the goals, the gasps at saves and near
  misses), with cheering over it that gets louder as a team attacks the goal (most for the home
  side), singing (more often while the home side presses, and on and on after a home goal), an
  "oooh" and a roar when the ball hits the post or bar, and applause for saves and near misses.
  "Original" is the original's crowd alone; "v2" the earlier one.
- **LAN: the away player sees the match from his own end.** The joining computer's view is
  turned half round (his side attacks up the screen in the first half), and the ends still
  change at half time. Only the picture and the stick turn; the match is the same on both.

## Known

- LAN: no substitutions yet.
