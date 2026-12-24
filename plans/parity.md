# Parity Plan — webb

<!--
Curated roadmap for the Crystal port of simonw/rodney. The live per-symbol
ledger is the Porting SQLite store `plans/project/` (gitignored) and its
committed seed/export `plans/inventory/go_baseline.json`; keep this file a
<=200-line handoff. Completed work lives in `plans/history-*.md` (see
**History** below) and is only needed when changing behavior described there.
-->

## Where we are

- **Current focus:** the port is feature-complete against the pin — every
  curated row is `ported` or an intentional divergence. `vendor/rodney` moved
  to `a842432` (two upstream commits): `d9c0373` fixed `start --show` via
  `parseStartArgs`, and `a842432` migrated command argument parsing to Go's
  `flag.FlagSet` (`start`, `reload`, `screenshot`, `ax-tree`, `ax-find`,
  `ax-node`) — ported here with `src/go_flag_set.cr` plus all six new
  upstream `TestParseStartArgs_*` tests. The former `cmdStart` `--show`
  divergence is gone (`cmdStart` is now `ported`). Under the divergence policy
  (Crystal must do it better or cannot express it), the short AX aliases,
  `File.expand_path` upload rewriting, and broken-stdout exit-0 behavior were
  also removed; only `setSysProcAttr`'s missing `setsid` remains a documented
  divergence. `rod` tracks release tag **v0.8.1** with no webb code change
  needed. The parity ledger runs on the canonical **Porting CLI / SQLite**
  workflow (`porting.json`, store `plans/project/`, export
  `plans/inventory/go_baseline.json`). What remains waits on a rodney release.
- **Next up (in order)** — details and commands in **Open work** below:
  1. Re-base / migrate the Porting ledger when `vendor/rodney` moves off
     `a842432` (blocked upstream).
  2. Optional: a Chrome-through-the-proxy example against a real HTTPS origin
     (`_proxy` is proven at the socket level today); do it only if someone asks
     — it is not parity work.
- **Status by area:**
  - `src/webb.cr` (state, asserts, accessibility, downloads): ported.
  - `src/cli.cr` (command implementations): ported command-by-command,
    including `--insecure` over a self-signed HTTPS origin.
  - `spec/webb_spec.cr`: 106 examples. `spec/cli_spec.cr`: 139 examples (22
    process-contract, 3 `_proxy`, 4 `start` session, 110 live-browser). Suite
    total: 245 examples, 0 pending, 0 failures.
  - **Porting ledger:** 234 rows — 154 `ported` (85 declarations + all 69
    upstream tests), 1 `intentional_divergence` (`setSysProcAttr`), 79 `missing`
    (test-file helpers and notes examples newly discovered outside the legacy
    scope, plus the six new `TestParseStartArgs_*` function rows; see
    [baseline and tooling](parity/baseline-and-tooling.md)).
  - **Porting store:** `plans/project/`, project
    `8153c3e62cd485d5a5f12378b06a3fce`, revision 3; seed/export
    `plans/inventory/go_baseline.json` at `a842432`; planning scope inline in
    `porting.json` (mirrored in `plans/inventory/go_scope.json`).
  - **Porting gates (2026-12-23, CLI v0.1.6):** `inventory` 234 rows ·
    `audit --include-tests` ok (234 rows / 234 discovered / 0 errors) ·
    `reconcile --typed --include-tests` `analyzed` (234 mappings, 159 surfaces,
    0 diagnostics; one warning for 5 failed test-provider reports).
  - **Other gates (2026-12-23, rod v0.8.1):** `make format`, `make lint`
    (6 files), `make test` (245 examples), `make build` (CLI), and
    `make docs-lint` all pass.
  - **Docs:** `README.md` and `docs/*.md` re-verified against the built CLI on
    2026-11-20 (every example captured from a live session; README borrows the
    upstream README's wording and adds verified sample output).
    `rumdl check README.md docs/` is clean. `CHANGELOG.md` carries release notes
    for user-visible changes and shard pin moves.
  - **CLI harness:** `spec/cli_spec.cr` builds `src/main.cr` into
    `temp/cli_spec/webb` once. `run_cli` uses an empty `RODNEY_HOME`;
    `run_cli_live` points at `browser_home/state.json`; `state_home`,
    `raw_state_home`, `session_home`, and `owned_browser` set up `stop`,
    `start`, and status scenarios. Chrome runs with `--no-startup-window`, so a
    fresh browser has **zero pages**.
- **Gotchas:**
  - The repo lives on an exFAT volume that grows AppleDouble `._*` sidecars;
    `._foo_spec.cr` breaks spec discovery. `make format|lint|test` and
    `make clean` strip them first.
  - The CLI harness always passes `ROD_CHROME_BIN` so the suite stays offline
    instead of downloading a ~130 MB snapshot. Timeouts that need to expire in a
    spec are shortened with `ROD_TIMEOUT` (e.g. `"0.5"`), the same variable
    rodney reads; pass it through `CLISpecHarness#run(..., env: ...)`.
  - `_proxy` is a raw `TCPServer`, not an `HTTP::Server`; see
    [baseline and tooling](parity/baseline-and-tooling.md) for why.
  - `shard.yml` tracks rod tag `0.8.1` (locked at `0.8.1`); the pin history is
    in `plans/history-shard.md`.
  - Suite runtime tracks host load (`uptime`): ~40 s idle, minutes at load > 20.
    Chrome launch retries three times because it intermittently loses the
    debug-URL race under load.
  - Go `flag.FlagSet` semantics live in `src/go_flag_set.cr` (single/double
    dashes, `=value`, bools not consuming the next arg, stop at first
    positional/`--`, Go error text). Use it for any newly ported flag parser
    instead of hand-rolled loops.
- **Last port commit:** `port: adopt Go flag.FlagSet argument parsing` (with
  `vendor/rodney` `a842432`); details in [history-cli](history-cli.md).

## How features are sliced

Each checklist item is **one feature = one commit**, sized so it:

1. changes one behavior area only — one CLI flag, one command, one harness
   piece, one ledger migration;
2. lands its spec in the same commit (red → green), never after;
3. updates ledger rows through the Porting CLI (or keeps them reviewed), then
   runs `make porting-export` and the porting gates;
4. stays reviewable in one sitting and revertible on its own.

If an item needs a second area, split it into two items instead of widening it.
Do not batch items: a commit that closes two checkboxes is two features.

## Queue

No per-row porting work is queued: every legacy curated row is `ported` or an
intentional divergence, `type` included. What remains is the **Open work** list
below — one item blocked on a rodney release plus one optional, non-parity
idea. Nothing there is actionable until upstream rodney moves. New port work
only appears when `vendor/rodney` moves off `a842432`; `plans/history-cli.md`
records how each closed block got there.

Gates first, always:

```bash
make format && make lint && make test && make build &&
  make porting-inventory && make porting-audit && make porting-reconcile
```

Known flakes, not regressions: `waitstable`'s timing example
(`waits about a second for DOM stability`), the `wait` late-element example
(its 2s reveal can beat a heavily loaded `open`), and the `download`/`file`
browser parity examples fail under host load and pass on a re-run or in
isolation. A live example can also lose Chrome's debug-URL race on the first
run of `make test` and pass on the second. Check `uptime` before believing a
red.

## Open work

Ordered; take the first unchecked item. Each is one commit with its gates.
Nothing here is actionable today: item 1 waits on `vendor/rodney` moving off
`a842432`, and item 2 is optional, non-parity work.

- [ ] **Re-base / migrate the Porting ledger on a pin change** — blocked until
      `vendor/rodney` moves off `a842432`: use the Porting skill's reviewed
      `vendor-diff` / `refresh` / `migrate` workflow, then re-verify changed
      rows and export `plans/inventory/go_baseline.json`; never append rows
      across releases.
- [ ] **Optional (not parity work):** drive Chrome through `_proxy` to a real
      HTTPS origin. `_proxy` is proven at the socket level by three socket-level
      examples; a browser-level example would exercise `--proxy-server` end to
      end, at the cost of a network dependency in the suite.

## Done (no action)

Reference for what is already ported; do not re-open without a divergence:

- Test harness: Go `TestMain` (one headless Chrome + six fixture routes) is
  `AXSpecEnv` in `spec/webb_spec.cr`.
- Parity workflow: the Porting SQLite ledger, seed/export manifest, planning
  rules and generated snapshots; provenance is in
  [baseline and tooling](parity/baseline-and-tooling.md).
- File uploads: `TestFile_SetFileOnInput` and `TestFile_MultipleFiles` are the
  `.file browser parity` examples.
- AX tree/find/node, assert family, argument parsing, state-dir resolution,
  data-URL/download helpers, and scope flags: 60 legacy ported test rows.
- `TestParseStartArgs_*` (all 6 upstream tests) map to
  `spec/webb_spec.cr` `.parse_start_args`; the new
  `parseStartArgs`/`findUnknownFlag` declaration rows are `ported`.
- `--insecure` over self-signed HTTPS: both upstream subtests are the
  `--insecure with a self-signed certificate` examples. The ledger includes all
  69 upstream tests.
- Exported Go API surface: `State` with matching JSON keys.

## Plan pages

- [Baseline and tooling](parity/baseline-and-tooling.md) — **current
  reference**: baseline counts, Porting ledger adoption, structural
  divergences, guardrails, archived legacy tooling notes.
- [Intentional divergences](parity/divergences.md) — **current reference**:
  rationale and documentation reference for the `intentional_divergence` rows
  and other deliberate differences.
- [`history-cli.md`](history-cli.md) — completed command entries.
- [`history-ledger.md`](history-ledger.md) — ledger/tooling history (pre-Porting
  workflow).
- [`history-shard.md`](history-shard.md) — rod pin history and shard fixes.
