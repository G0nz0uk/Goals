# Editing teams and players

[Back to the front page](../README.md)

The 2026/27 squads and their ratings come with the game. Names are the game's own (players, managers, clubs, leagues, cups and grounds), and every skill is a point or two different.

## In the game

Choose **Edit teams** (main menu, or Extras > Edit teams and players).

1. Type a team's or a player's name in **Search**. Several words narrow it down: `saka arsenal`.
   On a pad press Y to go to the search (on the Deck, STEAM + X brings up the keyboard); on a
   keyboard, Ctrl+F. Or choose a league and a team from the lists.
2. Press A (Enter, or double-click). The editor opens, on that player if you searched for one.
3. Change what you like and press **Save**. **Revert to original** goes back to the game's own
   figures for that team.

## In a spreadsheet

Everything is on one page, Extras > **Import and export**.

1. **Export** writes `teams.csv` to a **Goals** folder in your Documents (`Documents\Goals` on
   Windows, `~/Documents/Goals` on Linux and the Steam Deck), with every team and player:
   - `pace, stamina, resilience, aggression, passing, shooting, tackling, keeping`: the eight
     skills the matches use (Goal!'s scale, 0-200).
   - `overall`: worked out again if you change the skills; type a figure of your own to set it.
   - `value`: `15m`, `500k` or a plain figure; leave it empty and the game works it out.
   - name, position, shirt, kits, manager and looks. `weekly_wage` is for reading only.
2. Change it in Excel or LibreOffice and save it as CSV. Leave the `list`, `file`, `team` and
   `player` columns as they are: they say which player each row is.
   - Names can be up to 17 letters for a player and 19 for a club or a manager; longer ones are cut.
   - Any of Excel's kinds of CSV will do (commas, semicolons, "CSV UTF-8" or "Unicode text").
3. **Import** and choose the file. A figure or position that can't be right is left out, and the game says which line. Only what you changed is kept, on top of the game's squads.

New 2026/27 careers start from your changes when Options > Career > Your edited squads is on; a
career already started keeps its own squads.

**Leagues, cups and grounds:** Export also writes `names.csv`. Put your own name for any of them in the `yours` column, save it, and import it the same way.
If it is in the same folder as the `teams.csv` you import, it is read along with it. Where `yours` is empty, the game's name stays.

## Send your corrections to everyone

Found a wrong rating, or a player at the wrong club? You need a free GitHub account.

**One or two corrections:**

1. Open the [correction form](https://github.com/G0nz0uk/Goals/issues/new?template=team-or-player-correction.yml).
2. Fill in the team, the player, what's wrong and where it can be checked.
3. Submit it.

**A lot of them** (in 1.3.28 or newer):

1. Make the changes in **Edit teams**.
2. Choose Extras > Import and export > **Export only my changes**. It writes `my-changes.csv` to the Goals folder in your Documents.
3. Open the [form](https://github.com/G0nz0uk/Goals/issues/new?template=team-or-player-correction.yml) and drag the file into it.

Corrections are checked first. The ones accepted go into a later version, for new careers. Please don't copy figures from other games or
paid databases.

How they get into the game: [Keeping the teams up to date](UPDATING-TEAMS.md).

**Using somebody else's file:** import their `my-changes.csv` as you would a spreadsheet. It holds only what they changed, with a dash (`-`) for
everything else, so your own other changes stay.

## Your own player ratings (optional)

Extras > **Import and export** > **Import** also takes a
ratings file of your own, used in place of the game's ratings (Options > Teams and results turns it off): any CSV with a row a player works. Each row needs a player's first name, last
name, common name, club, position, overall rating, and these 0-99 attributes: sprint speed,
stamina, strength, aggression, short passing, long passing, finishing, standing tackle, sliding
tackle, and the keepers' diving, handling, positioning and reflexes. Column names such as
`sprint_speed`, `stamina` and `overall_rating` (or `ability_rating`) are understood; a
`birthdate` column (27/05/2002) is used for ages.
