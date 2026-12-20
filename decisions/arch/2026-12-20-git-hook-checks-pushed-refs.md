---
title: The git pre-push hook checks the refs actually being pushed
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/hooks/push-review-gate.sh, ai-tools/developer/git-hooks/pre-push, ai-tools/developer/hooks/push-review-pretooluse.sh]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-gate-owns-review-coverage.md]
---

## Context

The gate checked the checked-out branch's push range (`@{u}..HEAD`). The
pre-push review found that `git push origin feat`, `git push --all` or
`git push origin <sha>:main` from a clean `main` published unreviewed
commits (finding S2, which the user chose to fix before pushing).

## Options

- **A — Keep checking the checked-out branch:** simple; other refs bypass.
- **B — The PreToolUse hook parses the push command's refspecs:** can't be
  done reliably (remotes, push.default, globs, config).
- **C — The git pre-push hook hands git's own `<local ref> <local sha>
  <remote ref> <remote sha>` lines to the gate**, which checks every commit
  each ref would send.

## Decision

C, through a `check-push <repo-root> <remote>` gate command. The git hook
is the authoritative layer; the Claude Code hook keeps checking the
checked-out branch with `check`.

## Why

Git already knows exactly what a push sends; only the git hook sees it.
The security review recommended it, and it keeps the gate the only judge
(the git hook passes data, never decides).

## Rules

- `git-hooks/pre-push` calls `check-push` with git's stdin lines, never `check`.
- For each line: a deletion sends nothing; a new remote ref sends
  `<local sha> --not --remotes=<remote>`; an update sends
  `<remote sha>..<local sha>`, and fails closed when the remote sha isn't
  known locally.
- The skip lists for a ref are the remote sha's (base) and the local sha's
  (tip), per arch/2026-12-20-loosened-skip-list-applies-after-push.md.
