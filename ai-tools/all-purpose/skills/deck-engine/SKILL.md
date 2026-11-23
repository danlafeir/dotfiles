---
name: deck-engine
description: Iterative, multi-phase presentation engine — brainstorm → outline → compiled generation prompt → generated deck → feedback, with the ability to move back between phases (including "decompiling" a prompt back into brainstorm notes), durable style rules learned from feedback, and starred/labelled revisions you can harvest slides from. Layers a design system (your own, or an upstream company/brand system with your opinions overlaid) and deck-type playbooks (executive, technical, governance update, proposal, review) under each deck, and starts recurring decks from the last period's. Generates via a claude.ai Slides artifact, a .pptx, a portable self-contained HTML deck, or a prompt to paste elsewhere. Use whenever the user wants to plan, draft, iterate on, revise, or give feedback on a presentation, deck, talk, or slides over more than one step — "help me build a talk", "let's brainstorm a deck", "exec readout for Thursday", "next quarter's steering committee update", "slide 4 feels cluttered", "go back to v3", "make a prompt for my deck", "set up a deck design system" — or runs `/deck-engine`. For a one-shot "make me a .pptx of this" with no iteration, the pptx skill alone is fine.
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
config, folders, phase, types, designs, series, revision snapshots, stars,
rendering — so you spend judgment on content, not on file juggling. Run it
with `bash <skill-dir>/scripts/deck.sh <cmd>`:

| Command | Does |
|---|---|
| `config` / `config <dir>` | Show / set the decks root |
| `list` | List decks with phase, type, design, latest revision |
| `new <slug> [title]` | Create a deck folder from templates |
| `status <slug>` | Phase, type, design, series, stale slides, files, revisions |
| `phase <slug> <phase>` | Record the current phase |
| `set <slug> <key> <value>` | Set a state key: `type`, `design`, `generator` are validated |
| `types` | List deck types — seed, yours, or seed + your overrides |
| `design list` / `design new <name>` | List design systems / start one from the default |
| `next <from> <slug> [title]` | Start the next deck in a series from `<from>`'s latest ★ revision |
| `check <slug>` | Fail while the outline still has stale carried-over slides |
| `snapshot <slug>` | Freeze prompt/outline/style into the next `rNNN/`, print its path |
| `revs <slug>` | List revisions, ★ for starred, with labels |
| `mark <slug> <rev> [label]` / `unmark <slug> <rev>` | Star / unstar a revision |
| `render <slug> <rev>` | Print an HTML deck to `render.pdf` with headless Chrome |

## Layers

Every deck sits on two shared layers. Read this once; the other files refer
back here.

```
design system   tokens: colours, type, layouts, chart palette   <root>/_design/<name>/   (default built in)
                + upstream's own usage guidance (upstream.md)
                + your overlay of opinions (overlay.md)
deck type       arc, titles, density, numbers, default rules,   references/deck-types/<type>.md
                review lens                                      + <root>/_types/<type>.md
deck            style.md — rules learned on this deck            <root>/<slug>/
```

- **Tokens come only from the design system.** No other layer redefines a
  colour or font; layers above say how to *use* them ("accent only for the
  ask"), not what they are.
- **Usage rules stack**, most general first: upstream guidance → overlay →
  deck type (seed, then your `_types` file) → deck `style.md`. When two
  conflict, the more specific one wins. Say so in the compiled prompt when
  a deck rule overrides a type or design rule, so the generator isn't
  given two contradictory instructions.
- **Seeds are read-only.** The skill's deck types and default design are
  starting points; anything learned is written under the decks root
  (`_types/`, `_design/`), never into the skill. That keeps company rules
  and company design systems out of the dotfiles repo.
- A user file `_types/<name>.md` with no seed is a new deck type of their own.
- Decks without a type or design still work: no type layer, default design.

Design systems — creating one, referencing an upstream one (a claude.ai
Design System artifact, a .potx template, a brand site or PDF), refreshing,
and how each generator applies one — are in `references/design-systems.md`.
Deck types are in `references/deck-types/`; read the deck's type file (seed,
then the user's override) when entering outline, prompt or feedback.

## Step 0 — setup and orientation

1. Run `deck.sh config`. If no root is configured, ask the user where decks
   should live (suggest `~/presentations`), then `deck.sh config <dir>`. Ask
   once; it persists in `~/.config/deck-engine/config`. Offer to change it
   only if they bring it up.
2. Work out which deck: a slug in `$ARGUMENTS`, a deck named in the request,
   or `deck.sh list` and ask. For a new deck, derive a short kebab-case slug
   from the topic and `deck.sh new <slug> "<title>"`. If it's the next
   instalment of a recurring deck ("Q4 steering update"), use `next` instead
   — see "Series".
3. For an existing deck, `deck.sh status <slug>` and tell the user in one or
   two lines where they are and what they can do next. Then enter whichever
   phase the request implies (feedback on slides → feedback; "rethink this" →
   brainstorm), not necessarily the recorded one.
4. If the request is about the design system itself ("set up our brand",
   "use the Acme template"), follow `references/design-systems.md` instead of
   the phases.

## Deck folder

```
<root>/<slug>/
  state            title phase type design generator [series previous artifact_url]
  brainstorm.md    raw material: goal, audience, ideas, stories, data, open questions
  outline.md       the narrative: one block per slide (title, point, content, visual)
  style.md         durable rules learned from feedback — survives every rebuild
  keepers.md       slides harvested from earlier revisions, to preserve verbatim
  prompt.md        COMPILED from the above + shared layers — the portable prompt
  feedback.md      feedback log, one section per revision, each note routed
  revisions/rNNN/  frozen snapshot: prompt.md outline.md style.md keepers.md, the
                   output (deck.html | deck.pptx | url.txt + slides/), render.pdf,
                   screenshots/, meta (incl. type, design, design_fetched)
<root>/_design/<name>/   shared design systems
<root>/_types/<type>.md  your deck-type overrides and promoted rules
```

The files are the source of truth, not the conversation. Write to them as
you go so a fresh session can pick the deck back up from `status` alone.

## The phases

Each phase has its own framing — what you ask, what you accept, what you
write. On entering a phase, `deck.sh phase <slug> <phase>` and say in one
line what this phase is for and where they can go from here. Full guidance
per phase is in `references/phases.md`; read the section for the phase
you're entering.

- **brainstorm** — divergent. First settle the deck type and design system
  (both can be "none yet"), then goal, audience, the one thing they should
  remember, constraints, material. Capture everything in `brainstorm.md`,
  including half-ideas and things ruled out. Exit: enough to shape a story.
- **outline** — convergent. Start from the deck type's arc, adapted to this
  material, and write a slide-by-slide `outline.md`. Ask about order,
  emphasis, gaps, cuts. Exit: the outline reads as the talk they want to give.
- **prompt** — compile. `deck.sh check <slug>` first; then build
  `prompt.md` from the design system, deck type, outline, `style.md`,
  `keepers.md` and the brief, using `assets/prompt-template.md`. Show a
  summary; the user may edit it directly. Exit: ready to generate, or they
  just wanted the prompt to take elsewhere.
- **generate** — produce a revision. See "Generating" below.
- **feedback** — critical. Look at the revision through the deck type's
  review lens, take the user's notes, and route each one (below). Exit: back
  to whichever phase the routed notes point at.

### Moving backwards: decompile

When the user wants to go back to brainstorm from a prompt or a revision
("let's rethink this", "start a new outline from v3"), don't throw the
prompt away and don't re-brainstorm from zero. Decompile:

1. Read the source (`prompt.md`, or `revisions/rNNN/prompt.md`). Because the
   prompt is compiled from delimited sections, split it back into parts
   rather than reverse-engineering prose. Skip the `design` and `type`
   sections: they are shared layers, not this deck's material.
2. If `prompt.md` differs from the last compiled version (the user
   hand-edited it — compare against the latest revision's copy), surface
   those edits: they are the user's intent and must land in brainstorm or
   style, not be lost.
3. Append a `## Decompiled from <source>` section to `brainstorm.md`: the
   deck's argument restated as loose claims, the slides as candidate
   material (not an order), the brief's audience/goal, and any feedback that
   questioned the premise. Leave `style.md` and `keepers.md` alone — they
   carry forward.
4. Ask what they want to change about the story — including whether it's
   still the right deck type — then continue brainstorm → new outline.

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
2. **Recompile `prompt.md`** if any source or shared layer changed since the
   last compile — the generation must come from the prompt as written, or
   the revision snapshot lies about what produced it.
3. `deck.sh snapshot <slug>` → `revisions/rNNN/`. It refuses while the
   outline has stale slides.
4. Generate from `prompt.md` and put the output in that folder. Per-generator
   details (templates, Artifact flow, pptx delegation, how the design system
   is applied, rendering) are in `references/generators.md` — read the
   section for the chosen generator.
5. Tell the user the revision number and how to view it, then move to feedback.

## Feedback and routing

Look before you ask. For HTML, `deck.sh render <slug> <rev>` and Read
`render.pdf`; for pptx, render it via the pptx skill's thumbnail approach;
for Slides artifacts, read the artifact (and its comments if the user left
any); for prompt-only, ask for screenshots and save them to
`revisions/rNNN/screenshots/`. Note anything visibly broken yourself
(overflow, clipped text, illegible contrast, inconsistent layouts) and
anything the deck type's review lens flags, alongside the user's notes.

Then route every note — this is what makes later revisions consistent
instead of re-randomised. Log each in `feedback.md` under `## rNNN` with its
route:

| Route | Example | Goes to |
|---|---|---|
| **style** — would apply to any slide, now or later | "too much text per slide", "charts need direct labels" | a rule at the chosen scope (below) |
| **fix** — this slide, this revision | "slide 4: swap the photo", "typo in the title" | a `## Revision fixes` block in the next compiled prompt, then cleared |
| **structure** — the story or order | "move the demo earlier", "we need a slide on cost" | `outline.md` → recompile |
| **premise** — the deck's argument itself | "this is the wrong pitch for this audience" | decompile → brainstorm |

**Scope of a style rule.** Default to this deck (`style.md`, tagged with
the revision it came from). When the note sounds general ("exec decks
should never…", "our charts always…"), ask whether it's for this deck, every
deck of this type (`<root>/_types/<type>.md`), or every deck on this design
system (that design's `overlay.md`). Before writing to a shared layer, name
the other decks it will affect (`deck.sh list`, filtered by type or
design) and confirm — a shared rule changes their next compile too.

If a note is ambiguous between style and fix, ask — promoting a one-off to a
durable rule is how decks drift. When a rule conflicts with an older one at
the same scope, replace the old one rather than stacking both.

## Revisions: marking and harvesting

Every generation is a frozen revision; never edit a revision folder after
the fact except to add `render.pdf`, screenshots, or `meta` changes.

- **Mark** — when the user likes a revision (or says "keep this one"),
  `deck.sh mark <slug> <rev> "<why>"`. Suggest marking when feedback on a
  revision is mostly positive. For a recurring deck, the starred revision is
  what next period starts from — say so when suggesting it.
- **Harvest** — when they like particular slides ("slide 3 of r002 was
  perfect"), copy that slide's content into `keepers.md`: source revision,
  slide number, why it worked, and the slide content verbatim (HTML
  section, or text + layout description). The compiled prompt tells the
  generator to reproduce keepers as-is in their outline position.
- **Restore** — to return to a revision, copy its `outline.md` / `style.md`
  / `prompt.md` back to the deck root (confirm first: this overwrites the
  current working versions — snapshot first if they've changed since the last revision).

## Series: recurring decks

Governance updates and periodic reviews are a series: the structure must
stay the same so readers can compare periods, while the content is all new.
`deck.sh next <previous> <new-slug> "<title>"` starts the new deck from the
previous deck's latest **starred** revision (it refuses if none is starred
— ask which revision to carry forward and mark it):

- carries over type, design, generator, series name, and the working
  `style.md` (rules learned after the star still apply);
- copies the outline with every slide marked `> STALE:`; walk the user
  through each slide for this period's content and delete the marker as it's
  updated. `check` and `snapshot` refuse while any marker remains, because
  last period's numbers in this period's deck is the worst failure a
  governance deck can have;
- turns keepers into **layout references** only — reuse the treatment,
  never the content;
- starts in the outline phase, with a `## Carried from …` note in
  `brainstorm.md` for what's new this period.

## Principles

- **Prompt is compiled, not authored.** Sources of truth are the shared
  layers plus brainstorm, outline, style, and keepers; `prompt.md` is
  derived. That keeps decompiling lossless and lets rules survive a rethink.
- **Stay in the phase's framing.** In brainstorm, don't critique slide
  layouts; in feedback, don't reopen the premise unless the note is routed
  that way. Switching framing is a deliberate phase change, so say it.
- **Small, visible moves.** After each phase step, show what changed in the
  files (a short summary, not the whole file) so the user can correct course.
