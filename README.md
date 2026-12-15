# skills

> A small collection of agent skills, and an installer that puts them in the one
> place both OpenCode and Claude Code look.

This folder is itself a skills folder: every skill is a directory holding a
`SKILL.md`. `install-skills.sh` installs them into `~/.claude/skills`, which
Claude Code reads as its personal skills directory and OpenCode reads as a global
compatibility source. One install, both harnesses.

## Features

- **One destination for two harnesses** - no per-tool copy, no duplicated skills
- **Symlinks by default** - this repo stays the single source of truth, so
  `git pull` updates your skills in place
- **No prompts** - safe to run from a script or CI job
- **Strict skill filter** - only a directory with `SKILL.md` at its top level is
  installed, which keeps the script itself, `.git`, and root-level markdown out
  of your skills directory
- **Conservative about foreign files** - an entry it did not install is never
  replaced unless you pass `--force`

## Requirements

- `bash` 3.2 or later (the macOS default is enough)
- `git`, and `rsync` when present (falls back to `cp -R`)

## Install

```bash
git clone <your-remote> ~/Code/skills
cd ~/Code/skills
./install-skills.sh
```

```text
destination: /Users/you/.claude/skills
source:      /Users/you/Code/skills
method:      link

  link  create-readme -> /Users/you/.claude/skills/create-readme
  link  git-commit -> /Users/you/.claude/skills/git-commit

Installed 2 skill(s) by link to /Users/you/.claude/skills; 0 skipped.
Each entry points back at this repo, so a git pull updates it in place.
```

> [!TIP]
> Confirm each harness lists the skill after installing, since symlinked skill
> directories are the one discovery detail that varies by tool. In OpenCode the
> skill appears in its advertised list and can be loaded as `@git-commit`. If a
> harness skips symlinks, switch to standalone copies:
> `./install-skills.sh -m copy --force`

## Options

```text
Usage: ./install-skills.sh [options]

Installs every skill in this repo into ~/.claude/skills by symlink.

  -d, --dest <dir>          install somewhere else than ~/.claude/skills
  -m, --method <copy|link>  link (default) or copy
  -s, --skill <name>        install only this skill folder (repeatable)
  -f, --force               replace entries that are not already ours; use this
                            for non-interactive and CI runs
  -n, --dry-run             print exactly what would happen, change nothing
  -h, --help                show this help
```

## Skills in this repo

| Skill           | What it does                                                                                                   |
| --------------- | -------------------------------------------------------------------------------------------------------------- |
| `create-readme` | Reviews the project and writes an appealing, well-structured `README.md` in GFM with admonition syntax          |
| `git-commit`    | Inspects the diff, stages related files, writes a Conventional Commits message, and runs `git commit`           |

## Update

With links, `git pull` is the whole upgrade. Re-running the installer is
idempotent: an entry that already points into this repo is relinked without a
warning. Standalone copies need an explicit sync:

```bash
./install-skills.sh -m copy --force
```

## Adding a skill

Create a directory with a `SKILL.md`, then re-run the installer. The directory
name is the skill id.

```text
skills/
└── my-skill/
    ├── SKILL.md
    ├── scripts/          # optional support files
    └── references/
```

```markdown
---
name: my-skill
description: Say exactly when to use this skill, and when not to.
---

Steps the agent should follow.
```

> [!NOTE]
> A skill without a `description` is registered but never advertised to the
> model, so it stays invisible. The installer warns when it finds one.

## Where skills are discovered

| Location                            | OpenCode                       | Claude Code        |
| ----------------------------------- | ------------------------------ | ------------------ |
| `~/.claude/skills`                  | yes, compatibility source      | yes, personal      |
| `~/.config/opencode/skills`         | yes, global                    | no                 |
| `~/.agents/skills`                  | yes, compatibility source      | no                 |
| `<project>/.claude/skills`          | yes, compatibility source      | yes, project       |
| `<project>/.opencode/skills`        | yes, project                   | no                 |
| `skills` array in `opencode.json`   | yes, extra source              | no                 |

Only `~/.claude/skills` is read by both, which is why the installer targets it.

> [!IMPORTANT]
> In OpenCode, `~/.config/opencode/skills` is registered after
> `~/.claude/skills`, so a skill with the same id there shadows the one installed
> from this repo. Use `-d` while debugging which copy is live.

> [!WARNING]
> A root-level `*.md` file inside a skills directory counts as a flat skill in
> OpenCode. That is why this file lives at the repo root and the installer only
> ever installs directories holding `SKILL.md`. If you register this repo
> directly with a `skills` entry in `opencode.json`, move notes like this one out
> of the root or they become phantom skills.
