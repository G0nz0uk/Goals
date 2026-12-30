# Goals! 1.2.3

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

## What's new since 1.2.2

- **Realistic ratings without a player file.** The 2026/27 squads' built-in ratings had some
  lower-league players far too high (Derbyshire White had players rated 87 and 85, worth over
  GBP 100 million). Now a player's rating is eased under a ceiling set by his club's strength
  and his division: the Second Division's best are just under 80, Third Division's about 74, League
  Two's about 69, while the top leagues keep their 90+ stars. A club relegated from the
  First Division still has better players than most of the Second Division. Values follow the
  ratings. With your own player file nothing changes: its ratings stand. The Club strengths
  option turns this off with the rest of the club scaling.

## Known

- LAN: no substitutions yet; the away player sees the pitch from the home end.
