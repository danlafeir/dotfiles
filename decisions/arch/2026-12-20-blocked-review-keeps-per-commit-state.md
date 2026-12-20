---
title: A blocked review records each commit as clean or blocked
date: 2026-12-20
status: accepted
decided_by: user
applies_to: [ai-tools/developer/hooks/push-review-gate.sh, ai-tools/developer/skills/pre-push-review/SKILL.md]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-review-ledger-per-commit.md]
---

## Context

The push-review gate kept one pass per push range, keyed to the diff hash of the whole range and the full commit list. Any added commit, including the md-only commits `/pre-push-review` writes itself, and any rebase threw the pass away, so the same commits were reviewed again and again. The user asked that a review never run over the same commit twice. A review that blocked the push (a finding to fix, a design answer needing a code change, a flagged commit) recorded nothing, so the re-run after the fix reviewed every original commit again.

## Options

- **A — Record nothing on a block:** each fix cycle re-reviews everything.
- **B — Per-commit state, `clean` or `blocked` with its open items:** the re-run reviews only new commits and verifies the stored items.
- **C — Credit only clean commits:** commits with open items are fully re-reviewed with the fix.

## Decision

Per-commit state: every commit a run reviews is recorded as `clean`, or as `blocked` with the open items that block it.

## Why

It is the only option that never re-reviews an unchanged commit across fix cycles.

## Rules

- Each ledger entry has exactly one state, `clean` or `blocked`; a `blocked` entry carries its open items (finding, flag with the user's concern, or pending decision record path). No separate `passed` boolean.
- A run records every commit it reviewed, whether or not the push is blocked; a commit with no open item is `clean`.
- A run where the user stops before the end records nothing.
- A `blocked` commit is not re-reviewed in full: the next run hands its open items to the agents to confirm against the new commits, and flips it to `clean` when every item is resolved, or keeps it `blocked` with the items still open.
- `check` passes only when every deployed commit in the range is `clean`.
