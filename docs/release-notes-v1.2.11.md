# Goals! 1.2.11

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

## What's new since 1.2.10

- **Tactics and line-ups are remembered:** the tactic and line-up you choose for a team before
  kick-off are kept for that team's next match (Single Match, League, Cup, International)
  instead of going back to the team's own each time. Single Match also remembers who plays
  each side (player or computer).
- **Passes count in the player figures:** your own team's passes weren't being counted at all,
  and every computer pass counted as completed even when you intercepted it. Both fixed, so the
  ratings now reward good passing on both sides.
- **Man of the match** goes to the winning side's best player, unless someone on the losing
  side was clearly better (a full point higher).
- **Keepers in coloured tops:** the shadow no longer picks up the shirt colour in the dives, and
  less of it elsewhere.

## Known

- LAN: no substitutions yet.
