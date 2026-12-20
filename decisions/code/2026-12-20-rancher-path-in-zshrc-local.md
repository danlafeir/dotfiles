---
title: Rancher's PATH entry lives in each machine's ~/.zshrc.local
date: 2026-12-20
status: accepted
decided_by: user
applies_to: [.zshrc, profiles/infra/]
supersedes: []
superseded_by: null
deprecated: null
related: []
---

## Context

Commit 987e961 removed `export PATH="$HOME/.rd/bin:$PATH"` from the shared .zshrc, since only infra machines run Rancher Desktop.

## Options

- **A — `~/.zshrc.local`:** machine-local, next to Rancher's own managed block; a new infra machine recreates it.
- **B — `profiles/infra/zsh.d/rancher.zsh`, guarded on the directory:** reproducible from the repo; Rancher's PATH management set to manual.

## Decision

A: keep it in `~/.zshrc.local`.

## Why

The user's choice; docs/roadmap.md already keeps Rancher's block in ~/.zshrc.local.

## Rules

- The shared `.zshrc` and the infra profile don't add `~/.rd/bin` to PATH.
