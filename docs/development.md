# Development

## Quick Reference

```bash
make install        # shards install
make update         # shards update
make format            # Check formatting (crystal tool format --check)
make lint              # Lint and auto-fix (ameba --fix, then ameba)
make test              # Run specs (crystal spec, 245 examples)
make build             # Compile the CLI to bin/webb
make porting-inventory # Read the Porting SQLite ledger
make porting-audit     # Audit ledger vs vendor/rodney discovery (tests included)
make porting-reconcile # Typed reconciliation against src/ (advisory)
make porting-export    # Refresh plans/inventory/go_baseline.json from the store
make porting-worklist  # Structural gaps (missing/ambiguous)
make porting-init      # Seed plans/project/ from the committed manifest
make porting-baseline  # Fresh discovery baseline to temp/ only
make docs-lint         # rumdl check README.md docs/ (skipped when rumdl is absent)
make clean             # Remove temp/ contents and AppleDouble sidecars
```

Every target except `install`, `update`, and `clean` runs the `sidecars` step
first, which deletes macOS AppleDouble `._*` files (see
[Environment notes](#environment-notes)).

Run the CLI straight from the build:

```bash
bin/webb start
bin/webb open https://example.com
bin/webb title
bin/webb stop
```

## Dependency: `rod` Crystal Shard

This project depends on the `rod` Crystal shard (`github: dsisnero/rod`, tracked
on release tag `version: 0.8.1`), a port of `go-rod/rod`. The shard is declared
in `shard.yml` and installed under `lib/rod/`.

The shard source at `lib/rod/` may contain patches that fix parity issues. Any
deliberate divergence from upstream rod is documented in the shard's own
`plans/parity.md` and, when it affected this port, in `plans/history-shard.md`.
`shard_issues/` is empty: every gap found so far landed upstream in the shard
pin.

## Porting Workflow

1. **Reference the Go source**: Find the function/test in
   `vendor/rodney/main.go` or `vendor/rodney/main_test.go`
2. **Read the Porting ledger**: the SQLite store `plans/project/` is the live
   ledger (gitignored); `plans/inventory/go_baseline.json` is its committed
   seed and reviewable export
3. **Translate to Crystal**: Preserve behavior exactly; use Crystal idioms
   (snake_case methods, `case`/`when`, `JSON::Serializable`)
4. **Port corresponding tests**: Create Crystal specs that mirror the Go test
   logic, or characterization specs where upstream has no test — red first, then
   green
5. **Run quality gates**: `make format && make lint && make test && make build`,
   then the porting gates (`make porting-inventory`, `make porting-audit`,
   `make porting-reconcile`)
6. **Update the ledger** through the Porting CLI (`update` / `complete` with
   implementation and test references), run `make porting-export` to refresh
   `plans/inventory/go_baseline.json`, refresh `plans/parity.md`'s **Where we
   are** block, and re-run the porting gates
7. **Update `CHANGELOG.md`** when the change is visible outside the port's own
   bookkeeping (a new command or flag, a shard pin move, a divergence change);
   per-symbol progress belongs in the ledger and plans, not the changelog

## Parity Tooling

Parity runs through the
[`porting-parity` skill](https://github.com/dsisnero/porting/tree/main/skills/porting-parity)
and the versioned `porting` CLI; no parity logic lives in this repo. Resolve the
CLI through the installed skill (the Makefile does this and accepts
`PORTING_BIN`):

```bash
export SKILL_DIR="$HOME/.config/opencode/skills/porting-parity"
export PORTING_BIN="$(sh "$SKILL_DIR/scripts/resolve.sh")"
"$PORTING_BIN" capabilities
```

`porting.json` names the roots (`vendor/rodney` to `.`), the SQLite store
(`plans/project/`, gitignored), the inline planning scope (mirrored in
`plans/inventory/go_scope.json`), and the reconcile snapshots under
`plans/generated/parity/go/`. `plans/parity_rules.yml` holds normalization
rules (`match_owner: true`, `match_inherited: true`).

```bash
make porting-inventory # read the store (234 rows)
make porting-audit     # audit --include-tests against discovery
make porting-reconcile # reconcile --typed --include-tests --target-include src
make porting-export    # write plans/inventory/go_baseline.json from the store
make porting-init      # fresh clone only: seed plans/project/ from the manifest
```

The legacy TSV workflow (three TSV manifests, `.metadata.json` sidecars, and
`scripts/` wrappers) was retired after the reviewed migration. The frozen
`plans/inventory/go_port_inventory.tsv`, reviewed copy, merged seed and
`plans/inventory/go_import_report.json` remain as provenance; see
[plans/parity/baseline-and-tooling.md](../plans/parity/baseline-and-tooling.md).

## Source of Truth

`vendor/rodney/` is a git submodule pointing to
`https://github.com/simonw/rodney` (commit `a842432`, two commits after
`v0.4.0`). The Go code in `vendor/rodney/main.go` defines the behavior contract.
Crystal code must produce the same outputs for the same inputs. The only
allowed differences are:

- Crystal language idioms (method naming, type system, error handling)
- The documented divergences in
  [plans/parity/divergences.md](../plans/parity/divergences.md) and summarized
  in the README's **Differences from Rodney**. A divergence is allowed only
  when Crystal can do it better (generics/macros) or cannot express the Go
  behavior at all. The only current behavioral divergence is:
  - the detached `_proxy` helper runs without `Setsid` (`Process.new` has no
    setsid)

The Porting ledger records **234 rows**: 154 `ported` (85 declarations and all
69 upstream tests), 1 `intentional_divergence` (`setSysProcAttr`), and 79
`missing` (test-file helpers/notes examples newly discovered outside the legacy
scope, plus the six new `TestParseStartArgs_*` function rows). All 146 legacy
curated decisions transferred strictly; the `a842432` baseline refresh and
reviewed promotion are documented in
[plans/parity/baseline-and-tooling.md](../plans/parity/baseline-and-tooling.md).

## Dir Layout

| Path | Purpose |
|---|---|
| `src/main.cr` | Entry point (`Webb::CLI.run(ARGV)`) |
| `src/webb.cr` | Core module: state, asserts, accessibility, downloads, proxy, OS errors |
| `src/cli.cr` | CLI command implementations |
| `src/go_flag_set.cr` | Go `flag.FlagSet` semantics used by the command parsers |
| `src/test.cr` | Scratch entry that prints the `rod` shard version |
| `spec/webb_spec.cr` | Module specs: state, scope, caching, AX, asserts, downloads, uploads (106 examples) |
| `spec/cli_spec.cr` | CLI specs: process contract, `_proxy`, `start`, live browser (139 examples) |
| `spec/spec_helper.cr` | Test helper |
| `vendor/rodney/` | Go source of truth (git submodule) |
| `plans/parity.md` | Curated roadmap: **Where we are**, open work, gate counts, links |
| `plans/parity/` | Current reference pages (baseline/tooling, divergences) |
| `plans/history-*.md` | Completed work by area (CLI, ledger, shard pin) |
| `plans/inventory/` | Porting seed/export manifest, scope, provenance |
| `plans/generated/parity/go/` | Generated reconcile snapshots and report |
| `plans/project/` | Live Porting SQLite ledger (gitignored; seed with `make porting-init`) |
| `porting.json` | Porting roots, store path, planning scope, reconcile paths |
| `CHANGELOG.md` | Release notes for user-visible changes (excluded from rumdl) |
| `lib/` | Installed shard dependencies (gitignored) |
| `temp/` | Temporary files (gitignored) |

## Environment notes

This checkout lives on an exFAT volume, which has one real consequence: macOS
writes AppleDouble `._*` sidecars next to files, and a `._foo_spec.cr` sidecar
breaks Crystal spec discovery. `make format`, `make lint`, `make test`, and
`make clean` strip them first. Git pack operations can also print
`non-monotonic index .../._pack-*.idx`; delete those sidecars with
`find .git -name '._*' -delete`.

The spec suite launches a real headless Chrome. On a loaded machine (`uptime`
above ~20) the `waitstable` timing example, the `wait` late-element example, and
the `download`/`file` browser-parity examples can fail; re-run them in isolation
before treating a failure as a regression. A first `make test` can also lose
Chrome's debug-URL race and pass on the second run.
