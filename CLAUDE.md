# Goal! v2: working rules

- Owner: andre. Plain British English in docs and progress reports.
- No original game data in this repo or in exports. Assets are decoded at runtime from the
  player's disks via `GameData`. Never copy files from `C:\goal!-port\game\assets\original`,
  `extracted/` or `source/` into this project.
- Never modify `C:\goal!-port\source` or anything in v1. Read v1 for reference only.
- Keep the simulation deterministic and separate from presentation (see docs/ROADMAP.md).
  Gameplay changes to original behaviour need the owner's agreement and an option toggle.
- Separate verified original behaviour from assumptions (mark unverified values, such as
  the 8287 Hz sample preview rate).
- Run `powershell -File tools/run_tests.ps1` after changes to importers or decoders.
- Don't commit or push unless asked. Never push; give andre the commands.
- Git and GitHub commands live in docs/GITHUB.md: when andre is given a command that isn't
  there yet (branches, tags, releases ...), add it with a plain explanation.
- Record progress and next steps in NOTES.md.
