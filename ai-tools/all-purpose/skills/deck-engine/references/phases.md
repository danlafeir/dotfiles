# Phase guides

Each phase has a framing: the questions you ask, the input you accept, and
what you write. Read the section for the phase you're entering.

## brainstorm

**Framing:** "What's the story, and who is it for?" Divergent — collect, don't judge.

Ask (a few at a time, not a questionnaire):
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

1. Propose an arc first in two or three lines (e.g. problem → stakes →
   approach → proof → ask). Get a nod before writing slides.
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

Compile `prompt.md` from `assets/prompt-template.md`. Keep the section
markers (`<!-- deck-engine:section … -->`) — decompiling depends on them.
Fill:
- **brief** from the outline's deck brief.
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
   that's off — with slide numbers. Keep it short.
2. Ask the user for their notes. Accept text, annotated screenshots
   (save to `revisions/rNNN/screenshots/`), or artifact comments.
3. Route each note (style / fix / structure / premise — see SKILL.md),
   play the routing back as a compact table, and let the user correct it.
4. Ask whether to mark this revision, and whether any slides are keepers.
5. Apply the routes, then propose the next move: recompile + regenerate
   (style/fix only), revise outline (structure), or decompile (premise).
