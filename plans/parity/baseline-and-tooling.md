# Baseline and Tooling

> **Status: current reference** (last updated 2026-12-23). Baseline counts,
> Porting ledger adoption provenance, accepted structural divergences and
> guardrails. The live handoff is [plans/parity.md](../../plans/parity.md).

## Baseline

| Metric | Value |
|---|---|
| Porting ledger rows | 220 rows: 145 `ported` (82 declarations + 63 tests) + 73 `missing` (newly discovered test-file helpers and notes examples; see below) + 2 `intentional_divergence` |
| Legacy ledger | 146 rows in `plans/inventory/go_port_inventory.tsv` (83 declarations + 63 tests); the combined `init` row became two occurrence rows during import (147 reviewed rows) |
| Porting CLI | `v0.1.6` verified via the installed `porting-parity` resolver; capabilities: `native_discovery`, `typed_extraction`, `sqlite`, `typed_reconcile`, `process_backend`, `process_verification` all true; protocol v1 |
| Porting store | `plans/project/` (gitignored), project `ba372b3e26d6bc048521ef1f01c464ef`, revision 0 |
| Export / seed | `plans/inventory/go_baseline.json` (220 rows); planning scope inline in `porting.json`, mirrored in `plans/inventory/go_scope.json` |
| Audit (`--include-tests`) | PASS: 220 rows, 220 discovered, 0 missing, 0 stale, 0 errors, 0 warnings |
| Typed reconcile (`--include-tests`, `--target-include src`) | status `analyzed`, 220 mappings (74 matched, 2 ambiguous, 144 unmapped_source), 151 surfaces, 0 diagnostics; one warning (4 test-provider reports failed) |
| Crystal specs | 2 files, 239 examples, 0 failures, 0 pending (2026-12-23) |

The 73 `missing` rows are declarations the Porting CLI discovered outside the
legacy curated scope: all 63 `main_test.go::function::Test*` rows (the legacy
ledger tracked only their `::test::` counterparts), 7 `main_test.go` fixture
handlers (`handle*`, `navigateTo`), `main_test.go::type::testEnv`, and the two
`notes/gvisor-screenshots/screenshot_test.go` helpers. They are not unported
commands; `worklist` lists them as structural gaps if the scope is widened.

The port is at **functional parity** for all exported Go APIs and all Go tests.

## Porting ledger adoption (2026-12-23)

The legacy curated TSV was adopted through the canonical `porting-parity`
import-repair workflow:

- Fresh full-scope baseline (tests included): `plans/inventory/go_baseline.json`
  at the time of import, 220 rows, SHA-256
  `4bcca3b9174e70d5671b8e9fc80ee6818fe4833f16fdf041c3c7eb37d984033f`.
- Frozen legacy ledger: `plans/inventory/go_port_inventory.tsv`, 146 rows,
  SHA-256
  `54c48604d7e09552dd3320c87d6a4e0a010c38b414920584df1482681d7cd2cc`.
- First strict `import --require-complete` transferred 145/146 rows. The one
  unmatched row was `main.go::function::init`: Go declares two `init`
  functions, the baseline gives them distinct occurrence IDs, and the legacy
  row already recorded both implementations in one decision. The reviewed copy
  `plans/inventory/go_port_inventory.reviewed.tsv` splits that row into the two
  occurrence IDs with the same status, references and notes (SHA-256
  `f8d13ab90c4c98bdbd686863ea3c89ec325de361002fb7051adac2fb9b731cd7`). The
  full reviewed input then completed strictly with `migration_complete: true`,
  147/147 rows transferred, 0 conflicts, 0 unmatched.
- Reviewed intermediate seed: `plans/inventory/go_baseline.merged.json`;
  persistent import report: `plans/inventory/go_import_report.json` (input
  hashes, row mapping evidence, provenance). Path/kind changes (`class` → `type`,
  `const` → `constant`) matched automatically by path/symbol; declaration-ID
  `crystal_refs` were split into a `path` implementation reference plus a
  `target_symbol` reference.
- Temporary store audit exposed the two `intentional_divergence` rows
  (`main.go::function::cmdStart`, `proc_unix.go::function::setSysProcAttr`)
  missing a documentation reference. They were repaired through `porting
  update` in the temporary store by adding `plans/parity/divergences.md` as a
  documentation reference (not by downgrading statuses), then exported and
  compared with the seed: same 220 IDs, statuses and notes; only those two rows
  gained the documentation reference.
- Live store seeded from the exported manifest (`plans/porting_init.json`),
  then `make porting-inventory`, `make porting-audit`, and
  `make porting-reconcile` were run; the adopted store passed and `porting.json`
  records the reconciliation paths. A fresh export matches the committed
  manifest byte-for-byte.
- Rules (`plans/parity_rules.yml`): `match_owner: true`, `match_inherited: true`.
  The legacy TSV and old parity snapshots/scripts are retired; the frozen TSV,
  reviewed copy, merged seed and import report are retained only as provenance
  and are not gate inputs.

## Structural divergences (accepted idioms, no action)

- `_proxy` is a raw `TCPServer`, not an `HTTP::Server`, because Go hijacks
  CONNECT (`main.go:1930-1943`) and Crystal's server cannot hand a connection
  back. Do not "simplify" it into `HTTP::Server`; that is what produced the old
  501.
- OS-error fatals (cmdFile's stat branch and the wrapped `File.write` fatals in
  `pdf`, `download`, and `screenshot`) print Go's `*PathError` text through
  `Webb.go_path_error` (`stat <path>: no such file or directory`). Do not revert
  to `ex.message` there: Crystal's phrasing is
  `Unable to get file info: '<path>': No such file or directory`.
- `webb axtree`/`axfind`/`axnode` still work as unadvertised aliases (Go
  rejects them as unknown commands); the usage text uses Go's hyphenated names.
- The documented behavioral divergences (and their pinned specs) live in
  [divergences.md](divergences.md).

## Guardrails

- The Porting SQLite store `plans/project/` is the live ledger (ignored in Git);
  `plans/inventory/go_baseline.json` is the committed seed and reviewable
  export. Change the store through the CLI and run `make porting-export`; never
  hand-edit the export to change status.
- Do not weaken Go tests or fixtures to make Crystal green.
- Do not add ledger rows for Go-only tooling as `ported`; use `porting update`
  with `intentional_divergence` (notes + documentation reference) or `skipped`
  (notes).
- Ledger statuses accepted by `porting audit`: `missing`, `in_progress`,
  `partial`, `ported`, `skipped`, `intentional_divergence`. `ported` comes from
  `porting complete` (or is preserved from the reviewed import); `skipped` and
  `intentional_divergence` require notes, and `intentional_divergence` also
  requires a documentation reference. `audit` validates every reference path.
- `make porting-reconcile` is advisory typed mapping; `make porting-audit` is
  the hard shape/drift gate. Never weaken either gate or edit baseline/export
  by hand instead of reviewing a migration.
- When the upstream pin moves, use the skill's reviewed `vendor-diff` /
  `refresh` / `migrate` workflow instead of appending rows across versions.
- The manifest/scope kinds are canonical (`type`, `constant`, `function`,
  `test`, ...); `--include-tests` adds test declarations. `plans/project/` is
  ignored, and `plans/parity.md` stays within **200 lines / 16,000 UTF-8 bytes**.

## Archived legacy tooling notes

Before the Porting migration this repo used the Forge
`cross-language-crystal-parity` skill with three TSV manifests
(`go_port_inventory.tsv`, `go_source_parity.tsv`, `go_test_parity.tsv`), their
`.metadata.json` sidecars, and forwarding wrappers in `scripts/`. Discovery ran
through Chiasmus tree-sitter (`PARITY_DISCOVERY_BACKEND=chiasmus-tree-sitter`,
`PARITY_PARSER=tree-sitter`) with `# kinds=` headers; the curated ledger used
`path::kind::symbol` refs and the source/test snapshots were separate. Those
scripts and the source/test snapshots were retired in the Porting migration;
[history-ledger.md](../history-ledger.md) preserves how that workflow got its
shape.
