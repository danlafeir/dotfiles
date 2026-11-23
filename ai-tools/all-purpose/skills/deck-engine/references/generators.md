# Generators

Each section gives the text for the compiled prompt's `output` section, how
to produce the revision, what to store in `revisions/rNNN/`, and how to look
at it for feedback.

## html — portable self-contained HTML

**Output section text:**
> Produce one self-contained HTML file. Start from the provided template's
> structure: each slide is a `<section class="slide">` at a fixed 1280×720
> canvas, with speaker notes in `<aside class="notes">` inside it. Inline
> all CSS; no external scripts; images as inline SVG or data URIs. Keep each
> slide's layout simple — a title, one body region, and at most one visual —
> using normal-flow text, not absolute-positioned fragments, so it can be
> rebuilt slide-for-slide in PowerPoint or Keynote.

**Produce:** copy `assets/deck-template.html` to `revisions/rNNN/deck.html`,
replace its `deck-engine:tokens` `:root` block with the deck design's
`tokens.css` (for web fonts, a Google Fonts `<link>`, or an embedded data-URI `@font-face` if the deck must render offline),
and fill the slides. Style through the `--deck-*` tokens and the template's
classes (`callout`, `em`, tables, `status-good|warn|bad`), never literal
colours, so a design change is a token swap. Keep the template's print CSS: it prints one slide per
page, which is how the PDF render and PowerPoint import work. Keep the
`data-slide` numbers in sync with the outline so feedback can cite them.

**View:** `deck.sh render <slug> rNNN` writes `render.pdf` (headless Chrome);
Read the PDF pages to see the slides. Tell the user to `open` `deck.html` in
a browser (press P to present, arrow keys to move) or the PDF.

**Port to PowerPoint:** the user can import `render.pdf` (one image per
slide), or ask to convert `deck.html` with the pptx skill — the simple
section/title/body structure maps onto slide layouts one-to-one.

## slides — claude.ai Slides artifact

Only when the Artifact tool is available. If it isn't, say so and offer
`html` or `pptx`.

**Output section text:**
> Build the deck in the Slides artifact type, one slide per outline entry, with
> speaker notes from each slide's Notes.

**Produce:**
- Design: if the deck's design has `kind=artifact`, its `ref` is a claude.ai
  Design System artifact — use it where the quickstart / Slides type
  instructions let you choose a design system. Otherwise the prompt's
  design section carries the tokens and rules as text; don't assume the
  Slides type can read a local `tokens.css`.
- First revision: `Artifact action:"quickstart" intent:"slides"`, then follow
  what it returns (create from the Slides `type_url`, fill per the type's
  instructions). Pass `label: "rNNN"` on the publish that completes the
  revision.
- Later revisions: update the same artifact by its URL (read it first, per
  the Artifact tool's rules), again with `label: "rNNN"`. The artifact keeps
  its own version history; the label is the cross-reference.
- Write the URL (and the label) to `revisions/rNNN/url.txt`. Store the artifact
  URL in state: `deck.sh set <slug> artifact_url <url>`.
- Also copy the deck's own content into `revisions/rNNN/slides/` — the data
  files you published, or a read-back of the type's store. The artifact only
  holds its latest version in a form you can easily build on, so this copy is
  what makes the revision restorable and its slides harvestable later.

**View:** `Artifact action:"read"` for content. For visual feedback, invite
the user to comment on slides in the artifact — use `ArtifactComments` to
read those threads — or to export a PDF and share it.

## pptx — PowerPoint file

**Output section text:**
> Produce a .pptx with one slide per outline entry, speaker notes from each
> slide's Notes, and the style rules applied through the slide master where
> possible.

**Produce:** load the `anthropic-skills:pptx` skill and follow it, writing to
`revisions/rNNN/deck.pptx`. Give it `prompt.md` as the content spec. If the
deck's design has `kind=pptx-template`, build on that template (its `ref`)
so its masters and named layouts are used; otherwise apply the design's
tokens as the theme colours and fonts.

**View:** use the pptx skill's own rendering/thumbnail approach, saving
images into `revisions/rNNN/screenshots/`.

## prompt — prompt only

**Output section text:** leave the section as a short note naming the
target the user plans to use (e.g. "Generate a 16:9 deck in Claude").

**Produce:** the snapshot of `prompt.md` *is* the revision. Show the user the
path, or print it for copying.

**View:** ask the user to bring back screenshots or an exported PDF; save
them to `revisions/rNNN/screenshots/` (or `render.pdf`) and Read them.
