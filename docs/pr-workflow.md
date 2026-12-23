# PR Workflow

## Before Submitting

Run all quality gates. All must pass with zero errors:

```bash
make format            # Crystal formatter check — must not modify any files
make lint              # Ameba lint — must report "No issues found"
make test              # Crystal specs — all must pass (239 examples)
make build             # Compile the CLI to bin/webb
make porting-inventory # Porting ledger read
make porting-audit     # Porting audit — no stale, missing or invalid rows
make porting-reconcile # Typed reconciliation (advisory, 0 diagnostics)
make docs-lint         # rumdl check README.md docs/ (skipped when rumdl is absent)
```

The porting targets need the installed `porting-parity` skill and a verified
`porting` CLI (the Makefile resolves it; see `AGENTS.md`). A fresh clone seeds
the ignored store `plans/project/` with `make porting-init`.

## PR Body Template

Each PR should include:

1. **Upstream reference**: The Go function(s) or test(s) this PR ports/affects
   (e.g., `vendor/rodney/main.go:1234-1290`)
2. **Parity evidence**: What behavior was verified against the Go
   implementation, and the red proof if a divergence was fixed
3. **Files changed**: Brief summary of each modified file
4. **Testing**: Which spec cases cover this change
5. **Divergences**: Any intentional difference, linked to
   `plans/parity/divergences.md`

Example:

```text
## Upstream reference
Ports command entry points from vendor/rodney/main.go:684-707 (cmdPDF).

## Files changed
- src/cli.cr: cmd_pdf now wraps generate/write failures with Go's fatals
- spec/cli_spec.cr: live PDF example plus an unwritable-path example

## Testing
2 new examples: `Saved cli-spec.pdf (<n> bytes)` with the file starting %PDF,
and `error: failed to write PDF: open <path>: no such file or directory`.

## Divergences
None. The write cause uses Webb.go_path_error, which reproduces Go's
*PathError text.
```

## Porting Ledger Update

Change ledger decisions through the `porting` CLI — never by editing
`plans/inventory/go_baseline.json` by hand:

- Record implementation and test references with `porting update` (or
  `porting complete` once verification evidence exists)
- Use `intentional_divergence` only with a matching entry in
  `plans/parity/divergences.md` (plus a spec that pins it) and a documentation
  reference in the row
- `partial` is reserved for a real gap; the current baseline has none
- `notes` carry the Go line range, the observed contract, and the covering
  examples

Then export the store, refresh `plans/parity.md`'s **Where we are** block, and
run the porting gates:

```bash
make porting-export   # plans/inventory/go_baseline.json from plans/project/
make porting-audit    # Report gaps/drift
make porting-reconcile
```

## Commit Message Convention

Follow `AGENTS.md`. Start with `port:` for behavior work and `docs:` for
plan/doc-only changes, then the upstream revision:

```text
port: <one-line feature name>

- what changed and why (the Go contract, line ranges)
- spec: red first (the failing observation), then green
- coverage: which examples pin it
- ledger: <rows> -> <status> (updated via porting, exported)
- plans: <where we are / next up>
- divergences: <any, linked to plans/parity/divergences.md>

Gates: make format pass; make lint pass; make test N examples, 0 failures;
make build; porting-inventory/audit/reconcile pass (220 rows, 0 diagnostics).

Upstream: simonw/rodney v0.4.0 (9e7ae93900bcb5316d02623706bc8861feec836f)
```

One feature per commit. A commit that closes two checklist items is two commits.

## Review Checklist

- [ ] All quality gates pass (`make format lint test build porting-inventory
      porting-audit porting-reconcile`)
- [ ] Behavior matches Go implementation (tested manually or via spec)
- [ ] Red proof recorded for every behavior change
- [ ] No intentional behavior changes without a `plans/parity/divergences.md`
      entry and a spec
- [ ] New code follows coding guidelines in `docs/coding-guidelines.md`
- [ ] Porting ledger updated and exported, `make porting-audit` clean
- [ ] Exit codes follow convention (0/1/2)
- [ ] No commented-out code or debug prints

## Continuous Integration

There is no workflow committed under `.github/` yet, so the gates above run
locally (and in whatever CI a fork wires up). `make test` needs a real Chrome
plus the exFAT-safe sidecar cleanup that the Makefile targets already perform;
the porting targets additionally need the `porting-parity` skill installed and
`plans/project/` initialized with `make porting-init`. If you add CI, run the
same gates in order.
