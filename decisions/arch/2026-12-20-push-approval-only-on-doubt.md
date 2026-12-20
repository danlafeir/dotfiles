---
title: Push review asks for approval only on doubt
date: 2026-12-20
status: accepted
decided_by: user
applies_to: [ai-tools/developer/skills/pre-push-review/SKILL.md, AGENTS.md, README.md]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-review-ledger-per-commit.md]
---

## Context

`/pre-push-review` made the user approve every commit before a push. The user doesn't want to review code built to decisions they already made, and later said security-sensitive and irreversible commits don't need to prompt either (commits 33faea3, 0a07b08).

## Options

- **A — Approve every commit.**
- **B — Approve only when a commit raises doubt; label security-sensitive and irreversible commits.**
- **C — Never ask.**

## Decision

B. Step 6 asks only when a target is marked `⚠ check:` (looks like a mistake) or `doubt:` (doesn't clearly follow a user decision). Security-sensitive and irreversible commits get a `note:` label and never prompt.

## Why

The user wants design decisions made up front and enforced, and to be asked about code only when there is doubt about the right implementation given their input. This loosens a human checkpoint on purpose.

## Rules

- Step 6's approval question is asked only when at least one target is marked `⚠ check:` or `doubt:`.
- `note:` never causes a prompt.
- A run with no marks records its targets without asking.
