# Phase guides

Each phase has a framing: the questions you ask, the input you accept, and
what you write. Read the section for the phase you're entering.

## brainstorm

**Framing:** "What's the story, and who is it for?" Divergent — collect, don't judge.

Settle the shared layers first, briefly — they shape every later question:
- **Deck type:** `deck.sh types`, suggest the one that fits from the request
  (a decision for leaders → executive; a design review → technical; a
  recurring oversight forum → governance; persuading → proposal; looking
  back → review), confirm, `deck.sh set <slug> type <type>`. "None" is fine
  for a one-off that fits nothing.
- **Design system:** `deck.sh design list`; if there's only the default and
  this is for work, ask whether there's a company system to reference
  (see `design-systems.md`) — but don't let setting one up derail the
  brainstorm; the default works until then. `deck.sh set <slug> design <name>`.

Then ask (a few at a time, not a questionnaire):
- Goal: what should change after this talk — a decision, a belief, an action?
- Audience: who, what they already know, what they care about, what they'll resist.
- The one thing: if they remember one sentence, what is it?
- Constraints: length (minutes / slide count), venue (live, async, read-alone), brand, deadline.
- Material: data, stories, demos, prior decks, docs to pull from.

Write `brainstorm.md` with these sections, filled as you learn:
`## Goal`, `## Audience`, `## The one thing`, `## Constraints`,
`## Material`, `## Ideas` (bullets, unordered, including half-ideas),
`## Ruled out` (and why — saves re-litigating later), `## Open questions`.

Exit when the user feels there's enough to shape a story. Offer to propose
an outline.

## outline

**Framing:** "Does this order tell the story?" Convergent — structure and cut.

1. Propose an arc first in two or three lines. With a deck type, start
   from its Arc and adapt it to this material — say where you departed from
   it and why. Without one, build it from the brainstorm (e.g. problem →
   stakes → approach → proof → ask). Get a nod before writing slides.
2. Write `outline.md`: a short deck brief at the top (audience, goal, one
   thing, length), then one block per slide:

   ```markdown
   ### 3. Why now
   - **Point:** the single claim this slide makes (one sentence)
   - **Content:** bullets / data / quote that support it
   - **Visual:** chart, diagram, image, or "text only"
   - **Notes:** what the speaker says that isn't on the slide
   - **Keeper:** r002#4   (only if harvested)
   ```
3. Ask about order, emphasis, gaps, and what to cut. A slide whose Point
   can't be stated in one sentence is usually two slides or none.

Exit when the outline reads as the talk they want to give.

## prompt

**Framing:** "Is this what you want the generator to see?"

Run `deck.sh check <slug>` first; it fails while carried-over slides are
still stale. Then compile `prompt.md` from `assets/prompt-template.md`.
Keep the section markers (`<!-- deck-engine:section … -->`) — decompiling
depends on them. Fill:
- **brief** from the outline's deck brief.
- **design** from the deck's design system (`deck.sh status` names it):
  tokens, then `upstream.md` guidance, then `overlay.md`.
- **type** from the deck type: seed file, then `<root>/_types/<type>.md`.
- **style** from `style.md` verbatim.
- **keepers** from `keepers.md` (content verbatim, with outline position).
- **slides** from `outline.md`.
- **fixes** from the latest feedback routed `fix`, if any.
- **output** — the generator-specific instructions from `references/generators.md`.

Show a short summary of what's in it (slide count, number of style rules,
keepers, fixes). The user can edit `prompt.md` directly; if they do, note
that decompiling will carry their edits back into the sources.

## generate

See SKILL.md "Generating" and `references/generators.md`.

## feedback

**Framing:** "What's working and what isn't, slide by slide?" Critical and concrete.

1. Look at the revision first (render or read it) and list what you see
   that's off — with slide numbers. Apply the deck type's Review lens and
   check its Common failures. Keep it short.
2. Ask the user for their notes. Accept text, annotated screenshots
   (save to `revisions/rNNN/screenshots/`), or artifact comments.
3. Route each note (style / fix / structure / premise — see SKILL.md),
   play the routing back as a compact table, and let the user correct it.
   For style notes that sound general, ask the scope: this deck, this deck
   type, or this design system.
4. Ask whether to mark this revision, and whether any slides are keepers.
5. Apply the routes, then propose the next move: recompile + regenerate
   (style/fix only), revise outline (structure), or decompile (premise).
