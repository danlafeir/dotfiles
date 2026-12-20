---
title: records.md is the only definition of the decision-record format
date: 2026-12-20
status: accepted
decided_by: agent
applies_to: [ai-tools/developer/skills/design/, ai-tools/developer/skills/pre-push-review/SKILL.md, ai-tools/developer/agents/architecture-review-agent.md]
supersedes: []
superseded_by: null
deprecated: null
related: []
---

## Context

Three tools write or read decision records: /design, /pre-push-review and architecture-review-agent.

## Options

- **A — Each restates the format.**
- **B — One file defines it; the rest link to it.**

## Decision

B: `ai-tools/developer/skills/design/records.md` (deployed as `~/.claude/skills/design/records.md`).

## Why

Commit 9641d00 set it up this way and records.md's header says so; copies would drift.

## Rules

- No skill or agent other than records.md restates the record frontmatter or lifecycle; they link to records.md.
