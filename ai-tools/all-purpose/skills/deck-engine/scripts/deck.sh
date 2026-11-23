#!/usr/bin/env bash
# Bookkeeping for the deck-engine skill: config, deck folders, phase,
# revision snapshots, stars, and HTML rendering. Content work is Claude's.
set -euo pipefail

CONFIG="${XDG_CONFIG_HOME:-$HOME/.config}/deck-engine/config"
SKILL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PHASES="brainstorm outline prompt generate feedback"

die() { echo "deck: $*" >&2; exit 1; }

root() {
  [ -f "$CONFIG" ] || die "no decks root configured; run: deck.sh config <dir>"
  local r; r="$(sed -n 's/^root=//p' "$CONFIG")"
  [ -n "$r" ] || die "config has no root= line: $CONFIG"
  echo "${r/#\~/$HOME}"
}

deck_dir() {
  [ -n "${1:-}" ] || die "missing deck slug"
  local d; d="$(root)/$1"
  [ -d "$d" ] || die "no deck '$1' under $(root)"
  echo "$d"
}

# key=value files: get_kv <file> <key>, set_kv <file> <key> <value>
get_kv() { sed -n "s/^$2=//p" "$1" 2>/dev/null | tail -n1; }
set_kv() {
  local f="$1" k="$2" v="$3" tmp
  touch "$f"; tmp="$(mktemp)"
  grep -v "^$k=" "$f" > "$tmp" || true
  printf '%s=%s\n' "$k" "$v" >> "$tmp"
  mv "$tmp" "$f"
}

latest_rev() { ls -1 "$1/revisions" 2>/dev/null | grep -E "^r[0-9]{3}$" | sort | tail -n1 || true; }

rev_dir() {
  local d="$1" rev="$2"
  [[ "$rev" =~ ^[0-9]+$ ]] && rev="$(printf 'r%03d' "$((10#$rev))")"
  [ -d "$d/revisions/$rev" ] || die "no revision '$rev'"
  echo "$d/revisions/$rev"
}

cmd_config() {
  if [ -z "${1:-}" ]; then
    [ -f "$CONFIG" ] && echo "root=$(root)" || echo "unconfigured"
    return
  fi
  local dir="${1/#\~/$HOME}"
  mkdir -p "$dir" "$(dirname "$CONFIG")"
  set_kv "$CONFIG" root "$(cd "$dir" && pwd)"
  echo "root=$(root)"
}

cmd_list() {
  local r d; r="$(root)"
  for d in "$r"/*/; do
    [ -f "$d/state" ] || continue
    printf '%-28s %-11s %s\n' "$(basename "$d")" "$(get_kv "$d/state" phase)" "$(latest_rev "$d")"
  done
}

cmd_new() {
  local slug="${1:-}" title="${2:-${1:-}}" d
  [[ "$slug" =~ ^[a-z0-9][a-z0-9-]*$ ]] || die "slug must be kebab-case: '$slug'"
  d="$(root)/$slug"
  [ -e "$d" ] && die "deck '$slug' already exists at $d"
  mkdir -p "$d/revisions"
  set_kv "$d/state" title "$title"
  set_kv "$d/state" phase brainstorm
  printf '# %s — brainstorm\n\n## Goal\n\n## Audience\n\n## The one thing\n\n## Constraints\n\n## Material\n\n## Ideas\n\n## Ruled out\n\n## Open questions\n' "$title" > "$d/brainstorm.md"
  printf '# %s — outline\n\n_Not yet drafted._\n' "$title" > "$d/outline.md"
  printf '# Style rules\n\nDurable rules learned from feedback. Each applies to every slide of every\nrevision. Note the revision a rule came from, e.g. `(from r002)`.\n\n' > "$d/style.md"
  printf '# Keeper slides\n\nSlides harvested from earlier revisions, reproduced verbatim.\n\n' > "$d/keepers.md"
  printf '# Feedback log\n\nOne section per revision; each note tagged style | fix | structure | premise.\n\n' > "$d/feedback.md"
  echo "$d"
}

cmd_status() {
  local d; d="$(deck_dir "${1:-}")"
  echo "deck:      $1  ($d)"
  echo "title:     $(get_kv "$d/state" title)"
  echo "phase:     $(get_kv "$d/state" phase)"
  echo "generator: $(get_kv "$d/state" generator)"
  local url; url="$(get_kv "$d/state" artifact_url)"; [ -n "$url" ] && echo "artifact:  $url"
  echo "files:"
  local f; for f in brainstorm.md outline.md style.md keepers.md prompt.md feedback.md; do
    [ -f "$d/$f" ] && printf '  %-14s %5s lines  %s\n' "$f" "$(wc -l < "$d/$f" | tr -d ' ')" "$(date -r "$d/$f" '+%Y-%m-%d %H:%M')"
  done
  echo "revisions:"; cmd_revs "$1" | sed 's/^/  /'
}

cmd_phase() {
  local d; d="$(deck_dir "${1:-}")"
  [[ " $PHASES " == *" ${2:-} "* ]] || die "phase must be one of: $PHASES"
  set_kv "$d/state" phase "$2"; echo "phase=$2"
}

cmd_set() {
  local d; d="$(deck_dir "${1:-}")"
  [ -n "${2:-}" ] && [ -n "${3:-}" ] || die "usage: set <slug> <key> <value>"
  [[ "$2" =~ ^[a-z_]+$ ]] || die "bad key '$2'"
  set_kv "$d/state" "$2" "$3"; echo "$2=$3"
}

cmd_snapshot() {
  local d last n rd f; d="$(deck_dir "${1:-}")"
  [ -f "$d/prompt.md" ] || die "no prompt.md yet — compile the prompt first"
  last="$(latest_rev "$d")"; n=$(( ${last:+10#${last#r}} + 1 ))
  rd="$d/revisions/$(printf 'r%03d' "$n")"
  mkdir -p "$rd/screenshots"
  for f in prompt.md outline.md style.md keepers.md; do [ -f "$d/$f" ] && cp "$d/$f" "$rd/"; done
  set_kv "$rd/meta" created "$(date '+%Y-%m-%d %H:%M')"
  set_kv "$rd/meta" generator "${2:-$(get_kv "$d/state" generator)}"
  echo "$rd"
}

cmd_revs() {
  local d r rd star; d="$(deck_dir "${1:-}")"
  for rd in "$d"/revisions/r[0-9][0-9][0-9]; do
    [ -d "$rd" ] || continue
    r="$(basename "$rd")"
    [ "$(get_kv "$rd/meta" starred)" = true ] && star="★" || star=" "
    printf '%s %s  %-16s %-8s %s\n' "$star" "$r" "$(get_kv "$rd/meta" created)" \
      "$(get_kv "$rd/meta" generator)" "$(get_kv "$rd/meta" label)"
  done
}

cmd_mark() {
  local d rd; d="$(deck_dir "${1:-}")"; rd="$(rev_dir "$d" "${2:-}")"
  set_kv "$rd/meta" starred true
  [ -n "${3:-}" ] && set_kv "$rd/meta" label "$3"
  echo "★ $(basename "$rd") ${3:-}"
}

cmd_unmark() {
  local d rd; d="$(deck_dir "${1:-}")"; rd="$(rev_dir "$d" "${2:-}")"
  set_kv "$rd/meta" starred false; echo "unmarked $(basename "$rd")"
}

cmd_render() {
  local d rd chrome; d="$(deck_dir "${1:-}")"; rd="$(rev_dir "$d" "${2:-$(latest_rev "$d")}")"
  [ -f "$rd/deck.html" ] || die "$(basename "$rd") has no deck.html to render"
  for chrome in "${CHROME:-}" \
    "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
    "/Applications/Chromium.app/Contents/MacOS/Chromium" \
    "$(command -v google-chrome || true)" "$(command -v chromium || true)"; do
    [ -n "$chrome" ] && [ -x "$chrome" ] && break; chrome=""
  done
  [ -n "$chrome" ] || die "no Chrome/Chromium found (set CHROME=/path/to/binary)"
  # ${to[@]+…} because bash 3.2 (macOS /bin/bash) treats an empty array as unbound under set -u
  local to=(); command -v timeout >/dev/null && to=(timeout 60)
  ${to[@]+"${to[@]}"} "$chrome" --headless --disable-gpu --no-pdf-header-footer \
    --print-to-pdf="$rd/render.pdf" "$rd/deck.html" 2>/dev/null \
    || die "render failed"
  echo "$rd/render.pdf"
}

usage() {
  cat <<EOF
usage: deck.sh <command> [args]
  config [dir]                  show / set the decks root
  list                          list decks
  new <slug> [title]            create a deck
  status <slug>                 show phase, files, revisions
  phase <slug> <phase>          set phase ($PHASES)
  set <slug> <key> <value>      set a state key (generator, artifact_url, ...)
  snapshot <slug> [generator]   freeze sources into the next revision
  revs <slug>                   list revisions (★ = starred)
  mark <slug> <rev> [label]     star a revision
  unmark <slug> <rev>           unstar a revision
  render <slug> [rev]           print deck.html to render.pdf
templates: $SKILL_DIR/assets
EOF
}

cmd="${1:-}"; shift || true
case "$cmd" in
  config|list|new|status|phase|set|snapshot|revs|mark|unmark|render) "cmd_$cmd" "$@" ;;
  ""|-h|--help|help) usage ;;
  *) usage; exit 1 ;;
esac
