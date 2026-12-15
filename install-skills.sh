#!/usr/bin/env bash
#
# install-skills.sh - install the skills in this repo into the one skills
# directory that both OpenCode and Claude Code read: ~/.claude/skills
#
#   ~/.claude/skills is Claude Code's personal skills directory, and OpenCode
#   reads it as a global compatibility source, so one install serves both.
#
#   Precedence note: in OpenCode, ~/.config/opencode/skills is registered after
#   ~/.claude/skills, so a skill with the same ID there shadows the one
#   installed here. Use -d to install elsewhere while debugging that.
#
# Each skill is a subdirectory of this repo that holds SKILL.md. The repo folder
# itself is never copied or linked as the destination.
#
# Default method is a symlink per skill, so this git repo stays the single source
# of truth and `git pull` updates the skills in place. Use
# "./install-skills.sh -m copy --force" for standalone copies and to sync them.

set -euo pipefail

# Resolve this script's directory; that is the source, whatever the caller's cwd.
script_path="${BASH_SOURCE[0]:-$0}"
script_dir="$(cd -- "$(dirname -- "$script_path")" && pwd -P)"

DEST="$HOME/.claude/skills"
METHOD="link"
FORCE=0
DRY_RUN=0
ONLY=()
ONLY_COUNT=0

usage() {
    cat <<'EOF'
Usage: ./install-skills.sh [options]

Installs every skill in this repo into ~/.claude/skills by symlink.

  -d, --dest <dir>          install somewhere else than ~/.claude/skills
  -m, --method <copy|link>  link (default) or copy
  -s, --skill <name>        install only this skill folder (repeatable)
  -f, --force               replace entries that are not already ours; use this
                            for non-interactive and CI runs
  -n, --dry-run             print exactly what would happen, change nothing
  -h, --help                show this help

Examples:
  ./install-skills.sh
  ./install-skills.sh -m copy --force -s git-commit
EOF
}

warn() {
    printf 'warning: %s\n' "$1" >&2
}

die() {
    printf 'error: %s\n' "$1" >&2
    exit 1
}

# Absolute physical path of a directory, or empty when it cannot be entered.
physical_path() {
    local candidate
    candidate="$(cd -P -- "$1" 2>/dev/null && pwd -P)" || candidate=""
    printf '%s' "$candidate"
}

while [ $# -gt 0 ]; do
    case "$1" in
        -d|--dest)
            [ $# -ge 2 ] || die "--dest needs a value"
            DEST="$2"; shift 2 ;;
        --dest=*)   DEST="${1#*=}"; shift ;;
        -m|--method)
            [ $# -ge 2 ] || die "--method needs a value"
            METHOD="$2"; shift 2 ;;
        --method=*) METHOD="${1#*=}"; shift ;;
        -s|--skill)
            [ $# -ge 2 ] || die "--skill needs a value"
            ONLY+=("$2"); ONLY_COUNT=$((ONLY_COUNT + 1)); shift 2 ;;
        --skill=*)  ONLY+=("${1#*=}"); ONLY_COUNT=$((ONLY_COUNT + 1)); shift ;;
        -f|--force) FORCE=1; shift ;;
        -n|--dry-run) DRY_RUN=1; shift ;;
        -h|--help)  usage; exit 0 ;;
        *)          usage >&2; die "unknown option: $1" ;;
    esac
done

case "$METHOD" in
    link|copy) ;;
    *) die "unknown method '$METHOD' (use link or copy)" ;;
esac

# ------------------------------------------------- find the skill directories
# The glob never matches hidden entries, so .git and any dot directory is out.
# Only a directory with SKILL.md at its top level is a skill. That filter alone
# leaves out this script, README and LICENSE files, and root-level *.md files,
# which would otherwise become phantom skills in OpenCode.
skills=()
skill_count=0
for entry in "$script_dir"/*; do
    [ -d "$entry" ] || continue

    name="$(basename -- "$entry")"

    # Second guard, in case a directory is named like a script or a document.
    case "$name" in
        *.sh|*.md|*.command|.*) continue ;;
    esac

    [ -f "$entry/SKILL.md" ] || continue

    if [ "$ONLY_COUNT" -gt 0 ]; then
        wanted=0
        for want in "${ONLY[@]}"; do
            [ "$want" = "$name" ] && wanted=1
        done
        [ "$wanted" -eq 1 ] || continue
    fi

    skills+=("$name")
    skill_count=$((skill_count + 1))
done

if [ "$skill_count" -eq 0 ]; then
    if [ "$ONLY_COUNT" -gt 0 ]; then
        die "no matching skill folders in $script_dir (asked for: ${ONLY[*]})"
    fi
    die "no skill folders found in $script_dir (a skill folder holds SKILL.md)"
fi

printf 'destination: %s\n' "$DEST"
printf 'source:      %s\n' "$script_dir"
printf 'method:      %s%s\n\n' "$METHOD" "$([ "$DRY_RUN" -eq 1 ] && printf ' (dry run)')"

installed=0
skipped=0

for name in "${skills[@]}"; do
    src="$script_dir/$name"
    dst="$DEST/$name"

    if [ ! -f "$src/SKILL.md" ] || ! grep -q '^description:' "$src/SKILL.md"; then
        warn "$name has no description in its SKILL.md frontmatter, so the model may not list it"
    fi

    action=""
    if [ -L "$dst" ] || [ -e "$dst" ]; then
        # Is the existing entry ours, that is, pointed at this repo?
        ours=0
        if [ -L "$dst" ]; then
            current="$(physical_path "$dst")"
            if [ -n "$current" ] && [ "$current" = "$src" ]; then
                ours=1
            fi
        fi

        if [ "$ours" -eq 1 ]; then
            : # ours, replace silently so a re-run is idempotent
        elif [ "$FORCE" -eq 1 ]; then
            printf 'note: --force replaces %s\n' "$dst" >&2
        else
            warn "$dst already exists and was not installed by this repo; run with --force to replace it"
            printf '  %s  %s\n' "$([ "$DRY_RUN" -eq 1 ] && printf 'would-skip' || printf 'skip')" "$name"
            skipped=$((skipped + 1))
            continue
        fi
        action="replace"
    fi

    verb="link"
    [ "$METHOD" = "copy" ] && verb="copy"
    [ "$DRY_RUN" -eq 1 ] && verb="would-$verb"

    if [ "$DRY_RUN" -eq 1 ]; then
        printf '  %s  %s -> %s\n' "$verb" "$name" "$dst"
        installed=$((installed + 1))
        continue
    fi

    mkdir -p "$DEST"

    if [ -n "$action" ]; then
        # Never a trailing slash here: "$dst/" follows a symlink back into this
        # repo and would destroy the source instead of the installed entry.
        rm -rf -- "$dst"
    fi

    if [ "$METHOD" = "link" ]; then
        ln -sfn "$src" "$dst"
    else
        mkdir -p "$dst"
        if command -v rsync >/dev/null 2>&1; then
            rsync -a --exclude '.git' --exclude '.DS_Store' "$src/" "$dst/"
        else
            cp -R "$src/." "$dst/"
            rm -rf -- "$dst/.git" "$dst/.DS_Store"
        fi
    fi

    printf '  %s  %s -> %s\n' "$verb" "$name" "$dst"
    installed=$((installed + 1))
done

if [ "$DRY_RUN" -eq 1 ]; then
    printf '\nDry run: %d skill(s) would install, %d would skip. Nothing changed.\n' "$installed" "$skipped"
else
    printf '\nInstalled %d skill(s) by %s to %s; %d skipped.\n' "$installed" "$METHOD" "$DEST" "$skipped"
    if [ "$METHOD" = "link" ]; then
        printf 'Each entry points back at this repo, so a git pull updates it in place.\n'
    else
        printf 'These are standalone copies. Re-run with "-m copy --force" to sync them.\n'
    fi
fi
