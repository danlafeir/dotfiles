---
title: Skill and agent prompts in this repo skip pre-push review
date: 2026-12-20
status: accepted
decided_by: user
applies_to: [.reviewignore]
supersedes: []
superseded_by: null
deprecated: null
related: [arch/2026-12-20-reviewignore-lists-skipped-paths-2.md]
---

## Context

Setting up this repo's `.reviewignore`, the review proposed `!ai-tools/**` because skill, agent and hook files are live behaviour through symlinks into ~/.claude. The user chose `!/AGENTS.md` and `!/CLAUDE.md` and declined `!ai-tools/**` (commit 1160ed2).

## Options

- **A — Re-include `ai-tools/**`:** prompt edits are reviewed.
- **B — Re-include only AGENTS.md and CLAUDE.md:** prompt-only commits under ai-tools/ are light.

## Decision

B.

## Why

The user's choice. Shell files under ai-tools/ (hooks, gate) are not on the skip list and are still reviewed; only `.md` prompts skip.

## Rules

- `.reviewignore` has no `!` line re-including ai-tools/ `.md` files.
- A commit touching only `ai-tools/**/*.md` is light.
- `/AGENTS.md` and `/CLAUDE.md` stay re-included.
