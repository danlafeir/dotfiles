---
title: Light or deployed is decided per commit
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/hooks/push-review-gate.sh]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-reviewignore-lists-skipped-paths.md]
---

## Context

Classification was range-wide: one deployed path anywhere made the whole push reviewed, and a docs-only commit written after a pass (`docs/nfrs.md`, `decisions/`) reopened review.

## Options

- **A — Range-wide classification.**
- **B — Per-commit classification:** a commit whose own paths are all light needs no review.

## Decision

Per commit: a commit whose own changed paths all skip review needs no ledger entry.

## Why

AGENTS.md's rule that docs/test/build-only pushes are exempt holds per commit for the same reason: those paths don't ship.

## Rules

- Each commit is classified on `git diff-tree --no-commit-id --no-renames -r --root <sha>` (first parent for a merge).
- A path counts as skipped only by the active skip list (`.reviewignore`, or the built-in list without it); unrecognised paths are deployed.
- `check` ignores light commits; `classify` answers `deployed` when any pending commit is deployed.
