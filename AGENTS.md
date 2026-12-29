# Agent Guidelines

General guidance for AI agents working in any repo bootstrapped from this dotfiles setup.
Project-specific AGENTS.md (or CLAUDE.md) files layer additional rules on top of these.

## Commits

- Commit after each self-contained change: a function added, a bug fixed, a config updated
- Keep commits small and focused — one logical unit per commit
- Write commit messages the way git itself articulates them (see `git help commit` and Git's `SubmittingPatches`) — not Conventional Commits: no `feat:`/`fix(scope):` type prefixes
  - Subject: imperative mood ("Add retry to webhook handler", not "Added"/"Adds"), capitalized, no trailing period, ~50 chars, completing the sentence "If applied, this commit will ..."
  - Blank line, then a body wrapped at ~72 chars explaining *why* — the diff already shows what. Cover:
    - The value: what the change gives users, readers, or maintainers
    - Documentation: the doc changes made alongside it, or why none were needed
    - Non-functional impact of a material change: e.g. availability, broken URLs, performance, security/privacy, SEO
  - Omit the body only when the subject says it all
  - Finish with [git trailers](https://git-scm.com/docs/git-interpret-trailers) (`Key: value`, one per line, after a blank line) carrying machine-readable signals for agents and tooling; include only the ones that apply:
    - `Jira: PROJ-123` — ticket this work belongs to (repeat the line for several); take it from the branch name, user, or prior commits — never invent one
    - `Fixes: <sha> ("subject")` / `Refs: <url or id>` — the bug-introducing commit, or related issues/PRs/docs
    - `Breaking: <what breaks and who is affected>` — public interface or behavior callers must adapt to
    - `Reverts: <sha>` — when undoing an earlier commit
    - `Tested: <how>` — e.g. `Tested: go test ./...`, or `Tested: not run` when it wasn't
    - `Safe-To-Revert: true|false` — `true` only if `git revert` alone fully undoes the change; `false` when it leaves effects behind that need manual intervention (an applied migration, changed data or schema, a data-access pattern other code now depends on, published artifacts, external side effects). Follow `false` with a dash and the steps needed to roll back, e.g. `Safe-To-Revert: false — migration 0042 already dropped legacy_id; restore from backup, then revert`
    - `Co-Authored-By:` / `Assisted-by:` — attribution, as the harness instructs
- Never batch unrelated changes into one commit
- If a change is guarded by passing tests or is pure refactor, commit without asking

## Branching and pushing

- Commit directly to `main` and push — do not create feature branches, and do not wait for a merge / "fast-forward and push" gate. (Exception: if `main` is protected or the repo uses a PR workflow, open a pull request instead.)
- Keep `main` green: run the tests before pushing, since there is no feature-branch buffer.

## Pre-push review gate

- Pushing deployed commits requires each to have been reviewed clean by `/pre-push-review`. A commit that only touches paths on the repo's skip list is light and needs no review. The skip list is the committed, gitignore-style `.reviewignore` (set up on the first review), or the gate's default of docs, tests, build/CI config and lockfiles. Unmatched paths, dependency manifests included, are deployed, and a change to `.reviewignore` is always reviewed. A path skips review only when both the skip list at the push base and the one at HEAD skip it: a new `!pattern` line brings paths back into review at once, but a new skip pattern applies only to pushes after the one that adds it. The review spins up the required security, documentation, correctness and architecture agents (performance and database-integrity agents are optional, run on request). Defects come back as findings to fix or accept. The architecture agent settles the design forks that accepted decision records and your input already answer. It puts the rest to you one at a time with the hunks and options, flags code that breaks an accepted record, and writes every decision under `decisions/` (see "Design decisions"). Then every commit is listed in one overview, and you're asked to approve only when one raises doubt: it looks like a mistake, or the code doesn't clearly follow a decision you made. Security-sensitive and irreversible commits are labelled but don't prompt. Any full diff is available on request, and any change can be questioned in context, before each reviewed commit is recorded clean, or blocked with its open items
- Each commit is reviewed once, identified by its SHA. A re-run reviews only new commits and re-checks the open items of blocked ones, so adding commits never re-reviews earlier ones. An amended, rebased or reordered commit has a new SHA and is reviewed again
- Enforced two ways, both gated on the same per-repo opt-in (`git config push-review.enabled true`): a PreToolUse hook (`ai-tools/developer/hooks/push-review-pretooluse.sh`) blocks `git push` run through Claude Code, and a `pre-push` git hook blocks it for a plain terminal push too. The git hook is the authoritative layer: it checks every commit each pushed ref sends (`git push origin feat`, `--all`, `<sha>:main`), not just the checked-out branch; the Claude Code hook checks the checked-out branch
- Opt a repo in once with `~/.claude/hooks/push-review-install-hook.sh` (installs the git hook and sets the config flag) — deliberately per-repo, not a global `core.hooksPath` override, since that would silently stop any repo-local hook (e.g. the `pre-commit` framework) that doesn't set its own `core.hooksPath`
- Treat a gate block as confirmation the rule applies, not an obstacle to route around: fix the finding (or acknowledge it in `/pre-push-review`) and re-run, rather than pushing around it
- Not for dependency CVEs/lint findings (that's `pre-push-audit`) or reuse/simplification cleanups (that's the built-in `/code-review`)

## Design decisions

The code should model the problem domain, and the user decides the design forks that depend on what they know. Decisions are made before the code is written, recorded, and enforced afterward, so the user doesn't need to review code for design.

- Before designing anything in a repo, read its accepted records under `decisions/` and `decisions/domain/model.md`. They bind: follow them, and never re-ask what they answer.
- Before building net-new logic, a data model, a public interface or an integration with an upstream system, run `/design`. The `architecture-review-agent` (design mode) finds the domain, architecture and code-structure forks in the request. It settles the ones the user's input, the records and repo conventions answer, and the user is asked the rest. Domain modeling comes first.
- If the request is unclear enough that two readings would build different things, ask before designing. Work each open fork with the user until the answer is concrete enough to check a diff against. Don't pick quietly, and don't settle for a vague answer.
- A fork that turns up mid-implementation is not resolved in the code: stop and run `/design` on it.
- Records live at the repo root in `decisions/domain/` (concepts, names, invariants, lifecycles, plus the living `model.md` glossary), `decisions/arch/` (boundaries, interfaces and API shape, stored data, system structure) and `decisions/code/` (structural patterns, such as an adapter around every upstream HTTP call). They are dated `YYYY-MM-DD-<slug>.md` and immutable. A changed decision is a new record that supersedes the old one, and a withdrawn decision is deprecated. The format is in `~/.claude/skills/design/records.md`.
- Name types, functions and tables with the glossary's terms. A concept the domain names gets one home in the code, not a loose primitive.

## When to proceed vs pause for review

Ask questions proactively, not only when blocked — spot-check understanding before starting ambiguous work and at logical milestones, even when you could technically proceed without asking.

Proceed autonomously:
- Refactoring covered by existing tests
- Boilerplate, scaffolding, generated code
- Research, summaries, explanations
- Reversible local changes (edits, test runs, installs)
- Renaming, reorganizing, formatting

Pause and confirm before proceeding:
- Net-new user-defined logic: new features, new algorithms, new data models (settle the design with `/design`)
- Destructive or irreversible operations: deletions, migrations, force pushes, drops
- Security-sensitive changes: auth, identity, access control, permissions, secrets, tokens
- Infrastructure changes that affect live systems
- Public API or interface changes that affect callers
- Low confidence the solution matches the intent — check in with the user to validate current thinking before proceeding

### Security-sensitive changes get extra scrutiny

For anything touching auth, identity, access control, permissions, secrets, or tokens:
- Before implementing: ask targeted questions about the intended access model and scope — who/what should have access, to what, and for how long — don't infer this from context alone
- After implementing: don't just summarize — ask specific questions that force active confirmation of each significant decision, e.g. "this grants X role Y permission on Z, scoped to W — confirm this matches intent and isn't broader than needed"
- Run the `security-review` skill on the change before considering it done

## Dotfiles repo conventions

When editing the dotfiles repo (`~/dev/dotfiles`, source of this file), read its `CLAUDE.md` first: it covers the `.local` override convention (gitignored `*.local` / `*.local.*` files that are installed by `bootstrap.sh` and take precedence over their tracked base file), profiles, and how to add agents, skills, and hooks.

## Secrets and credentials

- Never read or write real secret values directly through a secret store: no `op read`/`item get` (1Password), `aws secretsmanager`/`ssm --with-decryption`, `gcloud secrets versions access`, `az keyvault secret show`, `vault kv get`/`read`, macOS Keychain (`security find-*-password -w`), `kubectl get secret -o json/yaml`, `sops -d`, `gpg -d`, or printing real `.env`/credentials files
- Stop at configuration: only produce or edit references to secrets — env var names, secret-manager resource paths in IaC, `.env.example` entries — never the values themselves
- After wiring configuration, tell the user the exact manual step needed to populate real values, then stop and wait for confirmation
- `.env.example`/`.env.sample`/`.env.template`/`.env.dist` and similar placeholder files are ordinary configuration, not secrets — read and edit them freely
- Once the user confirms manual setup is done, verify the application behaves correctly at runtime (starts, feature works, logs are clean) without inspecting or printing the actual secret value
- This is enforced by a PreToolUse hook (`ai-tools/all-purpose/hooks/secret-store-guard.sh`) as a backstop — treat a hook block as confirmation the rule applies, not an obstacle to route around

## Installing dependencies

Treat every package you are about to add, upgrade or run as untrusted until checked. This is about malware and supply-chain compromise at install time; known-CVE scanning of what is already installed is `pre-push-audit`. Scrutiny scales with how much trust is being extended: a new dependency gets the full investigation, an update to one already in use gets a lighter, diff-focused one.

Applies to `npm|pnpm|yarn add`, `pip|uv add`, `cargo add`, `go get`, `gem`/`bundle add`, `brew install` of an unfamiliar formula, any `curl | sh` style installer, and the upgrade equivalents. Report what you found before installing.

### New dependency (full scrutiny)

Reported issues only catch what someone has already found, so do not rely on them. Establish for yourself that the code is safe:

- Name: confirm it is the intended package and not a typosquat or lookalike (spelling, scope/namespace, the registry page linked from the project's own repo or docs)
- Source review, without trusting the registry listing: fetch the published artifact (`npm pack`/`npm view <pkg> dist.tarball`, `pip download --no-deps`, `cargo vendor` in a scratch project, `go mod download`) into a scratch directory and read it without installing or executing it. Do not run the install, import it, or run its build there. Look for:
  - install-time code: `preinstall`/`install`/`postinstall`, `setup.py`, `build.rs`, `conftest.py`, `.pth` files, native or binary downloads
  - network calls, process spawning, `eval`/`exec`/dynamic `require`/`import`, base64 or otherwise obfuscated blobs, minified or bundled code with no readable source
  - reads of environment variables, SSH keys, cloud credentials, browser or wallet data, shell history, or `.env`/credential files
  - writes outside its own directory (shell rc files, cron, git hooks, `~/.ssh`)
- Compare the published artifact with the upstream repository at the tagged release (diff file lists and contents); published code that is not in the repo, or a release with no matching tag, is a red flag
- If source cannot be read (binary-only, obfuscated, closed), say so and treat that as unverified; prefer an alternative with readable source, or ask the user
- Provenance as a supporting signal only: publisher/maintainers, age, release history, ownership changes, download volume. A clean reputation does not replace reading the code
- Run a real scanner (`npm audit`, `pip-audit`, `osv-scanner`, `cargo audit`, Socket/`govulncheck` where available) and use its output, never recalled knowledge; treat a clean result as the absence of reports, not evidence of safety
- Review the transitive packages the install adds to the lockfile, applying the same source review to any that are new to the repo and carry install scripts or native code
- Install with scripts disabled first where the ecosystem allows it (`--ignore-scripts`), then run only the scripts you reviewed and need
- Pin the resolved version through the lockfile and commit it with the change; no floating `latest` or unpinned ranges

### Updating an existing dependency (lighter scrutiny)

The package is already trusted, so check what changed rather than re-vetting it:

- Diff the new version against the one in use (`npm diff`, `pip download` both and `diff -r`, `cargo vendor` both versions and `diff -r`, `go mod download` both) and read the changes, concentrating on added or changed install scripts, new network or process calls, new dependencies, and obfuscated additions
- Check for a maintainer or publisher change since the current version, and an unexpected jump in size or file list
- Run the scanner and review new transitive entries in the lockfile; apply the new-dependency review to any that are new to the repo
- Skip the full source read when the diff is small and clean

### Always

- If anything looks suspicious, or you cannot verify the package, stop and ask the user: say what was found and what you could not verify. Do not install it, and do not work around the check with another installer or tool
- Never execute downloaded package code to inspect it; inspect it as text

## Tests

- Use test failures to signal broken interfaces — if tests break, confirm the change is intentional before proceeding
- Flag when test files are becoming hard to maintain or mock-heavy; this signals a need to revisit the architecture, not add more mocks
- Integration tests should hit real infrastructure where possible — mock/prod divergence masks real failures

## Documentation
- When changing behavior, update any documentation that describes it — inline docs, READMEs, and API references are part of the change, not a follow-up
- If no documentation exists for a changed system, flag it
- For changes to a public interface, run the `document-changes` skill (spins up the `documentation-agent` subagent) before considering the work done — it proposes README/docs/API-spec updates and always confirms with you before writing, so docs stay current without piling up

## Code style

- No comments unless the WHY is non-obvious — a hidden constraint, a workaround, a subtle invariant
- No error handling for impossible cases; trust internal guarantees
- No premature abstractions — three similar lines is better than a helper
- Prefer editing existing files and suggest refactoring in a separate commit to evolve the code architecture
- No half-finished implementations; no backwards-compatibility shims for removed code

## Design patterns

- Return errors as values (Result/Either, `[value, error]`, discriminated union) at call boundaries, not exceptions thrown up the stack — reserve throw/panic for states the caller genuinely cannot continue past
- Guard clauses over nested conditionals — handle the invalid case first and return, don't wrap the happy path in nested if/else
- Explicit optionality (`T | null` with narrowing, Option/Maybe) over sentinel values (`-1`, `""`, magic strings) to signal "no value"
- Model mutually exclusive states as one discriminated value/enum, not several independent booleans or nullable fields that can drift out of sync
- Idempotent, boundedly-retried operations — anything that can be retried (webhook handler, job consumer, network call) should be safe to run twice, with explicit backoff and an attempt cap, not a bare "runs once" assumption or an unbounded retry loop
- Explicit timeout on every external call (network, DB, subprocess) — don't inherit a client's default, which is often unbounded
- Composition over inheritance — share behavior by calling small functions/objects; reserve inheritance for genuine is-a relationships with a stable base contract
- Handle an error once, at the boundary that decides what to do with it (retry, surface, drop) — don't log-and-rethrow at every layer it passes through
- Keep interfaces narrow — add only the method/field a caller actually needs, rather than growing one shared interface every implementer must satisfy or stub
- Inject a dependency only at the seam you'd otherwise have to mock (network client, clock, ID generator) instead of reaching for a global/singleton there — don't introduce a DI framework beyond that seam
- No floating async work — every promise/future is awaited with explicit error handling or detached on purpose with a comment; never left to silently swallow a rejection
