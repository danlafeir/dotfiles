---
name: pre-push-review
description: Required before pushing changes to deployed code (docs-, test-, and build-config-only pushes skip it). Runs the required security, documentation, correctness and architecture review agents — plus optional performance and database-integrity agents on request — over local commits before a push. The architecture agent settles the design forks that the user's input and the repo's accepted decision records already answer. It puts the rest in front of the user one at a time, with the hunks and the options, and flags code that breaks a recorded decision. Every decision is written as a dated record under decisions/{domain,arch,code}/ and enforced from then on. Every commit is listed in one overview, and the user is asked to approve only when a commit raises doubt (it looks like a mistake, or the code doesn't clearly follow a decision the user made); security-sensitive and irreversible commits are labelled in the overview but don't prompt. Review is per commit: each commit is reviewed once and recorded as clean, or as blocked with its open items, so a re-run reviews only new commits and re-checks the blocked ones' items. The push-review gate (a Claude Code PreToolUse hook and a global git pre-push hook) lets `git push` run once every deployed commit is clean; which paths skip review is the repo's gitignore-style `.reviewignore`, set up on the first run. Report-only for code — it never edits source or folds anything into a commit; its only writes are docs/nfrs.md and .reviewignore on first run and the decision records under decisions/, each committed on its own. Use when the user asks to "review before I push", "run the push gate", "check my changes before pushing", "walk me through my commits", or runs `/pre-push-review` — not for dependency CVEs or lint findings (that's `pre-push-audit`) and not for reuse/simplification cleanups (that's the built-in `/code-review`).
---

# /pre-push-review

Required when a push changes deployed code; skipped for pushes that only
touch documentation, tests, or build/CI config. For a push that needs it,
runs four required read-only review agents — security, documentation,
correctness, and architecture — over the commits about to be pushed
(performance and database-integrity agents are optional extras).

Defects come back as findings to fix or accept. The architecture agent
instead finds **design decisions**: how the domain is modeled, where a
boundary or interface sits, the shape of stored data, a structural
pattern, or a trade-off accepted quietly. It settles the ones your input
and the repo's accepted records already answer and puts only the rest to
you. Every decision becomes a dated record under
`decisions/{domain,arch,code}/` (format in
`~/.claude/skills/design/records.md`), which later reviews enforce. Most
decisions should already have been made with `/design` before the code
was written; this step catches the ones that weren't.

Every commit is then listed in one overview, but you're asked to approve
only when something raises doubt: a commit that looks like a mistake, or
code that doesn't clearly follow a decision you made. Security-sensitive
and irreversible commits are labelled in the overview but don't stop for
an answer. Otherwise the agents' review and your design answers stand, and
the commits are recorded clean without asking.

**Each commit is reviewed once.** The gate keeps a review ledger per repo:
every commit a run reviews is recorded by SHA as `clean`, or as `blocked`
with the open items that block it (a finding to fix, a flagged commit, a
decision the code doesn't follow yet). A later run reviews only *pending*
commits: deployed commits that are new, plus blocked ones, whose stored
items are re-checked rather than reviewed from scratch. Commits that only
touch paths on the repo's skip list (`.reviewignore`) are *light* and need
no review, so the docs and records this skill commits never reopen a
review. A rewritten commit (amend, rebase, reorder) has a new SHA and is
new. The vocabulary is in `decisions/domain/model.md` of the dotfiles repo.

This skill never changes code. Its writes are the first-run NFR file and
`.reviewignore` (Step 2), a one-time migration of an old
`docs/decisions.md` (Step 2) and design decision records (Step 5), each
committed on its own. If a finding, a decision or a flagged commit needs a
code change, you make that change and re-run this skill afterward: it
reviews only the fix commits and re-checks the blocked commits' items.

## Step 0 — sanity check

Confirm you're in a git repo (`git rev-parse --is-inside-work-tree`). If
not, tell the user this skill needs a git repo and stop. No dirty-worktree
check is needed — this skill never touches the working tree.

## Step 1 — find the commits to review

The gate script owns "what's about to be pushed" and "what's already
reviewed", so the review and the gate can't disagree. Call it at its
deployed location (`bootstrap.sh` symlinks it; this skill runs inside
whatever project repo you're reviewing, where the source-tree path
`ai-tools/developer/hooks/...` won't exist):

```
~/.claude/hooks/push-review-gate.sh pending <repo-root>
```

It prints one line per pending commit, oldest first: `<sha> new` (never
reviewed) or `<sha> blocked` (reviewed, with open items). These are this
run's **targets**. Also count the commits in
`~/.claude/hooks/push-review-gate.sh range <repo-root>` that aren't
targets: they're light or already clean, and are context only.

- If `$ARGUMENTS` names a commit SHA, a range (`abc123..def456`) or `HEAD`,
  the user asked for that review explicitly: every commit in it is a
  target (as `new`), light ones and already-clean ones included. Don't
  classify them: only the gate decides light or deployed, and a named range
  is reviewed in full. Only commits in the push
  range can be recorded; say so if the named range reaches outside it.
- If there are no targets, tell the user every deployed commit in the push
  is already reviewed and clean (or the push is light), so the gate will
  pass it, and stop.

**Don't** derive the range yourself with `git merge-base HEAD main` the way
`pre-push-audit`/`document-changes` do: on `main` with no upstream (this
user's normal commit-directly-to-main workflow before a remote exists) it
self-merge-bases into an empty range.

For each `blocked` target, read its stored open items:
`~/.claude/hooks/push-review-gate.sh ledger <repo-root> | jq -r '.commits["<sha>"].open_items'`.

## Step 2 — decide whether review applies, and which agents to run

First ask the gate whether this push needs a review at all. It owns the
definition, and `check` uses the same answer, so the skill and the gate can't
disagree:

```
~/.claude/hooks/push-review-gate.sh classify <repo-root>
```

- **`light`**: nothing is pending. Every commit is either light (only
  paths on the skip list) or already clean. Tell the user no review is
  required and the gate will pass this push on its own. Do not run agents,
  walk the commits or record anything; stop here. (If the user explicitly
  asked for a review anyway, continue as for `deployed` with the commits
  they named.)
- **`deployed`**: at least one commit is pending. Continue: this review is
  required.

**First run — declare the repo's non-functional requirements.** Only reached
for a `deployed` push, so a documentation-only (or test/build-only) push never
triggers it and the config never turns a light push into a reviewed one. If
`docs/nfrs.md` exists, or `git config --get push-review.nfrs` is `false`
(the user opted this repo out), skip this block. Otherwise this is the repo's
first review: work out which NFRs matter, and save them so every later review
checks against them.

1. **Inspect the repo.** Read the manifests and layout (`package.json`,
   `pyproject.toml`, `go.mod`, `Dockerfile`, `*.tf`, framework configs), the
   README, CI and deploy config, and `git log --oneline -20`. Decide what it
   is (often several): public website, HTTP API, internal service, data
   pipeline or migrations, CLI or library, infrastructure-as-code, app,
   tooling. Note concrete facts to cite: where URLs are defined, where logs
   and metrics go, where secrets are read, what runs on a schedule, how it is
   deployed.
2. **Propose candidates** from this menu, only those the evidence supports
   (roughly eight at most), each with a one-line reason citing the file that
   told you:

   | NFR | Applies when | Typical risk in a diff |
   |---|---|---|
   | Availability and rollback | anything deployed | change that cannot be rolled back, a deploy-order dependency, a new single point of failure |
   | URL and API stability | public site or API | a route renamed or removed without a redirect, a response field removed, a changed status code |
   | SEO | public website | lost title/description, canonical or sitemap changes, noindex, links to moved pages |
   | Security and privacy | auth, user data, secrets, third-party calls | new PII stored or logged, a widened permission, a new outbound domain, a token in a URL |
   | Performance | request paths, queries, bundles | an unbounded query, a heavier page or bundle, a new blocking call on a hot path |
   | Reliability of dependencies | external calls, queues, webhooks | no timeout, unbounded retry, a non-idempotent handler |
   | Data integrity | schemas, migrations, pipelines | a destructive migration, no backfill, a lossy transform |
   | Observability | services, jobs | a new failure path with no log or metric, an alert that will now fire or go silent |
   | Accessibility | UI | missing labels or alt text, keyboard traps, contrast |
   | Compatibility | libraries, CLIs, browsers, OSes | a breaking public interface, a dropped platform or version |
   | Cost | cloud resources, paid APIs | a new always-on resource, an uncapped call to a metered API |
   | Maintainability | any | undocumented operational steps, a new manual runbook step |

3. **Confirm.** AskUserQuestion (multiSelect, up to 4 options per question,
   several questions in one call): "Which of these NFRs should every push to
   this repo be checked against?" Selected = on the list. Include an option
   in the first question, "None — don't ask again for this repo", which runs
   `git config push-review.nfrs false` and skips the rest of this block. Then
   ask once whether any repo-specific requirement is missing and whether any
   has a concrete target ("p95 under 300ms", "no URL change without a 301").
   A target the user gives goes in verbatim; never invent one.
4. **Write `docs/nfrs.md`** (create `docs/` if needed), one `##` section per
   NFR in exactly this shape:

   ```markdown
   # Non-functional requirements

   Checked by `/pre-push-review` (via `nfr-review-agent`) on every push that
   changes deployed code. Edit this file to revise the list.

   ## URL stability

   - **Why it matters here:** <one line, repo-specific>
   - **Target:** <the user's number or rule, or "none declared">
   - **How to check a diff:** <real paths, commands or signals from this repo>
   - **Out of scope:** <what the reviewer should not flag>
   ```

   No generic advice: "How to check" must name things that exist in this repo.
5. **Commit it alone** per the global commit conventions (subject like
   "Declare non-functional requirements for pre-push review", body with the
   value, the docs change and the non-functional impact, `Tested: not run`).
   It is light, so it doesn't become a target, but `nfr-review-agent` runs
   against the file this run just wrote. Do not push.

**First run — declare which paths skip review.** Also only reached for a
`deployed` push. If the repo has a committed `.reviewignore`, or
`git config --get push-review.reviewignore` is `false` (the user opted out
and keeps the gate's default list), skip this block. Otherwise:

1. **Start from the default list:**
   `~/.claude/hooks/push-review-gate.sh skip-list <repo-root>` prints it
   (gitignore syntax: docs, tests, build/CI config, lockfiles).
2. **Inspect the repo** for paths where the default is wrong here, citing
   the file that told you:
   - **Docs that are really behaviour**, so they should be reviewed:
     prompt, agent or skill files that something loads at runtime, `.md`
     templates rendered into a product, docs served as the site itself.
     These become `!pattern` lines.
   - **Paths that never ship but aren't on the list**: generated code
     that's checked in, sample data, local tooling that the deploy never
     touches. These become extra patterns.
3. **Confirm.** AskUserQuestion (multiSelect): one option per proposed
   change, each with its reason, plus "Keep the defaults as they are" and
   "None: don't ask again for this repo", which runs
   `git config push-review.reviewignore false` and skips the rest of this
   block.
4. **Write `.reviewignore`** at the repo root: the default list, then a
   `# This repo` section with the confirmed lines (a `!` line must come
   after the pattern it overrides). The file is the whole list from then on.
5. **Commit it alone** (subject like "Declare which paths skip pre-push
   review", body naming the repo-specific lines, `Tested: not run`). A
   change to `.reviewignore` is always reviewed, so re-run `pending` and
   take its whole output as this run's new target set: besides the new
   commit, `!` lines can make earlier commits that were light under the
   default list deployed. Tell the user that `!` lines (more
   review) apply at once, while added skip patterns (less review) apply
   only once the file has been pushed: a path skips review only when the
   lists at the push base and at HEAD both skip it.

**Old decision file.** If `docs/decisions.md` exists and `decisions/`
doesn't, offer the one-time migration described in
`~/.claude/skills/design/records.md` before running the agents, so they
read the new layout. If the user accepts, commit it; like the NFR file it
is light. If they decline, carry on: the agent still reads the old file.

Get the changed files with
`git diff-tree --no-commit-id --name-only -r --root -m --first-parent <sha>`
for each target (the same command the gate uses, so a merge commit lists
its changes against its first parent rather than nothing).

**Required agents** — always run when anything is pending:

- **`security-review-agent`**
- **`documentation-agent`** — report-only here: it proposes doc updates for
  public-interface changes and writes nothing, same as under
  `document-changes`. Its default outcome is zero proposals. Pass it the repo
  root and commit list like the others; its proposals are findings for Step 4,
  and applying them is the user's call afterward (or via `document-changes`).
- **`correctness-review-agent`** — logic and correctness bugs.
- **`architecture-review-agent`** — pass `Mode: review`. It finds design
  forks (domain modeling first), settles what the accepted records under
  `decisions/` and the user's earlier input answer, and returns the rest as
  questions for Step 5, plus any code that breaks an accepted record.

**Per-repo agent** — runs whenever `docs/nfrs.md` exists at the repo root,
including right after the first-run setup above:

- **`nfr-review-agent`** — checks the targets against that file (availability,
  URL stability, SEO, security/privacy, performance, and whatever else the
  repo listed). If the file is absent (the user opted out), skip the agent
  and say so in the final report.

**Optional agents** — not part of the required review. Run one only when
`$ARGUMENTS` asks for it (`performance`, `db`) or the user says so; otherwise
skip it and say so in the report. Use these heuristics to *suggest* it in the
report when it would plausibly have mattered, without running it:

- **`db-integrity-agent`** — worth suggesting if a changed path looks like a
  migration or schema file: `migrations/`, `db/migrate/`, `alembic/versions/`,
  `prisma/schema.prisma`, `schema.rb`, `**/migrations/*.py`, or a `.sql`
  file under a directory whose name contains "migrat".
- **`performance-review-agent`** — worth suggesting if real source files
  changed that touch queries, loops over external input, or async/IO paths.

Say plainly in the final report which optional agents were skipped (and
which you'd suggest running) rather than silently omitting them.

## Step 3 — spin up the review agents

Call the Agent tool once per agent selected in Step 2 (the four required
ones, `nfr-review-agent` when `docs/nfrs.md` exists, plus any optional ones
that were requested), **in a single message
with multiple tool calls** (they're independent, read-only investigations,
same pattern as running several Explore agents in parallel). Give each one:

- the repo root (`git rev-parse --show-toplevel`);
- the **target commits** as a list of `<sha> <subject>`, not a
  `<base>..<head>` range (targets need not be contiguous), saying the
  other commits in the push are context only and already reviewed;
- for each `blocked` target, its stored open items, with the instruction to
  report each one as resolved or still open given the later commits,
  rather than reviewing that commit again from scratch.

Let each agent read the diffs itself; don't pre-summarize.

## Step 4 — confirm findings before continuing

Findings are the defect reports from every agent except
`architecture-review-agent`, whose questions wait for Step 5. Tie each one
to the commit that introduced it (`git blame` or `git log -L` on the cited
lines when the agent didn't say). A blocked commit's stored item that an
agent reports still open is a finding again; one reported resolved is
dropped. If every
invoked agent reports zero findings, tell the user which agents
ran and that nothing turned up, then go straight to Step 5. Don't ask a
confirmation question with nothing to confirm — this mirrors
`document-changes`' "zero proposals" handling.

Otherwise show all findings (grouped by agent) before asking anything.

Use AskUserQuestion (up to 4 options per question, multiSelect on, group by
agent if there are more than 4, ask multiple questions in one call rather
than guessing which ones matter): "Which of these do you want to address
before pushing?" Selecting a finding means *not yet* — you plan to fix it.
Leaving a finding unselected means you've reviewed it and are explicitly
accepting the push as-is despite it — the same "unselected = accepted"
convention `pre-push-audit` and `document-changes` already use, just
inverted in meaning (there, unselected = declined; here, unselected =
acknowledged-and-fine).

If anything was selected, its commit will be recorded `blocked` (Step 7).
Still go through Step 5 (its answers often shape the fix) and Step 6, so
every target is listed and the rest are recorded clean.

## Step 5 — settle design decisions

The architecture agent returns **open questions**, **resolved** decisions
and **domain model changes**. Open questions are decisions, not defects:
every option works, and the user's knowledge picks. If there are none of
either kind, say so in one line and go to Step 6.

For each open question, domain first, then by how hard it is to change
later, post one message:
- A heading: `### Decision 1/3 — <the question>`, its folder (`domain`,
  `arch` or `code`), then `file:line` and the commit that made the choice
  (`git log -L` or `git blame` if the agent didn't name it).
- What the code does now, the options with what each buys and costs, why it
  is hard to change later (if it is), and the agent's lean. Label the lean
  as the agent's, so it doesn't read as the answer.
- The hunks where the choice was made, verbatim in a `diff` fence with their
  `diff --git` / `@@` lines (fence longer than any backtick run in the patch).

Then ask with AskUserQuestion — header `Decision 1/3`, the agent's options as
choices (the current behaviour first, labelled "Keep: …"), and "Explain
more" as the last option when there is room. The user's free-text "Other"
is guidance too. If an answer leaves the fork half-open, ask a follow-up
until it can be written as Rules a diff could break.

Then list the resolved decisions in one message, a line each with what
settled it. Don't ask about them; the user may overrule any, which makes
it a `decided_by: user` decision handled like an answer below.

### Handling answers

- **Keep the current choice** → record it; nothing changes.
- **A different option, or guidance the code doesn't follow yet** → record
  it, and it becomes a change to make before pushing, exactly like a
  selected finding: the push will be blocked (Step 7).
- **Explain more** → answer in context (see "Answering in context"), then
  ask the same question again.
- **`decision-conflict`** (the diff breaks an accepted record) → options
  are "Keep the code: replace the decision" and "Keep the decision: change
  the code". Replacing writes a new record that supersedes the old one;
  keeping the decision blocks the push until the code follows it.

### Recording decisions

Follow `~/.claude/skills/design/records.md` exactly: one dated record per
decision in its folder (`decided_by: user` for answers, `decided_by: agent`
for resolved ones), superseding rather than editing an accepted record, and
`decisions/domain/model.md` rewritten when a `domain/` record changes it.

Commit the records alone per the global commit conventions (subject like
"Record design decisions from pre-push review", `Tested: not run`). Records
are on the default skip list, so the commit is light and doesn't reopen the
review (unless the repo's `.reviewignore` brings `decisions/` back in, in
which case re-run `pending` and treat it as a target). Do not push.

## Step 6 — list every commit, approve only on doubt

The user doesn't want to read code that was built to settled decisions.
The agents caught patterns and Step 5 settled the design forks; this step
reads every commit for the things they miss ("I didn't mean to commit
that", a diff that doesn't do what its message says) and asks the user
only when a commit raises doubt. Every commit is still listed, so nothing
is hidden.

**Which commits.** The targets from Step 1, plus any decision-record or
other commit this run made that `pending` now lists (re-run it). Only these
are recorded in Step 7, so only these are listed; end the list with one
line counting the commits in the push that were already reviewed or are
light.

**Show it in your own message.** Bash output isn't reliably visible to the
user, so a `git show` in a tool call would put the diff in front of you and
nothing in front of them. Fetch with Bash, then reproduce what you show in
your reply text.

### 1. Read every commit and post the overview

Read every commit's diff yourself — `git show --no-patch --format='%h %s%n%an, %ad%n%n%b' --date=short <sha>`,
`git show --stat --format= <sha>`, and `git show --format= <sha>` (per
file, `-- <path>`, when the stat shows more than ~400 changed lines). For a
**merge commit** (`git show --no-patch --format=%P <sha>` lists two or more
parents) read `git diff <sha>^1 <sha>` instead and say it's a merge.

Then post one message: the target count, and one line per target in order —
position, short SHA, subject, and what it does in a clause (mention there,
unmarked, a finding the user accepted in Step 4 or a decision from Step 5:
the user already answered those). Mark the lines that raise doubt, with a
short reason; only these two marks prompt the user:

- **`⚠ check:`** something that may be a mistake — the diff does something
  its message doesn't mention or doesn't do what it claims, or looks
  accidental (debug output, commented-out code, stray files, large
  unexplained deletions). Name what looks off.
- **`doubt:`** the code doesn't clearly follow a decision the user made
  (in Step 5, or an accepted `decided_by: user` record its paths fall
  under) — it might, but you can't tell from the diff. Say which record.

Label, but don't mark, lines with security-sensitive scope (auth, access
control, secrets, data exposure) or an irreversible or external effect
(migrations, data deletion, a changed public interface callers outside the
repo depend on, deploy config, hooks and gates): add `note:` and say which.
The user has chosen not to be asked about these; the labels keep them
visible. Below the list, state in a short paragraph any access-model or
security decision the range makes (who can reach what, for how long).

### 2. Ask only when there's doubt

If no line is marked `⚠ check:` or `doubt:`, end the overview with "No commit needs your review;
recording the review." and go to Step 7. Don't ask.

If any line is marked `⚠ check:` or `doubt:`, one AskUserQuestion, header `Approve`: "Approve
all N commits? K are marked above." Options:
- "Approve all — record the review"
- "Show full diffs" (all of them, or the ones the user names via Other)
- "Ask about one"
- "Flag one"

### Handling answers

- **Approve all** → go to Step 7.
- **Show full diffs** → post the patches verbatim (same fence rules;
  lockfiles, generated/vendored and binary files elided by name unless
  asked), then ask the same question again.
- **Ask about one** → if the question hasn't been typed yet, end your turn
  with a plain "What would you like to know?" and wait. Answer it (below),
  then ask the same question again — there may be follow-ups.
- **Flag one** → remember `<short-sha> <subject>` plus any concern the user
  voiced, and ask again: they can flag several and fix them together.
  A flagged commit is recorded `blocked` with the concern as its open item.
- **Stop** (via Other) → go to Step 7; nothing gets recorded.

**Answering in context.** A diff rarely explains itself, so ground answers
(here and for "Explain more" in Step 5) in the repo:
- Read touched files as they were at that commit (`git show <sha>:<path>`),
  not the working tree — later commits in the range may have changed the
  same code; if they did, say so.
- Look at callers and usages (Grep/Read), the file's history
  (`git log -p -- <path>`, `git blame`), and whether the commit message's
  stated intent matches what the diff actually does.
- Separate what you verified from what you inferred.
- Stay read-only. If the answer turns up a problem, say so and suggest
  flagging it; don't fix it here.

## Step 7 — record the review

Record every target, unless the user stopped the run, in which case record
nothing and say so.

- **Blocked targets** are those with any open item: a finding selected to
  fix (Step 4) or still open from a previous run, a design answer the code
  doesn't follow yet (Step 5, named by its record path), or a flag the user
  raised in Step 6 with their concern. For each, write its items to a
  scratch file, one per line, and run:

  ```
  ~/.claude/hooks/push-review-gate.sh record <repo-root> blocked <sha> --items-file <scratch-file>
  ```

- **Every other target** is clean. Record them in one call:

  ```
  ~/.claude/hooks/push-review-gate.sh record <repo-root> clean <sha>... [--findings-file <scratch-file>]
  ```

  If the user acknowledged any findings, write the list from Step 4 (as
  shown to the user) to a scratch file and pass `--findings-file`, so the
  ledger keeps an audit trail of what was waived.

Then run `~/.claude/hooks/push-review-gate.sh check <repo-root>`. If it
fails, tell the user which commits block the push and why. The push stays
blocked until they make the changes and re-run `/pre-push-review`, which
reviews only the fix commits and re-checks the blocked commits' items.

## Step 8 — wrap up

Report: whether the push was classified `light` (and so skipped) or
`deployed`, how many commits were targets (new vs. blocked) and how many
were skipped as light or already clean, whether `.reviewignore` was set up,
which agents ran (and whether the repo has `docs/nfrs.md`) (and
which optional ones were skipped, and why), what each found, what the user
chose to fix vs. acknowledge, which design questions were asked and how each
was decided, which the agent resolved, and the record paths committed (and
whether an old `docs/decisions.md` was migrated), how many commits were
listed, how many were marked and whether the user was asked to approve
them, whether any full diffs were asked for, which were flagged (or that
the review was stopped early), which commits were recorded clean and which
blocked, and what `check` said. If the push is still blocked, say so
plainly and name the specific findings, pending decisions and flagged
commits blocking it.
