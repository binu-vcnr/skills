# SKILL-INSTALL: install and sync the VCNR skills on this machine

**For Claude Code.** The user has asked you to follow this file. It installs the VCNR engineering skills
(`skills/vcnr-*` in `github.com/binu-vcnr/skills`) into this machine's Claude Code config folder as links into a
local clone, so a later `git pull` updates them. Work through the steps in order, show the user the output of each
check in a line or two, and stop and report if a step fails.

## Rules while doing this

- Never delete anything. The installer moves anything already at a destination into a backup folder; leave
  backups for the user to remove.
- Do not edit skill files during install. Only the user decides changes.
- On Windows use the PowerShell installer (`install.ps1`), never `install.sh`: in Git Bash `ln -s` silently makes
  copies, so later updates would not reach the skills.
- Never write credentials into files or commands. If GitHub asks for a sign-in, let the user complete it.
- **Add alongside, never replace.** Many people already have their own skills. Change only the `skills/` entries
  named `vcnr-*` and the clone folder. Every other skill, the user's `CLAUDE.md`, settings and plugins stay exactly
  as they are.
- If a `vcnr-*` folder already exists and is **not** a link from an earlier install (the user's own copy), ask the
  user before the installer moves it to the backup folder.

## Step 1. Check the machine

Find the operating system, then run:

```bash
git --version
claude --version
```

- Git and Claude Code must be present. If Git is missing, tell the user to install it (Windows: Git for Windows;
  macOS: `xcode-select --install` or Homebrew; Linux: the package manager) and stop.
- The config folder Claude uses: `$CLAUDE_CONFIG_DIR` if set, otherwise `~/.claude` (Windows:
  `%USERPROFILE%\.claude`). If it does not exist yet, create it.
- If the user has more than one Claude config folder (a second account), ask which ones to install into.
- **Record the skills already there** before changing anything, and show the user the list:
  `ls -la <config>/skills` (PowerShell: `Get-ChildItem <config>\skills | Select-Object Name, LinkType`).
  Note any `vcnr-*` entry that is a real folder rather than a link (see the rules above).

## Step 2. Get or update the repo

The clone lives at `~/vcnr-skills` (Windows: `%USERPROFILE%\vcnr-skills`). If the user profile is inside OneDrive
or another synced folder, use a non-synced path instead (for example `C:\dev\vcnr-skills`) and tell the user.

macOS / Linux / Git Bash:
```bash
cd ~
if [ -d vcnr-skills/.git ]; then git -C vcnr-skills pull --ff-only
else git clone https://github.com/binu-vcnr/skills.git vcnr-skills; fi
```

PowerShell:
```powershell
Set-Location $env:USERPROFILE
if (Test-Path vcnr-skills\.git) { git -C vcnr-skills pull --ff-only }
else { git clone https://github.com/binu-vcnr/skills.git vcnr-skills }
```

- If `pull --ff-only` refuses because of local changes, stop and show the user `git -C vcnr-skills status`; do
  not discard their changes.
- If the clone asks for authentication or says "Repository not found" (the repo may have been made private), ask
  the user to sign in to GitHub with an account that has access (the Git Credential Manager prompt, or
  `gh auth login`), then retry.

## Step 3. Run the installer

macOS / Linux:
```bash
~/vcnr-skills/install.sh                        # into ~/.claude (or $CLAUDE_CONFIG_DIR)
~/vcnr-skills/install.sh ~/.claude-account2     # an extra config folder, if the user asked
```

Windows (from PowerShell or Git Bash):
```bash
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$USERPROFILE\\vcnr-skills\\install.ps1"
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$USERPROFILE\\vcnr-skills\\install.ps1" -ConfigDir "$USERPROFILE\\.claude-account2"
```

What it does: for each folder in `skills/`, it links `<config>/skills/<name>` to the repo folder (a symlink on
macOS and Linux, a directory junction on Windows, no admin needed). Anything already there that is not a link is
moved to `<config>/.vcnr-skills-backup-<timestamp>/`.

**Older setup:** if the links point into an older `claude-config` clone, the installer replaces those links (the
old clone itself is untouched). Tell the user the old clone can be kept or removed by them later.

## Step 4. Verify

macOS / Linux / Git Bash:
```bash
ls -la "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills" | grep vcnr-
ls "${CLAUDE_CONFIG_DIR:-$HOME/.claude}"/skills/vcnr-*/SKILL.md | wc -l
ls ~/vcnr-skills/skills | wc -l
head -n 3 "${CLAUDE_CONFIG_DIR:-$HOME/.claude}/skills/vcnr-engineering-standards/SKILL.md"
```

Windows PowerShell:
```powershell
Get-ChildItem "$env:USERPROFILE\.claude\skills" | Where-Object Name -like 'vcnr-*' | Select-Object Name, LinkType, Target | Format-Table -AutoSize
(Get-ChildItem "$env:USERPROFILE\vcnr-skills\skills" -Directory).Count
```

Expected:
- One `vcnr-*` entry per folder in the repo's `skills/` (the two counts match), each a link (`LinkType` Junction
  on Windows, `->` on macOS and Linux) pointing into the clone.
- Each `SKILL.md` starts with `---` and `name: vcnr-...`.
- No `.vcnr-skills-backup-*` folder inside `skills/` (a backup there would load as duplicate skills).
- **Every skill that was there before and is not named `vcnr-*` is still there, unchanged** (compare with the list
  from Step 1). If anything else changed, stop and tell the user.

Then tell the user to **start a new Claude Code session** (skills load at start); `/skills` in it lists the
`vcnr-*` skills.

Report: the repo commit (`git -C ~/vcnr-skills log -1 --oneline`), the number of skills linked, the config
folder(s) installed into, and any backups made.

## Step 5. Later syncs

When the user says "sync the skills":

```bash
git -C ~/vcnr-skills pull --ff-only          # Windows: git -C "$USERPROFILE/vcnr-skills" pull --ff-only
```

The links follow the clone, so changed skills are live at once. If the pull **added a new skill folder**, run the
installer again (Step 3) to link it. Start a new Claude Code session afterwards.

## Step 6. Changing a skill (only when the user asks)

Edit it inside the clone (`~/vcnr-skills/skills/...`; the links point there), following the repo's README
("Changing a skill": tech agnostic, never weaken a standard, no em dash or en dash). Then:

```bash
cd ~/vcnr-skills
git pull --ff-only
bash scripts/check.sh
git add -A && git commit -m "<what changed>" && git push
```

Push only with the user's yes and only if they have write access. Other machines pick it up with their own sync.
On a conflict, show it to the user rather than resolving it blindly.

## Troubleshooting

| Symptom | Fix |
|---|---|
| "running scripts is disabled on this system" | Use the exact command in Step 3 (`-ExecutionPolicy Bypass` applies to that run only). |
| Junction or link creation fails: path not found | The config folder is missing: create `~/.claude` (or run `claude` once), then re-run. |
| Skills do not appear in Claude | Start a NEW session; check `CLAUDE_CONFIG_DIR` points at the folder you installed into; re-check Step 4. |
| `install.sh: Permission denied` | `chmod +x ~/vcnr-skills/install.sh` or run `bash ~/vcnr-skills/install.sh`. |
| Skills are copies, not links (Windows) | `install.sh` was run from Git Bash: run `install.ps1` instead; it replaces them (copies go to the backup folder). |
| `SKILL.md` shows line-ending changes in `git status` | The repo's `.gitattributes` keeps files LF; run `git -C ~/vcnr-skills checkout -- .` only if the user agrees there are no real edits. |
| Repository not found / 403 | Sign in to GitHub with an account that has access (Step 2). |

## Notes

- A project can also carry the skills in its own `.claude/skills/` (committed), so everyone who clones the project
  gets them without this install; a project's own skill or `CLAUDE.md` wins where it differs.
- claude.ai chat (web or desktop app) does not read these folders; skills there are uploaded as zip files under
  Settings, Capabilities, Skills.
