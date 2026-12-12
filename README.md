# Goals!

A fan-made Godot 4.7 port of Goal! (Amiga, 1993), for Windows, Linux and the Steam Deck. It
was written by Claude, Anthropic's AI, using Claude Code. It is unofficial: not made, endorsed
or supported by the original game's authors or publishers. It was made for andre's own use,
but anyone with their own copy of Goal! is welcome to use it. It builds on the faithful v1
recreation in `C:\goal!-port` (the project's folders and builds still carry the working name
"Goal v2").

## What you need

**Your own copy of Goal! for the Amiga.** No original game data is included: graphics,
pitches, sounds and data are read from your disks when the game runs, and nothing from them is
ever uploaded or shared.

Supported: Goal! v1.1 (SPS 1817), both disks (Disk.1 and Disk.2). The game checks each disk
and says so if it doesn't recognise one. Any of these forms works:

| What you have | File types |
|---|---|
| Disk images | `.adf` (both disks) |
| A WHDLoad install | its folder, or the archive: `.lha`, `.lzh` or `.zip` |
| A hard-disk image with Goal! installed | `.hdf` |
| A `.zip` with the disk images inside | `.zip` |

For example, the WHDLoad installs `Goal_v1.01_1817.lha` (StingRay) and `Goal_v0.96_1817.zip`
(Mr. Larmer) both work: "1817" is the SPS number. A cracked v1.0 disk ("[cr SR]") is a
different version and isn't supported.

**Where to put them:** anywhere you like. The easiest place is your **Downloads** folder (or
Desktop or Documents), because **Find my Goal! files** looks there, in your home folder and on
SD cards and USB sticks, a few folders deep. If they're somewhere else, choose the file or
folder yourself on the first-run screen, or drag the files onto the window. You only do this
once: the game keeps its own copy, so you can move or delete the originals afterwards.

## Install

Download the newest build from the **Releases** page (on the right of this page):
`Goal-v2.exe` for Windows, `Goal-v2.x86_64` for Linux and the Steam Deck. Nothing else is
needed.

**Windows:** put `Goal-v2.exe` in a folder of its own and double-click it. Windows may warn
that it doesn't know the program: More info > Run anyway.

**Linux:** make the file executable (`chmod +x Goal-v2.x86_64`, or Properties > Permissions >
"Is executable") and run it.

**Steam Deck:**
1. Switch to Desktop Mode (Steam button > Power > Switch to Desktop).
2. Make a folder called `goals` in your home folder. In the browser, download
   `Goal-v2.x86_64` from the Releases page and move it into `goals`. Copy your Goal! file
   there too (USB stick, SD card or download), so the folder looks like this:

   ```
   (deck@steamdeck goals)$ ls
   Goal_v1.01_1817.lha  Goal-v2.x86_64
   ```

3. Make the game executable. In a terminal (Konsole, from the application menu):

   ```
   cd ~/goals
   chmod +x Goal-v2.x86_64
   ```

   `cd ~/goals` goes into the folder; `chmod +x` lets the file run as a program. (Or in the
   file manager: right-click the file > Properties > Permissions > tick "Is executable".)
4. Try it once from the terminal: `./Goal-v2.x86_64`. On the first screen press **Find my
   Goal! files**; it finds the file in `goals`, checks the disks and goes to the menu. Then
   close the game. (If anything goes wrong, the terminal shows the errors.)
5. Add it to Steam (still in Desktop Mode): Games > Add a Non-Steam Game to My Library >
   Browse > your home folder > `goals` > `Goal-v2.x86_64` (choose "All files" if it isn't
   listed) > Add Selected Programs. You can rename it "Goals!" in its Properties.
6. Back in Game Mode ("Return to Gaming Mode" on the desktop), start it from your library. It
   runs full screen, and the import is kept, so it goes straight to the menu.

More on the Deck, and a checklist for testing new versions: [docs/STEAM-DECK.md](docs/STEAM-DECK.md).

**A new version:** download the new file and put it in place of the old one (on the Deck, in
`goals`), then make it executable again (`chmod +x Goal-v2.x86_64`). Your saves and settings are kept. The game doesn't update
itself yet.

## First run

The game asks for your Goal! files. Press **Find my Goal! files** (it looks in Downloads,
Desktop, Documents, your home folder and SD cards), choose a file or folder yourself, or drag
the files onto the window. The disks are checked and copied into the game's own data folder,
so you only do this once.

## Your own player ratings (optional)

If you have your own list of players' ratings as a CSV, the game can use it: Extras > **Import
data** > your player file. It stays on your computer; nothing from it is shared or put in the
game. Each row needs a player's first name, last name, common name, club, position, overall
rating, and these 0-99 attributes: sprint speed, stamina, strength, aggression, short passing,
long passing, finishing, standing tackle, sliding tackle, and the keepers' diving, handling,
positioning and reflexes. Column names such as `sprint_speed`, `stamina` and `overall_rating`
(or `ability_rating`) are understood; a `birthdate` column (27/05/2002) is used for ages. Players
are matched to the squads by name and club; anyone not in your list keeps the game's own
ratings. To use it on a second machine (such as the Deck), import it there too.

## Checking and editing players

**Values:** the team editor (Teams > Edit team) shows every player's value and weekly wage, with
his skills and overall; a player's statistics page in Pick/View Teams and the 2026/27 career's
Transfers show them too. Wages follow the overall rating (a 90 earns about £450K a week, an 80
about £90K), lower from 34; a player valued over £100M earns at least £250K. Keepers earn 70% of
an outfield player of the same rating, and clubs below the top division pay less (55% in the
second, 30% in the third, 18% in the fourth and below).

**Editing in a spreadsheet:** your own ratings first, if you have them (Extras > **Import
data** > Player file, above); then Extras > **Export and import teams**:

1. **Export teams to CSV**: writes `teams.csv` to a **Goals** folder in your Documents
   (`Documents\Goals` on Windows, `~/Documents/Goals` on Linux and the Steam Deck), with every
   club and player and the game's own figures:
   - `pace, stamina, resilience, aggression, passing, shooting, tackling, keeping`: the eight
     skills the matches use (Goal!'s scale, 0-200). Editable.
   - `value`: editable (`15m`, `500k` or a plain figure); leave it empty and the game works it
     out.
   - name, position, shirt, kits, manager: editable.
   - `overall` and `weekly_wage`: for reading only; the game works them out again from the
     skills and the value.
2. Edit `teams.csv` in Excel or LibreOffice (**Open the folder** opens it on a PC; on the Deck,
   copy it to a PC or edit it in Desktop Mode) and save it as CSV. Leave the `list`, `team`
   and `player` columns as they are: they say which player each row is.
3. **Import teams from CSV**: your changes are kept as edits on top of the squads (and your player
   file, if any), so they survive importing a player file again. In the team editor, **Revert
   to original** undoes a team's edits.

Changing a player's skills changes his overall: it always follows the skills. Your player file
(0-99 attributes) and `teams.csv` (the eight Goal! skills made from them) are separate: change
your file and import it again for new source data, or edit `teams.csv` for single players.
New 2026/27 careers start from the edited squads when Options > Edited squads in the career is
on; a career already started keeps its own squads.

## Controls

A pad (Steam Deck, Xbox or PlayStation-style) or the keyboard.

**In a match**

| | Pad | Keyboard |
|---|---|---|
| Run / steer | left stick or d-pad | arrow keys or W A S D |
| Fire: shoot, pass, tackle (hold to trap) | A | Space or K |
| Chip or lob: tap for a low chip, hold for a higher, longer lob (a bar over the player shows how high) | B | L |
| Substitution (at a stoppage; in play it's booked for the next one) | Start or L3 | U |
| Action replay (again to leave it) | Y | Enter |
| Save the replay (while replaying) | X | S |
| Replay speed | L1 / R1 | 1, 2, 3 (full, half, quarter) |
| Zoom out / in | L1 / R1 | - / = |
| Radar size | R3 | R |
| Pitch across or up the screen | | H |
| Leave the match | View | Esc |

**Two players on one computer** (set the away side to PLAYER 2 in Single Match): with two
pads, each has their own. On one keyboard, player 1 has W A S D and Space or K, player 2 the
arrow keys and Numpad 0 or /.

**In the menus:** stick or d-pad to move, A to choose, B to go back. Start (or F10) opens the
Extras page: Options, LAN friendly, the asset browser and more. Options > Set pad fire button
changes the fire button.

**LAN friendly** (Extras): two computers on the same network, such as a PC and the Deck, one
each. The host plays the home side with its Single Match teams, and its screen shows its
address; on the other computer type that address and press Join. Both need the same version.

## Credits

- Written by Claude (Anthropic's AI) using Claude Code: a fan-made, unofficial port of Goal!
  (Amiga, 1993).
- Crowd recordings in the builds: sound effects obtained from ZapSplat (https://www.zapsplat.com).
  Their licence doesn't allow sharing the sound files themselves, so they are only inside the
  builds, not in this repository; built from source, the game uses its own generated crowd.

## For developers

Open `game/project.godot` in Godot 4.7 and press F5, or build with
`powershell -File tools/export.ps1` (it writes `build/Goal-v2.exe` and `build/Goal-v2.x86_64`).
The imported disks are verified by SHA-1 and cached in Godot's `user://gamedata`.

Choose teams with command-line arguments, e.g.
`-- "--home=english.tms:Newcastle United" "--away=english.tms:Chelsea"`. F2 toggles
interpolation and F3 the original look (whole pixels at 50 Hz) in a match.

### Editing teams

Teams > **Edit team** changes names, kits, the default tactic and the squad (positions,
shirts, formation roles, the 8 skills). Saving writes only your changes to
`user://packs/edits.json` (in Godot's user data folder). The file contains no original data, so
you can share it. **Export CSV** saves the team for a spreadsheet.

### Bringing in v1 updates

v1 (`C:\goal!-port`) remains the place for reverse engineering. To take its latest simulation code:

```powershell
python tools/sync_v1.py                       # copy + rewrite v1 scripts, regenerate table manifest
powershell -File tools/check_v1_equivalence.ps1   # v2 must replay v1's trace byte-for-byte
```

The sync tool replaces v1's bundled assets with runtime decoding (`OriginalAssets`), and every
table v1 copied from the original executable with a runtime read from the player's master.dex
(`OriginalBinary`). Nothing from the game is stored in v2.

### Tests

```powershell
powershell -File tools/run_tests.ps1                      # uses C:\goal!-port\source
powershell -File tools/run_tests.ps1 -Source D:\my\goal   # any folder of Goal! files
```

The tests import every container in the source folder. They decode all ILBM files and
pitches, then compare the pitches and sprites pixel-for-pixel with the v1 Python decoders'
output (when `C:\goal!-port` exists).

### Layout

| Path | Purpose |
|---|---|
| `game/scripts/import/` | Container readers (LHA, ZIP, AmigaDOS ADF/HDF), Goal! disk catalogue, importer, `GameData` autoload |
| `game/scripts/decode/` | ILBM, pitch map and sprite decoders (keep colour indices for recolouring) |
| `game/scripts/ui/` | Import screen, asset browser |
| `game/tests/` | Headless test runner, screenshot helper |
| `docs/` | Roadmap and format notes |

## Never commit

- Disk images, archives or anything decoded from them (`.gitignore` blocks the common types)
- Kickstart ROMs
