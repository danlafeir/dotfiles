#!/usr/bin/env bash
# Shared check for the push-review gate. Both enforcement layers —
# push-review-pretooluse.sh (a Claude Code PreToolUse hook, `check`) and
# ../git-hooks/pre-push (a real git hook, `check-push`) — only ask, and the
# pre-push-review skill asks `range`, `classify` and `pending`, so none of
# them can disagree about what counts as reviewed. Caller-agnostic contract:
# exit 0 = pass, exit 1 = block (for any reason, including internal errors —
# fails closed). A one-line human-readable reason is always printed to stdout.
#
# Usage:
#   push-review-gate.sh check <repo-root>
#   push-review-gate.sh check-push <repo-root> <remote>   (git pre-push lines on stdin)
#   push-review-gate.sh range <repo-root>
#   push-review-gate.sh classify <repo-root>
#   push-review-gate.sh pending <repo-root>
#   push-review-gate.sh ledger <repo-root>
#   push-review-gate.sh skip-list <repo-root>
#   push-review-gate.sh record <repo-root> clean <sha>... [--findings-file <path>]
#   push-review-gate.sh record <repo-root> blocked <sha> --items-file <path>
#
# Review is per commit (decisions/arch/2026-12-20-review-ledger-per-commit.md):
# a commit is reviewed once, identified by its SHA, and stays reviewed while
# it is in the push range. The review ledger is one versioned JSON file per
# repo holding a state per reviewed commit: `clean`, or `blocked` with the
# open items that block it.
#
# A commit is `light` when every path it changes is on the skip list, and
# light commits need no review. The skip list is a commit's `.reviewignore`,
# else the default list below; both are gitignore syntax, matched by git
# itself. A path skips review only if the lists at the push base and at
# HEAD both skip it. `skip-list` prints the list HEAD declares. `.reviewignore` itself is never skippable, so
# loosening the list is always reviewed. Unmatched paths are deployed.
#
# `range` prints the push range. `pending` prints one line per deployed
# commit in it that is not clean: `<sha> new` or `<sha> blocked`.
# `classify` prints `deployed` if anything is pending, else `light`.
# `check` passes when nothing in the push range is pending. `check-push`
# is what the git pre-push hook calls: it checks every commit each pushed
# ref sends, whichever branch is checked out. `record` is only ever meant to be
# run by the pre-push-review skill, for the commits that run reviewed.

set -euo pipefail
# Deliberately not -E (errtrace): with it set, this trap fires inside the
# subshell bash forks for command substitution even when the failing
# command's exit status is being handled normally (derive_range's
# `if mb=$(git merge-base ...)` expects merge-base to fail when there's no
# common ancestor) — errtrace propagates ERR into that subshell regardless
# of the outer if/&&/! exemptions, so it fires on routine, non-error
# failures too. Plain -e still fails closed on any real top-level error.
trap 'echo "push-review-gate.sh: internal error - failing closed"; exit 1' ERR

STATE_DIR="${CLAUDE_STATE_DIR:-$HOME/.claude/state}/pre-push-review"
LEDGER_VERSION=2

usage() {
  echo "Usage: $(basename "$0") check|range|classify|pending|ledger|skip-list <repo-root>" >&2
  echo "       $(basename "$0") check-push <repo-root> <remote>   (pre-push lines on stdin)" >&2
  echo "       $(basename "$0") record <repo-root> clean <sha>... [--findings-file <path>]" >&2
  echo "       $(basename "$0") record <repo-root> blocked <sha> --items-file <path>" >&2
  exit 1
}

[ $# -ge 2 ] || usage
MODE="$1"
REPO_ARG="$2"
shift 2

REPO_ROOT=$(git -C "$REPO_ARG" rev-parse --show-toplevel 2>/dev/null) || {
  echo "not a git repo: $REPO_ARG"
  exit 1
}

# Deliberately NOT the same fallback as pre-push-audit/document-changes
# Step 1 ("merge-base HEAD main"): that self-merges when the checked-out
# branch IS main with no upstream configured (this user's normal
# commit-directly-to-main workflow, or any freshly-initialized repo before
# its first push) and silently produces an always-empty diff — tolerable
# for an advisory audit, fatal for a gate that's supposed to block a push.
derive_range() {
  if git -C "$REPO_ROOT" rev-parse --abbrev-ref --symbolic-full-name '@{u}' >/dev/null 2>&1; then
    echo '@{u}..HEAD'
    return
  fi
  local mb ref
  for ref in refs/remotes/origin/main refs/remotes/origin/master; do
    if git -C "$REPO_ROOT" rev-parse --verify "$ref" >/dev/null 2>&1 \
      && mb=$(git -C "$REPO_ROOT" merge-base HEAD "$ref" 2>/dev/null); then
      echo "${mb}..HEAD"
      return
    fi
  done
  # No upstream and no remote-tracking branch to compare against at all
  # (e.g. a repo that has never been pushed): every commit reachable from
  # HEAD is about to become the first push.
  echo HEAD
}

range_commits() {
  git -C "$REPO_ROOT" rev-list --reverse "$1"
}

ledger_path() {
  local id
  id=$(printf '%s' "$REPO_ROOT" | shasum -a 256 | awk '{print $1}')
  echo "$STATE_DIR/$id.json"
}

# Prints the ledger, or an empty one when it is missing or another version:
# an old-format marker counts as no review recorded (fails closed).
read_ledger() {
  local file
  file=$(ledger_path)
  if [ -f "$file" ] && jq -e --argjson v "$LEDGER_VERSION" '.version == $v' "$file" >/dev/null 2>&1; then
    cat "$file"
  else
    jq -n --argjson v "$LEDGER_VERSION" --arg repo "$REPO_ROOT" '{version: $v, repo_root: $repo, commits: {}}'
  fi
}

# The default skip list, in gitignore syntax: used when the repo has no
# .reviewignore, and printed by `skip-list` as the starting point for one.
# Lockfiles and Dockerfiles count as build config. Dependency manifests
# (package.json, go.mod, requirements.txt, ...) and deploy/infra config are
# deliberately absent: they change what ships, so they stay deployed.
default_skip_list() {
  cat <<'EOF'
# Paths /pre-push-review skips. Gitignore syntax: later lines win, and a
# `!pattern` line brings a path back into review. Paths that match nothing
# here are reviewed. A change to this file is always reviewed. Folders are
# listed as folder/** so a later !folder/file line can bring one file back.

# Documentation
*.md
*.mdx
*.rst
*.adoc
/docs/**
/doc/**
/LICENSE*
/CHANGELOG*

# Tests
**/test/**
**/tests/**
**/__tests__/**
**/spec/**
**/testdata/**
**/fixtures/**
*_test.go
*_test.py
test_*.py
*.test.*
*.spec.*

# Build and CI config
/.github/**
/.gitlab-ci.yml
/.circleci/**
Makefile
/justfile
/.pre-commit-config.yaml
/.editorconfig
/.gitignore
/.gitattributes
Dockerfile
Dockerfile.*
*.dockerfile
/.dockerignore

# Lockfiles
package-lock.json
yarn.lock
pnpm-lock.yaml
go.sum
Cargo.lock
poetry.lock
uv.lock
Pipfile.lock
Gemfile.lock
composer.lock
EOF
}

# The skip list a commit declares: its .reviewignore, else the default.
# An empty rev (a push range with no base) means the default.
skip_list_at() {
  if [ -n "$1" ] && git -C "$REPO_ROOT" cat-file -e "$1:.reviewignore" 2>/dev/null; then
    git -C "$REPO_ROOT" show "$1:.reviewignore"
  else
    default_skip_list
  fi
}

# The commit the push range starts from, or empty when it has none.
range_base() {
  local range
  range=$(derive_range)
  case "$range" in
    *..*) echo "${range%%..*}" ;;
  esac
}

# Throwaway repos whose .gitignore is a skip list, so `git check-ignore`
# gives exact gitignore semantics (negation, anchors, directory patterns).
# They run with no global or system config, no excludes file and
# case-sensitive matching: otherwise the user's own ignore patterns would
# skip paths no list names, and macOS's core.ignoreCase would classify
# differently than Linux.
#
# A path is skipped only when the list at the push base AND the list at
# HEAD both skip it (decisions/arch/2026-12-20-loosened-skip-list-applies-
# after-push.md): tightening applies at once, but a loosening only once it
# has been pushed, so a commit that loosens the list can't exempt the
# unreviewed commits before it.
skip_git() { # skip_git <dir> <git args>...
  GIT_CONFIG_GLOBAL=/dev/null GIT_CONFIG_NOSYSTEM=1 \
    git -C "$1" -c core.excludesFile=/dev/null -c core.ignoreCase=false "${@:2}"
}
SKIP_BASE=$(mktemp -d)
SKIP_HEAD=$(mktemp -d)
cleanup() { rm -rf "$SKIP_BASE" "$SKIP_HEAD"; }
trap cleanup EXIT
skip_git "$SKIP_BASE" init -q --template=
skip_git "$SKIP_HEAD" init -q --template=
load_skip_lists() { # load_skip_lists <base rev or empty> <tip rev>
  skip_list_at "$1" > "$SKIP_BASE/.gitignore"
  skip_list_at "$2" > "$SKIP_HEAD/.gitignore"
}
load_skip_lists "$(range_base)" HEAD

commit_paths() {
  # --root lists a root commit's paths; -m --first-parent diffs a merge
  # against its first parent. --no-renames lists both sides of a move, so
  # renaming code into docs/ can't hide the deleted source path.
  git -C "$REPO_ROOT" diff-tree --no-commit-id --name-only --no-renames -r --root -m --first-parent "$1"
}

# Prints `light` or `deployed` for one commit. These helpers run inside
# $(...), where bash 3.2 drops set -e and the ERR trap doesn't fire, so every
# git failure is checked by exit status and fails closed: an unreadable
# commit is deployed, never light (an empty commit legitimately has no paths,
# so emptiness alone can't be the signal).
classify_commit() {
  local paths
  paths=$(commit_paths "$1") || { echo deployed; return; }
  if grep -qx '\.reviewignore' <<< "$paths"; then
    echo deployed
    return
  fi
  local all by_base by_head
  all=$(printf '%s\n' "$paths" | sed '/^$/d' | sort)
  by_base=$(printf '%s\n' "$all" | skip_git "$SKIP_BASE" check-ignore --no-index --stdin | sort || true)
  by_head=$(printf '%s\n' "$all" | skip_git "$SKIP_HEAD" check-ignore --no-index --stdin | sort || true)
  if [ "$all" = "$by_base" ] && [ "$all" = "$by_head" ]; then
    echo light
  else
    echo deployed
  fi
}

# One line per deployed, not-clean commit among the given SHAs (one per
# line): `<sha> new|blocked`. Uses the skip lists loaded last.
pending_among() {
  local ledger sha state
  ledger=$(read_ledger)
  while IFS= read -r sha; do
    [ -z "$sha" ] && continue
    [ "$(classify_commit "$sha")" = light ] && continue
    state=$(printf '%s' "$ledger" | jq -r --arg s "$sha" '.commits[$s].state // "new"')
    [ "$state" = clean ] && continue
    echo "$sha $state"
  done <<< "$1"
}

pending_commits() {
  local commits
  commits=$(range_commits "$(derive_range)") || return 1
  pending_among "$commits"
}

is_zero_sha() {
  case "$1" in
    *[!0]*) return 1 ;;
  esac
  return 0
}

# Reads git's pre-push lines (`<local ref> <local sha> <remote ref> <remote
# sha>`) and prints the pending commits each pushed ref would send. This,
# not the checked-out branch's range, is what a push actually publishes:
# `git push origin feat`, `--all` or `<sha>:main` send other commits.
pending_in_push() { # pending_in_push <remote>
  local lsha rsha commits base out=""
  # `|| [ -n "$lsha" ]` keeps a last line that has no trailing newline.
  while read -r _ lsha _ rsha || [ -n "$lsha" ]; do
    [ -z "$lsha" ] && continue
    is_zero_sha "$lsha" && continue        # deleting a remote ref sends nothing
    if is_zero_sha "$rsha"; then
      base=""
      commits=$(git -C "$REPO_ROOT" rev-list --reverse "$lsha" --not --remotes="$1") || return 1
    else
      base="$rsha"
      # Fails when the remote tip isn't known locally (fetch first): blocks.
      commits=$(git -C "$REPO_ROOT" rev-list --reverse "$rsha..$lsha") || return 1
    fi
    load_skip_lists "$base" "$lsha"
    out="$out$(pending_among "$commits")
"
  done
  printf '%s' "$out" | sed '/^$/d' | sort -u
}

case "$MODE" in
  range)
    derive_range
    ;;

  pending)
    pending_commits
    ;;

  classify)
    PENDING=$(pending_commits)
    if [ -n "$PENDING" ]; then echo deployed; else echo light; fi
    ;;

  ledger)
    read_ledger
    ;;

  skip-list)
    skip_list_at HEAD
    ;;

  check-push)
    [ $# -ge 1 ] || usage
    PENDING=$(pending_in_push "$1")
    if [ -z "$PENDING" ]; then
      echo "every deployed commit this push sends to $1 is reviewed and clean"
      exit 0
    fi
    NEW=$(grep -c ' new$' <<< "$PENDING" || true)
    BLOCKED=$(grep -c ' blocked$' <<< "$PENDING" || true)
    echo "this push sends $NEW unreviewed and $BLOCKED blocked commit(s) to $1 - check out each branch being pushed and run /pre-push-review"
    exit 1
    ;;

  check)
    PENDING=$(pending_commits)
    if [ -z "$PENDING" ]; then
      echo "every deployed commit in $(derive_range) is reviewed and clean"
      exit 0
    fi
    NEW=$(printf '%s\n' "$PENDING" | grep -c ' new$' || true)
    BLOCKED=$(printf '%s\n' "$PENDING" | grep -c ' blocked$' || true)
    echo "$NEW unreviewed and $BLOCKED blocked commit(s) in $(derive_range) - run /pre-push-review"
    exit 1
    ;;

  record)
    [ $# -ge 2 ] || usage
    STATE="$1"
    shift
    SHAS=()
    FINDINGS_FILE=""
    ITEMS_FILE=""
    while [ $# -gt 0 ]; do
      case "$1" in
        --findings-file) FINDINGS_FILE="$2"; shift 2 ;;
        --items-file) ITEMS_FILE="$2"; shift 2 ;;
        -*) usage ;;
        *) SHAS+=("$(git -C "$REPO_ROOT" rev-parse --verify "$1^{commit}")"); shift ;;
      esac
    done
    [ "${#SHAS[@]}" -ge 1 ] || usage
    case "$STATE" in
      clean) [ -z "$ITEMS_FILE" ] || usage ;;
      blocked) [ -n "$ITEMS_FILE" ] && [ -f "$ITEMS_FILE" ] && [ "${#SHAS[@]}" -eq 1 ] || usage ;;
      *) usage ;;
    esac

    IN_RANGE=$(range_commits "$(derive_range)")
    for sha in "${SHAS[@]}"; do
      grep -qx "$sha" <<< "$IN_RANGE" || { echo "$sha is not in the push range $(derive_range)"; exit 1; }
    done

    FINDINGS=null
    [ -n "$FINDINGS_FILE" ] && [ -f "$FINDINGS_FILE" ] && FINDINGS=$(jq -Rs . "$FINDINGS_FILE")
    ITEMS=null
    [ -n "$ITEMS_FILE" ] && ITEMS=$(jq -Rs . "$ITEMS_FILE")
    TIMESTAMP=$(date -u +%Y-%m-%dT%H:%M:%SZ)
    mkdir -p "$STATE_DIR"
    FILE=$(ledger_path)
    TMP=$(mktemp "$STATE_DIR/ledger.XXXXXX")

    # Entries outside the push range (pushed or discarded) are dropped on
    # every write, so the ledger stays bounded.
    read_ledger | jq \
      --arg state "$STATE" --arg ts "$TIMESTAMP" \
      --argjson findings "$FINDINGS" --argjson items "$ITEMS" \
      --arg shas "$(printf '%s\n' "${SHAS[@]}")" --arg range "$IN_RANGE" '
        ($range | split("\n") | map(select(. != ""))) as $keep
        | .commits |= with_entries(select(.key as $k | $keep | index($k)))
        | reduce ($shas | split("\n") | map(select(. != "")))[] as $s (.;
            if .commits[$s].state == $state and .commits[$s].open_items == $items
            then .
            else .commits[$s] = {state: $state, reviewed_at: $ts,
                                 acknowledged_findings: $findings, open_items: $items}
            end)
      ' > "$TMP"
    mv "$TMP" "$FILE"
    echo "recorded ${#SHAS[@]} commit(s) as $STATE for $REPO_ROOT"
    ;;

  *)
    usage
    ;;
esac
