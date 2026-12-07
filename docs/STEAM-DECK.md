# Playing Goals! on the Steam Deck

The Deck runs the Linux build. It needs your own Goal! files (WHDLoad .lha/.zip, ADF disk
images or an .hdf), the same as on a PC.

## Install

1. On the Deck, switch to Desktop Mode (Steam button > Power > Switch to Desktop).
2. In the browser, open the repository's Releases page on GitHub, pick the newest release and
   download `Goal-v2.x86_64` (the Linux build; the .exe is for Windows). Make a folder such as
   `~/Games/Goal-v2/` and move the file there. Copy your Goal! files to the Deck too (USB stick,
   SD card or download), for example into `~/Downloads/`.
3. In Desktop Mode, right-click the file > Properties > Permissions > "Is executable".
4. In Steam (Desktop Mode): Games > Add a Non-Steam Game > Browse > choose `Goal-v2.x86_64`.
5. Back in Game Mode, start it from your library. It runs fullscreen automatically on the Deck
   (Steam sets `SteamDeck=1`; Options > Fullscreen changes it).

## First run

Press A on **Find my Goal! files**. It looks in Downloads, Desktop, Documents, your home folder
and SD cards (`/run/media`). "Choose folder…" also works if your files are elsewhere.

## Controls

| Pad | Menus | Match |
|---|---|---|
| D-pad / left stick | move | move / steer |
| A | select | fire (shoot, pass, tackle; hold to trap) |
| B | back | chip (with the substitution panel open: close it) |
| Y | | action replay |
| X | | save the replay (while replaying) |
| L1 / R1 | | zoom out / in (replay: quarter / full speed) |
| Start or L3 | | substitution: the panel at a stoppage; booked for the next one in play or a replay |
| R3 | | radar size |
| View (Back) | | leave the match |

A different fire button: Options > Set pad fire button.

Not yet tested on real Deck hardware. The fullscreen switch, pad layout and folder search were
checked on Windows with the Deck's 1280x800 resolution and a simulated Deck flag.

## Testing a new version on the Deck (andre's checklist)

1. Download `Goal-v2.x86_64` from the GitHub release (Desktop Mode, the browser), replace the
   old one in `~/Games/Goal-v2/`, and make it executable again (step 3 above).
2. Start it from Steam in Game Mode. Check it fills the screen and the pad moves through menus.
3. Play a Single Match for a minute: controls, sound, replay (Y), leave (View).
4. League: SKIP a computer v computer match, then STATS: results show scorers, minutes, cards.
5. Cup: the same, and STATS.
6. 2026/27 career > Transfers > FILTERS: change a filter, SHOW PLAYERS.
7. Teams > edit a team: everything fits without scrolling sideways; "Show looks" switches.
8. Anything wrong: a photo of the screen, or `~/.local/share/godot/app_userdata/Goal! v2/logs/`
   (the log files), and tell Claude what happened.
