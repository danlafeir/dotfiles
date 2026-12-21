---
name: visualize
description: Turns an idea, system, dataset or flow into the right visual — picks the form (architecture diagram, Sankey, network graph, timeline, 3D model, slide) and the modality (static SVG/Mermaid, interactive HTML, 3D scene, PowerPoint), builds it, and records which patterns worked so later visuals start smarter. Use whenever the user wants to visualize, diagram, sketch, map, model or illustrate anything, even without naming a format — "show me how these services connect", "draw the data flow", "make this a Sankey", "network graph of these dependencies", "3D model of this", "put this in a slide", "what's the best way to show this?". Hands off to the dataviz skill for charts, the artifacts guide for published pages, and the pptx skill for decks.
---

# /visualize

Choose the form from the shape of the information, then the modality from where
the visual will live. Build it. Afterwards record what worked, so the next
visual starts from your accumulated taste instead of from scratch.

## Workflow

1. **Read `references/patterns.md` first.** It holds forms and preferences
   learned from past use. Apply matching entries; they outrank the defaults below.
2. **Identify the shape of the information** (see the table), not the format the
   user named. If they asked for a Sankey but the data has no flow, say so and
   offer the better form.
3. **Pick the modality** from `references/modalities.md`: where it will be seen
   (README, doc, slide, browser, 3D viewer) and whether it needs interaction.
   If the choice is unclear and changes the work materially, ask once.
4. **Build it**, delegating:
   - charts and quantitative graphics → the `dataviz` skill
   - published interactive pages → `guide` (pages, design, diagrams topics) in the
     artifacts server, then publish
   - decks → the `pptx` skill (or `deck-engine` when the deck is iterative)
   - static diagrams, network graphs, Sankey, 3D → follow `references/modalities.md`
5. **Check it**: render or open it and look. Labels legible, nothing overlapping,
   every node/edge traceable to the source information. If a renderer such as
   `mmdc` is missing, screenshot with headless Chrome instead (HTML and SVG open
   directly; for Mermaid, wrap the source in a small page that loads Mermaid from
   a CDN). If nothing can render it, say so plainly in your reply rather than
   implying it was checked, and list what a syntax check alone can't confirm.
6. **Capture the pattern** (below).

## Shape → form

| Information shape | Default form |
|---|---|
| Components and how they connect | Architecture/box-and-arrow diagram |
| Quantity moving between stages | Sankey |
| Many-to-many relationships, dependencies | Network graph |
| Sequence of calls between actors | Sequence diagram |
| Hierarchy, ownership | Tree / treemap |
| State changes | State diagram |
| Change over time | Timeline or line chart (dataviz) |
| Physical or spatial structure | 3D model |
| A story for an audience | Slides |

## Capture the pattern

After delivering, append one entry to `references/patterns.md` when the work
taught something reusable: a form that fit a kind of information well, a layout
or colour rule the user asked for, a correction they made, a modality they
preferred. Use the entry format in that file. Skip it for one-off facts about
the specific subject; a pattern must transfer to a different future request.
Corrections from the user are the strongest signal, so record them even when
small. If an existing entry is contradicted, edit it rather than adding a
duplicate. Tell the user in one line what you recorded.

## Principles

- Show the minimum that carries the point; cut nodes that don't serve it.
- Encode meaning with position, size and colour consistently within one visual,
  and add a legend only when the encoding isn't obvious.
- Prefer a form the user can edit later (Mermaid, SVG, data-driven HTML) over a
  picture, unless they only need an image.
