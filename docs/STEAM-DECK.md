# Playing Goals! on the Steam Deck

The Deck runs the Linux build. It needs your own Goal! files (WHDLoad .lha/.zip, ADF disk
images or an .hdf), the same as on a PC.

## Install

1. Switch to Desktop Mode (Steam button > Power > Switch to Desktop).
2. Make a folder called `goals` in your home folder. In the browser, download
   `Goal-v2.x86_64` from the repository's newest release on GitHub (the Linux
   build; the .exe is for Windows) and move it into `goals`. Copy your Goal! file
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
   runs full screen (Steam sets `SteamDeck=1`; Options > Fullscreen changes it), and the import is kept, so it goes straight to the menu.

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

## Testing a new version on the Deck (the owner's checklist)

1. Download `Goal-v2.x86_64` from the GitHub release (Desktop Mode, the browser), replace the
   old one in `~/goals`, and make it executable again (`chmod +x Goal-v2.x86_64`, step 3).
2. Start it from Steam in Game Mode. Check it fills the screen and the pad moves through menus.
3. Play a Single Match for a minute: controls, sound, replay (Y), leave (View).
4. League: SKIP a computer v computer match, then STATS: results show scorers, minutes, cards.
5. Cup: the same, and STATS.
6. 2026/27 career > Transfers > FILTERS: change a filter, SHOW PLAYERS.
7. Teams > edit a team: everything fits without scrolling sideways; "Show looks" switches.
8. Anything wrong: a photo of the screen, or `~/.local/share/godot/app_userdata/Goal! v2/logs/`
   (the log files), and tell Claude what happened.
