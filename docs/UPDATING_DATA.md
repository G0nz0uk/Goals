# Keeping the 2026/27 data up to date

Four things go into a build. None of them updates itself: a new release carries the new data.

| What | Where it comes from | Where it is |
|---|---|---|
| Squads | OpenSWOS "World 2026-27" zip | `game/data/football/` (not in the repository) |
| Ratings and edits | the owner's exported `teams.csv` | `game/data/football/teams_2627.json` (not in the repository) |
| Birth years | Wikidata | `game/data/player_ages.json` |
| Divisions, fixtures, rules | the Goal! English football pack | `game/data/football/` (not in the repository) |

## Ratings, values and single transfers

1. In the game: Teams > Edit team, or Extras > Import and export > Export, then change `teams.csv` in a spreadsheet and import it.
2. Build with it: `powershell -File tools/export.ps1 -Teams <the exported teams.csv>`

## Birth years

After new squads, or a few times a year (about 70 MB to download, a few minutes):

    python tools/make_ages.py game/data/football/OpenSWOS-World-2627.zip ages_work game/data/player_ages.json "$env:APPDATA/Godot/app_userdata/Goal! v2/packs/nations.json" --fetch

Delete the `ages_work` folder afterwards.

## New squads

**Don't just swap the zip.** the owner's ratings are kept by a player's place in the squad, not his name, so a squad in a
different order would give them to the wrong players. Moving them across by name needs a tool that isn't written yet.

Check first that a zip really is newer: on 19 Dec 2026 the one at worldofswos.com had files dated 2 November and 16 players
a club; ours has files dated 24 November and about 28 a club.

A career already started keeps its own squads whatever is updated.
