# Intentional Divergences

> **Status: current reference** (last updated 2026-12-23). Rationales for the
> ledger's `intentional_divergence` rows and other deliberate differences from
> upstream `simonw/rodney` `v0.4.0` (`9e7ae93`). The live handoff is
> [plans/parity.md](../parity.md).

The ledger rows that carry this document as their `documentation` reference:
`main.go::function::cmdStart` and `proc_unix.go::function::setSysProcAttr`.
Other documented behavioral differences below are pinned by specs and notes on
their `ported` rows.

## `webb start --show` accepted

Upstream's `help.txt` advertises `--show`, but `cmdStart`'s validation loop
accepts only `--insecure`/`-k`, so `rodney start --show` exits 2 with
`unknown flag: --show`. Crystal accepts the flag (and keeps `[--show]` in its
own unknown-flag usage line). Pinned by `spec/cli_spec.cr` → "accepts --show,
which upstream advertises but rejects". Ledger row: `main.go::function::cmdStart`
(`intentional_divergence`).

## `webb axtree`/`axfind`/`axnode` aliases

These are accepted as unadvertised command aliases; Go only knows the
hyphenated command names. The usage text uses Go's hyphenated names.

## Broken stdout exits 0

A broken stdout is silent but exits 0: Crystal raises `IO::Error` on an EPIPE
write, so `src/main.cr` turns it into `exit 0` instead of finishing the command
like Go (whose ignored `fmt` errors keep the command's own status). Pinned by
`spec/cli_spec.cr` → "finishes normally when stdout is closed, like Go's
ignored SIGPIPE". This is the residual divergence on Go's
`main.go::function::init` (SIGPIPE handling).

## Detached `_proxy` helper has no `setsid`

Go's `proc_unix.go::setSysProcAttr` gives the detached `_proxy` helper its own
session (`SysProcAttr{Setsid: true}`). Crystal's `Process.new` has no setsid
option, and `start_auth_proxy` spawns the helper with closed stdin and
`/dev/null` output, so it already outlives `start`; the auth-proxy spec sees its
PID alive after the parent exits and gone after `stop`. Residual difference: a
signal to the parent's process group (Ctrl-C during `start`) reaches the helper
too, where Go's Setsid shields it. Ledger row:
`proc_unix.go::function::setSysProcAttr` (`intentional_divergence`).

## `webb file` expands relative paths

`webb file` resolves the upload path with `File.expand_path` before handing it
to Chrome, so a relative path works from any cwd; Go forwards `args[1]`
verbatim and Chrome resolves it against its own process. Pinned by
`spec/cli_spec.cr` → "sets a file input and echoes the argument" (the file
lives in the harness workdir, which is not Chrome's cwd).

## Shard patches

`lib/rod/` carries local patches against `dsisnero/rod`; each deliberate
divergence is documented in `shard_issues/` with a reproducible case. No open
shard gaps and `shard_issues/` is empty: `select_all_text` selecting a document
Range instead of Go's `this.select()` (which made `input` append and `clear` a
no-op) landed as rod `35d540d`, `Page#wait_stable` runs `WaitRequestIdle` (rod
`c459108`), the managed download strips its archive root on exFAT (rod
`5e6a630`, an intentional exFAT-only shim recorded in the shard's own
`plans/parity.md`), and `IdleCounter#wait` returns cleanly when its context is
cancelled (rod `7356dd8`).
