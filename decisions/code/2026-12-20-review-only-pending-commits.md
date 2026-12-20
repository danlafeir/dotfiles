---
title: /pre-push-review reviews only pending commits
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/skills/pre-push-review/SKILL.md]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-gate-owns-review-coverage.md]
---

## Context

With a per-commit ledger, a run should not spend agent time on commits already reviewed.

## Options

- **A — Review the whole range every run.**
- **B — Review only pending commits,** with the rest as context.

## Decision

Review only pending commits; already-reviewed commits are context, not targets. Blocked commits get their stored open items verified, not a full review.

## Why

The user's request.

## Rules

- The agents get the `pending` list as a list of commits (it may not be contiguous), not as a `<base>..<head>` range.
- Step 6 lists only pending commits, plus one line counting the commits already reviewed.
- A run records only the commits it reviewed.
- An explicit range in `$ARGUMENTS` is still reviewed in full.
