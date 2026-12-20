---
title: The push-review pass is a per-commit ledger
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/hooks/push-review-gate.sh, AGENTS.md, README.md, ai-tools/developer/skills/pre-push-review/SKILL.md]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-reviewed-commit-identity-is-sha.md, arch/2026-12-20-blocked-review-keeps-per-commit-state.md]
---

## Context

The push-review gate kept one pass per push range, keyed to the diff hash of the whole range and the full commit list. Any added commit, including the md-only commits `/pre-push-review` writes itself, and any rebase threw the pass away, so the same commits were reviewed again and again. The user asked that a review never run over the same commit twice.

## Options

- **A — Keep one pass per range** (diff hash + commit list): any new commit or rebase re-reviews everything.
- **B — Per-commit ledger:** each commit is reviewed once.

## Decision

Replace the per-range marker with a per-commit review ledger: one JSON file per repo at the existing `$STATE_DIR/<sha256 of repo root>.json` path, with a `version` field, holding one entry per reviewed commit (state, timestamp, acknowledged findings, open items). Old-format markers are not migrated.

## Why

The user's words ("That review should not need to run over the same commit again") settle per-commit; the existing state path, the idempotency and discriminated-state patterns in ~/.claude/CLAUDE.md, and its no-backwards-compatibility-shims rule settle the shape and the migration.

## Rules

- No code reads or writes a whole-range `diff_hash` or `walked_commits`.
- Recording is idempotent: recording the same commit in the same state twice changes nothing.
- Every write drops entries for commits no longer in the push range, so the file stays bounded.
- A ledger without the current `version` counts as no review recorded (fails closed).
