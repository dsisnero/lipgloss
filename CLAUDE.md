# lipgloss

Crystal port of the Go lipgloss terminal styling library with borders, padding, margins, alignment, and layout helpers.

## How to resume

Read [`plans/parity.md`](plans/parity.md) first — it carries the current focus,
the ordered next-up list, status by area, gotchas, the last commit, and the last
gate results. Per-symbol state lives in
`plans/inventory/go_port_inventory.tsv`; the plan is the resume path, not git
history or chat.

## Commands

```bash
make install      # Install dependencies
make update       # Update dependencies
make spec         # Run tests (excluding interactive)
make format       # Format Crystal files
make docs         # Generate documentation
make clean        # Clean temp/, log/, cache, and built examples
make examples     # Build every ported program under examples/
make tui-parity   # Diff the Bubble Tea example views against Go's models
make help         # Show available targets
```

## Documentation

| Document | Purpose |
|----------|---------|
| [Architecture](docs/architecture.md) | System design, data flow, package responsibilities |
| [Development](docs/development.md) | Prerequisites, setup, daily workflow |
| [Coding Guidelines](docs/coding-guidelines.md) | Code style, error handling, naming conventions |
| [Testing](docs/testing.md) | Test commands, conventions, patterns |
| [PR Workflow](docs/pr-workflow.md) | Commits, PRs, branch naming, review process |
| [Porting Parity](docs/porting-parity.md) | Upstream source tracking and parity verification |
| [Parity Plan](plans/parity.md) | Current focus, next up, feature phases |

## Parity tooling

The canonical scripts live in the installed skill; do not copy or fork them into
this repo.

- **Installed skill:** `/Users/dominic/.config/opencode/skills/cross-language-crystal-parity`
  (override with `PARITY_SKILL_DIR`)
- **Parser mode:** the curated ledger is keyed on the tree-sitter backend
  (Chiasmus toolchain resolved by the skill scripts)
- **Upstream:** `vendor/lipgloss` submodule, pinned in
  `docs/porting-parity.md`

```bash
make inventory   # check ledger + generated manifests for drift
```

Refresh the generated manifests (never the curated ledger) only when the
upstream pin moves:

```bash
PORT_PARSER=tree-sitter "$PARITY_SKILL_DIR/scripts/ensure_parity_plan.sh" \
  . vendor/lipgloss go tree-sitter 1 "" "examples/**"
```

Differential fuzz sweep against the pin (random styles and wraps rendered by
both implementations); needs `go` on PATH and exits non-zero on any difference:

```bash
tools/parity_fuzz/run.sh          # styles and wrap: seed 1, 1500 cases
tools/parity_fuzz/run.sh 7 2500   # other seed, more cases
tools/parity_fuzz/table_run.sh 1 1200   # tables
tools/parity_fuzz/list_run.sh 1 400     # lists and trees
```

See `tools/parity_fuzz/README.md` and Phases 16, 17 and 19 of `plans/parity.md`.

Example parity: every ported program under `examples/` is built next to the
upstream Go program it ports and the two stdouts are compared byte for byte
(needs `go` on PATH; the pinned module is copied to `temp/`, so the submodule
stays clean):

```bash
make examples                            # compile every example
tools/example_parity/run.sh              # every example against Go
tools/example_parity/run.sh list table   # groups, or a single target
```

See `tools/example_parity/README.md` and Phase 21 of `plans/parity.md`.

Bubble Tea examples cannot be diffed as programs (they need a TTY). They are
ported as `model.cr` + `main.cr` and checked at the model level instead: the Go
model and the Crystal model are driven through the same scripted messages
(window size, background colour, keys) and their views are compared, with
`golden` snapshots so `crystal spec` covers them without `go`:

```bash
make tui-parity                          # views against the pinned Go model
make tui-capture                         # verify, then re-capture the goldens
```

`shard.override.yml` maps the `lipgloss` dependency that `bubbletea` pulls in to
this checkout, which is why TUI code and `spec/spec_helper.cr` use
`require "lipgloss"`. Never mix that with a relative `require "../src/lipgloss"`
in the same program: Crystal expands the paths differently and loads the
library twice.

See `tools/tui_parity/README.md` and Phase 22 of `plans/parity.md`.

## Definition of done

A feature is done when all of these hold:

- Mapped ledger rows are closed (`ported`, or `skipped` /
  `intentional_divergence` with a rationale in `notes`).
- `crystal tool format --check src spec` is clean.
- `ameba src spec examples tools` is clean.
- `crystal spec` passes.
- `make inventory` passes.
- `make examples` compiles, and `tools/example_parity/run.sh <target>` is clean
  for any example touched.
- Bubble Tea example changes: `tools/tui_parity/run.sh <target>` is clean and
  the golden is re-captured with `make tui-capture`.
- Render, table, list/tree, measurement or truncation changes: the matching
  `tools/parity_fuzz/` sweep is clean on a fresh seed.
- `plans/parity.md` has the feature checked off and its **Where we are** block
  refreshed.

## Core Principles

1. Upstream Go code (vendor/lipgloss) is the source of truth
2. Test output must match Go test output exactly
3. Logic must match Go source logic exactly
4. Do not skip functionality - port everything
5. Preserve behavior exactly; use Crystal idioms without changing semantics

## Commits

Format: `<type>(<scope>): <description>`

Types: feat, fix, docs, refactor, test, chore, perf

### Examples

```text
feat(style): add border styling support
fix(renderer): correct padding calculation
test(color): add tests for hex color parsing
```

## Crystal Code Gates

```bash
crystal tool format src spec tools examples
ameba src spec examples tools
crystal spec
make examples
make tui-parity
rumdl fmt docs/ *.md
```

## External Dependencies

- **Crystal shards**: See `shard.yml` for dependencies (cellwrap, textseg, uniwidth, ansi, ultraviolet, colorprofile, golden, colorful, similar)
- **Upstream Go source**: `vendor/lipgloss` submodule pinned to v2.1.1
- **Development tools**: ameba (linter), rumdl (markdown formatter)

## Debugging

When something breaks:

1. Check upstream Go tests first - run `go test` in `vendor/lipgloss`
2. Compare with Go source logic in `vendor/lipgloss`
3. Verify Crystal implementation matches Go behavior
4. Run Crystal tests with `crystal spec` to identify failures

## Conventions

- Use beads (bd) for issue tracking: `bd ready`, `bd show <id>`, `bd update <id> --status in_progress`, `bd close <id>`, `bd sync`
- Porting from Go v2.1.1 - maintain exact parity
- Follow Crystal naming conventions while preserving Go API surface
- All public API methods must match Go lipgloss API
