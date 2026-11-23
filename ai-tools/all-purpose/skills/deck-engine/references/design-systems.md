# Design systems

A design system says what a deck can look like: colours, type, layouts,
chart style. The engine separates **what's available** (tokens and
layouts, from the system) from **how to use it** (opinions, in an overlay
you own), so you can adopt someone else's system — a company brand — and
still apply your own taste on top without editing theirs.

## Where they live

```
<decks root>/_design/<name>/
  source        kind=new|artifact|pptx-template|url|document  ref=<url or path>  fetched=<date>
  tokens.css    the token contract (below) — required; the HTML generator reads it
  upstream.md   what was extracted from the upstream source; rewritten on refresh
  overlay.md    your opinions on using it; never touched by a refresh
```

The skill ships a neutral `default` in `assets/design/default/`, used by any
deck with no `design` set. `deck.sh design new <name>` copies it as a
starting point. `deck.sh design list` shows what exists.

A deck picks one with `deck.sh set <slug> design <name>`. Several systems
can coexist — e.g. `personal` and `acme` for work decks.

## Token contract

Every system maps onto exactly these CSS custom properties; the HTML deck
template consumes nothing else, so any system works with any deck:

`--deck-bg --deck-fg --deck-muted --deck-surface --deck-accent`
`--deck-font-heading --deck-font-body --deck-font-mono`
`--deck-series-1 … --deck-series-6` (chart series, in order of use)
`--deck-good --deck-warn --deck-bad` (status)

When an upstream has more colours than this, pick the ones that fill these
roles and list the rest in `upstream.md`. When it has fewer, derive the
missing ones and say so in `upstream.md`, so the user can correct them.

## Creating a new system

1. Ask what it's for (personal, a team, a client) and the feel they want;
   ask for any reference they like (a deck, a site, a screenshot).
2. `deck.sh design new <name>`, then edit `tokens.css` and `overlay.md`
   together with the user. Render a sample deck (the HTML template with a
   title slide, a bullet slide, a chart slide and a status table) so they
   judge it on slides, not swatches.
3. If they'll use the Slides artifact generator, offer to also publish it as
   a claude.ai Design System artifact (`Artifact action:"quickstart"
   intent:"other"`, then create from the Design System type) so Slides decks
   can build on it natively. Record its URL as `ref` with `kind=artifact`
   while keeping `tokens.css` as the local mirror for HTML.

## Referencing an upstream system

The upstream stays the source of truth for tokens and layouts; the engine
keeps a local extraction plus your overlay.

| kind | ref | How to extract |
|---|---|---|
| `artifact` | claude.ai Design System artifact URL | `Artifact action:"read"`; map its tokens to the contract |
| `pptx-template` | path to a .potx/.pptx | Read it with the pptx skill: theme colours, fonts, slide layouts and their names |
| `url` | a brand site or online guidelines | fetch and read; note it's inferred, not official |
| `document` | path to a brand-guidelines PDF | read the PDF; quote its own usage rules into `upstream.md` |

`upstream.md` records: the palette with the upstream's own names, type
faces and scale, available layouts (for pptx templates, by layout name),
the upstream's own do/don't guidance quoted, and every derived or guessed
value marked as such. Set `fetched` to today.

**Refresh** (`"update acme from upstream"`): re-extract, rewrite
`upstream.md` and `tokens.css`, leave `overlay.md` alone, and tell the user
if any overlay rule now refers to something that no longer exists.

Company systems often aren't meant to leave the company: they live in the
decks root, never in the dotfiles repo.

## How a design reaches each generator

- **html** — inline the design's `tokens.css` `:root` block in place of the
  template's, and load any web fonts it names.
- **pptx** — with `kind=pptx-template`, build on that template file so its
  masters and layouts are used; otherwise apply the tokens as theme colours
  and fonts.
- **slides** — with `kind=artifact`, follow what the Slides type says about
  design systems and pass that one. Otherwise the prompt's design section
  carries the tokens and rules as text.
- **prompt** — the design section carries tokens and rules as text.

## Overlay vs other layers

See "Layers" in SKILL.md. In short: tokens come only from the design
system; usage rules stack upstream → overlay → deck type → deck `style.md`,
and the more specific layer wins a conflict.
