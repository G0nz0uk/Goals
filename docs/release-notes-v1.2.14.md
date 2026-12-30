# Goals! 1.2.14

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

## What's new since 1.2.13

- **Career: European competitions.** Each season has a European Champions (the top 4 of the top
  division), a European Shield (the next 2) and a European Plate (the next 1), 32 clubs each,
  filled with the strongest clubs of the other countries. Two-legged rounds and a one-match
  final, with prize money. The first season picks the clubs by squad strength, later seasons by
  the final table. An existing career gets them from its next season.
- **Career stats:** the hub's STATS button. Every player gets a match rating out of 10 in every
  result, which gives: who's in form (last 5 matches), the season's best, player and manager of
  the month and of the season, records, and your own record as manager (won, drawn, lost,
  win %, players bought and sold, trophies and awards). A player's screen shows his seasons
  (club, matches, goals, average rating) and his transfers with fees. A career saved before
  starts counting from now.
- **Career transfers:**
  - Three turned-down bids for the same player and his club breaks off talks until the next
    window.
  - A fee can be agreed and the player still say no: a good player won't drop down a division
    or join a much weaker club, and some can't agree wages.
  - Computer clubs now pick their best fit eleven for each match, every player in his own
    position.
- **Tactics during a match:** on the substitution panel (U, or Start on a pad), stick left and
  right. It also works at half time and when no substitutes are left.
- **League tables:** a FORM column with the last five results (W/D/L) in the league and career
  tables.
- **World Finals and European Finals:** the hub shows the match just played in large text, with both sides'
  scorers, and the results cards are bigger.
- **Matches:**
  - Star players (rated 85 and over) keep the ball closer and turn more sharply. Options >
    Rules (on; off plays as the original).
  - Off the bar: a ball that comes down off the crossbar and bounces back out is no longer a
    goal. Options > Rules (on; off plays as the original).
  - Free kicks within shooting range no longer zoom so far out.
  - An injured player's substitute comes on from the halfway line and the "SUB" message stays
    on screen, so it's clear a new player came on.
  - Players whose looks come from your file only have a ponytail if it says so.
  - The keeper's kit colour no longer bleeds into the shadows when he dives.
- **Sound:**
  - The crowd is quieter at smaller grounds and loudest at internationals.
  - Quiet menu music made by the game itself, until real music is found. Options > Sound to
    turn it off.

## Credits

- Crowd recordings: sound effects obtained from ZapSplat (https://www.zapsplat.com).

## Known

- LAN: no substitutions or tactics yet.
- European draws can pair two clubs from the same country in the first round.
