# Goals!

A fan-made Godot 4.7 port of Goal! (Amiga, 1993), for Windows, Linux and the Steam Deck. It
was written by Claude, Anthropic's AI, using Claude Code. It is unofficial: not made, endorsed
or supported by the original game's authors or publishers. It was made for my own use,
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

Download the newest version from the **Releases** page (on the right of this page). Each
release has:

| File | What it is |
|---|---|
| `Goal-v2.exe` | the game for Windows |
| `Goal-v2.x86_64` | the game for Linux and the Steam Deck |
| `teams.csv`, when there is one | every team and player as a spreadsheet. The same ratings are already in the game: you only need it to look at or change them, see [Editing teams and players](#editing-teams-and-players) |

You only need the game file and your Goal! disks.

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

**Nothing is installed:** there is no setup program, and you can keep the game file anywhere, even on a USB stick. Your saved
careers, settings, replays, team edits and the data read from your disks are kept in a folder of their own:

| System | Folder |
|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\Goal! v2` (paste it into File Explorer's address bar) |
| Linux and the Steam Deck | `~/.local/share/godot/app_userdata/Goal! v2` |

- **To move to another computer,** copy the game file and that folder.
- **To remove the game,** delete the game file. Delete that folder too if you want everything gone: your saved careers go with it.

## First run

The game asks for your Goal! files. Press **Find my Goal! files** (it looks in Downloads,
Desktop, Documents, your home folder and SD cards), choose a file or folder yourself, or drag
the files onto the window. The disks are checked and copied into the game's own data folder,
so you only do this once.

## Editing teams and players

The 2026/27 squads and their ratings come with the game.

**In the game:** choose **Edit teams** (main menu, or Extras > Edit teams and players).

1. Type a team's or a player's name in **Search**. Several words narrow it down: `saka arsenal`.
   On a pad press Y to go to the search (on the Deck, STEAM + X brings up the keyboard); on a
   keyboard, Ctrl+F. Or choose a league and a team from the lists.
2. Press A (Enter, or double-click). The editor opens, on that player if you searched for one.
3. Change what you like and press **Save**. **Revert to original** goes back to the game's own
   figures for that team.

**In a spreadsheet:** everything is on one page, Extras > **Import and export**.

1. **Export** writes `teams.csv` to a **Goals** folder in your Documents (`Documents\Goals` on
   Windows, `~/Documents/Goals` on Linux and the Steam Deck), with every team and player:
   - `pace, stamina, resilience, aggression, passing, shooting, tackling, keeping`: the eight
     skills the matches use (Goal!'s scale, 0-200).
   - `overall`: worked out again if you change the skills; type a figure of your own to set it.
   - `value`: `15m`, `500k` or a plain figure; leave it empty and the game works it out.
   - name, position, shirt, kits, manager and looks. `weekly_wage` is for reading only.
2. Change it in Excel or LibreOffice and save it as CSV. Leave the `list`, `file`, `team` and
   `player` columns as they are: they say which player each row is.
3. **Import** and choose the file. Only what you changed is kept, on top of the game's squads.

**Help keep the teams up to date:** found a wrong rating, or a player at the wrong club? Send it in with the
[correction form](https://github.com/G0nz0uk/Goals/issues/new?template=team-or-player-correction.yml) on GitHub (you need a free
GitHub account). For more than one or two, make the changes in the game, then use Extras > Import and export > **Export only my
changes** (in versions after 1.3.27) and drop the file, `my-changes.csv`, into the form. It holds only what you changed, with a dash (`-`)
for everything else. Anyone can import it, and their own other changes stay. Please don't copy figures from other games or
paid databases.

New 2026/27 careers start from your changes when Options > Edited squads in the career is on; a
career already started keeps its own squads.

**Values:** the team editor (Teams > Edit team) shows every player's value and weekly wage, with
his skills and overall; a player's statistics page in Pick/View Teams and the 2026/27 career's
Transfers show them too. Wages follow the overall rating (a 90 earns about £450K a week, an 80
about £90K), lower from 34; a player valued over £100M earns at least £250K. Keepers earn 70% of
an outfield player of the same rating, and clubs below the top division pay less (55% in the
second, 30% in the third, 18% in the fourth and below).

**The career's money and years:** every club pays its wages each week, and the board keep back what the rest of the
season will cost before they set the money for players. Prize money goes by your place and the cups. A player can be
bought once a season at most. Each summer everyone is a year older: young players improve, older ones fade and retire,
and the youth team replaces them. Players who hardly play can lose rating and value, in January and in the
summer. Options > Teams and career > **Wages** and **Players age and retire** turn these off.

**Finding players:** Transfers > **View clubs** goes through the clubs a division or a league abroad at a time. **Skills & filters** looks for
players by any skill, age, price and more. Choose a player to see all his skills and make a bid.

**Clubs abroad:** Transfers also lists the strongest leagues abroad, ten more countries, and the second divisions of Spain, Germany, Italy and France. You and the other clubs can buy from them and sell to
them (Options > Teams and career > **Transfers abroad**). The very best players rarely join a rival in their own league.

**Your job:** good seasons raise your reputation, and bigger clubs in the same country may ask you to manage them, in August or
January. A long bad run brings a warning and then the sack, and relegation can cost you your job too. Out of work, you wait for a
club to ask. See **Jobs** in the career (Options > Teams and career > **Job offers and the sack**).

**Summer tournaments:** the World Cup, the Euros and the Africa Cup of Nations are played between seasons, for you to follow. The
results stay under **Nations** (Options > Teams and career > **Summer tournaments**).

**The Africa Cup in January:** from 2028 it's played in the winter, and the players picked for it, yours too, miss their clubs'
matches until their country is out. Your career page says who is going, two match days before (Options > Teams and career >
**Africa Cup in the winter**).

**New seats are rare:** a board won't pay for ground work in your first two seasons, or within five seasons of the last.

**Corners:** most big grounds have seats in all four corners, some smaller ones are open there. In a career, "Fill in a
corner" builds one, and you see it in your matches. The fans follow the corner round; most big grounds have a
curve, and some grounds go straight across.

**From non-league to the top:** an English career can start in the National League, National League North or National League
South. The players there are made-up part-timers on small wages, and the clubs sign only free players; your league place, the gate
and cup runs pay for better ones (Options > Teams and career turns these divisions off for new careers).
Careers in France, Germany, Italy, the Netherlands and Spain have their divisions down to the fourth level in the same way.

**Contracts:** every player has one to five years. The more he has left, the dearer he is; when it ends he can leave for nothing.
**Squad > Contracts** shows whose end and lets you offer new ones. **Transfers > Free players** lists those without a club, who can
join at any time. Few clubs sell a first-team player in January. Careers started before 1.3.8 have no contracts.

**Small clubs in the cups:** the FA Cup starts with the third qualifying round, and eight of its clubs come from the tier below
those divisions. Drawn away to one of them, or to a small National League club, you play at a ground with a few rows
of seats, no roofs and often a worn pitch. Other countries' cups (Spain, Germany, France, Italy, the Netherlands, Scotland and
Wales) have their small clubs too. The English ones, from the National League down to the
seventh tier, can be picked for single matches and your own leagues and cups as well. The ball runs on when it rains; bare earth is hard and quick on a dry day and slow mud on a
wet one (Options > More options > Grounds and crowd turns this off).

**Your own player ratings (optional):** Extras > **Import and export** > **Import** also takes a
ratings file of your own, used in place of the game's ratings (Options > Teams turns it off): any CSV with a row a player works. Each row needs a player's first name, last
name, common name, club, position, overall rating, and these 0-99 attributes: sprint speed,
stamina, strength, aggression, short passing, long passing, finishing, standing tackle, sliding
tackle, and the keepers' diving, handling, positioning and reflexes. Column names such as
`sprint_speed`, `stamina` and `overall_rating` (or `ability_rating`) are understood; a
`birthdate` column (27/05/2002) is used for ages.

## How to play

- **Shoot or pass:** tap fire. The player kicks the way he is running. Near the goal a tap is an
  aimed shot at the side the keeper leaves open.
- **Aftertouch:** just after a kick, the stick bends and lifts the ball. Forward dips it, back
  lifts it, left or right bends it. With the original game's curl the bend is strongest straight
  after the kick, so a short flick works best: hold it too long and it goes wide.
- **Curl shots** (Options > Rules, on by default): a shot curls in a smooth arc as long as you
  hold the stick to one side, the best way to bend one into a corner from the edge of the box.
- **Pass to a team-mate:** hold fire as the ball reaches you (the player stops it), point the stick at
  a team-mate and let go: it goes to the nearest one that way. The kick is as hard as the distance needs; holding longer doesn't add power.
- **Chip or lob:** tap B (L on the keyboard) for a low chip, hold it for a higher, longer lob.
- **Tackle:** fire when you don't have the ball. Mistimed tackles give away fouls.
- **Free kicks, corners and throw-ins:** the stick aims (left and right turn the aim, up and
  down the power); hold fire and push up or down to change the loft; tap fire to take it.
  Corner aim dots turn green when the cross will drop into the box.
- **Free kicks at goal:** the stick moves a mark in the goal. A line runs along
  the bar: press fire as it crosses the green. Grey is a weak shot at the keeper, red flies over.
  Then hold the stick to one side to curl it. Your best shooter takes it: a better one hits it
  harder and straighter, with more green and a slower line. A poor or tired one has less green and a
  quicker, uneven line. Press B (L) to cross or pass instead, with the aim above; from
  far out or a tight angle that comes first. The computer shoots from
  free kicks near goal too, by the same rules. Options > Rules brings back the original aim for all
  (and the computer passes again).
- **Defending a free kick:** before it is taken, stick left and right sets the number of players
  in the wall, up and down its distance.
- **Penalties:** a tap of the stick during the run-up puts the ball towards a corner (holding it
  all the way sends it wide). Saving one, push the stick the way you want the keeper to dive.
- **Your own tactics:** press **Move players** on Pick/View Teams, the career's Team & Tactics or Team Changes at half time, and
  put each player where you want him: one pitch for when you have the ball, one for when the other side has it. You can keep four.
- **Substitutions and tactics:** press Start (U) at a stoppage. Pressed while the ball is in
  play, the change waits for the next stoppage. Stick left and right on the first page changes
  the tactic. When one of your players is injured, the game stops and asks who comes on.

**Your own menu music:** Options > **More options** > Sound > **Add a song** takes .wav, .ogg and .mp3 files. Add as many as you like:
they play in a random order. They stay on your computer.

**An odd sound in a match?** Press N as you hear it: the game names the sounds just played and adds them to `sounds heard.txt` in
your `Documents\Goals` folder. Put the list in your report.

**Menu backgrounds:** the menus show one of 21 stadium pictures, a different one each time you start the game. Options >
**Menu background** can change them as you play, show only those that suit the time of day, keep the one you like best, or go back to
a plain pitch.

## Controls

A pad (Steam Deck, Xbox or PlayStation-style) or the keyboard. The same picture is in the game:
Options > Controls, where you can also add your own keys and change the pad's fire button.

![What each button of the pad does in a match](docs/images/controller.png)

**In a match**

| | Pad | Keyboard |
|---|---|---|
| Run / steer | left stick or d-pad | arrow keys or W A S D |
| Fire: shoot, pass, tackle (hold to trap) | A | Space or K |
| Chip or lob: tap for a low chip, hold for a higher, longer lob (a bar over the player shows how high) | B | L |
| Substitutions and tactics (at a stoppage; in play it's booked for the next one) | Start or L3 | U |
| Close the substitution page (or, for an injured player, let the game choose) | B | U |
| Action replay (again to leave it) | Y | Enter |
| Save the replay (while replaying) | X | S |
| Replay speed | L1 / R1 | 1, 2, 3 (full, half, quarter) |
| Zoom out / in | L1 / R1 or L2 / R2 | - / = |
| Zoom out / in during a replay or the highlights | L2 / R2 | - / = |
| Radar size | R3 | R |
| Pitch across or up the screen | | H |
| Leave the match: asks "QUIT THE MATCH?" first; A (fire) leaves, B or View again carries on | View | Esc |

**Two players on one computer** (set the away side to PLAYER 2 in Single Match): with two
pads, each has their own. On one keyboard, player 1 has W A S D and Space or K, player 2 the
arrow keys and Numpad 0 or /.

**In the menus:** stick or d-pad to move (hold up or down to keep moving), A to choose, B to go back. Start (or F10) opens the
Extras page: Options, LAN friendly, the asset browser and more. Options > Controls >
Set fire button changes the fire button.

**Sharing a saved goal:** save it while its replay is on (S, or X on a pad), then Replays > **Open folder** and send the
`.replay` file any way you like. It's small and isn't a video: a friend needs Goals! and their own disks, and drops the
file on their game's window (at the menus) to watch it. S or X keeps it on their Replays page. Your teams' names, kits and players
go in the file, so a career goal looks the same there; the disks' own teams don't.

**LAN friendly** (Extras): two computers on the same network, such as a PC and the Deck, one
each. The host plays the home side with its Single Match teams and presses **Host a match**; on
the other computer the game appears in the list by itself: choose it. Both need the same version.
For a friend in another house, join the two computers with an app such as Tailscale (not tested yet), type
the address the host's screen shows (with Tailscale, the one that begins with 100.) and press Join. Give the
address a name and press **Save friend**, and the list says when that friend is hosting. While you are hosting and
waiting, other computers that ask are told your teams, the game's version and your computer's name. If Windows
asks about the firewall, allow the game (it uses UDP ports 24680 and 24681).

## Credits

- The original Goal! (1993) was created by [Dino Dini](https://en.wikipedia.org/wiki/Dino_Dini%27s_Goal)
  and published by Virgin Games. Neither has any part in this port.
- Written by Claude (Anthropic's AI) using Claude Code: a fan-made, unofficial port of Goal!
  (Amiga, 1993).
- The 2026/27 squads in the builds: World 2026-27 by Davide Lorigliola
  ([SWOS 96/97 Mod](https://github.com/aminta/swos-9697-mod)), converted by Ben Baker for
  [OpenSWOS](https://github.com/benbaker76/OpenSWOS); ratings and changes since by this game's owner. As
  [their notes](https://worldofswos.com/static/openswos/README.txt) say, they draw on Transfermarkt (squads, values,
  coaches), the EA SPORTS FC ratings (skills), Wikipedia's contributors (kits,
  [CC BY-SA 4.0](https://creativecommons.org/licenses/by-sa/4.0/)) and Wikidata (CC0).
- Players' birth years: [Wikidata](https://www.wikidata.org), public domain (CC0).
- More crowd recordings in the builds, from Freesound, cut, layered, faded and changed in volume and speed for the game:
  - [Football-crowd-near-miss-from-freekick](https://freesound.org/s/196464/),
    [Football-crowd-GOAL](https://freesound.org/s/196461/) and
    [Football-crowd-Cheer+Jeers](https://freesound.org/s/196463/) by paulw2k, and
    [Crowd reactions in little stadium Nantes France MS](https://freesound.org/s/778329/) by
    YannSauvin: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  - [Football Crowd - Near miss Ooh 3 - Southampton Vs Hull at Saint Mary's Stadium](https://freesound.org/s/237682/)
    by Quistard: [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
  - [City Park ambience Casinotuin Ht 190610_0025](https://freesound.org/s/608893/) by
    [klankbeeld](https://freesound.org/people/klankbeeld/):
    [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  - [Efx gol](https://freesound.org/s/182799/) by audiosmedia,
    [Crowd screaming GOAL during the soccer game Mexico-Holland](https://freesound.org/s/241630/) by
    felix.blume, [noise#01](https://freesound.org/s/39733/) by huubjeroen and
    [Ambiance_Countryside (Brids, Farming, Wind)_Binaural](https://freesound.org/s/627061/) by KaleidacousticsAudio: public domain (CC0).
- Crowd recordings in the builds: sound effects obtained from ZapSplat (https://www.zapsplat.com).
  Their licence doesn't allow sharing the sound files themselves, so they are only inside the
  builds, not in this repository; built from source, the game uses its own generated crowd.

## Licence

The code in this repository is under the [MIT licence](LICENSE): use it, change it and share it, as long as you keep the notice.

It doesn't cover, and gives no rights to:

- The original Goal!: its name, graphics, sounds, data and code belong to their owners. None of its files are here.
- The squads, ratings, crowd recordings and music in the released builds. They have terms of their own: see Credits.

## For developers

You need [Git](https://git-scm.com), [Godot](https://godotengine.org) 4.7 (the standard version, not
.NET) and your own Goal! disks.

```
git clone https://github.com/G0nz0uk/Goals.git
```

1. In Godot's project list choose **Import** and open `game/project.godot` from the new `Goals` folder.
2. Press F5. The first run asks for your Goal! files, as in "First run" above.

To build the game: `powershell -File tools/export.ps1` (it writes `build/Goal-v2.exe` and
`build/Goal-v2.x86_64`). Install Godot's export templates first (Editor > Manage Export Templates).
If Godot isn't where the script looks, add `-Godot "C:\path\to\Godot_console.exe"`; the test script
takes the same.

**What isn't in the code**, only in the released builds:

- The 2026/27 squads and ratings (`game/data/football/`). Without them you have the teams on your disks;
  the 2026/27 career and the World Cup and Euros have no teams to play with.
- The recorded crowd sounds and the music (`game/audio/`). The game makes its own crowd noise instead.

**To send a change:** make a branch, commit to it, push it and open a pull request. The commands are
in [docs/GITHUB.md](docs/GITHUB.md), under "Letting a developer help".

The imported disks are verified by SHA-1 and cached in Godot's `user://gamedata`.

Choose teams with command-line arguments, e.g.
`-- "--home=english.tms:Newcastle United" "--away=english.tms:Chelsea"`. F2 toggles
interpolation and F3 the original look (whole pixels at 50 Hz) in a match.

### Editing teams

Teams > **Edit team** changes names, kits, the default tactic and the squad (positions,
shirts, formation roles, the 8 skills). Saving writes only your changes to
`user://packs/edits.json` (in Godot's user data folder). The file contains no original data, so
you can share it. Extras > Import and export makes a spreadsheet of every team.

### Bringing in v1 updates

v1 (`C:\goal!-port`, a separate project on the owner's computer; you don't need it) remains the place for
reverse engineering. To take its latest simulation code:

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

Start the game and import your disks once before the first run of the tests: the main tests need them.

Without the 2026/27 squads some tests can't pass: the menu, international and data tests report
failures, and the data test takes several minutes to give up.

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
