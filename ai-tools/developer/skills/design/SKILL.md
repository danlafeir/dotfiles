---
name: design
description: Settles the design of a piece of work before it is built. Clarifies the request when it is unclear, runs `architecture-review-agent` in design mode to find the domain-modeling, architecture and code-structure forks in it, resolves every fork the user's input and the repo's earlier decisions already answer, and asks the user only the ones that depend on what they know. Each answer is written as a dated record under `decisions/{domain,arch,code}/` (with the living `decisions/domain/model.md`), which later work and `/pre-push-review` enforce. Use before implementing a new feature, data model, public interface or integration, when a design fork shows up mid-implementation, or when the user asks to "design this feature", "model the domain", "work out the architecture", "what should the interfaces be", or runs `/design`. Not for bugs, refactors, work the accepted records already settle, or visual and UI design.
---

# /design

Turns a request into settled design decisions before code is written, so
the code models the problem domain and the user's judgement decides the
forks that need it. The user doesn't review code for design afterward:
the decisions are made here, recorded, and enforced from then on.

The record format, folders and supersede/deprecate lifecycle are in
`records.md` beside this file (`~/.claude/skills/design/records.md`).
Read it before writing any record.

## Step 1 — understand the request

The request is `$ARGUMENTS`, or the task under discussion if that is
empty. Read the repo's accepted records (`status: accepted` under
`decisions/`) and `decisions/domain/model.md`, if any, and the code the
request touches.

If the request is unclear enough that two reasonable readings would build
different things (who it's for, what outcome counts as done, what is in
and out of scope, which existing concept it extends), ask before going
further: AskUserQuestion, a few questions at once, each standing on its
own. Don't ask what the code, the records or a sensible default answers.
Repeat until the request has one reading.

If an old `docs/decisions.md` exists and `decisions/` doesn't, offer the
one-time migration in `records.md` first.

## Step 2 — run the architecture agent in design mode

Call `architecture-review-agent` with:

- `Mode: design`
- the repo root (`git rev-parse --show-toplevel`)
- the request in the user's words, plus every clarification from Step 1
- anything the user said about constraints, priorities or future plans

It returns **resolved decisions** (forks it settled, with the reasoning),
**open questions** (forks only the user can settle) and **domain model
changes**. Don't pre-digest the repo for it.

## Step 3 — settle the open questions

Domain questions first, then architecture, then code. For each, post one
message: a heading `### Decision 1/3 — <question>` with its folder
(`domain`, `arch` or `code`), what's at stake, the options with what each
buys and costs, why it's hard to change later, and the agent's lean,
labelled as the agent's. Then ask with AskUserQuestion: the options as
choices (the lean first, marked "(agent's lean)"), and "Explain more" last
when there's room.

Work each one until the answer is clear enough to write as Rules a diff
could break. If the answer is free text that leaves the fork half-open, or
it opens a new fork, ask a follow-up rather than guess. An answer that
changes the picture (a concept is split, a boundary moves) can turn a
resolved decision into an open one or the reverse: re-run the agent with
the answers so far when that happens.

## Step 4 — show what was settled without asking

List the agent's resolved decisions in one message, a line each: the
decision, its folder, and what made it clear. Don't ask about them; say
the user can overrule any of them, and if they do, it becomes a
`decided_by: user` record instead.

## Step 5 — write the records

Write one record per decision, following `records.md`: `decided_by: user`
for answers from Step 3, `decided_by: agent` for Step 4. Where a decision
replaces an accepted record, supersede it as `records.md` says. Rewrite
`decisions/domain/model.md` when any `domain/` record changed it.

Commit the records alone, per the global commit conventions (subject like
"Record design decisions for <feature>", body naming the decisions,
`Tested: not run`).

## Step 6 — hand off

Summarize in a few lines: the domain terms the code should use, the
boundaries and interfaces, the patterns to follow, and the record paths.
Then build to the records. If implementation turns up a fork they don't
answer, stop and run this skill on that fork rather than picking quietly.
