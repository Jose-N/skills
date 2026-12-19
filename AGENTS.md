# Skills repo — instructions

This repo is the single source of truth for personal agent skills. Each
skill is a top-level directory holding a `SKILL.md`; installed skills are
symlinks from `~/.claude/skills` back into this repo.

## Structure rules

- One directory per skill, name in lowercase kebab-case
  (`^[a-z0-9]+(-[a-z0-9]+)*$`). The directory name is the skill ID the
  model invokes — match them exactly.
- The skill file must be named exactly `SKILL.md`, at the top level of
  that directory. Supporting files go in subdirs like `scripts/` or
  `references/`; paths inside a skill are relative to the skill dir.
- Frontmatter needs at least `name` and `description`. A skill without a
  `description:` is not advertised to models (the installer warns).
  Write `description` as trigger-rich text: what it does and the phrases
  that should invoke it.
- `metadata.opencode/autoinvoke: false` (or `disable-model-invocation: true`)
  hides a skill from the model's list while keeping it callable by ID.
- Do not leave skill-less directories at the repo root, and keep non-skill
  files at the root only if they are files (the installer skips `*.sh`,
  `*.md`, and dot-directories when collecting skills).

## Authoring

- Full format reference: https://opencode.ai/docs/skills — check it
  rather than guessing fields; this file covers only repo conventions.
- Keep `SKILL.md` bodies procedural: steps, rules, and examples the agent
  follows; avoid background prose.
- New skills default to single-subject/invoked workflows; bulk or
  destructive behavior must be an explicit opt-in stated in the body.

## Installing after adding or renaming a skill

    ./install-skills.sh -s <skill-dir>

Symlinks land in `~/.claude/skills` (read by both Claude Code and
OpenCode). A re-run is idempotent; `git pull` updates linked skills in
place. Use `-m copy --force` only for standalone copies.

**Gotcha:** OpenCode registers `~/.config/opencode/skills` *after*
`~/.claude/skills`, so a same-ID skill there shadows this repo's. Never
place personal skills under `~/.config/opencode/skills` or in the
dotfiles repo — this repo is the only home for them.

## Committing

Conventional Commits, unscoped, matching history:
`feat: add the <name> skill`, `fix(<name>): ...`, `docs: ...`.
Summary ≤ 72 chars, imperative mood, no trailing period.
