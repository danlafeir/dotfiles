# Decision records

The one definition of how design decisions are stored. The `design` skill,
`pre-push-review` and `architecture-review-agent` all follow this file;
change the format here, not in them.

## Layout

```
decisions/                       at the repo root
  arch/    YYYY-MM-DD-<slug>.md  architecture
  domain/  YYYY-MM-DD-<slug>.md  domain modeling
           model.md              the living domain model (see below)
  code/    YYYY-MM-DD-<slug>.md  structural code design
```

Create a folder only when its first record is written.

## Which folder

Pick by what the decision is *about*, not where the code lives:

- **`domain/`** — what the problem's concepts are and how they relate:
  entities and value objects, their names, identity (what makes two of them
  the same), relationships and cardinality, invariants and which concept
  owns enforcing them, lifecycles and the states a thing moves through,
  where one context's meaning of a word stops and another's begins.
  *"Is a refund a negative payment or its own concept?"*
- **`arch/`** — the shape of the system, costly to change: module and
  service boundaries, which side of an interface owns a rule, public API
  and contract shape, stored data shape and how it evolves, sync vs.
  async, consistency and failure model, dependencies on outside systems.
  *"Does pricing live behind its own API or inside orders?"*
- **`code/`** — structural patterns inside the code, cheap to change one
  place but meant to be followed everywhere: an adapter around every
  upstream HTTP call, how errors cross a boundary, where the seams for
  tests sit, how a recurring kind of module is laid out.
  *"Upstream HTTP calls go through a per-service adapter returning
  domain types."*

A decision that is truly two (a domain concept *and* the API that exposes
it) is two records that link each other in `related`.

## File name

`YYYY-MM-DD-<slug>.md`: the date it was decided, then a few lowercase
hyphenated words naming the decision (`2026-12-19-refund-is-own-entity.md`).
The date prefix makes the folder read as a history. If the name is taken,
add `-2`. Never rename a record: other records link to it by path.

## Record

```markdown
---
title: Refund is its own entity, not a negative payment
date: 2026-12-19
status: accepted            # accepted | superseded | deprecated
decided_by: user            # user | agent
applies_to: [src/billing/, api/refunds]
supersedes: []              # paths of records this one replaces
superseded_by: null         # set when a later record replaces this one
deprecated: null            # "YYYY-MM-DD: <reason>" when withdrawn with no replacement
related: []                 # other records worth reading alongside
---

## Context

What prompted the decision: the request, the forces, what was unclear.

## Options

- **A — <option>:** what it buys, what it costs.
- **B — <option>:** what it buys, what it costs.

## Decision

The option chosen, or the user's guidance in their own words.

## Why

The reason the user gave, or the reasoning that settled it. For
`decided_by: agent`, what made the answer clear (the user's stated
intent, an earlier record, a repo convention), so it can be challenged.

## Rules

Checkable statements code must follow from now on, one per line. These
are what a reviewer enforces, so make each one something a diff can
visibly break:

- Refunds are created only through `Refund.issue()`; no code writes a
  negative `Payment.amount`.
```

## Lifecycle

Only `accepted` records bind. A record is written once decided; there is
no draft state, because an open question lives in the conversation, not in
the folder.

- **Records are immutable** apart from `status`, `superseded_by` and
  `deprecated`. To change a decision, don't edit its text: write a new one.
- **Supersede** when a later decision replaces an earlier one: write the
  new record with the old path in `supersedes`, then set the old one to
  `status: superseded` and `superseded_by: <new path>`. Both changes go in
  one commit. A record may supersede several, and may move a decision to
  another folder (a `code/` pattern that grew into an `arch/` boundary).
- **Deprecate** when a decision no longer applies and nothing replaces it
  (the feature was removed): set `status: deprecated` and
  `deprecated: "YYYY-MM-DD: <reason>"`.
- **Status is derived from these fields only.** To find what binds today,
  read every record whose `status` is `accepted`.

## The domain model: `decisions/domain/model.md`

The one living document in `decisions/`: the current domain model, as the
accepted `domain/` records add up to. It is rewritten, not appended to,
and is updated in the same commit as any `domain/` record that changes it
(new, superseded or deprecated).

```markdown
# Domain model

Current as of the accepted records in this folder. Each entry names the
record that established it.

## Glossary

| Term | Meaning | In code | Record |
|---|---|---|---|
| Refund | Money returned against one settled payment | `Refund` | 2026-12-19-refund-is-own-entity |

## Concepts

One short section per entity or value object: identity, what it holds,
its lifecycle states, and the invariants it owns.

## Relationships

How concepts connect, with cardinality ("a Payment has zero or more
Refunds; their total never exceeds it").

## Boundaries

Where a term changes meaning (for billing vs. for support), and which
side owns which concept.
```

The code is expected to model the domain: type, function and table names
use the glossary's terms, and a concept in the glossary has one home in
the code. A term in the code that the glossary doesn't have, or uses in
another sense, is a domain question.

## Migrating an old `docs/decisions.md`

Earlier reviews kept every decision in one `docs/decisions.md`. When one
exists, offer once (AskUserQuestion) to migrate it, and do nothing if
declined:

1. Turn each `## <title> (YYYY-MM-DD)` entry into a record named from that
   date and title, in the folder its subject fits. Map **Question** to
   Context, **Decision** and **Why** across, **Applies to** to
   `applies_to`, and write the Rules from the Decision. Use
   `decided_by: user` and `status: accepted`. An entry marked
   "code change pending" is still accepted: the decision binds even
   though the code doesn't follow it yet.
2. Build `domain/model.md` if any entry landed in `domain/`.
3. Delete `docs/decisions.md` and commit everything together (subject like
   "Move design decisions into dated records"). Code doesn't change.
