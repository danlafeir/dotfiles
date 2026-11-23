---
name: deck-engine
description: Iterative, multi-phase presentation engine — brainstorm → outline → compiled generation prompt → generated deck → feedback, with the ability to move back between phases (including "decompiling" a prompt back into brainstorm notes), durable style rules learned from feedback, and starred/labelled revisions you can harvest slides from. Generates via a claude.ai Slides artifact, a .pptx, a portable self-contained HTML deck, or a prompt to paste elsewhere. Use whenever the user wants to plan, draft, iterate on, revise, or give feedback on a presentation, deck, talk, or slides over more than one step — "help me build a talk", "let's brainstorm a deck", "turn this outline into slides", "slide 4 feels cluttered", "go back to v3", "make a prompt for my deck" — or runs `/deck-engine`. For a one-shot "make me a .pptx of this" with no iteration, the pptx skill alone is fine.
---

# /deck-engine

A presentation is built in phases, and each phase asks for a different kind
of input. The engine keeps every phase's output on disk in one folder per
deck, so the user can jump between phases without losing work, and so
feedback accumulates into rules that make the next generation more
consistent than the last.

```
brainstorm ──▶ outline ──▶ prompt ──▶ generate ──▶ feedback
    ▲             ▲           ▲                       │
    │             │           └── style rules ────────┤  (durable)
    │             └────────────── structure ──────────┤  (back to outline)
    └──── decompile: prompt / revision → notes ◀──────┘  (rethink)
```

A visual walkthrough of the engine lives in `engine.html` beside this file
(published privately at https://claude.ai/artifact/9cCYPgHqbC4Sun3H8jq2Fx).

## Helper script

`scripts/deck.sh` (next to this file) does the deterministic bookkeeping —
config, folders, phase, revision snapshots, stars, rendering — so you spend
judgment on content, not on file juggling. Run it with `bash <skill-dir>/scripts/deck.sh <cmd>`:

| Command | Does |
|---|---|
| `config` / `config <dir>` | Show / set the decks root |
| `list` | List decks with phase and latest revision |
| `new <slug> [title]` | Create a deck folder from templates |
| `status <slug>` | Phase, generator, files, revisions |
| `phase <slug> <phase>` | Record the current phase |
| `set <slug> <key> <value>` | Set a state key (e.g. `generator html`) |
| `snapshot <slug>` | Freeze prompt/outline/style into the next `rNNN/`, print its path |
| `revs <slug>` | List revisions, ★ for starred, with labels |
| `mark <slug> <rev> [label]` / `unmark <slug> <rev>` | Star / unstar a revision |
| `render <slug> <rev>` | Print an HTML deck to `render.pdf` with headless Chrome |

## Step 0 — setup and orientation

1. Run `deck.sh config`. If no root is configured, ask the user where decks
   should live (suggest `~/presentations`), then `deck.sh config <dir>`. Ask
   once; it persists in `~/.config/deck-engine/config`. Offer to change it
   only if they bring it up.
2. Work out which deck: a slug in `$ARGUMENTS`, a deck named in the request,
   or `deck.sh list` and ask. For a new deck, derive a short kebab-case slug
   from the topic and `deck.sh new <slug> "<title>"`.
3. For an existing deck, `deck.sh status <slug>` and tell the user in one or
   two lines where they are and what they can do next. Then enter whichever
   phase the request implies (feedback on slides → feedback; "rethink this" →
   brainstorm), not necessarily the recorded one.

## Deck folder

```
<root>/<slug>/
  state            phase=…  generator=…  title=…
  brainstorm.md    raw material: goal, audience, ideas, stories, data, open questions
  outline.md       the narrative: one block per slide (title, point, content, visual)
  style.md         durable rules learned from feedback — survives every rebuild
  keepers.md       slides harvested from earlier revisions, to preserve verbatim
  prompt.md        COMPILED from the above — the portable generation prompt
  feedback.md      feedback log, one section per revision, each note routed
  revisions/rNNN/  frozen snapshot: prompt.md outline.md style.md, the output
                   (deck.html | deck.pptx | url.txt), render.pdf, screenshots/, meta
```

The files are the source of truth, not the conversation. Write to them as
you go so a fresh session can pick the deck back up from `status` alone.

## The phases

Each phase has its own framing — what you ask, what you accept, what you
write. On entering a phase, `deck.sh phase <slug> <phase>` and say in one
line what this phase is for and where they can go from here. Full guidance
per phase is in `references/phases.md`; read the section for the phase
you're entering.

- **brainstorm** — divergent. Ask about goal, audience, the one thing they
  should remember, constraints (length, venue, format), material they
  already have. Capture everything in `brainstorm.md`, including half-ideas
  and things ruled out. Don't impose structure yet. Exit: the user is happy
  there's enough to shape a story.
- **outline** — convergent. Propose a narrative arc and a slide-by-slide
  outline in `outline.md`. Ask about order, emphasis, what's missing, what
  to cut. Exit: the outline reads as the talk they want to give.
- **prompt** — compile. Build `prompt.md` from the outline, `style.md`,
  `keepers.md` and the deck brief, using `assets/prompt-template.md`. Show
  it; the user may edit it directly. Exit: ready to generate, or they just
  wanted the prompt to take elsewhere.
- **generate** — produce a revision. See "Generating" below.
- **feedback** — critical. Look at the revision, take the user's notes, and
  route each one (below). Exit: back to whichever phase the routed notes
  point at — usually prompt (recompile) → generate.

### Moving backwards: decompile

When the user wants to go back to brainstorm from a prompt or a revision
("let's rethink this", "start a new outline from v3"), don't throw the
prompt away and don't re-brainstorm from zero. Decompile:

1. Read the source (`prompt.md`, or `revisions/rNNN/prompt.md`). Because the
   prompt is compiled from delimited sections, split it back into parts
   rather than reverse-engineering prose.
2. If `prompt.md` differs from the last compiled version (the user
   hand-edited it — compare against the latest revision's copy), surface
   those edits: they are the user's intent and must land in brainstorm or
   style, not be lost.
3. Append a `## Decompiled from <source>` section to `brainstorm.md`: the
   deck's argument restated as loose claims, the slides as candidate
   material (not an order), the brief's audience/goal, and any feedback that
   questioned the premise. Leave `style.md` and `keepers.md` alone — they
   carry forward.
4. Ask what they want to change about the story, then continue brainstorm →
   new outline.

## Generating

1. **Pick the generator.** If `state` has no `generator`, ask once:
   - **Slides artifact** (`slides`) — claude.ai deck; exports .pptx/PDF; best looking.
   - **PowerPoint** (`pptx`) — a .pptx file via the pptx skill.
   - **Portable HTML** (`html`) — one self-contained file, 16:9, speaker notes,
     prints one slide per PDF page and is structured to move into PowerPoint
     or Keynote.
   - **Prompt only** (`prompt`) — export the prompt to paste into Claude or
     another tool; bring screenshots back for feedback.

   Save it with `deck.sh set <slug> generator <choice>`. It's the default
   for this deck; the user can override for one revision.
2. **Recompile `prompt.md`** if any source changed since the last compile —
   the generation must come from the prompt as written, or the revision
   snapshot lies about what produced it.
3. `deck.sh snapshot <slug>` → `revisions/rNNN/`.
4. Generate from `prompt.md` and put the output in that folder. Per-generator
   details (templates, Artifact flow, pptx delegation, rendering) are in
   `references/generators.md` — read the section for the chosen generator.
5. Tell the user the revision number and how to view it, then move to feedback.

## Feedback and routing

Look before you ask. For HTML, `deck.sh render <slug> <rev>` and Read
`render.pdf`; for pptx, render it via the pptx skill's thumbnail approach;
for Slides artifacts, read the artifact (and its comments if the user left
any); for prompt-only, ask for screenshots and save them to
`revisions/rNNN/screenshots/`. Note anything visibly broken yourself
(overflow, clipped text, illegible contrast, inconsistent layouts) alongside
the user's notes.

Then route every note — this is what makes later revisions consistent
instead of re-randomised. Log each in `feedback.md` under `## rNNN` with its
route:

| Route | Example | Goes to |
|---|---|---|
| **style** — would apply to any slide, now or later | "too much text per slide", "use our navy", "charts need direct labels" | a rule in `style.md` (with the revision it came from) |
| **fix** — this slide, this revision | "slide 4: swap the photo", "typo in the title" | a `## Revision fixes` block in the next compiled prompt, then cleared |
| **structure** — the story or order | "move the demo earlier", "we need a slide on cost" | `outline.md` → recompile |
| **premise** — the deck's argument itself | "this is the wrong pitch for this audience" | decompile → brainstorm |

If a note is ambiguous between style and fix, ask — promoting a one-off to a
durable rule is how decks drift. When a style rule conflicts with an older
one, replace the old one rather than stacking both.

## Revisions: marking and harvesting

Every generation is a frozen revision; never edit a revision folder after
the fact except to add `render.pdf`, screenshots, or `meta` changes.

- **Mark** — when the user likes a revision (or says "keep this one"),
  `deck.sh mark <slug> <rev> "<why>"`. Suggest marking when feedback on a
  revision is mostly positive.
- **Harvest** — when they like particular slides ("slide 3 of r002 was
  perfect"), copy that slide's content into `keepers.md`: source revision,
  slide number, why it worked, and the slide content verbatim (HTML
  section, or text + layout description). The compiled prompt tells the
  generator to reproduce keepers as-is in their outline position.
- **Restore** — to return to a revision, copy its `outline.md` / `style.md`
  / `prompt.md` back to the deck root (confirm first: this overwrites the
  current working versions — snapshot first if they've changed since the last revision).

## Principles

- **Prompt is compiled, not authored.** Sources of truth are brainstorm,
  outline, style, and keepers; `prompt.md` is derived. That keeps
  decompiling lossless and lets style rules survive a full rethink.
- **Stay in the phase's framing.** In brainstorm, don't critique slide
  layouts; in feedback, don't reopen the premise unless the note is routed
  that way. Switching framing is a deliberate phase change, so say it.
- **Small, visible moves.** After each phase step, show what changed in the
  files (a short summary, not the whole file) so the user can correct course.
