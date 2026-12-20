---
title: The gate script alone decides which commits need review
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/hooks/push-review-gate.sh, ai-tools/developer/hooks/push-review-pretooluse.sh, ai-tools/developer/git-hooks/pre-push, ai-tools/developer/skills/pre-push-review/SKILL.md]
supersedes: []
superseded_by: null
deprecated: null
related: []
---

## Context

With per-commit review, someone has to decide which commits are pending. The gate's contract is that its two enforcement layers and the skill can never disagree.

## Options

- **A — The gate script computes coverage** and the skill asks it.
- **B — The skill computes coverage itself.**

## Decision

The gate script decides. It gains a `pending <repo-root>` subcommand listing the range's commits that still need review, each marked as new or blocked.

## Why

The gate header ("so they can never disagree") and pre-push-review Steps 1–2 ("the gate owns the definition").

## Rules

- `push-review-pretooluse.sh` and `git-hooks/pre-push` call only `check`.
- The skill never computes commit identity or light/deployed status; it asks `range`, `pending` and `classify`.
