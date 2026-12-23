# Resuming Work

This is the first thing to read in a new session. It takes a few minutes to get
back to a known-good state.

## 1. Read where we are

- `plans/parity.md` — start at the **Where we are** block. It names the current
  focus, the ordered "Next up" list, the last commit, gate results and store
  revision. There is no per-row queue left: every legacy curated row is
  `ported` or an `intentional_divergence`, and the next feature is whatever the
  next `vendor/rodney` pin adds (migrate the ledger first) or the optional
  real-HTTPS proxy example. Do not re-derive state from git history.
- Load only the linked page needed for the task:
  - `plans/parity/baseline-and-tooling.md` — baseline counts, Porting ledger
    adoption provenance, structural divergences, guardrails.
  - `plans/parity/divergences.md` — rationale for the intentional divergences.
  - `plans/history-cli.md`, `plans/history-ledger.md`, `plans/history-shard.md`
    — completed work by area, only when changing behavior they describe.
- `porting.json` — roots (`vendor/rodney` to `.`), SQLite store
  (`plans/project/`, gitignored), planning scope and reconcile paths.
- `plans/inventory/go_baseline.json` — the committed seed and reviewable
  export of the 220-row ledger. Change the ledger through the Porting CLI and
  `make porting-export`; never hand-edit this JSON to change status. The frozen
  legacy `plans/inventory/go_port_inventory.tsv` and the import report are
  provenance only.
- `README.md` and `docs/*.md` — the user-facing contract. When behavior changes,
  update the examples there in the same commit; they are expected to be
  copy-paste accurate.

## 2. Confirm the working tree

```bash
git log --oneline -10
git status
```

The last commit should be the previous feature (`port: ...`) or its docs pointer
(`docs: ...`), committed atomically. If the tree is dirty, finish or stash
before starting.

## 3. Confirm a clean baseline

Resolve the verified `porting` CLI through the installed `porting-parity` skill
(the Makefile does this automatically and accepts `PORTING_BIN`):

```bash
export SKILL_DIR="$HOME/.config/opencode/skills/porting-parity"
export PORTING_BIN="$(sh "$SKILL_DIR/scripts/resolve.sh")"
"$PORTING_BIN" capabilities
```

Then run the gates:

```bash
make format
make lint
make test
make build
make porting-inventory
make porting-audit
make porting-reconcile
make docs-lint
```

Check lint, specs, the CLI build, and the porting gates before changing
anything. `plans/project/` is gitignored; a fresh clone initializes it from the
committed manifest with `make porting-init` (`plans/porting_init.json`). Compare
any drift with the **Where we are** block; recorded upstream drift may be the
next feature to fix. The policy is recorded in `AGENTS.md`.

Four examples are load-sensitive and can fail on a busy host, passing on a
re-run or in isolation: `waitstable`'s DOM-stability timing example, the `wait`
late-element example (its 2s reveal can beat a slow `open`), and the
`download`/`file` browser-parity examples. A first `make test` can also lose
Chrome's debug-URL race. Check `uptime` before treating one as a regression.

## 4. Pick the next feature

When the pin moves, the first job is always the ledger migration:

1. Read the upstream source under `vendor/rodney` and the nearest upstream tests
   (`main.go`, `main_test.go`).
2. Use the Porting skill's reviewed `vendor-diff` / `refresh` / `migrate`
   workflow (never append rows across releases), re-verify changed rows, and
   export the new seed/export manifest in one commit before porting anything.
3. Port the tests first (red → green); never weaken assertions.
4. Satisfy the **Definition of done** in `AGENTS.md` (API, tests, gates,
   ledger rows via the porting CLI + export, `plans/parity.md` status +
   **Where we are** refresh, divergences, README/docs examples).
5. Commit atomically with the `port: ...` message format from `AGENTS.md`.

## Environment notes

This checkout lives on an exFAT volume, which has one real consequence: macOS
writes AppleDouble `._*` sidecars next to files, and a `._foo_spec.cr` sidecar
breaks Crystal spec discovery. `make format`, `make lint`, `make test`, and
`make clean` strip them first. If a git pack operation prints
`non-monotonic index .../._pack-*.idx`, delete the sidecars with
`find .git -name '._*' -delete`.

File permissions are not enforced on this volume, so specs inject write failures
with a directory at the state path rather than `chmod` (see
`spec/webb_spec.cr .save_state`).
