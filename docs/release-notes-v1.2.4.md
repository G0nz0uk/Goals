# Goals! 1.2.4

A fan-made port of Goal! (Amiga, 1993) for Windows, Linux and the Steam Deck, written by
Claude (Anthropic's AI) using Claude Code, with additions of its own. Unofficial: not made or
endorsed by the original game's authors or publishers. Made for one person's own use, but
anyone with their own Goal! disks is welcome to use it. It needs your own Goal! disks (WHDLoad .lha/.zip, ADF images or an .hdf): nothing from the original game is
in these files.

## Downloads

- **Goal-v2.exe**: Windows (64-bit).
- **Goal-v2.x86_64**: Linux and the Steam Deck. Make it executable (Properties > Permissions >
  "Is executable", or `chmod +x Goal-v2.x86_64`), then on the Deck add it to Steam as a
  non-Steam game (see docs/STEAM-DECK.md).

## What's new since 1.2.3

- **Smoother matches.** Drawing a match frame takes about a sixth of the time it did (the goal
  nets were most of it), and the short pauses when a player first came into view are gone.
- **Shots connect.** A fire tap made just before the ball reaches the player's feet now shoots
  when it arrives; before, about a third of shot taps while dribbling did nothing. Options >
  Rules can turn this off.
- **A lob that goes high.** The chip button (B, or L on the keyboard): a tap is the original
  chip, hold it for a higher, longer lob, and hold longer for the highest. A small bar over the
  player shows the height. Options > Rules > Chip button: "Original chip" brings back the
  original's stick gesture.
- **Wages follow the rating.** A 90 earns about £450K a week, an 85 about £180K, an 80 about
  £90K; less from the age of 34; a player valued over £100M earns at least £250K. Values are
  lower below the very top, so only the world's best are worth over £100M.
- **Picking teams for a league or cup.** RANDOM, ANY picks teams from every country (RANDOM
  HERE from the division shown). The Cup's "ADD THIS LEAGUE" is now FILL FROM HERE. Teams stay
  chosen when you change country or division.
- **Steam Deck: exports and the file dialog.** Team CSVs are saved to Documents/Goals, where
  you can find them in Game Mode and Desktop Mode, and the game uses its own file dialog on the
  Deck. Extras has two pages: Import data, and Export and import teams.
- **The version on the title screen**, bottom right, in both menu styles.

## Known

- LAN: no substitutions yet; the away player sees the pitch from the home end.
