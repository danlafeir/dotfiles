# Domain model

Current as of the accepted records in this folder. Each entry names the
record that established it.

## Glossary

| Term | Meaning | In code | Record |
|---|---|---|---|
| Push range | The commits about to be pushed: `@{u}..HEAD`, else since the merge base with origin's main, else all history | `derive_range` | domain/2026-12-20-push-review-vocabulary |
| Skip list | The gitignore-style patterns naming paths that skip review: `.reviewignore`, or the gate's built-in list without one | `.reviewignore`, `skip_list_at`, `default_skip_list` | arch/2026-12-20-reviewignore-lists-skipped-paths-2, arch/2026-12-20-loosened-skip-list-applies-after-push |
| Light commit | A commit whose own changed paths are all on the skip list; needs no review | `light` | arch/2026-12-20-classify-each-commit |
| Deployed commit | A commit that changes at least one path not on the skip list | `deployed` | arch/2026-12-20-classify-each-commit |
| Reviewed commit | A commit, identified by SHA, that a `/pre-push-review` run reviewed; its state is `clean` or `blocked` | ledger entry | arch/2026-12-20-reviewed-commit-identity-is-sha |
| Open item | A finding to fix, a flagged commit's concern, or a pending decision that blocks a reviewed commit | `open_items` | arch/2026-12-20-blocked-review-keeps-per-commit-state |
| Review ledger | The per-repo record of reviewed commits that the gate checks | ledger file | arch/2026-12-20-review-ledger-per-commit |
| Pending commit | A deployed commit in the push range that is not `clean`: either new (never reviewed) or blocked | `pending` | code/2026-12-20-review-only-pending-commits |
| Review target | A commit a `/pre-push-review` run reviews and records: every pending commit, or every commit (light ones included) in a range the user names | targets | code/2026-12-20-review-only-pending-commits |

## Concepts

### Reviewed commit
Identity: the full commit SHA; any rewrite makes a new, unreviewed commit.
Holds: state, review time, acknowledged findings, open items.
States: `clean` (nothing open) or `blocked` (one or more open items). A
blocked commit becomes clean when a later run confirms every open item is
resolved.

### Review ledger
One per repo, versioned. Holds reviewed commits still in the push range;
entries leave when their commit is pushed or discarded. A ledger of
another version counts as empty.

## Relationships

- A push range has many commits; each is light or deployed.
- A deployed commit has zero or one ledger entry; with none, or a blocked
  one, it is pending.
- A push passes when the range has no pending commit.

## Boundaries

The gate script owns every one of these judgements (range, skip list,
light/deployed, pending, pass). `/pre-push-review` asks the gate and
records reviews; the two hooks only ask `check`. `classify` answers for
the push (is anything pending?), not for one commit: `light` there means
the push needs no review. The push range is the checked-out branch's
unpushed commits, which `/pre-push-review` reviews; at push time the git
hook checks the commits each pushed ref actually sends (`check-push`).
