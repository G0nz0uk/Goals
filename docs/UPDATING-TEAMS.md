# Keeping the teams up to date

How a correction gets from a player into the game. To send one in, see [Editing teams](EDITING-TEAMS.md#send-your-corrections-to-everyone).

## For whoever looks after the game: putting corrections in

1. **Read it** on the [Issues page](https://github.com/G0nz0uk/Goals/issues). Corrections have `[Teams]` at the start of the title.
2. **Check it** with the link they gave. Don't take figures copied from other games or paid databases.
3. **Back up your own teams first.** In the game: Extras > Import and export > **Export**, and keep a copy of that `teams.csv` under another
   name. An import doesn't ask before it changes things.
4. **Make the change** in the game:
   - One or two: change them in **Edit teams**.
   - They attached `my-changes.csv`: download it, look through it (a dash means "not changed"), then **Import** it as it is.
5. **Check the players** in Edit teams.
6. **Export again.** The new `teams.csv`, in the Goals folder in your Documents, now has the changes in it, and everything else you have
   changed yourself. Undo anything not meant for everyone first.
7. **Build the next version from that file**, in PowerShell from the project's folder:

   ```
   powershell -File tools/export.ps1 -Teams "$([Environment]::GetFolderPath('MyDocuments'))\Goals\teams.csv"
   ```

   Real players' and managers' names it knows are altered on the way in (`game/data/altered_names.json`), and no build is made if one is left in the data.
   It can't know a new player's: type his altered already.
   Skills go in as the file has them. If it holds the real figures, run `game/tests/nudge_skills.gd` once after (it moves each by a point or two).

8. **Test, commit and release it** ([the commands](GITHUB.md)).
9. **Reply to the person and close the issue.**

Importing on its own changes only your copy of the game. Everybody else gets the changes with the next version, in new careers: a career already
started keeps its squads.

## When to do it

After the summer and January transfer windows close, with small corrections in between.
