# Changelog

All notable changes to this project. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and the project
follows [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

`webb` is a Crystal port of [Rodney](https://github.com/simonw/rodney), and the
Go source in `vendor/rodney` is the behavior contract. Entries here describe the
port and its shard, not upstream releases: every command, flag, output line,
exit code, and error string matches upstream `a842432` (two commits after
`v0.4.0`) except the documented
[differences](README.md#differences-from-rodney).

## [Unreleased]

### Changed

- Tightened the divergence policy to match Go unless Crystal can do it better
  (generics/macros) or cannot express it. Removed the unadvertised
  `axtree`/`axfind`/`axnode` aliases, stopped rewriting upload paths with
  `File.expand_path`, and replaced the broken-stdout exit-0 wrapper with output
  helpers that swallow only EPIPE like Go's ignored `fmt` errors, so a closed
  stdout preserves the command's own exit status. Only the detached `_proxy`
  helper's missing `setsid` remains documented (Crystal's `Process.new` cannot
  set the session). `cmdFile`/`init` ledger notes updated.
- Moved `vendor/rodney` from `v0.4.0` (`9e7ae93`) to `a842432`: upstream fixed
  `start --show` (`d9c0373`) and migrated command argument parsing for `start`,
  `reload`, `screenshot`, `ax-tree`, `ax-find`, and `ax-node` to Go's
  `flag.FlagSet` (`a842432`). Webb now matches those parsers, including
  single/double-dash flags, `=value` forms, bool flags not consuming the next
  argument, flag parsing stopping at the first positional or `--`, Go's
  `flag needs an argument`/`invalid value` error text for ints, and
  `findUnknownFlag` unknown-flag messages. The `start --show` intentional
  divergence is gone (`cmdStart` is `ported`); only the detached `_proxy`
  helper's missing `setsid` remains an `intentional_divergence`. Added
  `src/go_flag_set.cr` and ported all six upstream `TestParseStartArgs_*`
  tests (suite now 245 examples). The Porting ledger was refreshed to 234 rows
  at `a842432` via the reviewed `vendor-diff`/`refresh`/`migrate` workflow;
  provenance is in `plans/generated/parity/go/refresh-a842432/` and
  [plans/parity/baseline-and-tooling.md](plans/parity/baseline-and-tooling.md).

- Migrated the parity ledger from the legacy Forge/TSV workflow to the
  canonical `dsisnero/porting` (`porting-parity`) CLI. `porting.json` now
  configures the SQLite store `plans/project/` (gitignored), the committed
  seed/export `plans/inventory/go_baseline.json`, `plans/parity_rules.yml`, and
  the generated snapshots under `plans/generated/parity/go/`. The 146 legacy
  curated decisions transferred strictly through the reviewed import workflow
  (the combined `main.go::function::init` row was split into its two occurrence
  IDs in `plans/inventory/go_port_inventory.reviewed.tsv`; report at
  `plans/inventory/go_import_report.json`). The ledger has 220 rows: 145
  `ported`, 2 `intentional_divergence` (now carrying the documentation
  reference `plans/parity/divergences.md`), and 73 `missing` newly discovered
  test-file helpers/notes examples. The old `scripts/` wrappers and
  `go_source_parity.tsv` / `go_test_parity.tsv` snapshots were retired; the
  frozen legacy TSV remains as provenance. New Makefile targets:
  `porting-inventory`, `porting-audit`, `porting-reconcile`, `porting-export`,
  `porting-worklist`, `porting-init`, `porting-baseline`. Docs/plans updated
  for the Porting workflow (the live plan is now under 200 lines, with
  references split into `plans/parity/`).
- Returned the `rod` pin to tag tracking: `shard.yml` now pins `version: 0.8.1`
  (`shards update rod`), which covers the `select_all_text` and `wait_stable`
  fixes the port needed. Seven commits since `0b42a3a`, no CLI change needed:
  `Browser#must_page` joins variadic URL parts with `/`, the default logger
  renders Go's `[rod]` timestamped format, and element/mouse input trace spans
  match go's ordering and formats (webb calls no `must_*` method and has no
  trace flag). The lock also picked up `ameba` 1.7.1. Pin history:
  [plans/history-shard.md](plans/history-shard.md).
- Moved the `rod` pin from `04403b0` to `0b42a3a` (`shards update rod`). Three
  additive upstream commits, no CLI change needed. The shard gains the last `!`
  aliases (`Rod::Util::Launcher.resolve_url!` / `new_managed!`,
  `Launcher#client!`, and `Pool#get!`), each routing to the same `must_*`
  helper; `webb` calls no `must_*` method (it uses the non-bang methods and
  renders Go's messages from rescued errors), so the aliases are unused here.
  The other two commits rewrite the shard's own examples and narrow its example
  rebuild triggers — build tooling only. Pin history:
  [plans/history-shard.md](plans/history-shard.md).
- Moved the `rod` pin from `7063829` to `04403b0` (`shards update rod`).
  Sixteen upstream commits, no CLI change needed; the suite stayed green.
  Element-level CDP requests (`describe`, `shape`, `scroll_into_view`,
  `set_files`, `shadow_root`) now carry the element's own context, a refreshed
  `<iframe>` element stays on the parent page, `interactable` reports a failed
  coverage check as an error again instead of swallowing Chrome's cross-JS-world
  message, `input_time`/`input_color`/`contains_element` evaluate go-rod's
  shared JS helpers, `Element#screenshot` always sends `quality` and omits an
  empty `format`, `Browser#page` forwards go's creation options, and `pdf`'s
  stream close surfaces CDP errors while keeping a chunk that arrives with
  `eof`. Pin history: [plans/history-shard.md](plans/history-shard.md).

## [0.1.0] - 2026-11-23

First complete port of Rodney `v0.4.0` (`9e7ae93`): 43 public commands plus the
hidden `_proxy` helper, with upstream's flags, output, exit codes, and error
text. Every curated row in the parity inventory is `ported` or a documented
divergence.

### Added

- **Browser lifecycle:** `start` (headless Chrome by default, `--show` for a
  visible window, `--insecure`/`-k` to ignore certificate errors), `connect` to
  an existing debug port, `stop`, and `status`. `start` prints upstream's two
  lines and leaves Chrome running after the CLI exits.
- **Navigation:** `open`, `back`, `forward`, `reload` (`--hard` bypasses the
  cache), and `clear-cache`.
- **Page info:** `url`, `title`, `html` with an optional selector, `text`,
  `attr`, and `pdf`.
- **Interaction:** `js`, `click`, `input`, `clear`, `select`, `submit`,
  `hover`, `focus`, `file` (a path, or `-` for stdin), and `download` (`-` for
  stdout, otherwise a filename inferred from the URL path, or the MIME type for
  `data:` URLs).
- **Waiting:** `wait` for an element, `waitload`, `waitstable` (upstream's
  one-second `MustWaitStable`), `waitidle`, and `sleep`.
- **Screenshots:** `screenshot` with `-w`/`-h` viewport sizing (full page by
  default) and `screenshot-el` for an element's box.
- **Tabs:** `pages`, `page`, `newpage`, and `closepage`.
- **Element checks:** `exists`, `visible`, `count`, and `assert` (truthy or
  equality with `-m`), each with upstream's exit-code contract.
- **Accessibility:** `ax-tree` (`--depth`), `ax-find` (`--name`, `--role`), and
  `ax-node`, with `--json` output and upstream's tree formatting.
- **Sessions:** global state in `~/.rodney/`, directory-scoped `--local` state
  in `./.rodney/`, auto-detection between them, and the `RODNEY_HOME` override.
- **Authenticated proxies:** `start` detects proxy credentials from
  `HTTPS_PROXY`/`HTTP_PROXY` and their lowercase forms, launches the local
  forwarding helper, and cleans it up on `stop`; plain HTTP and `CONNECT`
  tunneling both work.
- **Parity tooling:** tree-sitter inventory gates (`make inventory`) over the
  pinned upstream source, the curated ledger in
  [plans/inventory/](plans/inventory/), and `make parity-verify` against the
  installed parity skill.

### Compatibility notes

- Output and failure text follow Go, including `*PathError` phrasing for OS
  failures in `file`/`pdf`/`download`/`screenshot` and SIGPIPE tolerance, so
  `webb ... | head` exits like upstream.
- Seven intentional divergences are documented in the README: the binary name,
  `start --show`, the unadvertised `axtree`/`axfind`/`axnode` aliases, relative
  upload paths, closed-stdout status, the `_proxy` detach without `Setsid`, and
  Go-shaped `File.write` causes.

### Tests

- 239 examples (100 library, 139 CLI harness: 22 process contracts, 3 `_proxy`,
  4 `start` session, and 110 live-browser) against a real Chrome via
  `ROD_CHROME_BIN`, all ported from upstream's tests or characterization specs
  written where upstream's assertions could not survive translation.
