# Goal! v2 1.0.0

A Godot port of Goal! (Amiga, 1993) with v2's own additions. It needs your own Goal! disks
(WHDLoad .lha/.zip, ADF images or an .hdf): nothing from the original game is in these files.

## Downloads

- **Goal-v2.exe**: Windows (64-bit). Run it; first time, choose **Find my Goal! files**.
- **Goal-v2.x86_64**: Linux and the Steam Deck. Make it executable (Properties > Permissions >
  "Is executable", or `chmod +x Goal-v2.x86_64`), then on the Deck add it to Steam as a
  non-Steam game (see docs/STEAM-DECK.md).

## What's in it

- The original match, rebuilt from the original code: play, set pieces, keepers, referees,
  substitutions, action replays (save and watch them later), penalty shoot-outs.
- Original-style and modern menus (Options > Menu style).
- Single Match, the League (your own competitions), the original Goal! career, and the 2026/27
  career: England's four divisions, the English Cup and English League Cup, transfers.
- The 2026/27 teams: England and Europe's clubs and national teams, with players' real skin and
  hair colours, an overall rating and a value for every player.
- Club strengths for the 2026/27 season from predicted tables (Options > Club strengths).
- Teams and players can be exported to a spreadsheet (CSV) and imported back (Play match page).
- New option: free-kick walls at 10 yards (Options > Match).

## Known limits

- Not yet tested on real Steam Deck hardware.
- The 2026/27 career's own squads don't take edits made in the team editor or by CSV.
- Some original behaviour is still v2's approximation where the original code isn't traced yet
  (marked in NOTES.md).

These builds include the 2026/27 data packs for the owner's own testing: keep the release
private (the repository is private).
