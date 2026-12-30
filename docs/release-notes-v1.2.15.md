# Goals! 1.2.15

A fan-made port of Goal! (Amiga, 1993) for Windows, Linux and the Steam Deck, written by
Claude (Anthropic's AI) using Claude Code, with additions of its own. Unofficial: not made or
endorsed by the original game's authors or publishers. Made for one person's own use, but
anyone with their own Goal! disks is welcome to use it. It needs your own Goal! disks (WHDLoad
.lha/.zip, ADF images or an .hdf): nothing from the original game is in these files.

## Downloads

- **Goal-v2.exe**: Windows (64-bit).
- **Goal-v2.x86_64**: Linux and the Steam Deck. Make it executable (Properties > Permissions >
  "Is executable", or `chmod +x Goal-v2.x86_64`), then on the Deck add it to Steam as a
  non-Steam game (see docs/STEAM-DECK.md).

## What's new since 1.2.14

- **European competitions fixed:** the clubs from abroad were far too weak (Madrid White,
  Catalonia Blue and Munich Red played like Second Division sides). Their strength now matches English
  clubs with squads of the same quality. A career already started gets this from its next
  season.
- **Career cups screen:** CUPS now shows each cup as the World Finals and European Finals hub does: your last
  match in large text with the scorers and the aggregate, your next match, and the draw round by
  round either side of the final, with every club's shirt. LIST shows the old list.
- **Loans:** loan a substitute or reserve in from his page (to January in the summer window, or
  to the end of the season) for a fee of 5% or 10% of his value; LOAN OUT on your squad page.
  Players on loan can't be bought or sold and go back when the loan ends.
- **Wish list:** WATCH on a player's page; WISH LIST on the transfer page shows where each is now,
  his price, and whether he wants to leave.
- **Players who want to leave:** a substitute better than your first eleven, or a star stuck
  outside the top division, can become unhappy (shown on the hub and squad page; he plays a
  little worse until picked or sold). At other clubs some players want to leave: they'll agree
  terms with you, but their club can still refuse to sell.
- **Menu music:** the generated music is gone. Put your own `menu.wav` (or .ogg, .mp3) in a
  `music` folder in the save folder (on Windows `%APPDATA%\Godot\app_userdata\Goal! v2\music\`, on Linux and the
  Deck `~/.local/share/godot/app_userdata/Goal! v2/music/`)
  and it plays in the menus. Options > Sound turns it off.

## Credits

- Crowd recordings: sound effects obtained from ZapSplat (https://www.zapsplat.com).

## Known

- LAN: no substitutions or tactics yet.
- European draws can pair two clubs from the same country in the first round.
