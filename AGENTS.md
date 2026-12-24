# webb

<!-- crystal-forge: parity-workflow=porting-parity source=dsisnero/porting -->

> **How to resume:** read `plans/parity.md` first and use its **Where we are**
> block (current focus + ordered "Next up"), then run `make lint`, `make test`,
> and the porting gates. Details: [docs/resuming.md](docs/resuming.md). Do not
> re-derive state from git.

Crystal port of rodney (Go) from
[simonw/rodney](https://github.com/simonw/rodney), vendored at `vendor/rodney`
(commit `a842432246f39775ccb14f0de72565b2c216b5b6`, two commits after `v0.4.0`).

Upstream behavior is the contract: all logic must match the Go implementation,
differing only in Crystal idioms and libraries. Port all Go code and Go tests.

## Commands

```bash
make install          # shards install
make update           # shards update
make format           # crystal tool format --check
make lint             # ameba --fix, then ameba
make test             # crystal spec
make build            # compile the CLI entry point to bin/webb
make porting-inventory   # list the Porting SQLite ledger
make porting-audit       # audit ledger vs vendor/rodney discovery (tests included)
make porting-reconcile   # typed reconciliation against src/ (advisory)
make porting-export      # refresh plans/inventory/go_baseline.json from the store
make porting-worklist    # structural gaps (missing/ambiguous)
make porting-init        # seed plans/project/ from the committed manifest
make porting-baseline    # fresh discovery baseline to temp/ only
make docs-lint        # rumdl check README.md docs/ (skipped when rumdl is absent)
make clean            # remove temp/ contents and AppleDouble sidecars
```

## Docs

- [README](README.md) — usage, examples, checks, divergences
- [Resuming work](docs/resuming.md)
- [Architecture](docs/architecture.md)
- [Development](docs/development.md)
- [Coding Guidelines](docs/coding-guidelines.md)
- [Testing](docs/testing.md)
- [PR Workflow](docs/pr-workflow.md)
- [Changelog](CHANGELOG.md) — release notes; add an entry for cross-cutting
  changes (new commands or flags, shard pin moves, divergence changes)

## Principles

1. Upstream behavior is the source of truth; `vendor/rodney` wins over local
   preference.
2. Port behavior, not style.
3. Port upstream tests early and never weaken assertions.
4. Track parity in `plans/parity.md` and the Porting ledger.
5. Commit one completed feature at a time.

## Work tracking

There is no external issue tracker. `plans/parity.md` is the work queue:
its **Where we are** block holds the current focus and the ordered "Next up"
list. Per-symbol state lives in the SQLite store `plans/project/` (gitignored)
and its reviewable export `plans/inventory/go_baseline.json`; the frozen legacy
`plans/inventory/go_port_inventory.tsv` is retained only as pre-adoption
provenance.

- Add follow-up work to **Next up** as you discover it, instead of silently
  widening scope.
- Do not create ledger rows for Go-only tooling as `ported`; use `update` with
  `intentional_divergence` (notes + documentation reference) or `skipped`
  (notes).
- Change the ledger through the CLI, not by editing the exported manifest; run
  `make porting-export` after a workflow batch.
- Keep documented divergences in `plans/parity/divergences.md` and pinned by
  specs.

## Parity tooling

Parity runs through the [`porting-parity` skill](https://github.com/dsisnero/porting/tree/main/skills/porting-parity)
and the versioned `porting` CLI. `porting.json` names the roots (`vendor/rodney`
to `.`), the SQLite store (`plans/project/`, gitignored), and the planning scope
(inline; mirrored in `plans/inventory/go_scope.json`). The JSON manifest at
`plans/inventory/go_baseline.json` is the seed and reviewable export;
`plans/parity_rules.yml` holds normalization rules; generated reconcile
snapshots live under `plans/generated/parity/go/`.

Resolve the CLI from the installed skill (or set `PORTING_BIN` to a verified
binary whose `capabilities` report `native_discovery`, `typed_extraction`,
`sqlite`, `typed_reconcile` and `process_verification` as true):

```bash
export SKILL_DIR="$HOME/.config/opencode/skills/porting-parity"
export PORTING_BIN="$(sh "$SKILL_DIR/scripts/resolve.sh")"
"$PORTING_BIN" capabilities
```

Parity gates (run from the repository root; the Makefile resolves the same CLI
and accepts `PORTING_BIN`):

```bash
make porting-inventory
make porting-audit
make porting-reconcile
```

After a workflow batch, export the ledger for review:

```bash
make porting-export
```

Fresh clone only (the store is ignored in Git): `plans/porting_init.json` seeds
the store from `plans/inventory/go_baseline.json`:

```bash
make porting-init
```

Record the CLI capability list, audit result, reconcile status, and store
revision in the **Where we are** block. Never copy parity logic into this
repository, and never run the retired legacy TSV workflow alongside it; its old
wrappers and snapshots were removed after the reviewed migration. If the skill
is absent, install it for the active agent and scope:

```bash
gh skill install dsisnero/porting porting-parity --agent codex --scope user
```

## Session continuity (read this first)

`plans/parity.md` is the single source of truth for where we are. At the start
of every session:

1. Read `plans/parity.md` and use its **Where we are** block to find the current
   focus and the ordered "Next up" list. Only load the linked detail page(s)
   needed for the task (`plans/parity/baseline-and-tooling.md`,
   `plans/parity/divergences.md`, or `plans/history-*.md`) — do not load all
   history to resume.
2. Skim `git log --oneline -10` and `git status` to confirm the working tree.
3. Confirm `PORTING_BIN` resolves through the installed `porting-parity` skill,
   then run `make lint`, `make test`, and the porting gates
   (`make porting-inventory`, `make porting-audit`, `make porting-reconcile`)
   before changes.

See [docs/resuming.md](docs/resuming.md) for the full resume checklist.

### Keeping `plans/parity.md` resumable

- `plans/parity.md` starts with a **Where we are** block (`Current focus`,
  `Next up`, gate counts by area). Keep it accurate after every feature.
- Work items are feature-sized (roughly one branch/commit). Per-symbol state
  lives in the SQLite store (`plans/project/`, ignored) and the reviewable
  export `plans/inventory/go_baseline.json`, not in the plan.
- The baseline manifest is a **current-state** artifact for the pinned upstream
  revision (`vendor/rodney` `a842432`); re-base it with the skill's reviewed
  `refresh`/`migrate` workflow instead of appending across versions.
- Keep the live entrypoint within **200 lines / 16,000 UTF-8 bytes** — check
  with `wc -l -c plans/parity.md`. It holds only the handoff, next feature, gate
  counts and links.
- Detailed checklists, references and completed history live in linked pages
  under `plans/parity/` and `plans/history-*.md`; mark each page's status, name
  the file/feature being worked on next, label archived snapshots, and rebase
  relative links when moving content. Never truncate history to meet the
  budget; read only the page needed for the current task.

### Definition of done for every feature (required)

A feature is complete only when all of the following are true, and all of it
must be committed as **one** atomic commit before starting the next feature:

1. the API surface is implemented;
2. upstream tests (or equivalent characterization specs) exist and pass;
3. gates pass: `make format`, `make lint`, `make test`, `make build`,
   `make porting-inventory`, `make porting-audit`, and `make porting-reconcile`;
4. relevant ledger rows are updated through the porting CLI (or kept as
   reviewed by `update`/`complete`), `make porting-export` refreshes
   `plans/inventory/go_baseline.json`, and the porting gates pass;
5. `plans/parity.md` status is updated and the **Where we are** block refreshed
   (current focus + next up);
6. any intentional divergence is documented in `plans/parity/divergences.md`
   (and pinned by a spec / the commit message);
7. user-facing docs keep up: when output, flags, or behavior change, update the
   examples in `README.md` and the affected `docs/*.md`, add an entry to
   `CHANGELOG.md`, and keep them verified against the built CLI
   (`make docs-lint` is clean).

### Commit message

Start with `port:` and a one-line feature name, then bullets for what changed,
then the upstream revision (`simonw/rodney a842432`, `v0.4.0+2`). Include
new/changed files, divergences, and the gate results so a new session can
resume from the commit alone.

## Landing the plane (session completion)

**When ending a work session**, complete ALL steps below. Work is NOT complete
until `git push` succeeds.

1. **Record remaining work** — add unchecked items to `plans/parity.md` for
   anything that needs follow-up.
2. **Run quality gates** — `make format`, `make lint`, `make test`,
   `make build`, and the porting gates (`make porting-inventory`,
   `make porting-audit`, `make porting-reconcile`), plus `make docs-lint` when
   docs changed. No formatting issues, no ameba failures, all specs green.
3. **Update plan status** — tick finished items and refresh **Where we are**.
4. **Push to remote** — mandatory:

   ```bash
   git pull --rebase
   git push
   git status  # MUST show "up to date with origin"
   ```

5. **Clean up** — clear stashes, prune remote branches.
6. **Verify** — all changes committed AND pushed.
7. **Hand off** — provide context for the next session.

**Critical rules:**

- Work is NOT complete until `git push` succeeds.
- NEVER stop before pushing — that strands work locally.
- NEVER say "ready to push when you are" — YOU must push.
- If push fails, resolve and retry until it succeeds.

## Crystal development guidelines

- Use Crystal's built-in formatter: `crystal tool format`.
- Use ameba for linting: `ameba --fix`, then `ameba` to verify.
- Prefer Crystal's standard library over custom implementations.
- Use Crystal's type system effectively (avoid unnecessary `as` casts).
- Follow Crystal naming conventions (snake_case for methods/variables,
  CamelCase for classes).
- Write specs for new functionality using Crystal's built-in spec framework.

### Test porting guidelines

When porting Go tests to Crystal specs:

1. **Port test logic exactly** — don't adjust assertions or expected values.
2. **Use Crystal idioms for structure** — convert Go test tables to Crystal
   `it` blocks.
3. **Mark missing functionality as pending** — use `pending` only when a test
   genuinely cannot run yet, and reference the blocking shard issue.
4. **Follow Go test patterns** — keep the same coverage and edge cases.
5. **Verify against Go** — Crystal behavior must match Go exactly.

## File system guidelines

- Use `./temp` for temporary files created during testing or development.
- Never commit temporary files (they are gitignored).
- Clean up after use: `make clean` empties `./temp` and removes AppleDouble
  sidecars.
- This volume is exFAT: macOS writes `._*` sidecars, and a `._foo_spec.cr`
  breaks spec discovery. `make format|lint|test` strip them first.
