<!-- deck-engine:compiled from the design system, deck type, outline.md, style.md, keepers.md, feedback.md — edit the sources, or edit here and decompile -->
# Presentation: {{title}}

You are generating a presentation. Follow the brief, apply every rule below
to every slide (where rules conflict, the later section wins: design, then
deck type, then this deck's style rules), reproduce keeper slides as given,
and build the slides in the order listed. Do not add slides that aren't listed.

<!-- deck-engine:section brief -->
## Brief
- **Audience:** {{audience}}
- **Goal:** {{goal}}
- **The one thing:** {{one_thing}}
- **Length:** {{length}}
<!-- /deck-engine:section -->

<!-- deck-engine:section design -->
## Design system: {{design name}}
{{tokens — names and values; for kind=artifact or pptx-template, also the reference}}
{{upstream.md usage guidance, then overlay.md, verbatim}}
<!-- /deck-engine:section -->

<!-- deck-engine:section type -->
## Deck type: {{type}}
{{the type's Titles, Length and density, Numbers and Default rules sections,
  seed then the user's _types override — not the Arc (the outline already
  follows it) and not the Review lens (that's for feedback)}}
<!-- /deck-engine:section -->

<!-- deck-engine:section style -->
## Style rules for this deck
{{style.md rules, verbatim; mark any that override a design or type rule}}
<!-- /deck-engine:section -->

<!-- deck-engine:section keepers -->
## Keeper slides (reproduce as given, at their listed position)
{{keepers.md entries, or "None." Layout references: reuse layout only}}
<!-- /deck-engine:section -->

<!-- deck-engine:section slides -->
## Slides
{{outline.md slide blocks}}
<!-- /deck-engine:section -->

<!-- deck-engine:section fixes -->
## Revision fixes (apply to this revision only)
{{feedback routed "fix", or "None."}}
<!-- /deck-engine:section -->

<!-- deck-engine:section output -->
## Output
{{generator-specific instructions from references/generators.md}}
<!-- /deck-engine:section -->
