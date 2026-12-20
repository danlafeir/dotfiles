# Modalities

Pick by where the visual will be seen and whether the viewer needs to explore it.

## Static 2D (docs, READMEs, PRs)
- **Mermaid** in a fenced block: flow, sequence, state, ER, simple architecture.
  Renders on GitHub and most doc tools; diff-friendly. Default for repos.
- **Hand-written SVG** when layout needs control Mermaid can't give. Keep it
  self-contained, with a viewBox and text as `<text>`, not outlines.

## Interactive HTML (browser, published artifact)
- One self-contained file. Load D3 (Sankey via `d3-sankey`, force-directed
  network graphs, treemaps) or a similar library from a CDN, or inline small
  logic.
- Add only interactions that answer a question: hover for detail, click to
  highlight neighbours, drag nodes in force layouts, filter/toggle groups.
- Separate data from rendering: a JSON block at the top so the user can edit
  the data and re-render.
- Before publishing as an artifact, read the artifacts `guide` (pages, design).

## 3D
- **Three.js scene in HTML** with orbit controls, simple lighting, labelled
  objects. Use when space, layers or depth carry meaning (physical layouts,
  layered architectures, data-centre/topology models). Don't use 3D for
  data that fits 2D; it hurts legibility.
- **Exported file** (glTF/STL) only when the user will open it in other
  software or print it.

## PowerPoint
- Build visuals as SVG/PNG or native shapes and hand the deck to the `pptx`
  skill. One idea per slide; the diagram is the slide, with a title stating
  the takeaway. For iterative decks use `deck-engine`.
