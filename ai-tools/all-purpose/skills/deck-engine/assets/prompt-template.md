<!-- deck-engine:compiled from outline.md, style.md, keepers.md, feedback.md — edit the sources, or edit here and decompile -->
# Presentation: {{title}}

You are generating a presentation. Follow the brief, apply every style rule
to every slide, reproduce keeper slides as given, and build the slides in
the order listed. Do not add slides that aren't listed.

<!-- deck-engine:section brief -->
## Brief
- **Audience:** {{audience}}
- **Goal:** {{goal}}
- **The one thing:** {{one_thing}}
- **Length:** {{length}}
<!-- /deck-engine:section -->

<!-- deck-engine:section style -->
## Style rules
{{style.md rules, verbatim}}
<!-- /deck-engine:section -->

<!-- deck-engine:section keepers -->
## Keeper slides (reproduce as given, at their listed position)
{{keepers.md entries, or "None."}}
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
