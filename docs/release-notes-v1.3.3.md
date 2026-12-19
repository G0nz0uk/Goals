# Goals! 1.3.3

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

## New in 1.3.3

**Free kicks at goal**
- Harder to score from. A line now runs along the power bar by itself: press fire as it crosses
  the green. Grey is a weak shot at the keeper, red goes over the bar.
- Every player has his own bar: better shooters get more green and a slower line, tired ones less
  green and a quicker line.
- The goalkeeper goes back to the middle of his goal, and players face the way they should.

**The crowd**
- New crowd recordings mixed in with the old ones: near misses, build-up to a shot, jeers when the
  home side is well behind, and a reaction to fouls.
- The supporters' faces suit the country: mostly white across Europe, more mixed in the United Kingdom,
  France, Spain and their neighbours, black in Africa, a mixture in South America.
- At half-time the crowd claps the players off, then goes much quieter until the second half.
- On a snowy day the whole crowd wears coats, many with bobble hats and scarves.
- After a goal the fans' arms have elbows, sleeves and fists, and they punch the air, clap overhead or
  wave in their own time.
- A new goal celebration at the bigger grounds, in place of the original game's roar.
- Small grounds have a small crowd of their own: a quieter murmur, the odd chant, and their own
  goal celebration.
- Every save gets an "ooh" and applause, also when the keeper catches the ball without diving.
- The fans stand and clap the players off at half time and full time.
- The referee's whistle is quieter.
- To go back to the earlier recordings: Options > Sound > Crowd recordings > Before only.

**The grounds**
- New dugouts: big ones at big clubs, simple ones at small clubs, with coaches beside the manager
  pointing and shouting. The substitutes look like the players on the pitch, and jump up when
  their side scores. No advertising behind the dugouts.
- Roofs run the whole length of each stand, and the striped shadows have gone.
- Over 80 new made-up advertisers on the boards, in eleven languages, in a different order each
  match at the bigger grounds. The boards at small grounds are in bold colours.

**Highlights**
- While the goals are shown again at full time, press H (or B on a pad) to see one in the other
  view: up the pitch or across it. Options > Highlights' view can show them all both ways.

**Menus**

- 21 stadium pictures behind the menus, from big floodlit grounds to a village pitch, with the Northern
  Lights, storms, sunsets and fireworks. Options > Menu background: the plain pitch (still the normal
  one), all of them changing every 45 seconds, only those that suit the time on your computer's clock
  (morning, afternoon, evening, night), or the one you like best.
- Stadium names: over 600 clubs' grounds are named on their pictures (written from memory, so tell us
  about any that are wrong).
- Every club's ground can now be seen from above, with the same roofs, levels and rust as on the
  pitch: in Single Match, and with the Stadium button on a club's page in a career.
- In a career, the Stadium page shows your own ground: what you have built is edged in orange, and
  a crane stands where the builders are. Rebuild two sides and the rust goes in the match too.
- More options is now in groups (Match, Keepers, Set pieces, Sound and so on) with a search box over
  all of them. Each option has a short name, and what it does is explained at the bottom.
- Options has a Controls button: a picture of the pad with what each button does, your own keys
  and the pad's fire button.

## Match day

- Goal celebrations are livelier. Fans run down to the advertising boards, stewards try to take them
  back, some dodge past and the odd one hops over. Paper is thrown, and six team-mates join the scorer.
- The dugouts celebrate with random arms and jumps.
- Derbies: over 200 fixtures, club and international. The crowd is louder and sings more, and some of
  these games have more fouls, or lots. Options > More options turns derbies and the fans at the boards off.
- On snowy days some fans' breath shows, and some have hot drinks or carry them down the steps.
- Half time: change your tactic and make substitutions, and see a heatmap of where both teams have
  been playing. The heatmap is there at full time too.
- The match report marks penalties (30 PEN), and the player ratings page shows goals, penalties, own
  goals and cards.
- Every keeper comes off his line when an attacker is through. Weaker ones come later and less far.
- Practice: after a miss, the ball carries on for two and a half seconds before the next kick.

## Rules and replays

- Whoever takes a throw-in, free kick, corner, goal kick or kick-off can't play the ball again until another player has touched it,
  on both sides. With a free kick at his feet your player turns on the spot until he shoots or passes.
  Options > Rules turns this off.
- The computer no longer stands over a free kick for half a minute when all its players are marked.
- Zoom in and out during a replay or the highlights: L2 / R2, or - and =.
- The referee's red and yellow cards are smaller.

- No advertising in the net on a snowy pitch any more.

## Known issues

- Aiming a free kick at a post or the bar and trying to curl or dip it has been reported to get
  stuck. It hasn't been reproduced yet: if it happens, say what was on the screen.
- The new free kicks have been tested by the computer but hardly played by hand: say if they are
  too easy or too hard. They haven't been tried in a LAN match.
- For a LAN match, both players need the same version.
- The ball still bounces off the line where the advertising boards would be at the training
  pitch.
- A few fans may still sit on the dark wall just below the tunnel.
- Player 2's side still picks its own injury substitute.

## Credits

- The original Goal! (1993) was created by [Dino Dini](https://en.wikipedia.org/wiki/Dino_Dini%27s_Goal)
  and published by Virgin Games.
- Crowd recordings from Freesound, cut, layered, faded and changed in volume and speed for the game:
  - [Football-crowd-near-miss-from-freekick](https://freesound.org/s/196464/),
    [Football-crowd-GOAL](https://freesound.org/s/196461/) and
    [Football-crowd-Cheer+Jeers](https://freesound.org/s/196463/) by paulw2k, and
    [Crowd reactions in little stadium Nantes France MS](https://freesound.org/s/778329/) by
    YannSauvin: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).
  - [Football Crowd - Near miss Ooh 3 - Southampton Vs Hull at Saint Mary's Stadium](https://freesound.org/s/237682/)
    by Quistard: [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
  - [Efx gol](https://freesound.org/s/182799/) by audiosmedia,
    [Crowd screaming GOAL during the soccer game Mexico-Holland](https://freesound.org/s/241630/) by
    felix.blume and [noise#01](https://freesound.org/s/39733/) by huubjeroen: public domain (CC0).
- Other crowd recordings: sound effects obtained from ZapSplat (https://www.zapsplat.com).
