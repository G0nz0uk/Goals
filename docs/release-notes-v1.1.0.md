# Goal! v2 1.1.0

A Godot port of Goal! (Amiga, 1993) with v2's own additions. It needs your own Goal! disks
(WHDLoad .lha/.zip, ADF images or an .hdf): nothing from the original game is in these files.

## Downloads

- **Goal-v2.exe**: Windows (64-bit).
- **Goal-v2.x86_64**: Linux and the Steam Deck. Make it executable (Properties > Permissions >
  "Is executable", or `chmod +x Goal-v2.x86_64`), then on the Deck add it to Steam as a
  non-Steam game (see docs/STEAM-DECK.md).

## New since 1.0.0

- International: the World Finals (48 nations, 12 groups, round of 32 to the final) and the
  European Finals (24 nations, 6 groups, round of 16). Choose your nation, play your
  matches, quick results for the rest; group tables, knockout rounds, scorers, cards and STATS.
  Every continent's national teams are now in the game (Brazil, Argentina, Morocco, Japan ...).
- League and Cup: every result shows its scorers with their minutes, the yellow and red cards
  and the man of the match, for computer v computer matches too. A new STATS page lists all
  results, the top scorers, yellow cards, red cards and man of the match awards.
- Modern menus move: screens fade in, buttons and rows arrive one after another, the highlight
  glides, a light drifts over the pitch and a ball rolls by now and then (Options > Menu
  animation turns it off).
- 2026/27 transfer market: FILTERS to find a player quickly: minimum rating, maximum price
  (or "within my budget"), only players their club will sell, first eleven or reserves, and
  sorting by price, rating, value for money or name. The list says how many players it found.
- Team editor: no more scrolling sideways. Skills, overall, value and wage fit on one screen;
  "Show looks" switches to skin, hair, eyes and ponytail.
- Player values and weekly wages on every player's page.
- Club strengths from ClubElo for Europe's top clubs; the best players' ratings (Yamic,
  Mballó, Hano, Mouland ...) and the First Division's fastest players.
- Your own player file: Options > Teams > "Import a player file" (a CSV on your computer). Only
  the attributes Goal! uses are read; it stays on your computer.
- Matches: stadium roofs and more tiers of fans, snow pitches with an orange ball and grass
  showing through slide tackles, scorers and man of the match, the corner run-up.

## Known limits

- Not yet tested on real Steam Deck hardware (checked on Windows at the Deck's 1280x800 with
  the Deck flag set).
- The World Finals's six play-off places, the European Finals' field, the draw and the knockout bracket are
  v2's choices, not FIFA's or UEFA's exact rules.
- Scorers and cards of quick results are made up from the team files (the original's quick
  result doesn't give any).

These builds include the 2026/27 data packs for the owner's own testing: keep the release
private (the repository is private).
