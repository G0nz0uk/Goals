# Installing: more help

[Back to the front page](../README.md)

For the Steam Deck, see [STEAM-DECK.md](STEAM-DECK.md).

## Which Goal! files work

Goal! v1.1 (SPS 1817), both disks. The game checks each disk and says so if it doesn't recognise one.

| What you have | File types |
|---|---|
| Disk images | `.adf` (both disks) |
| A WHDLoad install | its folder, or the archive: `.lha`, `.lzh` or `.zip` |
| A hard-disk image with Goal! installed | `.hdf` |
| A `.zip` with the disk images inside | `.zip` |

For example, the WHDLoad installs `Goal_v1.01_1817.lha` (StingRay) and `Goal_v0.96_1817.zip`
(Mr. Larmer) both work: "1817" is the SPS number. A cracked v1.0 disk ("[cr SR]") is a
different version and isn't supported.

## Finding them

**Find my Goal! files** looks in Downloads, Desktop, Documents, your home folder, SD cards and USB sticks, a few folders deep. If they're
somewhere else, choose the file or folder yourself, or drag it onto the window. You only do this once: the game keeps its own copy, so
you can move or delete the originals afterwards.

## Where your saves are

There is no setup program, and you can keep the game file anywhere, even on a USB stick. Your careers, settings, replays, team
edits and the data read from your disks are kept in a folder of their own:

| System | Folder |
|---|---|
| Windows | `%APPDATA%\Godot\app_userdata\Goal! v2` (paste it into File Explorer's address bar) |
| Linux and the Steam Deck | `~/.local/share/godot/app_userdata/Goal! v2` |

- **To move to another computer,** copy the game file and that folder.
- **To remove the game,** delete the game file. Delete that folder too if you want everything gone: your saved careers go with it.
