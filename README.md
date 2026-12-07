# Goals!

A fan-made Godot 4.7 port of Goal! (Amiga, 1993), for Windows, Linux and the Steam Deck. It
was written by Claude, Anthropic's AI, using Claude Code. It is unofficial: not made, endorsed
or supported by the original game's authors or publishers. It was made for andre's own use,
but anyone with their own copy of Goal! is welcome to use it. It builds on the faithful v1
recreation in `C:\goal!-port` (the project's folders and builds still carry the working name
"Goal v2").

**No original game data is included.** When it first runs, the port asks for the
player's own copy: ADF disk images, a WHDLoad install (folder, `.lha` or `.zip`), or an
`.hdf` hard-disk image. The disks inside are verified by SHA-1 and cached in Godot's
`user://gamedata`. Everything else (graphics, pitches, sounds, data) is decoded from
those disks at runtime.

Supported release: v1.1 (SPS 1817), Disk.1 + Disk.2. See `game/scripts/import/known_releases.gd`.

## Run

**Windows build:** run `tools/export.ps1`, then double-click `build\Goal-v2.exe`. No Godot needed.
On first run it asks for your Goal! files.

**From the editor:**
Open `game/project.godot` in Godot 4.7 and press F5. On a first run, choose your Goal! files
or drag them onto the window. The browser then lists every file on both disks and has two
play buttons:

- **Play match (v2 widescreen, smooth)**: v1's simulation drawn at your display's frame rate,
  interpolated between the original 50 Hz updates, with a wider view. F2 toggles
  interpolation, F3 the original look (whole pixels at 50 Hz), -/= zoom, Enter action replay
  of the last 10 seconds (1/2/3 = full, half, quarter speed; S saves it; Enter or Esc to return),
  H horizontal/vertical view, Esc back. Matches have the original clock and match lengths,
  goals and score, half/full time and sound effects. Options (title menu) covers display,
  match defaults, volume, extra keys and the gamepad fire button. Replays (title menu) plays
  saved ones.
- **v1 research lab**: v1's own scene at the original 320x256 layout.

Choose teams with command-line arguments, e.g.
`-- "--home=english.tms:Newcastle United" "--away=english.tms:Chelsea"` (default Aberdeen v
Arsenal). Players are drawn in the teams' real kits.

## Editing teams

Team select > **Edit team…** changes names, kits, the default tactic and the squad (positions,
shirts, formation roles, the 8 skills). Saving writes only your changes to
`user://packs/edits.json` (in Godot's user data folder). The file contains no original data, so
you can share it. **Export .tms** writes the whole team file in the original format, for use with
the Amiga game.

## Bringing in v1 updates

v1 (`C:\goal!-port`) remains the place for reverse engineering. To take its latest simulation code:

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
