---
name: Org-roam reference notes
description: Create a single org-roam reference note for one thing the user names — a tool, service, person, project, concept, or place. Finds the notes that mention it, verifies the homepage, writes the note with backlinks, then verifies. Use for: "make a reference note for X", "add a reference note", "what mentions X in my notes".
---

# Creating an org-roam reference note

The user names **one thing** — a tool, service, project, person,
concept, or place — and this skill turns it into a single standalone
`reference` note: short description, homepage, and backlinks to the
notes that mention it. Do not scan the vault to invent a list of
subjects; the subject comes from the user.

## Vault conventions (always)

- Vault: `~/Documents/org-roam/` — flat, never subfolders.
- Filename: `%Y%m%d%H%M%S-<kebab-slug>.org`.
- Every note needs `#+title:`, `#+filetags:` (**all tags lowercase**),
  and a unique `#+id:` (`uuid.uuid4()` or `cat /proc/sys/kernel/random/uuid`).
- Tags: `reference` + one lowercase subtag that fits the thing —
  the existing vocabulary (`network web dns virtualization deploy
  secrets forge identity monitoring containers database backup storage
  ai`) is a starting point, not a closed set; pick or add a sensible
  one (e.g. `people`, `place`, `hardware`).

## Step 1 — don't duplicate

Check the vault first: list filenames and grep `#+title:`/`#+id:` for
the subject (try name variants). If a note already exists, say so and
offer to update its links/description instead of creating a second note
for the same thing.

## Step 2 — find the real referrers

Grep the subject (and its aliases) across every note — the backlink
list must come from actual mentions, never from what seems likely:

```sh
cd ~/Documents/org-roam
grep -lin "traefik\|traefik proxy" *.org   # subject + alias variants
```

Also collect any `https?://` URLs the notes already cite for it — if a
note cites a repo/homepage, that is the canonical link. If nothing
mentions it, ask the user whether to create the note anyway (standing
alone) or hold off.

## Step 3 — verify the homepage

Web-verify the homepage/repo for anything not certain. Real corrections
from past runs: Komodo is `komo.do` (not komodo.mesconuts.io), Backrest
is `backrest.org` (not backrest.io), Gerbil is `fosrl/gerbil`. Describe
what the thing *is*, and its role where the user's notes use it — 2–3
sentences, factual, no marketing copy.

## Step 4 — create the note

```org
#+title: <Title>
#+filetags: reference <subtag>
#+id: <uuid>

<2–3 sentence description: what it is, and — when the user's notes
actually use it — how it shows up in their work. No lab/home-lab
assumption: it may be a person, place, product, or concept unrelated
to any infrastructure.>

* Homepage
[[<url>][<url>]]

* Referenced in
- [[id:<src-uuid>][<source #+title>]]
```

- Read each source note's `#+id:`/`#+title:` from the file itself
  (parse the header), never hardcode from memory.
- Backlinks come from these `Referenced in` links alone. **Never edit
  source-note bodies to insert inline `[[id:]]` links** — ASCII
  diagrams, code blocks, and pandoc escape artifacts make that risky;
  offer it only as an explicit opt-in.

## Step 5 — verify the result

Confirm in the vault that the new note's `#+id:` is unique, all three
header fields are present, and its `[[id:]]` links resolve. The link
regex must also match links **with** descriptions:
`\[\[id:([0-9a-f-]+)(?:\][^\]]*)?\]\]`
(a naive `\[\[id:([0-9a-f-]+)\]\]` silently matches nothing).

## Step 6 — wrap up

- Tell the user to run `M-x org-roam-db-sync` so the DB and backlinks
  pick up the new note, and to `revert-buffer` any note open in Emacs
  (files were changed on disk).
- Offer, but don't perform unasked: cross-links to related reference
  notes, or a companion plan/outline note if the discussion surfaced
  follow-up work.

## Multiple subjects at once

If the user asks to extract many references from the vault, that's an
explicit opt-in to bulk mode: first grep-scan the vault for mentions
with per-file counts, then present a proposed table (Title | Tags |
Homepage | Referenced in) and get approval **before** creating
anything — then run this process per item. Never bulk-create from
memory.
