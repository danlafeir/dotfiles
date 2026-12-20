#!/usr/bin/env bash
# Tests for bootstrap.sh and link-local.sh. Everything runs against a
# throwaway $HOME; no packages are installed. Usage: tests/run.sh
set -uo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
FAILED=0

pass() { echo "ok   $1"; }
fail() { echo "FAIL $1"; FAILED=1; }
check() { # check DESC COMMAND...
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then pass "$desc"; else fail "$desc"; fi
}
expect_fail() { # expect_fail DESC COMMAND...
  local desc="$1"; shift
  if "$@" >/dev/null 2>&1; then fail "$desc"; else pass "$desc"; fi
}
sandbox() { env -u XDG_CONFIG_HOME -u XDG_DATA_HOME -u DOTFILES_DIR HOME="$1" "${@:2}"; }

# --- link-local.sh -----------------------------------------------------
ROOT="$TMP/root"; H="$TMP/home1"; mkdir -p "$ROOT/sub" "$H"
echo 'base=1' > "$ROOT/x.conf";            echo 'local=2' > "$ROOT/x.local.conf"
echo '{"k":{"a":1,"b":1}}' > "$ROOT/y.json"; echo '{"k":{"b":2}}' > "$ROOT/y.local.json"
echo 'source ~/.rc.local' > "$ROOT/.rc";    echo 'x' > "$ROOT/.rc.local"
echo solo > "$ROOT/sub/z.local"
echo keep > "$ROOT/w.local";               echo mine > "$H/w.local"
run_ll() { sandbox "$H" env LINK_LOCAL_ROOT="$ROOT" "$REPO/link-local.sh"; }
run_ll >/dev/null 2>&1

check "text base+local are concatenated, local last" \
  bash -c "[ \"\$(cat $H/x.conf)\" = \"\$(printf 'base=1\n\nlocal=2')\" ]"
check "json is deep-merged with local winning" \
  bash -c "[ \"\$(jq -c .k.b $H/y.json)\" = 2 ] && [ \"\$(jq -c .k.a $H/y.json)\" = 1 ]"
check "base that sources its local file is linked, not merged" \
  bash -c "[ \"\$(readlink $H/.rc.local)\" = $ROOT/.rc.local ] && [ ! -e $H/.rc ]"
check "standalone .local is linked at its relative path" \
  bash -c "[ \"\$(readlink $H/sub/z.local)\" = $ROOT/sub/z.local ]"
check "existing real file is not overwritten" \
  bash -c "[ \"\$(cat $H/w.local)\" = mine ] && [ ! -L $H/w.local ]"
check "second run succeeds and output is unchanged" \
  bash -c "before=\$(cat $H/x.conf); LINK_LOCAL_ROOT=$ROOT HOME=$H $REPO/link-local.sh >/dev/null 2>&1 && [ \"\$before\" = \"\$(cat $H/x.conf)\" ]"
rm -rf "$ROOT/.generated"

# --- bootstrap.sh ------------------------------------------------------
H2="$TMP/home2"; mkdir -p "$H2"
sandbox "$H2" "$REPO/bootstrap.sh" --dry-run --skip-packages --profile base,manager >/dev/null 2>&1
check "dry-run writes nothing to \$HOME" bash -c "[ -z \"\$(ls -A $H2)\" ]"

sandbox "$H2" "$REPO/bootstrap.sh" --skip-packages --profile base,manager >/dev/null 2>&1
check "bootstrap links the shell config" test -L "$H2/.zshrc"
check "bootstrap links agents from active tiers" test -L "$H2/.claude/agents/security-review-agent.md"
check "bootstrap links hooks under their settings.json names" test -L "$H2/.claude/hooks/secret-store-guard.sh"
check "bootstrap merges PreToolUse hooks into settings.json" \
  bash -c "jq -e '.hooks.PreToolUse | length > 0' $H2/.claude/settings.json"
check "bootstrap saves the active profiles" \
  bash -c "[ \"\$(paste -sd, $H2/.config/dotfiles/profiles)\" = base,manager ]"
check "gpg-agent.conf is a real file, not a link into the repo" \
  bash -c "[ -f $H2/.gnupg/gpg-agent.conf ] && [ ! -L $H2/.gnupg/gpg-agent.conf ]"
check "doctor passes after bootstrap" sandbox "$H2" "$REPO/bootstrap.sh" doctor
rm "$H2/.zshrc"
expect_fail "doctor fails when a link is missing" sandbox "$H2" "$REPO/bootstrap.sh" doctor
check "re-running bootstrap repairs the link" \
  bash -c "HOME=$H2 $REPO/bootstrap.sh --skip-packages >/dev/null 2>&1 && HOME=$H2 $REPO/bootstrap.sh doctor >/dev/null 2>&1"
expect_fail "unknown profile is rejected" sandbox "$H2" "$REPO/bootstrap.sh" --dry-run --profile nope
expect_fail "unknown flag is rejected" sandbox "$H2" "$REPO/bootstrap.sh" --bogus

# --- push-review-gate.sh -----------------------------------------------
GATE="$REPO/ai-tools/developer/hooks/push-review-gate.sh"
G="$TMP/gate"; mkdir -p "$G"
git init -q --bare "$G/remote.git"
git init -q -b main "$G/w"
gitw() { git -C "$G/w" -c user.name=t -c user.email=t@t -c commit.gpgsign=false "$@"; }
commit() { # commit FILE [CONTENT]
  mkdir -p "$G/w/$(dirname "$1")"; echo "${2:-$RANDOM}" > "$G/w/$1"
  gitw add -A >/dev/null; gitw commit -qm "change $1"; gitw rev-parse HEAD
}
gate() { CLAUDE_STATE_DIR="$G/state" "$GATE" "$1" "$G/w" "${@:2}"; }
commit README.md >/dev/null
gitw remote add origin "$G/remote.git"; gitw push -q -u origin main 2>/dev/null

check "without .reviewignore, skip-list prints the default list" \
  bash -c "CLAUDE_STATE_DIR=$G/state $GATE skip-list $G/w | grep -qx '\*.md'"
C1=$(commit src/app.sh)
expect_fail "gate blocks an unreviewed deployed commit" gate check
check "pending lists it as new" bash -c "[ \"\$(CLAUDE_STATE_DIR=$G/state $GATE pending $G/w)\" = '$C1 new' ]"
gate record clean "$C1" >/dev/null
check "gate passes once the commit is recorded clean" gate check
commit docs/notes.md >/dev/null
check "a later docs-only commit needs no review" gate check
C2=$(commit src/lib.sh)
check "only the new deployed commit is pending" \
  bash -c "[ \"\$(CLAUDE_STATE_DIR=$G/state $GATE pending $G/w)\" = '$C2 new' ]"
echo "finding: unquoted var" > "$G/items"
gate record blocked "$C2" --items-file "$G/items" >/dev/null
expect_fail "gate blocks a commit recorded blocked" gate check
check "pending marks it blocked" \
  bash -c "[ \"\$(CLAUDE_STATE_DIR=$G/state $GATE pending $G/w)\" = '$C2 blocked' ]"
gate record clean "$C2" >/dev/null
check "resolving it as clean passes the gate" gate check
before=$(gate ledger); gate record clean "$C2" >/dev/null
check "recording the same state twice changes nothing" bash -c "[ '$before' = '$(gate ledger)' ]"
gitw commit -q --amend -m "reworded"
expect_fail "a rewritten commit (new SHA) needs review again" gate check
gate record clean "$(gitw rev-parse HEAD)" >/dev/null
check "recording drops commits no longer in the push range" \
  bash -c "! CLAUDE_STATE_DIR=$G/state $GATE ledger $G/w | jq -e --arg s $C2 '.commits | has(\$s)' >/dev/null"
printf '*.md\n!ai-tools/**\n' > "$G/w/.reviewignore"
gitw add .reviewignore; gitw commit -qm "add reviewignore"
check "a commit changing .reviewignore is always deployed" \
  bash -c "CLAUDE_STATE_DIR=$G/state $GATE pending $G/w | grep -q \"\$(git -C $G/w rev-parse HEAD) new\""
gate record clean "$(gitw rev-parse HEAD)" >/dev/null
C3=$(commit ai-tools/x/SKILL.md)
check ".reviewignore negation brings a path back into review" \
  bash -c "[ \"\$(CLAUDE_STATE_DIR=$G/state $GATE pending $G/w)\" = '$C3 new' ]"
gate record clean "$C3" >/dev/null
commit notes.md >/dev/null
check ".reviewignore replaces the built-in list but still skips what it names" gate check
mkdir -p "$G/home/.config/git"; echo 'build/' > "$G/home/.config/git/ignore"
C4=$(commit build/x.sh)
check "the user's global git ignore doesn't skip a path" \
  bash -c "HOME=$G/home CLAUDE_STATE_DIR=$G/state $GATE pending $G/w | grep -q '$C4 new'"
gate record clean "$C4" >/dev/null
C5=$(commit GUIDE.MD)
check "matching is case-sensitive on every OS" \
  bash -c "CLAUDE_STATE_DIR=$G/state $GATE pending $G/w | grep -q '$C5 new'"
gate record clean "$C5" >/dev/null
git init -q "$G/empty"
{ CLAUDE_STATE_DIR="$G/state" "$GATE" skip-list "$G/empty"; echo '!docs/site.md'; } > "$G/default-plus"
cp "$G/default-plus" "$G/w/.reviewignore"; gitw add .reviewignore; gitw commit -qm "default list plus a re-include"
gate record clean "$(gitw rev-parse HEAD)" >/dev/null
C6=$(commit docs/site.md)
check "a ! line re-includes a file under a skipped folder" \
  bash -c "CLAUDE_STATE_DIR=$G/state $GATE pending $G/w | grep -q '$C6 new'"
gate record clean "$C6" >/dev/null
commit docs/other.md >/dev/null
commit tests/unit/a.sh >/dev/null
commit pkg/tests/b.sh >/dev/null
check "folders in the default list skip their contents at any depth" gate check
echo '{"diff_hash":"x","passed":true,"walked_commits":[]}' > "$(ls "$G"/state/pre-push-review/*.json)"
expect_fail "an old-format marker counts as no review" gate check
expect_fail "recording a commit outside the push range is refused" gate record clean "$(gitw rev-parse origin/main)"

gitw push -q origin main 2>/dev/null
printf '*.md\n' > "$G/w/.reviewignore"; gitw add .reviewignore; gitw commit -qm "md only"
gitw push -q origin main 2>/dev/null
C7=$(commit tests/foo.sh)
check "a pushed .reviewignore is the whole list (tests/ no longer skipped)" \
  bash -c "CLAUDE_STATE_DIR=$G/state $GATE pending $G/w | grep -q '$C7 new'"
echo '*' > "$G/w/.reviewignore"; gitw add .reviewignore; gitw commit -qm "skip everything"
check "loosening .reviewignore doesn't exempt the commits before it" \
  bash -c "CLAUDE_STATE_DIR=$G/state $GATE pending $G/w | grep -q '$C7 new'"

for s in $(gate pending | awk '{print $1}'); do gate record clean "$s" >/dev/null; done
check "with everything recorded clean the gate passes" gate check
C8=$(commit src/unreadable.sh)
TREE=$(gitw rev-parse "$C8^{tree}")
mv "$G/w/.git/objects/${TREE:0:2}/${TREE:2}" "$G/tree.bak"
expect_fail "a commit git can't read is not treated as light" gate check
check "pending still lists the unreadable commit" \
  bash -c "CLAUDE_STATE_DIR=$G/state $GATE pending $G/w 2>/dev/null | grep -q '$C8 new'"
mv "$G/tree.bak" "$G/w/.git/objects/${TREE:0:2}/${TREE:2}"

for s in $(gate pending | awk '{print $1}'); do gate record clean "$s" >/dev/null; done
Z=0000000000000000000000000000000000000000
pushline() { echo "refs/heads/$1 $2 refs/heads/$1 $3"; }
gitw checkout -q -b feat
C9=$(commit src/feat.sh)
gitw checkout -q main
check "on a clean main, check alone misses the other branch" gate check
expect_fail "check-push blocks pushing a branch with an unreviewed commit" \
  bash -c "echo '$(pushline feat "$C9" $Z)' | CLAUDE_STATE_DIR=$G/state $GATE check-push $G/w origin"
check "check-push passes the clean branch being pushed" \
  bash -c "echo '$(pushline main "$(gitw rev-parse HEAD)" "$(gitw rev-parse origin/main)")' | CLAUDE_STATE_DIR=$G/state $GATE check-push $G/w origin"
expect_fail "check-push reads a last line with no trailing newline" \
  bash -c "printf '%s' '$(pushline feat "$C9" $Z)' | CLAUDE_STATE_DIR=$G/state $GATE check-push $G/w origin"
check "check-push passes deleting a remote ref" \
  bash -c "echo 'refs/heads/feat $Z refs/heads/feat $C9' | CLAUDE_STATE_DIR=$G/state $GATE check-push $G/w origin"
expect_fail "check-push blocks <sha>:main sending an unreviewed commit" \
  bash -c "echo 'refs/heads/feat $C9 refs/heads/main $(gitw rev-parse origin/main)' | CLAUDE_STATE_DIR=$G/state $GATE check-push $G/w origin"

mkdir -p "$G/hh/.claude/hooks"; ln -s "$GATE" "$G/hh/.claude/hooks/push-review-gate.sh"
ln -s "$REPO/ai-tools/developer/git-hooks/pre-push" "$G/w/.git/hooks/pre-push"
gitw config push-review.enabled true
hpush() { HOME="$G/hh" CLAUDE_STATE_DIR="$G/state" gitw push -q origin "$@"; }
expect_fail "the real pre-push hook blocks git push origin feat" hpush feat
check "the real pre-push hook lets the reviewed main through" hpush main

if [ "$FAILED" -eq 0 ]; then
  echo "All tests passed"
else
  echo "Some tests failed"
  exit 1
fi
