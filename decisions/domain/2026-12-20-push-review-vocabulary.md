---
title: Push review speaks of reviewed, pending and light commits
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/hooks/push-review-gate.sh, ai-tools/developer/skills/pre-push-review/SKILL.md, AGENTS.md, docs/overview.md]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-review-ledger-per-commit.md]
---

## Context

The per-commit ledger needs shared names, and "a pass keyed to the exact diff and commit list" no longer describes what a pass is.

## Options

- **A — Keep talking about a pass for the push.**
- **B — Name the per-commit concepts.**

## Decision

Use the terms in `decisions/domain/model.md`: reviewed commit (clean or blocked), review ledger, pending commit, light commit, skip list. A push passes when every pending deployed commit is clean.

## Why

Follows from the arch records of the same date; code and docs need one vocabulary for them.

## Rules

- The gate's variables, subcommands and messages use these terms.
- No doc describes the pass as keyed to the whole diff and commit list.
