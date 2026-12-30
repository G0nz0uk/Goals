# Goals! (working name Goal! v2): working rules

- "The owner" is whoever runs this repository; never write their name in the project. Plain British English in docs and progress reports.
- The port is called Goals!. "Goal!" means the original Amiga game (1993) only: "your Goal!
  disks", "a port of Goal!". Public wording (README, release notes, menus) says it is a
  fan-made, unofficial port written by Claude; the owner takes no credit for it as its author.
  It was made for the owner's own use, but others are welcome to use it.
- It is for Windows, Linux and the Steam Deck only: no exports for the Amiga game (such as
  .tms files).
- Keep the internal project name "Goal! v2" (game/project.godot config/name): the save folder
  (app_userdata/Goal! v2) is named after it, and changing it loses players' data.
- No original game data in this repo or in exports. Assets are decoded at runtime from the
  player's disks via `GameData`. Never copy files from `C:\goal!-port\game\assets\original`,
  `extracted/` or `source/` into this project.
- One exception (the owner, 23 Dec 2026): a few screenshots of the port, in docs/images, may show
  the original's graphics. Never its files, sprite sheets or recordings of the original.
- Never modify `C:\goal!-port\source` or anything in v1. Read v1 for reference only.
- Keep the simulation deterministic and separate from presentation (see docs/ROADMAP.md).
  Gameplay changes to original behaviour need the owner's agreement and an option toggle.
- Separate verified original behaviour from assumptions (mark unverified values, such as
  the 8287 Hz sample preview rate).
- Run `powershell -File tools/run_tests.ps1` after changes to importers or decoders.
- Don't commit or push unless asked. Never push; give the owner the commands.
- Git and GitHub commands live in docs/GITHUB.md: when the owner is given a command that isn't
  there yet (branches, tags, releases ...), add it with a plain explanation.
- Record progress and next steps in NOTES.md.
