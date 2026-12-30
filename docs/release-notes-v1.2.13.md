# Goals! 1.2.13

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

## What's new since 1.2.12

- **Penalty shoot-outs fixed:**
  - Every kick is now at one goal. When the away side kicks, the keeper in that goal plays as the
    home side's keeper (his kit, his keeping, and your choice of save if he's yours).
  - After a kick the ball carries on into the net or out of play, instead of stopping on the line.
  - After a keeper caught a kick, the next penalty's ball didn't move when struck, so it counted
    as a miss. This also affected penalties in normal matches.
  - Keepers saved nearly every penalty: shoot-out kicks now use the original's keeper reach.
  - A kick that comes back out ends straight away, instead of play running on.
- **World Finals and European Finals:**
  - Every nation is rated from the FIFA ranking of 25 November 2026: Spain 90, Argentina 89,
    France and England 88, then Portugal, Brazil, Morocco, Belgium and the Netherlands 83. This
    also sets the pots and the results of the matches you don't play.
  - A new RESULTS view lists every match with its score, scorers and minutes, cards and man of
    the match. The tournament screen's "Last:" line names the scorers too.
- **Injuries:** a hurt player is now replaced too, not only a badly injured one, and he hobbles
  off to the touchline before the substitute comes on. Options > Rules > "Injured players hobble
  off and are replaced" (on; off plays as the original).
- **Frame rate:** the generated crowd sound costs about a third of what it did. F4 now also shows
  what the match update, the drawing and the crowd sound each cost per frame.

## Credits

- Crowd recordings: sound effects obtained from ZapSplat (https://www.zapsplat.com).

## Known

- LAN: no substitutions yet.
