# Goals! 1.2.0

A Godot port of Goal! (Amiga, 1993) with v2's own additions, now called Goals!. It needs your
own Goal! disks (WHDLoad .lha/.zip, ADF images or an .hdf): nothing from the original game is
in these files.

## Downloads

- **Goal-v2.exe**: Windows (64-bit).
- **Goal-v2.x86_64**: Linux and the Steam Deck. Make it executable (Properties > Permissions >
  "Is executable", or `chmod +x Goal-v2.x86_64`), then on the Deck add it to Steam as a
  non-Steam game (see docs/STEAM-DECK.md).

## New since 1.1.0

- **Career:** careers in every country in the 2026/27 data, choosing a club after seeing its
  squad and budget, offers for your players, suspensions, pitches and wind by season, and
  Import Data in its own menu. The 1992 career is off the menu.
- **Match balance (Options, v2 by default):** keepers reach further for saves and passes can go
  astray, so there are about 3 goals a match instead of 7, and the ball goes out more often.
  Original plays as the original did.
- **Fewer cards** (Options): about 1 foul in 8 is a yellow card and 1 in 35 a red. The
  original books far more.
- **Own goals:** a shot that goes in off the keeper or a defender is the shooter's goal.
- **Fouls:** both computer sides slide tackle and foul each other, with injuries.
- **Tiring:** players tire by their fitness and get some of it back at half time. Marks show
  an injured player (red cross) and a tired one (bar).
- **Substitutions:** d-pad left at any stoppage (throw-in, corner, free kick, goal kick,
  kick-off), or during a replay to bring one on afterwards. L3 or U as before.
- **Two players on one computer:** set the away side to PLAYER 2 in Single Match. Player 2 runs,
  passes, shoots and slide tackles; the away keeper and set pieces are still the computer's.
- **League, cup and career matches:** the referee, pitch and wind are set by the competition.
  Options turns choosing them back on.
- **Flags:** every player's country, with a flag, in Pick/View Teams and on his statistics page.
- **The look of matches:** keeper shadows, keepers tipping shots round the post at a sensible
  speed, corner flags, dugouts, shouting fans, varied referees, celebrations towards the fans,
  a shaded net, added time, players walking to their places at corners.
- **Values and money:** player values by age and rating, in pounds, euros or dollars.
- The kick-off press no longer slides; the cup row your club is in is marked.

## Known limits

- Player 2 doesn't yet take the away keeper or set pieces; no LAN play yet.
- The match balance figures are v2's own, picked from computer v computer test matches.

These builds include the 2026/27 data packs for the owner's own testing: keep the release
private (the repository is private).
