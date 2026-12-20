---
title: A reviewed commit is identified by its SHA
date: 2026-12-20
status: accepted
decided_by: user
applies_to: [ai-tools/developer/hooks/push-review-gate.sh]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-review-ledger-per-commit.md]
---

## Context

The push-review gate kept one pass per push range, keyed to the diff hash of the whole range and the full commit list. Any added commit, including the md-only commits `/pre-push-review` writes itself, and any rebase threw the pass away, so the same commits were reviewed again and again. The user asked that a review never run over the same commit twice. A commit's identity decides whether a rewritten commit (rebase, reword, reorder) keeps its review.

## Options

- **A — Commit SHA:** strictest and simplest; every `git pull --rebase` re-reviews all local commits.
- **B — `git patch-id --stable` plus a message hash:** survives rebases and reorders; a rebased commit isn't re-reviewed against code pulled in under it.
- **C — patch-id alone:** most lenient; a reword keeps its review.

## Decision

Commit SHA.

## Why

The user chose the strictest identity: a commit that was rewritten in any way is a different commit and is reviewed again.

## Rules

- The ledger keys entries by full commit SHA; no patch-id or message hash is computed.
- A commit whose SHA is not in the ledger is not reviewed, whatever its content.
