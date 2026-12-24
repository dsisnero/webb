# Intentional Divergences

> **Status: current reference** (last updated 2026-12-23). Rationales for the
> ledger's `intentional_divergence` rows and other deliberate differences from
> upstream `simonw/rodney` `main` (`a842432`). The live handoff is
> [plans/parity.md](../parity.md).

## Policy

A behavioral divergence is allowed only when Crystal can do the same thing
better (generics, macros, or another language feature) or Crystal cannot
express the Go behavior at all. Anything else — including convenience
extensions or accidentally different edge behavior — is a port bug and must
match Go instead.

The ledger row that carries this document as its `documentation` reference is
`proc_unix.go::function::setSysProcAttr`.

Removed under this policy:

- `start --show` was already fixed upstream in `d9c0373` (`cmdStart` is
  `ported`).
- The unadvertised `axtree`/`axfind`/`axnode` aliases were removed; only Go's
  hyphenated names dispatch.
- `webb file` no longer expands relative paths with `File.expand_path`; it
  forwards the argument verbatim like Go.
- Broken stdout no longer forces exit 0: the output helpers swallow only EPIPE
  like Go's ignored `fmt` errors, so the command keeps its own exit status.

## Detached `_proxy` helper has no `setsid`

Go's `proc_unix.go::setSysProcAttr` gives the detached `_proxy` helper its own
session (`SysProcAttr{Setsid: true}`). Crystal's `Process.new` has no setsid
option, so Crystal cannot express that half of the helper launch. The helper
still outlives `start`: `start_auth_proxy` spawns it with closed stdin and
`/dev/null` output, so it holds no pipes and the exiting parent does not reap
it; the auth-proxy spec sees its PID alive after the parent exits and gone
after `stop`. Residual difference: a signal to the parent's process group
(Ctrl-C during `start`) reaches the helper too, where Go's Setsid shields it.
Ledger row: `proc_unix.go::function::setSysProcAttr`
(`intentional_divergence`).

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
