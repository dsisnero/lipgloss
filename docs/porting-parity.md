---
upstream_repo: "https://github.com/charmbracelet/lipgloss.git"
pinned_revision: "v2.1.1"
import_mode: "submodule"
upstream_submodule_path: "vendor/lipgloss"
---

# Porting Parity

## Upstream Source of Truth

- **Repository**: `https://github.com/charmbracelet/lipgloss.git`
- **Pinned revision**: `v2.1.1` (`vendor/lipgloss` @ `a79c946`)
- **Import mode**: `submodule`
- **Upstream path**: `vendor/lipgloss`
- **Shard version**: `2.1.1`, tracking the pin tag. The only deliberate
  exclusion is `examples/ssh` (a Wish SSH server with no Crystal Wish port); see
  the parity scope table below.

## Where the state lives

| Artifact | Purpose |
|----------|---------|
| [`plans/parity.md`](../plans/parity.md) | Current focus, next up, feature phases |
| `plans/inventory/go_port_inventory.tsv` | Curated per-symbol ledger (731 symbols) |
| `plans/inventory/go_source_parity.tsv` | Generated source manifest (refresh on a pin bump) |
| `plans/inventory/go_test_parity.tsv` | Generated test manifest (refresh on a pin bump) |

The ledger is the authority for parity status; this document only summarizes
module-level mapping. Ledger statuses: 716 `ported`, 0 `partial`, 0 `missing`,
11 `intentional_divergence`, 4 `skipped` (`examples/ssh`, a Wish server).

## Parity Scope

| Upstream Module/Path | Crystal Target | Status | Notes |
|----------------------|----------------|--------|-------|
| `style.go`, `set.go`, `get.go`, `unset.go` | `src/style.cr` | Ported | `Style` with `Props` bitmask, fluent setters, typed getters |
| `borders.go` | `src/style.cr`, `src/lipgloss.cr` | Ported | Border rendering incl. per-edge foreground blend gradients |
| `color.go`, `compat/color.go` | `src/style.cr`, `src/lipgloss.cr`, `src/compat/` | Ported | Color types, `rgba` (16-bit channels), blending helpers |
| `align.go`, `size.go`, `position.go`, `whitespace.go` | `src/style.cr`, `src/lipgloss.cr` | Ported | Alignment, sizing, placement, whitespace (45-case layout corpus) |
| `renderer.go` | `src/renderer.cr` | Ported | Terminal rendering and output |
| `canvas.go` | `src/canvas.cr` | Ported | Terminal canvas for drawing (Go-captured spec) |
| `layer.go` | `src/layer.cr` | Ported | Compositor, layers, hit testing (Go-captured spec) |
| `join.go` | `src/join.cr` | Ported | Joining styled strings (single module-level implementation) |
| `query.go`, `terminal.go` | `src/query.cr`, `src/color_profile.cr` | Ported | Background color query loop (OSC 11 + DA1) and dark detection |
| `ranges.go`, `runes.go` | `src/range.cr` | Ported | Text ranges and rune styling |
| `writer.go` | `src/writer.cr` | Ported | Output writing utilities |
| `wrap.go` | `src/wrap.cr` | Ported | Word wrapping and `WrapWriter` |
| `table/` | `src/style_table.cr` | Ported | Resizer (in-place row heights, overflow row), filter, data |
| `list/` | `src/lipgloss/list.cr`, `src/lipgloss/enumerator.cr` | Ported | Lists and enumerators |
| `tree/` | `src/lipgloss/tree.cr`, `src/lipgloss/renderer.cr`, `src/lipgloss/children.cr` | Ported | Trees, shared renderer, children filters |
| `examples/` | `examples/` | Ported (31 of 32) | 26 demo programs ported 1:1 and diffed against Go by `tools/example_parity/run.sh`; the five Bubble Tea demos (`color`, `compat`, `blending/linear-1d`, `blending/linear-2d`, `blending/border-blend-rotation`) ported as `model.cr` + `main.cr` and diffed at the model level by `tools/tui_parity/run.sh` (views + `golden` snapshots). Only `ssh` (a Wish server) stays skipped |

## Behavior Checklist

- [x] Public API surface mapped (ledger, symbol-validated refs)
- [x] Constants and types ported (`Props` enum replaces `propKey` consts)
- [ ] Error semantics matched
- [ ] Edge cases mirrored
- [ ] Fixtures/goldens verified

## Test Parity

| Upstream Test/Fixture | Crystal Spec | Status | Notes |
|------------------------|--------------|--------|-------|
| `style_test.go`, `borders_test.go`, `set_test.go`, `unset_test.go` | `spec/style_spec.cr`, `spec/style_border_individual_spec.cr`, `spec/style_hidden_border_spec.cr`, `spec/render_parity_spec.cr` | Ported | Core style and border tests plus a 16-case render corpus |
| `renderer_test.go` | `spec/renderer_spec.cr` | Ported | Renderer tests |
| `color_test.go`, `blending_test.go` | `spec/color_spec.cr`, `spec/compat_color_spec.cr`, `spec/blending_spec.cr`, `spec/profile_parity_spec.cr` | Ported | Color parsing and blending, plus a 116-case profile downsampling sweep |
| `canvas_test.go`, `layer_test.go` | `spec/canvas_spec.cr`, `spec/layer_spec.cr` | Ported | Canvas and compositor |
| `align_test.go`, `size_test.go`, `position_test.go` | `spec/align_spec.cr`, `spec/size_spec.cr`, `spec/place_spec.cr` | Ported | Layout helpers |
| `join_test.go` | `spec/join_spec.cr` | Ported | Join tests |
| `query_test.go`, `wrap_test.go`, `writer_test.go` | `spec/writer_query_spec.cr`, `spec/wrap_spec.cr`, `spec/wrap_parity_spec.cr` | Ported | Query, wrap (27-case corpus + pen ordering), writer |
| `ranges_test.go`, `runes_test.go` | `spec/ranges_spec.cr`, `spec/runes_spec.cr` | Ported | Range and rune styling |
| `table/` tests + goldens | `spec/table_spec.cr`, `spec/table_content_wrapping_spec.cr`, `spec/table/` | Ported | Golden-driven rendering, including border styles, padding, overflow, and content wrapping (2 distribution cases pending) |
| `list/` tests + goldens | `spec/list_spec.cr`, `spec/list/` | Ported | List and enumerator output |
| `tree/` tests + goldens | `spec/tree_spec.cr`, `spec/tree_example_spec.cr` | Ported | Tree rendering |
| `BenchmarkBorderBlend` / `BorderForegroundBlend` | `spec/style_spec.cr` ("border foreground blend") | Ported | Expected output captured from the Go implementation |

### Golden parity

Table, list, and tree golden specs read the fixtures directly from
`vendor/lipgloss/*/testdata`, so those assertions track the pin instead of
drifting. All 113 local golden copies are byte-identical to the upstream copies
(checked file by file); the fixtures that used to differ were deleted in Phase
19, and the specs that used them now read Go's files directly. Table golden
specs run with an ASCII profile so they assert geometry, with dedicated
truecolor cases for colour output.

## v2.0.5 Changes Ported

| Go Change | Crystal Target | Status |
|-----------|----------------|--------|
| `get.go`: underlineColorKey in getAsColor | `src/style.cr` — underline color codes and `get_underline_color` | Ported |
| `query.go`: terminal check in BackgroundColor | `src/query.cr` — tty? guard | Ported |
| `wrap.go`: nil parser guard in Write after Close | `src/wrap.cr` — early return when parser is nil | Ported |
| `table/resizing.go`: 3-return visibleRowIndexes, in-place row heights | `src/style_table.cr` — algorithm rewritten | Ported |
| `table/table.go`: overflowHeight, constructRow(isOverflow) | `src/style_table.cr` — overflow row rendering | Ported |
| `terminal.go`: ANSI partial-sequence accumulation | No-op — Crystal reads byte-by-byte (inherently safe) | No change needed |
| `borders.go`: `borderBlend`, `styleBorderBlend`, `renderHorizontalEdge` | `src/style.cr` — `BorderBlend`, `Style#border_blend`, `Style#style_border_blend`, `Style#render_horizontal_edge` | Ported |
| `terminal.go`: `queryTerminal`, `queryTerminalFilter`, `defaultQueryTimeout` | `src/query.cr` — `query_terminal`, `QueryTerminalFilter`, `DEFAULT_QUERY_TIMEOUT` | Ported |

## v2.1.1 Changes Ported

The pin moved from `v2.0.5` to `v2.1.1` (28 commits, 13 non-test files in the
root package). Behavioural changes and their Crystal targets:

| Go Change | Crystal Target | Status |
|-----------|----------------|--------|
| `style.go`: inline mode replaces newlines with a space (#665) | `src/style.cr` — `render_string` | Ported |
| `style.go`: space styler walks ANSI sequences, passes escapes through (#708) | `src/style.cr` — `Ansi.decode_sequence` loop plus `space_sequence?` | Ported |
| `style.go`: margin background terminates per line (#711) | `src/style.cr` — `apply_margins` | Ported |
| `unset.go`: `UnsetUnderline` unsets the rule (#686) | `src/style.cr` — `unset_underline` clears `Props::UnderlineStyle` | Ported |
| `wrap.go`: `Close` before reading the buffer, run-based writes | `src/wrap.cr` — `Lipgloss.wrap` | Ported |
| `borders.go`: zero-width border rune advances the loop | `src/style.cr` — `render_horizontal_edge` | Ported |
| `color.go`: `RGBColor.RGBA` duplicates the 8-bit channel | `src/style.cr` — `Color#rgba` (`r*0x101`) | Ported |
| `color.go`: `isDarkColor` uses CIELAB lightness (#752) | `src/query.cr` — `dark_color?`, `has_dark_background` | Ported |
| `compat/color.go`: background query, skipped under `NO_COLOR` (#692) | `src/style.cr` — `Lipgloss.has_dark_background?` memoizes the query; `src/compat/color.cr` proxies it | Ported (query deferred to first use) |
| `compat/color.go`: `AdaptiveColor`/`CompleteColor`/`CompleteAdaptiveColor` satisfy `color.Color` through RGBA | `src/style.cr` — compat colours resolve to truecolor channels, `CompleteColor` picks by the compat profile | Ported |
| `list/enumerator.go`: `Alphabet` is bijective base-26 (#715) | `src/lipgloss/list.cr` — `List.alphabet` | Ported |
| `tree/tree.go`: `Offset` skips from both ends, no swap (#676) | `src/lipgloss/tree.cr` — `Tree#offset` | Ported |
| `tree/tree.go`: nil values become "" (#738) | `src/lipgloss/tree.cr` — nil accepted where Go takes `any` | Ported |
| `table/table.go`: `FitContent` (#697) | `src/style_table.cr` — `Table#fit_content` | Ported |
| `table/table.go`: negative `YOffset` clamps to 0 (#727) | `src/style_table.cr` — `Table#y_offset` | Ported |
| `table/resizing.go`: column width floor, fallback passes | `src/style_table.cr` — `Resizer#min_width` and the shrink passes | Ported |
| `canvas.go`: `Render` trims trailing spaces | `src/canvas.cr` — already used `Ultraviolet.trim_space` | Already matched |
| `style.go`/`set.go`/`get.go`: bool attrs `int` → `int64` | `src/style.cr` — `@[Flags] enum Props : UInt64` | Already matched |

## Known Deviations

Only language-level differences remain; everything expressible both ways is ported.

- Prop plumbing uses `@[Flags] enum Props` instead of Go's `props` type with
  `set`/`unset`/`has`.
- Go's `any`-typed plumbing (`Style.set`, `setFrom`, `getAs*`, `colorOrNil`) is
  replaced by typed setters/getters, unions, and `with_attrs(**named)` from the
  `InitializeWith` macro.
- Crystal naming: `String()` is `#to_s`; `tree.Style` is `RenderStyle`;
  `isBorderStyleSetWithoutSides` is `border_style_set_without_sides?`.
- `pad`/`padLeft`/`padRight` take the pre-styled padding run instead of an
  `ansi.Style` pointer.

## Verification Commands

```bash
crystal tool format --check src spec
ameba src spec
crystal spec
make inventory
rumdl fmt docs/ *.md
```
