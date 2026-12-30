# Goals! 1.2.18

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

## New in 1.2.18

**Practice** (main menu > Practice; then your team on the left, the side you practise against
on the right)
- Attack against the keeper: your team against the other side's keeper alone, for passing and
  shooting.
- Penalties, free kicks (around the edge of the box, with the wall), corners and throw-ins, one
  after another.

**Matches**
- A foul on your player named your keeper: it now names the player who was fouled.
- A keeper who comes off his line (Options > Rules > Keepers come out, still off by default)
  gathers the ball in his box when he reaches it, and kicks it clear outside it.
- First-time shots: a tap of fire as the ball comes to your player is kept until it reaches
  him, so he kicks it first time. Holding fire for a ball at knee to chest height volleys it.
- Very tired players make mistakes (passes and shots go astray), can pull up injured, and the
  computer substitutes them (Options > Rules).
- Rough play: tired players, and some teams when three or more goals down, foul more
  (Options > Rules).
- The keeper's colours no longer bleed into his dives (a yellow keeper showed green patches).
- A dashed technical area in front of each dugout.

**Career**
- Referees: each match has one of the 16 referees from your disks, and a strict one shows more
  cards. STATS > REFEREES lists who gives the most yellow and red cards, this season and over
  the career.

**Menus**
- The chosen button is white with an orange ring (it was a lighter yellow, hard to see).
- At half time CONTINUE is lit from the start.
- The league table screen: up and down move between PLAY and the buttons below; the mouse moves
  the highlight.

## Known issues

- Keepers coming out, first-time shots, tired players' mistakes and rough play are new and
  haven't been tried much in real play.
- A couple of crouching keeper poses may still show a little green in a coloured kit.
