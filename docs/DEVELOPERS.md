# For developers

[Back to the front page](../README.md)

The project's folders and builds still carry the working name "Goal v2".

You need [Git](https://git-scm.com), [Godot](https://godotengine.org) 4.7 (the standard version, not
.NET) and your own Goal! disks.

```
git clone https://github.com/G0nz0uk/Goals.git
```

1. In Godot's project list choose **Import** and open `game/project.godot` from the new `Goals` folder.
2. Press F5. The first run asks for your Goal! files, as for any player.

To build the game: `powershell -File tools/export.ps1` (it writes `build/Goal-v2.exe` and
`build/Goal-v2.x86_64`). Install Godot's export templates first (Editor > Manage Export Templates).
If Godot isn't where the script looks, add `-Godot "C:\path\to\Godot_console.exe"`; the test script
takes the same.

**What isn't in the code**, only in the released builds:

- The 2026/27 squads and ratings (`game/data/football/`). Without them you have the teams on your disks;
  the 2026/27 career and the World Finals and European Finals have no teams to play with.
- The recorded crowd sounds and the music (`game/audio/`). The game makes its own crowd noise instead.

**To send a change:** make a branch, commit to it, push it and open a pull request. The commands are
in [GITHUB.md](GITHUB.md), under "Letting a developer help".

The team editor saves only the player's changes, in `user://packs/edits.json`.

The imported disks are verified by SHA-1 and cached in Godot's `user://gamedata`.

Choose teams with command-line arguments, e.g.
`-- "--home=english.tms:Tyneside" "--away=english.tms:West London Blue"`. F2 toggles
interpolation and F3 the original look (whole pixels at 50 Hz) in a match.

## Bringing in v1 updates

v1 (`C:\goal!-port`, a separate project on the owner's computer; you don't need it) remains the place for
reverse engineering. To take its latest simulation code:

```powershell
python tools/sync_v1.py                       # copy + rewrite v1 scripts, regenerate table manifest
powershell -File tools/check_v1_equivalence.ps1   # v2 must replay v1's trace byte-for-byte
```

The sync tool replaces v1's bundled assets with runtime decoding (`OriginalAssets`), and every
table v1 copied from the original executable with a runtime read from the player's master.dex
(`OriginalBinary`). Nothing from the game is stored in v2.

## Tests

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

## Layout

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
