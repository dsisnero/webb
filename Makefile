# Parity runs through the porting-parity skill and its versioned CLI. Resolve
# the verified binary with the skill's resolver unless PORTING_BIN is set.
PORTING_SKILL_DIR ?= $(HOME)/.config/opencode/skills/porting-parity
define run_porting
	@bin="$(PORTING_BIN)"; \
	if [ -z "$$bin" ]; then bin="$$(sh "$(PORTING_SKILL_DIR)/scripts/resolve.sh")"; fi; \
	"$$bin" $(1)
endef

.PHONY: install update sidecars format lint test build porting-inventory porting-audit porting-reconcile porting-export porting-worklist porting-init porting-baseline docs-lint clean

install:
	shards install

update:
	shards update

# exFAT/network volumes grow AppleDouble `._*` sidecars; a `._foo_spec.cr`
# sidecar breaks Crystal test discovery, so strip them before local gates.
sidecars:
	@find . -maxdepth 1 -name '._*' -type f -delete
	@find src spec plans scripts docs -name '._*' -type f -delete 2>/dev/null || true

format: sidecars
	crystal tool format --check

lint: sidecars
	ameba --fix
	ameba

test: sidecars
	crystal spec

build:
	@mkdir -p bin
	crystal build src/main.cr -o bin/webb

# Porting SQLite workflow: `plans/project/` is the live ledger (gitignored),
# `plans/inventory/go_baseline.json` is the seed/reviewable export, and the
# planning scope is inline in `porting.json` (mirrored in go_scope.json).
porting-inventory: sidecars
	$(call run_porting,inventory --config porting.json)

porting-audit: sidecars
	$(call run_porting,audit --config porting.json --language go --include-tests)

porting-reconcile: sidecars
	$(call run_porting,reconcile --typed --config porting.json --source-language go --include-tests --target-include src)

porting-export: sidecars
	$(call run_porting,export --config porting.json --out plans/inventory/go_baseline.json)

porting-worklist: sidecars
	$(call run_porting,worklist --config porting.json --limit 20)

porting-init: sidecars
	$(call run_porting,initialize --config porting.json --request plans/porting_init.json)

# Fresh discovery baseline only; never overwrite the live export with it.
porting-baseline: sidecars
	$(call run_porting,baseline --config porting.json --language go --include-tests --out temp/go_baseline.discovery.json)

# Markdown lint for the user-facing docs (.rumdl.toml). Optional locally: skip
# when rumdl is not installed, so the core gates never depend on it.
docs-lint: sidecars
	@if command -v rumdl >/dev/null 2>&1; then \
		rumdl check README.md docs/; \
	else \
		echo "rumdl not installed; skipping markdown lint"; \
	fi

clean: sidecars
	rm -rf ./temp/*
