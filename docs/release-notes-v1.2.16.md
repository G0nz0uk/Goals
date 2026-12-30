# Goals! 1.2.16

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

## New in 1.2.16

- **Career hub:** a new main career screen in the World Finals style (modern menus): your club's
  shirt, budget and window; a banner in your colours with your last result and scorers and your
  next match (or the season's winners); your division's table with form; news (offers, unhappy
  players, injuries, bans, loans, deals, awards, who's in form, the top scorer); your fixtures;
  and large buttons for every page.
- **No more vanishing ball:** a ball the keeper catches as it crosses the line was given as a
  goal, with the ball in his hands and the net still. Now it's a save (part of the "Off the bar"
  rule, on by default).
- **Keepers' kits:** at the line-up, the shadow beside the keeper's shoulder and head no longer
  takes his kit colour.
- **Crowd:**
  - Applause for a save starts the moment the keeper touches the ball.
  - A player brought down by a tackle cries out and the crowd boos or whistles at once, not
    when (or if) the referee gives the foul. In every crowd style.
  - The crowd recordings are louder, and the generated crowd sound under them (which could
    sound like a loop) much quieter.

## Credits

- Crowd recordings: sound effects obtained from ZapSplat (https://www.zapsplat.com).

## Known

- LAN: no substitutions or tactics yet.
- European draws can pair two clubs from the same country in the first round.
- The other career pages (squad, transfers, tables, stats) are still the plain lists.
