---
name: catchup
description: Summarize where the homelab repo stands at the start of a session - what we last worked on, uncommitted changes, what's next, and every command/script available (Makefile targets and scripts/). Use when the user runs /catchup or asks what we were doing, where we left off, or what commands exist.
---

# Catch up on the homelab repo

Give the user a short briefing so we can both pick up where we left off. Gather everything first, then report once.

## 1. Gather

Run these from the repo root (independent, so run them together):

- `cat PROGRESS.md` — the in-progress items, next-up list, and log.
- `git log --format='%h %ad %s' --date=short -10` — recent commits.
- `git status --short` and `git diff --stat` — uncommitted work.
- `git log -1 --format=%h -- PROGRESS.md` and `git log --oneline <that-hash>..HEAD` — commits made since PROGRESS.md was last updated (these are not reflected in it yet).
- `grep -E '^[a-zA-Z0-9_-]+:' Makefile` — Makefile targets.
- `for f in scripts/*; do echo "== $f"; awk 'NR==1&&/^#!/{next} /^#/{print; next} {exit}' "$f"; done` — each script's leading comment block, which is its usage doc.

## 2. Report

Keep it scannable. Sections, in this order:

1. **Last worked on**: the top log entry in PROGRESS.md plus the latest commit, in a sentence or two.
2. **In progress**: the PROGRESS.md "In progress" items, each with what's blocking it. Cross-check against `git status`: say which files are still uncommitted, and flag any uncommitted change PROGRESS.md doesn't mention.
3. **Next up**: the PROGRESS.md "Next up" list.
4. **Commands**: a table of every Makefile target and every script, with a one-line description of each, taken from the Makefile recipe or the script's header comment. Note any script that has no header comment.
5. **Drift**: only if there's any. Mention commits since PROGRESS.md was last updated, or work in git that PROGRESS.md doesn't cover, and offer to update PROGRESS.md.

Do not change any files during the catch-up. If something needs updating, offer to do it.
