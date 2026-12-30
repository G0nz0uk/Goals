# Data formats decoded in v2

The disk catalogue, ILBM, pitch and sprite formats follow the v1 research
(`C:\goal!-port\docs\disk-format.md`, `tools/decode_pitch.py`, `tools/export_runtime_assets.py`).
The formats below were decoded for v2 on 24 November 2026.

## Teams (`*.tms`, disk 1)

Big-endian. Validated on all nine files (182 teams). Record extents chain exactly from the
index to the end of each file. Field meanings come from the original code. The addresses
below are SR `master.chp` unless marked SPS; the SPS 1817 `master.dex` has the same loader
36 bytes later ($bc4c), and its editor table and kit palette are byte-identical.

```
u32 N
N x { u32 record_offset ; char name[28] }        first record at 4 + 32N
record (in memory each team gets an 898-byte slot, so at most 30 players):
  char name[20] ; char manager[20]
  u16 default_tactic      0 4-2-4, 1 4-3-3, 2 4-4-2, 3 5-3-2  ($164f0: used when no tactic chosen)
  u16 player_count
  u8  kit[6]              first kit {main, second, style}, second kit {main, second, style}
                          ($bb1c copies them to team +$22,+$24,+$20 / +$28,+$2a,+$26)
  player_count x 28 bytes:
    char name[16]         -> player +$18e
    u8 position           0 G, 1 D, 2 M, 3 F -> +$19e
    u8 shirt              squad number. $bb7e fills match slots 0-10 with shirts 1-11;
                          12 and 14 are the usual bench numbers
    u8 role               formation role 1-11 (1 = keeper) -> +$16c (stored minus 1). The
                          tactics loader $16590 hands .tac block N to the player with role N,
                          and possession targets ($142c0) depend on the ball-holder's role
    u8 skills[8]
    u8 pad (always 0)
```

### Skills

Loader `$bbc2` stores each byte into the player structure. The in-game editor maps its
labels to record offsets through the table at A5-$4b38 (SPS) / A5-$4c00 (SR), and clamps
values to 0–200 (`$ca32`).

| Byte | Editor label | Runtime field | Runtime value |
|---|---|---|---|
| 0 | Pace | +$17c max speed | clamp((pace + 160) × S / 320, 120, 360). S = A5-$155e, set by the caller (source not yet traced) |
| 1 | Stamina | +$182 | byte >> 1 |
| 2 | Resilience | +$18a | byte >> 1 |
| 3 | Aggression | +$184 | byte >> 1 (v1 calls this "aerial") |
| 4 | Passing | +$186 | byte >> 1 |
| 5 | Shooting | +$180 | byte >> 1 |
| 6 | Tackling | +$188 | byte >> 1 (v1 calls this "contact") |
| 7 | Keeping | +$18c | byte >> 1 |

Six of these also match v1's RAM capture of the running original (Granite City Red) exactly.

Data quirk: I.F.C. Nurnberg (german.tms) has role 0 on its shirt-1 keeper and role 1 on the
reserve keeper. What the original does with this is untested.

### Kits

Kit colours 0–15 index a table in master.dex (A5-$60f2 SPS, A5-$61ba SR) of
{u16 OCS colour, u16 group}, read via routine $9086 (SR). The menu writes the result to
COLOR08/09. The group (0–8) is probably used for kit-clash checks (untraced).

| # | OCS | | # | OCS | | # | OCS | | # | OCS |
|---|---|---|---|---|---|---|---|---|---|---|
| 0 | 00a navy | | 4 | eee white | | 8 | 800 claret | | 12 | fe0 yellow |
| 1 | 03d blue | | 5 | 777 grey | | 9 | b20 red | | 13 | f7b pink |
| 2 | 47f sky | | 6 | 555 dark grey | | 10 | d00 bright red | | 14 | 909 purple |
| 3 | 0bb teal | | 7 | 000 black | | 11 | e80 orange | | 15 | 4c4 green |

v2 reads this table from the player's master.dex rather than hard-coding it.
Styles 0–5 = plain, stripes, hoop, sleeves, halves, sash. `kit1ico.iff`–`kit6ico.iff` show
each style, drawn with palette index 8 for the main colour and 9 for the second.
The `kitNbico.iff` variants are the same shapes in other colours. The 12 player sheets
`s1a`–`s6b` presumably pair with the 6 styles; to be confirmed.

## Tactics (`*.tac`, disk 1)

There are 10 outfield role blocks of 0x260 bytes. Each holds 152 BE16 (x, y) targets in
roughly 912 x 1392 pitch units. v2's decode matches v1's exported JSON exactly. Sector and
possession selection are described in v1 `docs/team-play.md`.

## Text (`text.eng/fre/ger/ita/spa/nor`, disk 1)

Newline-separated Latin-1 strings. A line beginning with `!` starts a named section
(`!MainMenu`, `!Options`, ...), and all six languages share the same section list. `~n` is
a line break. Bytes 1–4 are placeholders the game fills in. The section `Ko3Test` holds
Dino Dini's development menus (pitch map editor, tactic editor, "GOAL! V1.5 BETA").
