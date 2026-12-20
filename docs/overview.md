# How this repo fits together

A visual tour of what the repo contains, what it puts on a machine, and how
the AI developer workflow runs. The [README](../README.md) has the commands
and option details; this page shows how the pieces connect. Diagrams are
[Mermaid](https://mermaid.js.org/), which GitHub renders inline.

## What lives where

Almost everything reaches `$HOME` as a **symlink** back into the repo, so
editing a file here changes the live machine.

```mermaid
flowchart LR
  subgraph repo["dotfiles repo"]
    direction TB
    shell[".zshrc · .zshconfig<br/>.aliases · .functions"]
    tools[".gitconfig · .vimrc + .vim/<br/>.tmux.conf"]
    sec[".gpg-agent.conf · .ssh_config"]
    agents["AGENTS.md"]
    ai["ai-tools/<br/>all-purpose · developer · manager"]
    prof["profiles/&lt;name&gt;/<br/>brewfile · apt.txt · setup.sh<br/>zsh.d/ · ai-tiers"]
    local["*.local files<br/>(gitignored)"]
  end

  subgraph home["$HOME"]
    direction TB
    hshell["~/.zshrc …"]
    htools["~/.gitconfig · ~/.vimrc<br/>~/.config/nvim/init.vim · ~/.tmux.conf"]
    hsec["~/.gnupg/gpg-agent.conf<br/>~/.ssh/config"]
    hclaude["~/.claude/CLAUDE.md · ~/AGENTS.md"]
    hai["~/.claude/agents · skills · hooks"]
    hcfg["~/.config/dotfiles/profiles"]
  end

  shell -- link --> hshell
  tools -- link --> htools
  sec -- "generate / link" --> hsec
  agents -- link --> hclaude
  ai -- "link by tier" --> hai
  prof -. "active list saved" .-> hcfg
  prof -. "zsh.d sourced by .zshrc" .-> hshell
  local -- "link-local.sh" --> home
```

| Area | Files | Role |
|---|---|---|
| Entry points | `install.sh`, `bootstrap.sh`, `link-local.sh` | Provision a machine and re-run safely |
| Library | `lib/common.sh`, `lib/core.sh`, `lib/mac.sh`, `lib/linux.sh` | `link`/`run` helpers, platform-neutral steps, OS package adapters |
| Profiles | `profiles/{base,personal,infra,python,manager}` | Opt-in bundles of packages, shell snippets and AI tiers |
| Shell & tools | dotfiles at the repo root | zsh, git, vim/neovim, tmux, GPG, SSH |
| AI tooling | `ai-tools/` | Claude Code agents, skills, hooks, project templates |
| Agent rules | `AGENTS.md`, `CLAUDE.md` | Global agent instructions; rules for this repo only |
| Quality | `tests/run.sh`, `.github/workflows/ci.yml` | Tests against a throwaway `$HOME`; shellcheck, tests on Linux and macOS, a clean Linux provision |

## Provisioning a machine

`install.sh` is for a blank machine; `bootstrap.sh` is safe to re-run at any
time. `--dry-run` prints every `link` and `run` without writing, and
`doctor` re-checks every link.

```mermaid
flowchart TD
  start(["bash install.sh"]) --> clone["Clone to ~/.dotfiles<br/>(tarball if no git)"]
  clone --> boot
  rerun(["./bootstrap.sh [--profile a,b]"]) --> boot
  boot["Resolve profiles<br/>base + flag, else saved list"] --> pkg{"--skip-packages?"}
  pkg -- no --> install["1 · Install packages<br/>brew bundle per brewfile (macOS)<br/>apt-get per apt.txt (Linux)<br/>then oh-my-zsh"]
  pkg -- yes --> links
  install --> links["2 · Link shell, git, vim, tmux<br/>install editor plugins"]
  links --> loc["3 · link-local.sh<br/>install *.local files"]
  loc --> gpg["4 · Pick GPG signing key<br/>→ ~/.gitconfig.local"]
  gpg --> ai["5 · Link AI tooling into ~/.claude<br/>merge PreToolUse hooks into settings.json"]
  ai --> agent["6 · Generate gpg-agent.conf<br/>link SSH config"]
  agent --> setup["7 · Run each profile's setup.sh"]
  setup --> done(["Done — verify with bootstrap.sh doctor"])
```

A real file already where a link should go is moved aside to
`<name>.pre-dotfiles`, never overwritten.

## Profiles

`base` is always on; the rest are opt-in, and the active list is saved per
machine, never committed.

```mermaid
flowchart LR
  base["base<br/>core tools · AI tiers:<br/>all-purpose + developer"]
  personal["personal<br/>personal apps"]
  infra["infra<br/>kubernetes · helm<br/>terraform · docker/Rancher"]
  python["python<br/>pyenv · pipx<br/>zsh.d snippet · setup.sh"]
  manager["manager<br/>AI tier: manager"]
  machine(("this<br/>machine"))
  base ==> machine
  personal -.-> machine
  infra -.-> machine
  python -.-> machine
  manager -.-> machine
```

## Local overrides

Anything named `*.local` or `*.local.*` stays out of git and is installed by
`link-local.sh`. How it lands depends on whether a base file exists:

```mermaid
flowchart TD
  f["foo.local / foo.local.ext"] --> hasbase{"Tracked base file<br/>foo / foo.ext?"}
  hasbase -- no --> standalone["Symlink into $HOME<br/>at the same path"]
  hasbase -- yes --> includes{"Does the base<br/>source/include it?"}
  includes -- "yes (.zshrc, .gitconfig)" --> linkonly["Symlink only —<br/>the base loads it last, so local wins"]
  includes -- no --> merge{"File type"}
  merge -- ".json" --> deep["Deep-merge, local wins<br/>→ .generated/&lt;base&gt;"]
  merge -- text --> concat["Concatenate base then local<br/>→ .generated/&lt;base&gt;"]
  deep --> homelink["~/&lt;base&gt; links to .generated/"]
  concat --> homelink
```

## AI tooling

`ai-tools/` is split by audience into tiers, and profiles choose which tiers
a machine gets. Agents and skills are linked by glob; hooks are linked by
fixed name because `~/.claude/settings.json` points at them.

```mermaid
flowchart LR
  subgraph allp["all-purpose"]
    ssg["hook: secret-store-guard"]
    deck["skill: deck-engine"]
  end
  subgraph dev["developer"]
    direction TB
    skills["skills: design · pre-push-review<br/>pre-push-audit · document-changes"]
    agentsN["agents: architecture · correctness<br/>security · documentation · nfr<br/>performance · db-integrity · pre-push-audit"]
    hooks["hooks: push-review gate<br/>+ per-repo git pre-push"]
    tmpl["templates/ + init-claude"]
  end
  mgr["manager<br/>(reserved)"]

  allp --> claude["~/.claude"]
  dev --> claude
  mgr -. "manager profile" .-> claude
  claude --> settings["settings.json PreToolUse<br/>Bash → secret guard + push gate<br/>Read/Edit/Write → secret guard"]
```

## The developer workflow

Design decisions are made **before** code is written and recorded in the
project's repo; the push review enforces them afterward. You are asked
about code only when there is doubt that it follows what you decided.

```mermaid
sequenceDiagram
  actor U as You
  participant C as Claude
  participant D as /design
  participant A as architecture agent
  participant R as decisions/
  participant P as /pre-push-review
  participant G as push gate

  U->>C: request a feature
  C->>D: net-new logic, model, interface or integration
  D->>U: clarifying questions (only if the request is ambiguous)
  D->>A: Mode: design + request
  A->>R: read accepted records + domain model
  A-->>D: resolved forks · open questions · model changes
  D->>U: open questions, domain first
  U-->>D: answers
  D->>R: commit dated records (+ model.md)
  C->>C: implement to the records, commit
  C->>P: before pushing deployed code
  P->>G: pending: new + blocked commits only
  P->>A: Mode: review over those (+ security, correctness, docs, NFR agents)
  A-->>P: unrecorded forks · conflicts with records · blocked items resolved?
  P->>U: findings + remaining questions; approval only on ⚠ check / doubt
  P->>G: record each commit clean, or blocked with its open items
  C->>G: git push
  G-->>C: pass when every deployed commit is clean
```

### Design decision records

Each project repo using this workflow keeps its decisions at its root:

```
decisions/
  domain/  YYYY-MM-DD-<slug>.md   what the concepts are, names, invariants, lifecycles
           model.md               living glossary and domain model
  arch/    YYYY-MM-DD-<slug>.md   boundaries, interfaces, API and stored-data shape
  code/    YYYY-MM-DD-<slug>.md   structural patterns, e.g. adapters for upstream HTTP
```

Records are immutable; only their status moves. A decision is changed by a
new record that supersedes the old one, and withdrawn by deprecating it.
Only `accepted` records bind. Full format:
[`ai-tools/developer/skills/design/records.md`](../ai-tools/developer/skills/design/records.md).

```mermaid
stateDiagram-v2
  [*] --> accepted: decided (by you, or by the agent with its reasoning)
  accepted --> superseded: a newer record lists it in supersedes
  accepted --> deprecated: no longer applies, nothing replaces it
  superseded --> [*]
  deprecated --> [*]
```

### The push-review gate

Opt a repo in with `~/.claude/hooks/push-review-install-hook.sh`. Both the
Claude Code hook and the git `pre-push` hook ask the same script, so they
can't disagree. Review is per commit: the gate keeps a ledger of reviewed
commits by SHA, each `clean` or `blocked` with open items, so no commit is
reviewed twice. Which paths skip review is the repo's gitignore-style
`.reviewignore` (or the gate's default list without one). A path skips only
when the list at the push base and the list at the pushed tip both skip it,
so a new `!` line adds review at once but a new skip pattern takes effect
only after it has been pushed.

```mermaid
flowchart TD
  push(["git push"]) --> enabled{"push-review.enabled<br/>in this repo?"}
  enabled -- no --> allow(["push proceeds"])
  enabled -- yes --> each["for each commit any pushed ref<br/>would send (git pre-push hook)"]
  each --> light{"every path on the skip list<br/>at push base AND at the pushed tip?<br/>(.reviewignore never is)"}
  light -- "yes: light" --> next(["next commit"])
  light -- "no: deployed" --> ledger{"in the review ledger?"}
  ledger -- no --> block(["blocked: run /pre-push-review"])
  ledger -- "yes, blocked" --> block
  ledger -- "yes, clean" --> next
  next -- "all commits done" --> allow
```

`git push --no-verify` skips the git hook; it is a speed bump, not a lock.
