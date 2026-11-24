# Parity Plan — lipgloss (Crystal)

Curated roadmap for the Go → Crystal port. `plans/inventory/go_port_inventory.tsv`
holds per-symbol state; `plans/inventory/go_source_parity.tsv` and
`go_test_parity.tsv` are generated reference manifests. Gates and repo rules live
in `AGENTS.md`.

## Where we are

- **Current focus:** close the two v2.0.5 gaps the curated ledger exposed —
  border foreground blend rendering (`borders.go`: `borderBlend`,
  `Style.borderBlend`, `Style.styleBorderBlend`, `renderHorizontalEdge`) and the
  generic terminal query loop (`terminal.go`: `queryTerminal`,
  `queryTerminalFilter`).
- **Next up:**
  1. Port border foreground blend rendering and add a golden derived from the Go
     implementation (upstream only has `BenchmarkBorderBlend`, no correctness test).
  2. Port `queryTerminal`/`queryTerminalFilter`, or record an `intentional_divergence`
     if the OSC-11-only query is the deliberate surface.
  3. Land or upstream the in-flight tracked shard patch
     (`lib/ultraviolet/src/ultraviolet/styled.cr`, +142/−29, uncommitted).
  4. Re-check `Style.BorderForegroundBlend*` rows (`partial`) once rendering lands.
- **Status by area** (728 curated symbols against `vendor/lipgloss` @ `v2.0.5`):
  - Style core (`style.go`, `set.go`, `get.go`, `unset.go`, `borders.go`,
    `color.go`): 573 ported, 7 partial (border foreground blend setter/getter/
    unset wiring), 4 missing (border blend rendering), 27 intentional divergences.
  - Canvas / layer / ranges / runes / whitespace / wrap / writer: ported.
  - List / tree: ported (enumerators, children, renderer, `to_s` for `String()`).
  - Table: ported, including the v2.0.5 in-place resizer and overflow row.
  - Query: `background_color`/`has_dark_background` ported; terminal query loop
    missing (above).
  - Upstream `examples/`: 115 symbols recorded `skipped` — demo programs, not
    ported, and no Crystal examples tree exists.
- **Scoping notes / gotchas:**
  - Upstream pin: `vendor/lipgloss` submodule @ `v2.0.5` (`5bd778d`).
  - The ledger is keyed on the tree-sitter backend (Chiasmus v0.3.4). Do not
    regenerate `go_port_inventory.tsv`; refresh only the generated manifests and
    re-base on an upstream bump.
  - `examples/**` scope exclusion is not honored by discovery on this tree, so
    those rows stay in the ledger as `skipped` instead of being filtered.
  - Two shard files under `lib/` are tracked on purpose
    (`lib/colorprofile/src/colorprofile/writer.cr`,
    `lib/ultraviolet/src/ultraviolet/styled.cr`); the rest of `lib/` is ignored.
    Behavior fixes there are part of this repo and should be upstreamed separately.
  - Go `*Key` prop constants are realized as the `Style::Props` bitmask enum, so
    those rows carry file refs rather than symbol refs.
  - The generated test manifest lists each Go test twice
    (`file::function::TestX` from tree-sitter, `file::test::TestX` from the regex
    pass). It is a generated snapshot: regenerate, do not hand-edit.
- **Last commit:** `chore(parity): add resumable plan and curated Go ledger`
  (the parity-scaffolding commit; `git log -1 -- plans/` resolves the hash).
- **Gates:** `crystal tool format --check src spec` clean; `crystal spec` 161
  examples / 0 failures; `ameba src spec` 47 files / 0 failures; `make inventory`
  clean (728 items tracked, refs validated with `PORT_CRYSTAL_SOURCE=src`).

## Phase 1 — Border foreground blend rendering (v2.0.5 gap)

The public API (`BorderForegroundBlend`, `BorderForegroundBlendOffset` and their
getters/unsetters) exists and stores its values, but `Style#apply_border` ignores
them: `border_foreground_blend` has no rendering effect.

- [ ] Port `borderBlend` (per-edge gradient struct): top/right/bottom/left
      gradients plus the blended backgrounds.
- [ ] Port `Style#borderBlend` (build gradients from the configured stops and
      border dimensions).
- [ ] Port `Style#styleBorderBlend` (apply per-cell foreground/background).
- [ ] Port `renderHorizontalEdge` (left/middle/right edge assembly).
- [ ] Extend `apply_border` so configured blends render through those helpers.
- [ ] Add a golden captured from the Go implementation (no upstream correctness
      test — only `BenchmarkBorderBlend`), plus a spec for the offset.
- [ ] Flip the six `BorderForegroundBlend*` ledger rows from `partial` to
      `ported` and the four `missing` rows to `ported` once verified.

## Phase 2 — Terminal query loop parity

- [ ] Port `queryTerminal` (cancel-reader loop with per-sequence filtering on
      `ansi.NormalState`) or record a documented divergence.
- [ ] Port `queryTerminalFilter` if the loop lands.
- [ ] Revisit `defaultQueryTimeout`: Crystal currently uses a fixed 120 ms
      per-read timeout instead of a 2 s deadline.
- [ ] Add a spec covering a DA1 terminator and a fragmented OSC 11 response.

## Phase 3 — Tracked shard patches

- [ ] Review and commit `lib/ultraviolet/src/ultraviolet/styled.cr`
      (grapheme clustering via `Ansi.each_grapheme_cluster`, zero-width folding,
      DCS/APC/PM/SOS passthrough, OSC-8 URI semicolon splitting).
- [ ] Decide for each tracked patch: keep local (with a note here) or send
      upstream to the shard.

## Phase 4 — Gate wiring

- [x] Curated ledger + generated manifests under `plans/inventory/`.
- [x] `plans/parity_rules.yml` for Go→Crystal reconciliation.
- [x] `make inventory` runs the three drift checks with symbol validation.
- [x] `AGENTS.md`: **How to resume** and **Parity tooling** sections.

## Intentional divergences

- Prop plumbing: Go's `propKey` dispatcher (`Style.set`, `getAs*`, `props.set`,
  `setFrom`, `colorOrNil`, `whichSidesBool/Int`) is replaced by the `Props`
  bitmask plus typed setters/getters (`with_attrs`, `set_bool`, `get_bold`,
  `inherit_bool`, `inherit_border_color`, `resolve_color`).
- Color interface: Crystal colors are plain structs, so Go's `RGBA()`
  (`image/color`) implementations are replaced by `to_rgba`/`to_rgba_color`.
- Layout helpers: Go's `pad`/`padLeft`/`padRight`, `joinString`, `abs`,
  `getLines` are inlined (String build / `Array#join` / `Int32#abs` /
  `split('\n').max_of?`).
- `Style.width`/`Style.height` expose Go's package-level `Width`/`Height`.
- Naming: Go `String()` → Crystal `#to_s`; `tree.Style` → `RenderStyle`;
  `LayerHit` accessors are struct getters.
- Query: no blocking 2 s timer; each read has a 120 ms timeout so the background
  query cannot hang.
