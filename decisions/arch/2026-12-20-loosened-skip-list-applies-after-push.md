---
title: A loosened skip list applies only once it has been pushed
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/hooks/push-review-gate.sh]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-reviewignore-lists-skipped-paths-2.md, arch/2026-12-20-classify-each-commit.md]
---

## Context

Commits were classified against the `.reviewignore` at HEAD. If an
unreviewed deployed commit C1 is followed by C2 changing `.reviewignore`
to `*`, C1 becomes light: only C2 is reviewed, as a policy change for
future commits, and C1 ships unreviewed.

## Options

- **A — The list at HEAD:** simple; a loosening exempts earlier commits.
- **B — The list each commit was made under:** a loosening exempts the
  commits after it, before it has been reviewed.
- **C — Both the list at the push base and the list at HEAD must skip a
  path:** tightening applies at once; loosening applies only once it has
  been pushed, which means reviewed.

## Decision

C. A path is skipped only when the skip list at the push range's base and
the skip list at HEAD both skip it. Each list is that commit's
`.reviewignore`, or the default list when it has none; a range with no
base (never pushed) uses the default list as its base list.

## Why

The user's recorded rule that changing `.reviewignore` is always reviewed
exists so loosening is reviewed before it takes effect; only C keeps that
for every commit in the push.

## Rules

- `classify_commit` treats a path as skipped only if it is matched by both
  the base list and the HEAD list.
- The base is `@{u}`, or the merge base with origin's main/master; with
  neither, the default list.
- `skip-list` prints the list at HEAD (what the repo declares).
