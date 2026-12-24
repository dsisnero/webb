# Baseline and Tooling

> **Status: current reference** (last updated 2026-12-23). Baseline counts,
> Porting ledger adoption provenance, accepted structural divergences and
> guardrails. The live handoff is [plans/parity.md](../../plans/parity.md).

## Baseline

| Metric | Value |
|---|---|
| Upstream pin | `vendor/rodney` `a842432246f39775ccb14f0de72565b2c216b5b6` (`v0.4.0-2-g`, two commits after `v0.4.0`: `--show` fix and Go `flag.FlagSet` argument parsing) |
| Porting ledger rows | 234 rows: 154 `ported` (85 declarations + 69 tests) + 79 `missing` (newly discovered test-file helpers/notes examples and the 6 new `TestParseStartArgs_*` function rows; see below) + 1 `intentional_divergence` |
| Legacy ledger | 146 rows in `plans/inventory/go_port_inventory.tsv` (83 declarations + 63 tests); the combined `init` row became two occurrence rows during import (147 reviewed rows) |
| Porting CLI | `v0.1.6` verified via the installed `porting-parity` resolver; capabilities: `native_discovery`, `typed_extraction`, `sqlite`, `typed_reconcile`, `process_backend`, `process_verification` all true; protocol v1 |
| Porting store | `plans/project/` (gitignored), project `8153c3e62cd485d5a5f12378b06a3fce`, revision 3 |
| Export / seed | `plans/inventory/go_baseline.json` (234 rows); planning scope inline in `porting.json`, mirrored in `plans/inventory/go_scope.json` |
| Audit (`--include-tests`) | PASS: 234 rows, 234 discovered, 0 missing, 0 stale, 0 errors, 0 warnings |
| Typed reconcile (`--include-tests`, `--target-include src`) | status `analyzed`, 234 mappings (76 matched, 2 ambiguous, 156 unmapped_source), 159 surfaces, 0 diagnostics; one warning (5 test-provider reports failed) |
| Crystal specs | 2 files, 245 examples, 0 failures, 0 pending (2026-12-23) |

The 79 `missing` rows are declarations the Porting CLI discovered outside the
legacy curated scope: all 69 `main_test.go::function::Test*` rows (the legacy
ledger tracked only their `::test::` counterparts, including the six new
`TestParseStartArgs_*` functions), 7 `main_test.go` fixture handlers (`handle*`,
`navigateTo`), `main_test.go::type::testEnv`, and the two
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
- Rules (`plans/parity_rules.yml`): `match_owner: true`, `match_inherited: true`.
  The legacy TSV and old parity snapshots/scripts are retired; the frozen TSV,
  reviewed copy, merged seed and import report are retained only as provenance
  and are not gate inputs.

## Vendor baseline refresh (`a842432`, 2026-12-23)

After pulling `vendor/rodney` to `a842432` (`d9c0373` + `a842432`):

- Kept the previous 220-row export as
  `plans/inventory/go_baseline.prev.json` (SHA-256
  `7d1fff5de7366aede8dd151335dd31ceb151e7eb4dfd5d4bdcd39b0f13111707`).
- Ran `porting vendor-diff --from 9e7ae93 --to a842432 --include-tests
  --include-added --emit-refresh plans/generated/parity/go/refresh-a842432/`
  and applied the generated scope/refresh block with `porting scope --from`.
  The refresh artifacts (`old_manifest.json`, `new_manifest.json`,
  `proposal.json`, `scope.json`, `migrate-request.json`, `stale-completion.json`)
  are committed under `plans/generated/parity/go/refresh-a842432/`.
- The refresh reported 218 survivors, 2 retirements (the old `init` occurrence
  IDs re-keyed because the source spans moved), and 16 additions (2 new
  `init` occurrence IDs, `parseStartArgs`, `findUnknownFlag`, and 6
  `TestParseStartArgs_*` functions + 6 test rows). A temporary
  `reviewed_migration` store was seeded from the previous export and migrated
  with explicit reviewed mappings for both `init` occurrence pairs; the merged
  decisions were exported and verified against the seed.
- Upstream `d9c0373` resolved the former `cmdStart` `--show` divergence, and the
  new declarations/tests were ported in this branch. Since Porting CLI v0.1.6
  cannot reassign terminal `intentional_divergence` or newly added rows to
  `ported` through ordinary `update` without a completion policy, the promotion
  was recorded as a full reviewed TSV import over the fresh 234-row baseline:
  `plans/inventory/go_a842432_reviewed.tsv` (155 non-missing decisions,
  SHA-256 `2e9528d0a7910b630f213a06785ce8675ab55b83581fc74e2d81e73927df1841`),
  report `plans/inventory/go_a842432_import_report.json` (`migration_complete:
  true`, 155/155 transferred), and merged seed
  `plans/inventory/go_a842432_baseline.merged.json` (SHA-256
  `ca606bb6fe7d04392a1726f7e3b1cb0204849ccb5064f16ad01adad2134d4873`). The
  live store was re-seeded from that manifest, then note-only `update` calls
  refreshed the `cmdFile` and `init` prose (store revision 3, final export
  SHA-256 `6f29321525891d0f6fa4087a9f479cdc338c0ba1dfdfb1a8e61f81387deb1f19`);
  `plans/porting_init.json` seeds fresh clones from the final export.
- `cmdStart` now has no documentation reference and `ported` status;
  `proc_unix.go::function::setSysProcAttr` remains the sole
  `intentional_divergence` row and keeps its reference to
  [divergences.md](divergences.md).

## Structural choices and divergence policy

A behavioral divergence is allowed only when Crystal can do it better
(generics/macros) or cannot express the Go behavior at all; convenience
extensions and accidental differences are port bugs. The only remaining
behavioral divergence is the detached `_proxy` helper's missing `setsid`
(Crystal's `Process.new` has no setsid option), documented with its pinned spec
in [divergences.md](divergences.md).

- `_proxy` is a raw `TCPServer`, not an `HTTP::Server`, because Go hijacks
  CONNECT (`main.go:1930-1943`) and Crystal's server cannot hand a connection
  back. This is a structural parity choice, not a behavioral divergence. Do
  not "simplify" it into `HTTP::Server`; that is what produced the old 501.
- OS-error fatals (cmdFile's stat branch and the wrapped `File.write` fatals in
  `pdf`, `download`, and `screenshot`) print Go's `*PathError` text through
  `Webb.go_path_error` (`stat <path>: no such file or directory`). That is
  parity for Go's wording; do not revert to `ex.message` there: Crystal's
  phrasing is `Unable to get file info: '<path>': No such file or directory`.
- `src/go_flag_set.cr` mirrors the subset of Go's `flag.FlagSet` semantics used
  by rodney (`start`, `reload`, `screenshot`, `ax-tree`, `ax-find`, `ax-node`):
  single/double dashes, `=value` forms, bool flags not consuming the next arg,
  parsing stopping at the first positional or `--`, and Go's error text. It is
  an implementation mirror of the Go stdlib, not a copied parity library.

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
