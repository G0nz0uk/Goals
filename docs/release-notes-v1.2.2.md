# Goals! 1.2.2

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

## What's new since 1.2.1

- **Match report:** the modern style has no v1 ball any more; CONTINUE is highlighted and A
  or fire goes on. It now shows the **attendance**: the home ground's capacity (from lists of
  grounds in England, Spain, Germany, France, Italy, Portugal, the Netherlands, Sweden,
  Mexico, Brazil and Argentina; estimated for other clubs) and 80-100% full.
- **Pick/View Teams:** right on the squad list jumps to PICK PLAYERS; left goes back.
- **Crowd:** a cheer and applause at every kick-off and for every save; chants and drums come
  less often.
- **Tired players** show their tiredness bar sooner (from 85% of their top speed).
- **Your own player ratings:** Import data reads more CSVs (plain column names such as
  `sprint_speed` and `ability_rating`, and dates like 27/05/2002). See the README.
- No Godot logo at start-up.

## Known

- Without a player file of your own, the 2026/27 squads' built-in ratings are too high for
  lower-league clubs (some Second Division players over 80). Being fixed for 1.2.3.
- LAN: no substitutions yet; the away player sees the pitch from the home end.
