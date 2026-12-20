# Non-functional requirements

Checked by `/pre-push-review` (via `nfr-review-agent`) on every push that
changes deployed code. Edit this file to revise the list.

## Availability and rollback

- **Why it matters here:** most repo files are live symlinks into `$HOME`, so a broken `.zshrc`, hook or link breaks every machine's shell or blocks Claude Code tool calls the moment it is pulled.
- **Target:** none declared
- **How to check a diff:** `zsh -n .zshrc` for shell changes; `tests/run.sh` and `bootstrap.sh doctor` for `bootstrap.sh`, `lib/` and `link-local.sh`; hook link names in `lib/core.sh` (`~/.claude/hooks/*.sh`) and the placeholders in `ai-tools/developer/hooks/settings-hooks.json` must not be renamed or removed; hook scripts must fail closed or exit 0 deliberately, never error on a missing file.
- **Out of scope:** content of skills and agent prompts that doesn't change hook or link wiring.

## Security and privacy

- **Why it matters here:** `ai-tools/all-purpose/hooks/secret-store-guard.sh` and the push-review gate (`ai-tools/developer/hooks/push-review-gate.sh`, `push-review-pretooluse.sh`, `git-hooks/pre-push`) are guards on every session, and the repo carries GPG and SSH config.
- **Target:** none declared
- **How to check a diff:** a guard pattern removed or narrowed, a gate check weakened or an exit path that now passes; real secret values, private hostnames or personal paths committed; a `*.local` file or `.generated/` tracked (both are gitignored by `.gitignore`).
- **Out of scope:** deliberate, documented policy changes to what the gate asks the user — those are design decisions, not leaks.

## Compatibility

- **Why it matters here:** the bootstrap supports macOS (Homebrew, `lib/mac.sh`) and Linux (apt, `lib/linux.sh`); CI (`.github/workflows/ci.yml`) runs shellcheck, `tests/run.sh` on ubuntu and macos, and a clean Linux provision.
- **Target:** none declared
- **How to check a diff:** OS-specific logic outside `lib/mac.sh`/`lib/linux.sh`; GNU-only or BSD-only flags (`sed -i`, `readlink -f`, `date`, `stat`) in shared scripts; bash 4+ features in scripts macOS's bash 3.2 runs; new tools assumed present that no `brewfile`/`apt.txt` installs.
- **Out of scope:** the Windows stub (`bootstrap-windows.bat`, `personal-windows/`).

## Maintainability

- **Why it matters here:** `README.md`, `AGENTS.md` (live as `~/.claude/CLAUDE.md`), `CLAUDE.md` and `docs/overview.md` describe behavior that changes often, and `--dry-run`/`doctor` only see work done through the helpers.
- **Target:** none declared
- **How to check a diff:** behavior changes in `bootstrap.sh`, `lib/`, hooks or skills without the matching README/AGENTS.md/overview update; symlinks or mutations made without `link`/`run` from `lib/common.sh`; a new profile file type not documented in the README's profile section.
- **Out of scope:** wording and style of docs.
