.PHONY: build install spec spec-all spec-provider spec-provider-record spec-interactive clean format docs build-examples examples examples-parity tui-parity tui-capture update_lrama update_racc update_submodules samples-crystal-gen samples-crystal-build samples-crystal-run samples-crystal samples-ruby-gen samples-ruby-build samples-ruby-run samples-ruby samples-all run_benchmark inventory

# Crystal cache for faster builds
export CRYSTAL_CACHE_DIR := $(PWD)/.crystal-cache
export BEADS_DIR ?= $(PWD)/.beads

# Canonical parity tooling (see AGENTS.md -> Parity tooling)
PARITY_SKILL_DIR ?= $(HOME)/.config/opencode/skills/cross-language-crystal-parity
PARITY_SOURCE ?= vendor/lipgloss
PARITY_LANGUAGE ?= go

# Build the library (check for errors)
build:
	shards build


install:
	BEADS_DIR=$$(pwd)/.beads shards install

update:
	BEADS_DIR=$$(pwd)/.beads shards update

# Run all tests (excluding interactive)
spec:
	crystal spec

# Run all tests including interactive
spec-all:
	crystal spec

# Format all Crystal files
format:
	crystal tool format

# Generate documentation
docs:
	crystal docs

# Check parity drift against the pinned upstream (does not regenerate the ledger)
inventory:
	PORT_SCOPE_EXCLUDE="examples/**" PORT_CRYSTAL_SOURCE=src \
		$(PARITY_SKILL_DIR)/scripts/check_port_inventory.sh . \
		plans/inventory/$(PARITY_LANGUAGE)_port_inventory.tsv $(PARITY_SOURCE) $(PARITY_LANGUAGE)
	PORT_SCOPE_EXCLUDE="examples/**" \
		$(PARITY_SKILL_DIR)/scripts/check_source_parity.sh . \
		plans/inventory/$(PARITY_LANGUAGE)_source_parity.tsv $(PARITY_SOURCE) $(PARITY_LANGUAGE)
	PORT_SCOPE_EXCLUDE="examples/**" \
		$(PARITY_SKILL_DIR)/scripts/check_test_parity.sh . \
		plans/inventory/$(PARITY_LANGUAGE)_test_parity.tsv $(PARITY_SOURCE) $(PARITY_LANGUAGE)

# Build every ported example (compile check; examples are programs, not specs)
examples:
	@set -e; for file in $$(find examples -name main.cr | sort); do \
		echo "  build $$file"; \
		crystal build --no-codegen "$$file"; \
	done

# Differential check: run each ported example next to its upstream Go program
# and compare stdout byte for byte (needs go on PATH, see tools/example_parity)
examples-parity:
	tools/example_parity/run.sh

# Bubble Tea examples: drive the model with a scripted message sequence and diff
# the views against the pinned Go model (needs go on PATH, see tools/tui_parity)
tui-parity:
	tools/tui_parity/run.sh

# Re-capture the TUI frame goldens: verify against Go first, then snapshot
tui-capture:
	tools/tui_parity/run.sh
	GOLDEN_UPDATE=1 crystal spec spec/tui_example_parity_spec.cr

# Clean temporary files, logs, and build artifacts
clean:
	rm -rf temp/*
	rm -rf log/*
	rm -rf .crystal-cache
	rm -f *.dwarf
	@echo "Cleaned temp/, log/, .crystal-cache/, *.dwarf"


# Help
help:
	@echo "Lipgloss - Crystal Terminal Styling Library"
	@echo ""
	@echo "Available targets:"
	@echo "  install            - Install dependencies"
	@echo "  update             - Update dependencies"
	@echo "  spec               - Run tests (excluding interactive)"
	@echo "  inventory          - Check parity drift against vendor/lipgloss"
	@echo "  examples           - Build every ported example"
	@echo "  examples-parity    - Diff each example's output against Go's"
	@echo "  tui-parity         - Diff each Bubble Tea example's views against Go's"
	@echo "  tui-capture        - Verify the TUI examples against Go, then snapshot"
	@echo "  format             - Format Crystal files"
	@echo "  docs               - Generate documentation"
	@echo "  clean              - Clean temp/, log/, cache, and built examples"
	@echo "  help               - Show this help"
