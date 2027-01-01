# Git and GitHub guide

The commands we use for Goals! (working name Goal! v2), what they do, and when to use them. Claude adds to this as we
use new ones. Claude never pushes: it gives the owner the commands, and the owner runs them.

- Repository: https://github.com/G0nz0uk/Goals (remote name `origin`)
- Local copy: `C:\ports\goal-v2-port`, main branch `master`
- Run every command from `C:\ports\goal-v2-port` unless it says otherwise.

Words used below:
- **commit**: a saved snapshot of the files, with a message.
- **branch**: a line of commits with a name (`master`, `worktree-session6-fixes`).
- **remote**: the copy on GitHub (`origin`).
- **push / pull**: send your commits to GitHub / fetch GitHub's commits into yours.

## The everyday commands, to learn first

Each has more about it further down. 1.3.45 and 1.3.46 are examples: use the version you're working on.

**1. Save your work and send it to GitHub**

```
git status                      # what has changed? (safe, changes nothing)
git add -A                      # pick all the changes
git commit -m "What changed"    # save a snapshot on this computer
git push                        # send it to GitHub, where anybody can read it
```

**2. Test and build the game**

```
powershell -File tools/run_tests.ps1    # all the tests (over half an hour)
powershell -File tools/export.ps1       # the Windows and Linux files, in build/
```

**3. Make a new release, hidden at first**

Change `config/version` in `game/project.godot`, write `docs/release-notes-v1.3.46.md`, do 1 and 2, then:

```
gh release create v1.3.46 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.46" --notes-file docs/release-notes-v1.3.46.md --prerelease --draft --target master
```

**4. Put newer files and notes in the hidden release**

```
gh release upload v1.3.46 build/Goal-v2.exe build/Goal-v2.x86_64 --clobber
gh release edit v1.3.46 --notes-file docs/release-notes-v1.3.46.md
```

**5. Show it to everybody** (`git push` first: the tag goes on the newest commit on GitHub)

```
gh release edit v1.3.46 --draft=false    # or Publish release on the website
git fetch --tags                         # copy the tag GitHub made to this computer
gh release edit v1.3.46 --draft          # changed your mind: hide it again
```

**6. Look at releases, or remove an old one**

```
gh release list
gh release delete v1.3.45 --yes --cleanup-tag    # the release, its files and its tag, for good
```

**Which is which:** `git` looks after the code and its history; `gh` looks after what's only on GitHub's website, such as releases.
Never use `git push --all`: it sends every branch on this computer, private ones too. Plain `git push` sends only the one you're on.

## How git works, in two minutes

Your work lives in three places, and most commands move changes from one to the next:

```
 your files          staging area          your commits            GitHub
 (the folder)   -->  (what goes in    -->  (history on     -->    (origin)
                      the next commit)      your PC)
          git add -A           git commit -m "..."     git push
                                                  <--  git pull
```

- **Your files** are just the folder you edit. Git notices changes but saves nothing on its own.
- **Staging** (`git add`) picks which changes go into the next commit.
- **A commit** is a snapshot of the whole project with a message, an author and an ID
  (like `05dac9c`). Commits are permanent history: you can always go back to one.
- **Pushing** copies your commits to GitHub; until then they're only on your PC.
- **A branch** is just a name pointing at the latest commit of one line of work. Making a commit
  moves the branch forward. `master` is the main one.
- **GitHub** is a copy of the repository online, plus extras git doesn't have: the website,
  releases with downloadable files, and issues.

`git status` tells you where you are in all this at any time; when unsure, run it first.

Nothing from the original game (disks, decoded graphics, recordings in `reference/`) ever goes
into the repository or a release. `.gitignore` keeps `reference/` and `build/` out.


## Looking around (safe, changes nothing)

| Command | What it shows |
|---|---|
| `git status` | Changed and new files, and whether you're ahead of or behind GitHub. |
| `git status -sb` | The same, short. The first line reads like `## master...origin/master [ahead 2]`. |
| `git log --oneline -10` | The last 10 commits, one line each. |
| `git log --oneline master..some-branch` | Commits on `some-branch` that master doesn't have yet. |
| `git diff` | Exactly what changed in files you haven't committed yet. |
| `git branch -a` | All branches, local and on GitHub. |
| `git remote -v` | Where `origin` points. |
| `git stash list` | Work you've put aside with `git stash` (see below). |


## Saving work: commit and push

Claude normally makes the commits when you say "commit". To do it yourself:

```
git add -A
git commit -m "Short summary of the change"
git push
```

- `git add -A` stages every change, including new and deleted files, for the next commit.
  Check `git status` first, so nothing unexpected goes in.
- `git commit -m "..."` saves the snapshot locally. Nothing leaves your PC yet.
- `git push` sends your new commits to GitHub. Plain `git push` works because of the
  `-u` used the first time (below).


## First-time setup (done 26 Nov 2026, for reference)

```
git remote add origin https://github.com/G0nz0uk/Goal-Port.git
git push -u origin master
```

- `git remote add origin <url>` tells the local repository where the GitHub copy lives,
  under the usual name `origin`. Only ever needed once.
- `git push -u origin master` uploads master and links your local master to GitHub's
  (`-u` = "upstream"), so later `git push`, `git pull` and `git status` know what to compare with.


## Getting GitHub's changes

```
git pull
```

Fetches new commits from GitHub and adds them to your branch. Only needed if something changed
on GitHub (for example an edit made on the website, or work from another PC).


## Putting work aside: stash

```
git stash push -u -m "what this is"
git stash list
git stash show -p stash@{0}
git stash pop
git stash drop
```

- `stash push` takes your uncommitted changes off the working files and keeps them to one side,
  so the folder is clean. `-u` includes new files git wasn't tracking; `-m` is a label.
- `stash list` shows what's put aside (`stash@{0}` is the newest).
- `stash show -p stash@{0}` shows what's in one, in full.
- `stash pop` puts the newest back into your files and removes it from the list.
- `stash drop` deletes the newest one for good. Only once you're sure it's not needed.

Used on 26 Nov to move master's old uncommitted copy of the 25 Nov work aside before the merge.
That stash (`old copy of tonight's work`) is now redundant: everything in it is in the commits.


## Branches

A branch lets a piece of work go on without touching master until it's ready.

```
git switch -c new-feature
git switch master
git merge --ff-only new-feature
git push
git branch -d new-feature
```

- `git switch -c new-feature` makes a new branch from where you are and moves onto it.
- `git switch master` goes back to master (commit or stash your changes first).
- `git merge --ff-only new-feature` brings the branch's commits into master. "Fast-forward
  only" means git just moves master forward to the branch's latest commit. It refuses if the
  two have split apart (both have new commits), so it can never make a tangled merge; if it
  refuses, ask Claude.
- `git branch -d new-feature` deletes the branch once it's merged (git refuses if it isn't).

To share a branch on GitHub before it's merged: `git push -u origin new-feature`.

### Claude's worktrees

Claude often works in a separate folder, a **worktree**, on its own branch, so master stays
untouched while you test. The current one:

- Folder: `C:\ports\goal-v2-port\.claude\worktrees\session6-fixes`
- Branch: `worktree-session6-fixes`
- Its build: `...\session6-fixes\build\Goal-v2.exe`

When Claude says a worktree's work is ready, bring it into master (from `C:\ports\goal-v2-port`):

```
git merge --ff-only worktree-session6-fixes
git push
```

Then rebuild master's exe if you want it there too: `powershell -File tools/export.ps1`.

```
git worktree list
```

shows every worktree folder and its branch.


## Tags and versions

A tag is a permanent name for one commit, used for version numbers (`v0.1.0`, `v0.2.0`, ...).

```
git tag -a v0.1.0 -m "First playable release"
git push origin v0.1.0
git tag
```

- `git tag -a v0.1.0 -m "..."` tags the current commit, with a message (`-a` = annotated, the
  kind GitHub shows properly).
- `git push origin v0.1.0` sends the tag to GitHub. Tags don't go up with a plain `git push`.
- `git tag` lists all tags.

Numbering (suggested): `v0.x.y` while it's in testing; the middle number for new features, the
last for fixes only. `v1.0.0` when you call it finished.

Before tagging a release: version number in `game/project.godot` (`config/version`), all tests
passing (`powershell -File tools/run_tests.ps1`), fresh builds (`powershell -File tools/export.ps1`),
Steam Deck checks (`docs/STEAM-DECK.md`).


## Releases

A GitHub release is a tag plus downloadable files and notes, on the repository's Releases page.
They use the `gh` command (GitHub CLI, installed in `C:\Program Files\GitHub CLI`).

```
gh auth login
gh release create v0.1.0 build/Goal-v2.exe build/Goal-v2.x86_64 --title "v0.1.0" --notes-file release-notes.md
gh release list
gh release view v0.1.0 --web
```

- `gh auth login` signs `gh` in to your GitHub account (once; it asks questions in the terminal).
- `gh release create` makes the release for an existing tag (push the tag first) and uploads
  the Windows exe and the Linux build (Steam Deck). `--notes-file` takes the release notes from a
  file; Claude can write them from NOTES.md. Add `--draft` to check it on GitHub before anyone
  can see it, or `--prerelease` to mark a test version.
- `gh release list` lists releases; `gh release view v0.1.0 --web` opens one in the browser.

Releases hold only the port: players import their own Goal! disks.


### Making the v1.0.0 release (Windows and Linux / Steam Deck)

Claude has committed the work. In a terminal in `C:\ports\goal-v2-port`:

```
git push
git tag -a v1.0.0 -m "Goal! v2 1.0.0"
git push origin v1.0.0
gh release create v1.0.0 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goal! v2 1.0.0" --notes-file docs/release-notes-v1.0.0.md --prerelease
```

- `git push` sends the new commits to GitHub.
- `git tag -a v1.0.0 -m "..."` names the current commit "v1.0.0", the version in
  `game/project.godot`.
- `git push origin v1.0.0` sends the tag (tags don't go with a plain `git push`).
- `gh release create ...` makes the release page for the tag and uploads both builds: the
  Windows exe and the Linux build for the Steam Deck. `--prerelease` marks it as a test version;
  leave it out when you're happy with it.
- On the Deck, download `Goal-v2.x86_64` from the release page (Desktop Mode, the browser), then
  follow docs/STEAM-DECK.md (make it executable, add it to Steam as a non-Steam game).
- The builds carry the 2026/27 squads and your ratings (game/data/football). You decided (19 Dec) they
  stay in the releases when the repository goes public. They aren't in the code.

If the release needs replacing (a fixed build, same version):

```
gh release upload v1.0.0 build/Goal-v2.exe build/Goal-v2.x86_64 --clobber
```

- `gh release upload` adds files to an existing release; `--clobber` replaces files with the
  same names.


### Making the v1.1.0 release

Claude has committed the work. In a terminal in `C:\ports\goal-v2-port`:

```
git push
git tag -a v1.1.0 -m "Goal! v2 1.1.0"
git push origin v1.1.0
gh release create v1.1.0 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goal! v2 1.1.0" --notes-file docs/release-notes-v1.1.0.md --prerelease
```

The same four steps as v1.0.0 above, with the new number: send the commits, name the commit
"v1.1.0", send the name, then make the release page with both builds (Windows, and Linux for
the Steam Deck). Then test on the Deck with the checklist in docs/STEAM-DECK.md.


### Removing old releases

the owner, 18 Dec: "maybe we can remove all the releases and start with version 1.0 again?" It can be
done, but **it can't be undone**: the files and notes are deleted from GitHub for good.

```
gh release list --limit 100
gh release delete v1.2.5 --cleanup-tag
git fetch --prune --prune-tags
```

- `gh release list --limit 100` lists every release, so you can see what would go.
- `gh release delete v1.2.5 --cleanup-tag` deletes one release, its downloads and its tag on GitHub;
  it asks first. Repeat it for each version.
- `git fetch --prune --prune-tags` removes the tags GitHub no longer has from this computer. It also
  removes any tag you made here and never pushed, so run `git tag` first and check.

What to weigh up:

- Links to old versions, and the player file attached to a release, stop working. Download the player
  file first if you have no other copy.
- There has already been a v1.0.0. Anyone with 1.2.29 would see 1.0 as older, not newer.
- The commits stay: only releases and tags go.

Gentler ways: delete only the old ones and keep the newest two or three; or keep them all and give
the next big version a fresh number such as 2.0.0. To hide a release without losing it:

```
gh release edit v1.2.5 --draft
```

- `--draft` turns it back into a draft only you can see; `--draft=false` shows it again.

**Keeping only v1.3.4** (the owner agreed, 19 Dec, before going public). In PowerShell, only once v1.3.4 is on the Releases page:

```
gh release download v1.3.0 --pattern teams.csv --dir "$HOME\Documents\Goals-1.3.0"
gh release view v1.3.4
$old = gh release list --limit 100 --json tagName --jq ".[].tagName" | Where-Object { $_ -ne "v1.3.4" }
$old
$old | ForEach-Object { gh release delete $_ --yes }
gh release list
```

- The first line saves a copy of the old `teams.csv`. The second must show v1.3.4: if it says "release not found", stop.
- `$old = ...` makes a list of every release but v1.3.4, and `$old` shows it, so you can check it before anything goes.
- The `ForEach-Object` line deletes each one; `--yes` means it doesn't ask. The last line should show only v1.3.4.
- Without `--cleanup-tag` the version names (tags) stay, so you can still find the code of any old version.

**Keeping the newest two** (22 Dec, the owner asking: "there are too many"). Claude did this one itself, leaving v1.3.20 and v1.3.19:

```
gh release delete v1.3.16 --yes
gh release delete v1.3.17 --yes
gh release delete v1.3.18 --yes
gh release list --limit 100
```

- Each `gh release delete` takes one release's page and its two downloads off GitHub for good. The tags stay, so each can be built again.
- The one before the newest is kept so there is something to go back to if the newest has a fault.

**The same again on 27 Dec**, the owner asking: Claude deleted v1.3.24 to v1.3.33, leaving v1.3.35 and v1.3.34. The tags stay. The two kept releases' notes linked to pages that
went, so those links now go to the notes in `docs/` (`gh release edit`, below).

**Changing a release's notes** (22 Dec, the owner asking: the notes were long, and about versions that aren't there any more):

```
gh release edit v1.3.21 --notes-file docs/release-notes-v1.3.21.md
gh release edit v1.3.20 --notes-file docs/release-notes-v1.3.20.md
```

- `gh release edit` changes the page of a release that is already out; `--notes-file` puts the text of that file in place of the old
  notes. The downloads and the tag stay as they are.
- From now on a release's notes have only what is new in that version, with Downloads, Known issues and Credits.
- Shorter still from 30 Dec, the owner asking: the downloads, a line for each new thing, and links. What doesn't work or needs trying is in docs/KNOWN-ISSUES.md, which each release
  brings up to date; the credits are in the README, so anything new that needs crediting must go there.

### Clearing out old releases and tags (22 Dec 2026)

```
gh release delete v1.3.23 --yes
git push origin --delete v1.3.23
git tag -d v1.3.23
git tag
git log --oneline --grep "1.3.23"
```

In turn: take the release's page and downloads off GitHub, take the tag (the name) off GitHub, take the tag off this PC, and list the
tags left. Several tags can go on one line. The code isn't lost: a tag is only a name for a commit, and the commits stay. The last
line finds a version's commit by its message; `git tag v1.3.23 <commit>` would name it again. Every release and tag before 1.3.24
was removed this way; Claude did it, the owner asking.

**The same again on 30 Dec**, the owner asking: Claude removed the releases 1.3.34 to 1.3.38 and the tags v1.3.24 to v1.3.38, leaving 1.3.40 and, to fall back on, 1.3.39.
Again with 1.3.42: the releases and tags of 1.3.39 and 1.3.40 went, leaving 1.3.42 and 1.3.41.
With 1.3.43 both of those went too: their downloads had the players' real names (the owner, 30 Dec). 1.3.43 is the only one.


### Corrections to teams and players

All the steps, from reading one to releasing it: [Keeping the teams up to date](UPDATING-TEAMS.md). The commands for the issues:

People send these with the form on the Issues page (New issue > Player or team correction). The form is
`.github/ISSUE_TEMPLATE/team-or-player-correction.yml`; GitHub shows it once that file has been pushed.

```
gh issue list --search "[Teams] in:title"
gh issue view 12
gh issue comment 12 --body "Thanks, this will be in the next version."
gh issue close 12
```

- `gh issue list` lists the open corrections; `gh issue view 12` shows number 12 (use the number from the list).
- `gh issue comment` answers it, for everyone to see. `gh issue close` marks it as dealt with.
- To take a `my-changes.csv` somebody attached: download it from the issue in the browser and look through it (a dash means "not changed", `was` is who the game has in that place).
  Then import it in the game, on Extras > Import and export. It asks nothing first, so export your own `teams.csv` before it, to be able to go back.
- To put the result into the next version: Export, then `powershell -File tools/export.ps1 -Teams "$([Environment]::GetFolderPath('MyDocuments'))\Goals\teams.csv"` (the long part finds your Documents folder, in OneDrive or not).

### Adding the player file to a release

To put your player ratings spreadsheet on a release page as a download (the README's "Player
ratings file" tells players how to import it):

```
gh release upload v1.3.0 "C:\path\to\your players file.csv"
gh release view v1.3.0 --web
```

- `gh release upload` adds a file to a release that already exists. Put the file's full path in
  quotes if it has spaces. To replace it later with a newer one of the same name, add
  `--clobber`.
- `gh release view v1.3.0 --web` opens the release page in the browser, so you can check the
  file is there.
- Use the newest release's number in place of `v1.3.0`.

### Making the v1.3.20 release

The same steps with the new number:

```
git push
git tag -a v1.3.20 -m "Goals! 1.3.20"
git push origin v1.3.20
gh release create v1.3.20 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.20" --notes-file docs/release-notes-v1.3.20.md --prerelease
gh release list
```

Claude did these steps itself for 1.3.20, the owner asking.

### Changing the project's history (30 December 2026)

Git keeps every old version of every file, so altering the players' names today left the real ones in the old versions. The owner
asked for those to be cleaned too. Claude did it, on a copy first:

```
git bundle create backup.bundle --all
git filter-repo --file-info-callback ... --message-callback ...
git push --force origin master
```

- `git bundle create` puts the whole project and its history in one file: the way back if anything goes wrong. It has the old names
  in it, so it stays on the owner's computer.
- `git filter-repo` (a separate tool) goes through every old commit and changes the files in it. Every commit gets a new number.
- `git push --force` replaces what is on GitHub with the new history. **Use it only for this**: it throws away whatever GitHub had.
- Any other copy of the project (another computer) has to be downloaded again (`git clone`), not pulled.
- GitHub may keep the old commits for a while, for somebody who has their exact number. GitHub Support can clear them.

### Starting the project afresh (30 December 2026)

The old versions on GitHub could still be opened by anyone with their number, so the project began again with one commit:

```
gh repo edit G0nz0uk/Goals --visibility private --accept-visibility-change-consequences
gh repo rename Goals-old --repo G0nz0uk/Goals
git branch -m master old-history
git checkout --orphan master
git commit
git remote rename origin old
git remote set-url old https://github.com/G0nz0uk/Goals-old.git
git remote set-url --push old no-pushing
gh repo create G0nz0uk/Goals --private
git remote add origin https://github.com/G0nz0uk/Goals.git
git push -u origin master
```

- The old project is `Goals-old`: private, with every old version in it. **Keep it private.**
- `git checkout --orphan` starts a branch with no history: the same files, and the next commit is its first.
- `old-history` is the old branch, on this computer only. **Never push it, or its tags.** Push with `git push`, never `git push --all`.
- `git remote` is a project's address: `origin` is the new one. `old` can be fetched from, but not pushed to.
- To make the new project public when it is ready: `gh repo edit G0nz0uk/Goals --visibility public --accept-visibility-change-consequences`

### Making the v1.3.45 release (hidden)

```
git add -A
git commit
git push
gh release create v1.3.45 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.45" --notes-file docs/release-notes-v1.3.45.md --prerelease --draft --target master
gh release list
```

- `--draft` keeps the release hidden: only the owner sees it on the Releases page and can download it. There is no tag yet: GitHub makes it when the
  release is published, on the newest commit of `--target`.
- There was no 1.3.44: its work went into this one. Claude did these, the owner asking.

**To put a newer build in the hidden release** (31 Dec, after `tools/export.ps1` has made it):

```
git add -A
git commit
gh release upload v1.3.45 build/Goal-v2.exe build/Goal-v2.x86_64 --clobber
gh release edit v1.3.45 --notes-file docs/release-notes-v1.3.45.md
```

- `git commit` keeps the changes on this computer only. `git push` then puts them on GitHub, where anybody can read them, as the project is public.
- `--clobber` replaces the files there with the new ones; `gh release edit` changes the notes. The release stays a draft.
- Do `git push` before showing the release to everybody: its tag goes on the newest commit on GitHub, which should be the one the files were made from.

**To show it to everybody** (the project has to be public too, or they can't see any of it):

```
gh release edit v1.3.45 --draft=false
```

Or on the website, signed in: **Releases**, the pencil (**Edit**) on the draft, then the green **Publish release** button at the bottom. Above it,
**Release label** is on **Pre-release** (a test version), as the command that made it had `--prerelease`; choose **None** for a normal release.

Publishing makes the tag on GitHub. `git fetch --tags` then copies it to this computer.

**To hide it again:** `gh release edit v1.3.45 --draft`.

**To remove an old release:**

```
gh release delete v1.3.43 --yes --cleanup-tag
```

- `gh release delete` removes the release and its files; `--cleanup-tag` removes its tag on GitHub too. The commit itself stays in the history.

### Making the v1.3.42 release

```
git add -A
git commit
git push
git tag -a v1.3.42 -m "Goals! 1.3.42"
git push origin v1.3.42
gh release create v1.3.42 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.42" --notes-file docs/release-notes-v1.3.42.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.41 release

```
git add -A
git commit
git push
git tag -a v1.3.41 -m "Goals! 1.3.41"
git push origin v1.3.41
gh release create v1.3.41 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.41" --notes-file docs/release-notes-v1.3.41.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.40 release

```
git add -A
git commit
git push
git tag -a v1.3.40 -m "Goals! 1.3.40"
git push origin v1.3.40
gh release create v1.3.40 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.40" --notes-file docs/release-notes-v1.3.40.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.39 release

```
git add -A
git commit
git push
git tag -a v1.3.39 -m "Goals! 1.3.39"
git push origin v1.3.39
gh release create v1.3.39 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.39" --notes-file docs/release-notes-v1.3.39.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.38 release

```
git add -A
git commit
git push
git tag -a v1.3.38 -m "Goals! 1.3.38"
git push origin v1.3.38
gh release create v1.3.38 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.38" --notes-file docs/release-notes-v1.3.38.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.37 release

```
git add -A
git commit
git push
git tag -a v1.3.37 -m "Goals! 1.3.37"
git push origin v1.3.37
gh release create v1.3.37 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.37" --notes-file docs/release-notes-v1.3.37.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.36 release

```
git add -A
git commit
git push
git tag -a v1.3.36 -m "Goals! 1.3.36"
git push origin v1.3.36
gh release create v1.3.36 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.36" --notes-file docs/release-notes-v1.3.36.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.35 release

```
git add -A
git commit
git push
git tag -a v1.3.35 -m "Goals! 1.3.35"
git push origin v1.3.35
gh release create v1.3.35 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.35" --notes-file docs/release-notes-v1.3.35.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.34 release

```
git add -A
git commit
git push
git tag -a v1.3.34 -m "Goals! 1.3.34"
git push origin v1.3.34
gh release create v1.3.34 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.34" --notes-file docs/release-notes-v1.3.34.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.33 release

```
git add -A
git commit
git push
git tag -a v1.3.33 -m "Goals! 1.3.33"
git push origin v1.3.33
gh release create v1.3.33 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.33" --notes-file docs/release-notes-v1.3.33.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.32 release

```
git add -A
git commit
git push
git tag -a v1.3.32 -m "Goals! 1.3.32"
git push origin v1.3.32
gh release create v1.3.32 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.32" --notes-file docs/release-notes-v1.3.32.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.31 release

```
git add -A
git commit
git push
git tag -a v1.3.31 -m "Goals! 1.3.31"
git push origin v1.3.31
gh release create v1.3.31 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.31" --notes-file docs/release-notes-v1.3.31.md --prerelease
gh release list
```

The same steps as for 1.3.29, below. Claude did these, the owner asking.

### Making the v1.3.30 release

```
git add -A
git commit
git push
git tag -a v1.3.30 -m "Goals! 1.3.30"
git push origin v1.3.30
gh release create v1.3.30 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.30" --notes-file docs/release-notes-v1.3.30.md --prerelease
gh release list
```

The same steps as for 1.3.29, just below. Claude did these, the owner asking.

### Making the v1.3.29 release

```
git add -A
git commit
git push
git tag -a v1.3.29 -m "Goals! 1.3.29"
git push origin v1.3.29
gh release create v1.3.29 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.29" --notes-file docs/release-notes-v1.3.29.md --prerelease
gh release list
```

In turn: put every change in the commit, make it, send it to GitHub, name this point v1.3.29, send the name, then make the download page
with the two games on it. Claude did these, the owner asking.

### Making the v1.3.24 release

```
git add -A
git commit
git push
git tag -a v1.3.24 -m "Goals! 1.3.24"
git push origin v1.3.24
gh release create v1.3.24 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.24" --notes-file docs/release-notes-v1.3.24.md --prerelease
gh release list
```

In turn: put every change in the commit, make it, send it to GitHub, name this point v1.3.24, send the name, then make the download page
with the two games on it. Claude did these, the owner asking.

### Making the v1.3.23 release, and removing older ones

```
git add -A
git commit
git push
git tag -a v1.3.23 -m "Goals! 1.3.23"
git push origin v1.3.23
gh release create v1.3.23 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.23" --notes-file docs/release-notes-v1.3.23.md --prerelease
gh release delete v1.3.19 --yes
gh release delete v1.3.20 --yes
gh release delete v1.3.21 --yes
gh release list
```

`gh release delete` takes the page and its downloads off GitHub. The tag stays, so that version can still be built again. 1.3.22 is
kept to fall back on. Claude did these, the owner asking.

### Making the v1.3.22 release

```
git add -A
git commit
git push
git tag -a v1.3.22 -m "Goals! 1.3.22"
git push origin v1.3.22
gh release create v1.3.22 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.22" --notes-file docs/release-notes-v1.3.22.md --prerelease
gh release list
```

The same steps as for 1.3.21; Claude did them, the owner asking.

### Making the v1.3.21 release

```
git push
git tag -a v1.3.21 -m "Goals! 1.3.21"
git push origin v1.3.21
gh release create v1.3.21 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.21" --notes-file docs/release-notes-v1.3.21.md --prerelease
gh release list
```

Claude did these too, the owner asking.

### Making the v1.3.19 release

The same steps with the new number:

```
git push
git tag -a v1.3.19 -m "Goals! 1.3.19"
git push origin v1.3.19
gh release create v1.3.19 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.19" --notes-file docs/release-notes-v1.3.19.md --prerelease
gh release list
```

Claude did these steps itself for 1.3.19, the owner asking.

### Making the v1.3.18 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.18 -m "Goals! 1.3.18"
git push origin v1.3.18
gh release create v1.3.18 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.18" --notes-file docs/release-notes-v1.3.18.md --prerelease
gh release list
```

Claude did these steps itself for 1.3.18, the owner asking.

### Making the v1.3.17 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.17 -m "Goals! 1.3.17"
git push origin v1.3.17
gh release create v1.3.17 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.17" --notes-file docs/release-notes-v1.3.17.md --prerelease
gh release list
```

Claude did these steps itself for 1.3.17, the owner asking.

### Making the v1.3.16 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.16 -m "Goals! 1.3.16"
git push origin v1.3.16
gh release create v1.3.16 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.16" --notes-file docs/release-notes-v1.3.16.md --prerelease
gh release list
```

1.3.14 and 1.3.15 were never released: 1.3.16 has all of both and more fixes. `git push` sends the three commits together.

### Making the v1.3.13 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.13 -m "Goals! 1.3.13"
git push origin v1.3.13
gh release create v1.3.13 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.13" --notes-file docs/release-notes-v1.3.13.md --prerelease
gh release list
```

### Making the v1.3.12 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.12 -m "Goals! 1.3.12"
git push origin v1.3.12
gh release create v1.3.12 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.12" --notes-file docs/release-notes-v1.3.12.md --prerelease
gh release list
```

### Making the v1.3.11 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.11 -m "Goals! 1.3.11"
git push origin v1.3.11
gh release create v1.3.11 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.11" --notes-file docs/release-notes-v1.3.11.md --prerelease
gh release list
```

### Making the v1.3.10 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.10 -m "Goals! 1.3.10"
git push origin v1.3.10
gh release create v1.3.10 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.10" --notes-file docs/release-notes-v1.3.10.md --prerelease
gh release list
```

### Making the v1.3.9 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.9 -m "Goals! 1.3.9"
git push origin v1.3.9
gh release create v1.3.9 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.9" --notes-file docs/release-notes-v1.3.9.md --prerelease
gh release list
```

### Making the v1.3.8 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.8 -m "Goals! 1.3.8"
git push origin v1.3.8
gh release create v1.3.8 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.8" --notes-file docs/release-notes-v1.3.8.md --prerelease
gh release list
```

### Making the v1.3.7 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.7 -m "Goals! 1.3.7"
git push origin v1.3.7
gh release create v1.3.7 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.7" --notes-file docs/release-notes-v1.3.7.md --prerelease
gh release list
```

### Making the v1.3.6 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.6 -m "Goals! 1.3.6"
git push origin v1.3.6
gh release create v1.3.6 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.6" --notes-file docs/release-notes-v1.3.6.md --prerelease
gh release list
```

### Making the v1.3.5 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.5 -m "Goals! 1.3.5"
git push origin v1.3.5
gh release create v1.3.5 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.5" --notes-file docs/release-notes-v1.3.5.md --prerelease
gh release list
```

### Making the v1.3.4 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.4 -m "Goals! 1.3.4"
git push origin v1.3.4
gh release create v1.3.4 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.4" --notes-file docs/release-notes-v1.3.4.md --prerelease
gh release list
```

### Making the v1.3.3 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.3 -m "Goals! 1.3.3"
git push origin v1.3.3
gh release create v1.3.3 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.3" --notes-file docs/release-notes-v1.3.3.md --prerelease
gh release list
```

### Making the v1.3.2 release

Once Claude has made the commit and built both files. Send it, name it, send the name, make the
release page:

```
git push
git tag -a v1.3.2 -m "Goals! 1.3.2"
git push origin v1.3.2
gh release create v1.3.2 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.2" --notes-file docs/release-notes-v1.3.2.md --prerelease
gh release list
```

### Making the v1.3.0 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.3.0 -m "Goals! 1.3.0"
git push origin v1.3.0
gh release create v1.3.0 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.3.0" --notes-file docs/release-notes-v1.3.0.md --prerelease
gh release list
```

### Making the v1.2.29 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.29 -m "Goals! 1.2.29"
git push origin v1.2.29
gh release create v1.2.29 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.29" --notes-file docs/release-notes-v1.2.29.md --prerelease
gh release list
```

### Making the v1.2.28 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.28 -m "Goals! 1.2.28"
git push origin v1.2.28
gh release create v1.2.28 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.28" --notes-file docs/release-notes-v1.2.28.md --prerelease
gh release list
```

### Making the v1.2.27 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.27 -m "Goals! 1.2.27"
git push origin v1.2.27
gh release create v1.2.27 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.27" --notes-file docs/release-notes-v1.2.27.md --prerelease
gh release list
```

### Making the v1.2.26 release

Claude has made the commit (owner: "yes" to committing and releasing) and built both files.
Send it, name it, send the name, make the release page:

```
git push
git tag -a v1.2.26 -m "Goals! 1.2.26"
git push origin v1.2.26
gh release create v1.2.26 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.26" --notes-file docs/release-notes-v1.2.26.md --prerelease
gh release list
```

### Making the v1.2.25 release

Claude has made the commit (owner: "yes" to committing and releasing) and built both files.
Send it, name it, send the name, make the release page:

```
git push
git tag -a v1.2.25 -m "Goals! 1.2.25"
git push origin v1.2.25
gh release create v1.2.25 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.25" --notes-file docs/release-notes-v1.2.25.md --prerelease
gh release list
```

### Making the v1.2.24 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.24 -m "Goals! 1.2.24"
git push origin v1.2.24
gh release create v1.2.24 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.24" --notes-file docs/release-notes-v1.2.24.md --prerelease
gh release list
```

### Making the v1.2.23 release

Claude has made the commit (owner: "yes" to committing and releasing) and built both files.
Send it, name it, send the name, make the release page:

```
git push
git tag -a v1.2.23 -m "Goals! 1.2.23"
git push origin v1.2.23
gh release create v1.2.23 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.23" --notes-file docs/release-notes-v1.2.23.md --prerelease
gh release list
```

### Making the v1.2.22 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.22 -m "Goals! 1.2.22"
git push origin v1.2.22
gh release create v1.2.22 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.22" --notes-file docs/release-notes-v1.2.22.md --prerelease
gh release list
```

### Making the v1.2.21 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.21 -m "Goals! 1.2.21"
git push origin v1.2.21
gh release create v1.2.21 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.21" --notes-file docs/release-notes-v1.2.21.md --prerelease
gh release list
```

### Making the v1.2.20 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.20 -m "Goals! 1.2.20"
git push origin v1.2.20
gh release create v1.2.20 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.20" --notes-file docs/release-notes-v1.2.20.md --prerelease
gh release list
```

### Making the v1.2.19 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.19 -m "Goals! 1.2.19"
git push origin v1.2.19
gh release create v1.2.19 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.19" --notes-file docs/release-notes-v1.2.19.md --prerelease
gh release list
```

### Making the v1.2.18 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.18 -m "Goals! 1.2.18"
git push origin v1.2.18
gh release create v1.2.18 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.18" --notes-file docs/release-notes-v1.2.18.md --prerelease
gh release list
```

### Making the v1.2.17 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.17 -m "Goals! 1.2.17"
git push origin v1.2.17
gh release create v1.2.17 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.17" --notes-file docs/release-notes-v1.2.17.md --prerelease
gh release list
```

### Making the v1.2.16 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.16 -m "Goals! 1.2.16"
git push origin v1.2.16
gh release create v1.2.16 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.16" --notes-file docs/release-notes-v1.2.16.md --prerelease
gh release list
```

### Making the v1.2.15 release

Claude has made the commit (owner: "commit and release") and built both files. Send it, name
it, send the name, make the release page:

```
git push
git tag -a v1.2.15 -m "Goals! 1.2.15"
git push origin v1.2.15
gh release create v1.2.15 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.15" --notes-file docs/release-notes-v1.2.15.md --prerelease
gh release list
```

### Making the v1.2.14 release

Claude has made the commit (owner: "please commit and release on github") and built both
files. Send it, name it, send the name, make the release page:

```
git push
git tag -a v1.2.14 -m "Goals! 1.2.14"
git push origin v1.2.14
gh release create v1.2.14 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.14" --notes-file docs/release-notes-v1.2.14.md --prerelease
gh release list
```

### Making the v1.2.13 release

The work is already committed (Claude made the commit), so: send it, name it, make the release:

```
git push
git tag -a v1.2.13 -m "Goals! 1.2.13"
git push origin v1.2.13
gh release create v1.2.13 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.13" --notes-file docs/release-notes-v1.2.13.md --prerelease
gh release list
```

### Making the v1.2.12 release

1.2.11 was tagged and pushed, but its last step (`gh release create`) never ran, so there is no
1.2.11 release page; 1.2.12 includes everything. Save the version change in a commit, send it,
then name it and make the release, as before:

```
git status
git add -A
git commit -m "1.2.12: version, release notes, ZapSplat credit"
git push
git tag -a v1.2.12 -m "Goals! 1.2.12"
git push origin v1.2.12
gh release create v1.2.12 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.12" --notes-file docs/release-notes-v1.2.12.md --prerelease
```

To check a release page was made: `gh release list` shows the newest releases; if 1.2.12 isn't
at the top, the last command failed (its message says why).

### Making the v1.2.11 release

This time the work isn't committed yet, so first save it in one commit (`git add -A` takes
every changed and new file; check the list `git status` shows first), then the same as 1.2.10
below, with the new number:

```
git status
git add -A
git commit -m "1.2.11: remembered tactics and line-ups, passes in the player figures, MOTM, keeper shadow"
git push
git tag -a v1.2.11 -m "Goals! 1.2.11"
git push origin v1.2.11
gh release create v1.2.11 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.11" --notes-file docs/release-notes-v1.2.11.md --prerelease
```

### Making the v1.2.10 release

The same as 1.2.9 below, with the new number:

```
git push
git tag -a v1.2.10 -m "Goals! 1.2.10"
git push origin v1.2.10
gh release create v1.2.10 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.10" --notes-file docs/release-notes-v1.2.10.md --prerelease
```

### Making the v1.2.9 release

The same as 1.2.8 below, with the new number:

```
git push
git tag -a v1.2.9 -m "Goals! 1.2.9"
git push origin v1.2.9
gh release create v1.2.9 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.9" --notes-file docs/release-notes-v1.2.9.md --prerelease
```

**"already exists" errors.** Running these again after a release has been made gives
`! [rejected] v1.2.9 -> v1.2.9 (already exists)` from `git push origin v1.2.9` and
`a release with the same tag name already exists` from `gh release create`. Nothing is broken:
git never overwrites a tag that GitHub already has, and gh never makes a second release with the
same tag. (`gh release create` also makes the tag on GitHub itself if it isn't there yet, so
running it before pushing the tag gives the first error too.) Check what's there with:

```
gh release list --limit 3
```

which lists the latest releases and their tags. To put new builds on a release that already
exists, use `gh release upload v1.2.9 build/Goal-v2.exe build/Goal-v2.x86_64 --clobber`
(`--clobber` replaces the files already attached).

### Making the v1.2.8 release

```
git push
git tag -a v1.2.8 -m "Goals! 1.2.8"
git push origin v1.2.8
gh release create v1.2.8 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.8" --notes-file docs/release-notes-v1.2.8.md --prerelease
```

### Making the v1.2.7 release

The same as 1.2.6 below, with the new number:

```
git push
git tag -a v1.2.7 -m "Goals! 1.2.7"
git push origin v1.2.7
gh release create v1.2.7 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.7" --notes-file docs/release-notes-v1.2.7.md --prerelease
```

### Making the v1.2.6 release

Claude has committed 1.2.6 and made its builds (build/). In a terminal in
`C:\ports\goal-v2-port`:

```
git push
git tag -a v1.2.6 -m "Goals! 1.2.6"
git push origin v1.2.6
gh release create v1.2.6 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.6" --notes-file docs/release-notes-v1.2.6.md --prerelease
```

The same steps as 1.2.5 below, with the new number. Then copy the Linux build to the Deck with
`pscp` and `chmod +x`, as in the 1.2.2 steps below.

### Making the v1.2.5 release

Claude has committed 1.2.5 and made its builds (build/). In a terminal in
`C:\ports\goal-v2-port`:

```
git push
git tag -a v1.2.5 -m "Goals! 1.2.5"
git push origin v1.2.5
gh release create v1.2.5 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.5" --notes-file docs/release-notes-v1.2.5.md --prerelease
```

The same steps as 1.2.4 below, with the new number: send the commits, name the commit
"v1.2.5", send the name, then make the release page with both builds. Then copy the Linux build
to the Deck with `pscp` and `chmod +x`, as in the 1.2.2 steps below.

### Making the v1.2.4 release

Claude has committed 1.2.4 and made its builds (build/). In a terminal in
`C:\ports\goal-v2-port`:

```
git push
git tag -a v1.2.4 -m "Goals! 1.2.4"
git push origin v1.2.4
gh release create v1.2.4 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.4" --notes-file docs/release-notes-v1.2.4.md --prerelease
```

- `git push` sends the 1.2.4 commit to GitHub.
- `git tag -a v1.2.4 -m ...` names that commit "v1.2.4" (an annotated tag, with a message), and
  `git push origin v1.2.4` sends the name to GitHub (tags don't go with a plain `git push`).
- `gh release create ...` makes the release page for the tag and uploads both builds, with the
  notes from docs/release-notes-v1.2.4.md; `--prerelease` marks it as a test version.

Then copy the Linux build to the Deck with `pscp` and `chmod +x`, as in the 1.2.2 steps below.

### Making the v1.2.3 release

Claude has committed 1.2.2 and 1.2.3. If 1.2.2 isn't released yet, do its steps first (below),
then:

```
git push
git tag -a v1.2.3 -m "Goals! 1.2.3"
git push origin v1.2.3
gh release create v1.2.3 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.3" --notes-file docs/release-notes-v1.2.3.md --prerelease
```

The builds in build/ are 1.2.3's, so for 1.2.2's release use the same files only if you are
releasing both now (or skip the 1.2.2 release: 1.2.3 has everything in it).

### Making the v1.2.2 release

Claude has committed the work. In a terminal in `C:\ports\goal-v2-port`:

```
git push
git tag -a v1.2.2 -m "Goals! 1.2.2"
git push origin v1.2.2
gh release create v1.2.2 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.2" --notes-file docs/release-notes-v1.2.2.md --prerelease
```

The same four steps as for 1.2.1 (below). Then on the Deck, copy the new build over with
`pscp` (the repository is private, so the Deck can't download it without logging in):

```
pscp C:\ports\goal-v2-port\build\Goal-v2.x86_64 deck@steamdeck:goals/
```

`pscp` comes with PuTTY: it copies the file over SSH into `goals` in the Deck's home folder
(use the Deck's IP address if `steamdeck` isn't found). Then, in PuTTY,
`chmod +x ~/goals/Goal-v2.x86_64`.

### Making the v1.2.1 release (to test on the Steam Deck)

Claude has committed the work. In a terminal in `C:\ports\goal-v2-port`:

```
git push
git tag -a v1.2.1 -m "Goals! 1.2.1"
git push origin v1.2.1
gh release create v1.2.1 build/Goal-v2.exe build/Goal-v2.x86_64 --title "Goals! 1.2.1" --notes-file docs/release-notes-v1.2.1.md --prerelease
```

The same four steps as before:
- `git push` sends the new commits to GitHub (1.2.0 and 1.2.1: 1.2.0 was never released on
  its own, so there is no v1.2.0 tag).
- `git tag -a v1.2.1 -m "..."` names that commit "v1.2.1" (`-a` makes a full tag with a
  message).
- `git push origin v1.2.1` sends the tag; a plain `git push` doesn't send tags.
- `gh release create ...` makes the release page and uploads both builds. `--prerelease` marks
  it as a test version.

To replace a release's builds with newly made ones (a small fix, same version number):

```
gh release upload v1.2.1 build/Goal-v2.exe build/Goal-v2.x86_64 --clobber
```

- `gh release upload v1.2.1 ...` adds the files to the existing release; `--clobber` replaces
  files with the same names instead of refusing. Commit and push the change too, so the code
  on GitHub matches. (The tag stays on the older commit; for a bigger change, make a new
  version instead.)

When a test version has worked on the Deck, make it a normal release:

```
gh release edit v1.2.1 --prerelease=false --latest
```

- `gh release edit v1.2.1` changes the existing release; `--prerelease=false` takes off the
  test label and `--latest` marks it as the newest proper release.

On the Deck, in Desktop Mode, open the release page in the browser (github.com, your repository,
Releases, Goals! 1.2.1) and download `Goal-v2.x86_64`. If an older version is already in Steam, put the new
file in place of the old one with the same name, make it executable again, and Steam starts the
new one. Otherwise follow docs/STEAM-DECK.md.


## Renaming the repository

GitHub names can only have letters, numbers, `-`, `_` and `.`, so "Goals!" can't be one;
"Goals" is the nearest. In a terminal in `C:\ports\goal-v2-port`:

```
gh repo rename Goals --repo G0nz0uk/Goal-Port
git remote set-url origin https://github.com/G0nz0uk/Goals.git
git remote -v
```

- `gh repo rename Goals --repo ...` renames the repository on GitHub. Its releases, tags and
  history stay; the old address sends people to the new one.
- `git remote set-url origin ...` points this folder's `origin` at the new address, so
  `git push` goes straight there. (`gh repo rename` may already have done this; running it
  again does no harm.)
- `git remote -v` shows the address `origin` now uses: it should end in `Goals.git`.

The display name in the game and the builds (Goals!) doesn't depend on the repository's name.

## Who can see the repository

```
gh repo edit G0nz0uk/Goals --visibility private --accept-visibility-change-consequences
gh repo view G0nz0uk/Goals --json visibility
```

- `gh repo edit ... --visibility private` makes the repository private: only you (and people you
  invite) can see it. `--visibility public` makes it public again. The long
  `--accept-visibility-change-consequences` flag confirms you know what changes: stars and
  watchers from other people are removed when a public repository goes private.
- `gh repo view ... --json visibility` shows whether it's PUBLIC or PRIVATE now.
- **Making it public**, so anyone can see the code and download the releases:
  `gh repo edit G0nz0uk/Goals --visibility public --accept-visibility-change-consequences`
  Everything shows: the code, its whole history, NOTES.md, the issues and every release. Going private again later doesn't take back
  copies people have already made.
- The same setting is on the website: the repository's Settings > General > Danger Zone.
- Data you only have the right to use privately (for example a player database exported from
  another game) is still best kept out of git altogether: v2 imports it into the game's user
  folder (`%APPDATA%\Godot\app_userdata\Goal! v2\`), so the repository can go public later
  without cleaning its history.


## The short description on the GitHub page

```
gh repo edit G0nz0uk/Goals --description "The new text"
```

- Sets the line under "About" on the repository's page, also shown in searches. GitHub allows 350 characters.

## Letting a developer help

Once the repository is public, anyone can press **Fork** on its page to get a copy of their own, change that, and open a pull request.
They can't change yours, so you don't need to invite them.

While it is private, or for someone you trust to change it directly, invite people one at a time (or on the website: the repository's Settings > Collaborators > Add people):

```
gh api -X PUT repos/G0nz0uk/Goals/collaborators/THEIR-USERNAME
```

- `gh api` sends a request straight to GitHub; `-X PUT .../collaborators/NAME` means "add this
  person". Put their GitHub username in place of `THEIR-USERNAME`. They get an email to accept.
- Only invite people you trust: a collaborator can change the code and download every release.

The developer then runs, on their own computer:

```
git clone https://github.com/G0nz0uk/Goals.git
cd Goals
git switch -c my-change
git add -A
git commit -m "What I changed"
git push -u origin my-change
gh pr create
```

- `git clone` downloads the code and its history into a new `Goals` folder.
- `git switch -c my-change` starts a branch, so their work stays apart from `master`.
- `git add -A` and `git commit` save their changes, once they have made and tried them.
- `git push -u origin my-change` sends the branch to GitHub.
- `gh pr create` opens a **pull request**: a page where you see the changes and decide whether to
  merge them into `master`.

The code doesn't include the 2026/27 squads, the recorded crowd sounds or the music (they're
only in the builds), and a developer needs Godot 4.7 and their own Goal! disks.

## Staging everything except one folder

```
git add -A -- . ":!.claude"
```

- Stages every change like `git add -A`, but leaves out the `.claude` folder (Claude Code's own
  local settings, which don't belong in the project). `":!folder"` means "not this folder".
- Check with `git status` before committing: the leftover folder shows as untracked.


## Undoing things

| Situation | Command |
|---|---|
| Throw away uncommitted changes to one file | `git restore path/to/file` |
| Unstage a file you added by mistake (keeps the changes) | `git restore --staged path/to/file` |
| Change the last commit's message (not pushed yet) | `git commit --amend -m "New message"` |
| Undo a pushed commit safely (adds a new commit that reverses it) | `git revert <commit>` then `git push` |

Avoid `git reset --hard` and `git push --force`: they throw work away. Ask Claude first if
something needs undoing.
