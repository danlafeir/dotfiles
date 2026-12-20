---
title: A gitignore-style .reviewignore lists the paths that skip review
date: 2026-12-20
status: accepted
decided_by: user
applies_to: [ai-tools/developer/hooks/push-review-gate.sh, ai-tools/developer/skills/pre-push-review/SKILL.md, .reviewignore]
supersedes: [arch/2026-12-20-reviewignore-lists-skipped-paths.md]
superseded_by: null
deprecated: null
related: [arch/2026-12-20-classify-each-commit.md, arch/2026-12-20-loosened-skip-list-applies-after-push.md]
---

## Context

Restates the superseded record of the same name without its rule that the list at HEAD applies to every commit. That rule was the agent's elaboration, not the user's choice, and it let a commit loosening the list exempt earlier commits. Everything else here is the user's decision unchanged.


Once each commit is classified on its own, `*.md` being light means commits that only change skill, agent and AGENTS.md prompts skip review, though in this repo those prompts are live behaviour through symlinks into ~/.claude. Which paths ship differs per repo.

## Options

- **A — Keep `*.md` light everywhere:** prompts are never reviewed.
- **B — A repo declares extra deployed paths** (e.g. a git config key).
- **C — Keep range-wide classification.**
- **Chosen variant of B:** a committed file with gitignore syntax, set up on first run like `docs/nfrs.md`, which is the whole list (not overrides on top of hidden defaults).

## Decision

A committed `.reviewignore` at the repo root, in gitignore syntax, lists the paths that skip pre-push review; a `!pattern` line brings a path back into review, and later lines win. When the file exists it is the whole list. The first review of a repo proposes the file, starting from the built-in defaults plus what the repo needs, and commits it once the user confirms. A repo with no file uses the built-in defaults.

## Why

The user wants this to operate like a gitignore file and to be set up like the NFRs, with every rule visible and editable in one place rather than split between the file and the gate.

## Rules

- The gate matches paths with git's own ignore matching (`git check-ignore --no-index` against the file in a throwaway repo), never a hand-written glob matcher.
- When `.reviewignore` exists the built-in pattern list is not consulted.
- With no `.reviewignore`, the built-in list in the gate applies unchanged, and the first deployed review offers to write the file.
- Unmatched paths are deployed: the file can only exempt what it names.
- Which list applies to a commit is decided in arch/2026-12-20-loosened-skip-list-applies-after-push.md.
- `.reviewignore` itself is never skippable: a commit that changes it is always deployed, so loosening the list is reviewed.
