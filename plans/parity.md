# Parity Plan — lipgloss (Crystal)

Curated roadmap for the Go → Crystal port. `plans/inventory/go_port_inventory.tsv`
holds per-symbol state; `plans/inventory/go_source_parity.tsv` and
`go_test_parity.tsv` are generated reference manifests. Gates and repo rules live
in `AGENTS.md`.

## Where we are

- **Current focus:** no known drift. Ledger has no `missing` or `partial` rows;
  all table/list/tree goldens and the wrap corpus match Go.
- **Next up:**
  1. Re-check the 11 language-mechanism divergences if Crystal gains a closer
     analog (e.g. a flag-enum helper for `props`).
  2. Keep the adversarial signoff (Go suite + Crystal suite + `make inventory`)
     in the loop for every change.
- **Status by area** (728 curated symbols against `vendor/lipgloss` @ `v2.0.5`):
  - Style core (`style.go`, `set.go`, `get.go`, `unset.go`, `borders.go`,
    `color.go`): 602 ported, 11 intentional divergences (all language-level).
  - Canvas / layer / ranges / runes / whitespace / wrap / writer: ported.
  - List / tree: ported (enumerators, children, renderer, `to_s` for `String()`).
  - Table: ported, including the v2.0.5 in-place resizer and overflow row.
  - Query: ported — OSC 11 + DA1 query loop with 2 s deadline.
  - Upstream `examples/`: 115 symbols recorded `skipped` — demo programs, not
    ported, and no Crystal examples tree exists.
- **Scoping notes / gotchas:**
  - Upstream pin: `vendor/lipgloss` submodule @ `v2.0.5` (`5bd778d`).
  - The ledger is keyed on the tree-sitter backend (Chiasmus v0.3.4). Do not
    regenerate `go_port_inventory.tsv`; refresh only the generated manifests and
    re-base on an upstream bump.
  - `examples/**` scope exclusion is not honored by discovery on this tree, so
    those rows stay in the ledger as `skipped` instead of being filtered.
  - No file under `lib/` is tracked any more. Two hand-edited shard copies were
    committed in the past; both were removed after checking them against
    upstream:
    - `lib/ultraviolet/.../styled.cr` — the StyledString fixes (grapheme
      clustering, zero-width folding, DCS/APC/PM/SOS passthrough, OSC-8 URI
      splitting) landed upstream in `dsisnero/ultraviolet` `bcdf389`, released in
      v1.1.2+; the installed v1.1.6 tree is byte-identical to upstream `main`.
    - `lib/colorprofile/.../writer.cr` — a `read_style_color` workaround
      (`ac61b2b`) for an ansi method that exists again. A 19-case SGR probe
      corpus (attributes, semicolon/colon/256/truecolor/CMYK/RGBA fg+bg+underline,
      links) across ASCII/ANSI/ANSI256/TrueColor produces byte-identical output
      with and without it, so it was dropped and upstream v0.1.1 is used.
  - Any future shard fix must go through the shard-patch workflow (disposable
    clone in `temp/`, failing spec first, fork branch, PR) — never a hand edit
    under `lib/`, which is ignored by git.
  - Go `*Key` prop constants are realized as the `Style::Props` bitmask enum, so
    those rows carry file refs rather than symbol refs.
  - The generated test manifest lists each Go test twice
    (`file::function::TestX` from tree-sitter, `file::test::TestX` from the regex
    pass). It is a generated snapshot: regenerate, do not hand-edit.
- **Last commit:** `chore(deps): ultraviolet 1.1.7, drop the manual SGR pen`
  (`git log -1 -- plans/` resolves the hash).
- **Gates:** `crystal tool format --check src spec` clean; `crystal spec` 198
  examples / 0 failures; `ameba src spec` 53 files / 0 failures;
  `make inventory` clean (728 items tracked, symbol-validated refs).

## Phase 1 — Border foreground blend rendering (v2.0.5 gap) — done

The public API (`BorderForegroundBlend`, `BorderForegroundBlendOffset` and their
getters/unsetters) stored its values but `Style#apply_border` ignored them; the
blend had no rendering effect.

- [x] Port `borderBlend` (per-edge gradient struct): top/right/bottom/left
      gradients, `BorderBlend` in `src/style.cr`.
- [x] Port `Style#borderBlend` (`border_blend`): gradient build from the
      configured stops and border dimensions, offset rotation, reversed
      bottom/left gradients.
- [x] Port `Style#styleBorderBlend` (`style_border_blend`): per-grapheme
      foreground/background SGR with one reset per edge.
- [x] Port `renderHorizontalEdge` (`render_horizontal_edge`): left/middle/right
      assembly cycling the middle rune.
- [x] Extend `apply_border` to render blends, include side widths in the gradient
      width, and cycle multi-rune side borders per line.
- [x] Add specs captured byte-for-byte from the Go implementation
      (`spec/style_spec.cr`, "border foreground blend"): default gradient,
      positive/negative offset, blend + border background, top/bottom-only sides.
      Verified beyond the specs against Go for multi-line widths, offset
      wrap-around, two stops, hidden borders, and the single-stop override path.
- [x] Flip the ten `BorderForegroundBlend*` ledger rows to `ported`.

## Phase 2 — Terminal query loop parity — done

- [x] Port `queryTerminal` (`Lipgloss.query_terminal`): chunked read loop, one
      filter call per complete sequence; remaining budget applied as the
      per-read timeout so the 2 s deadline is total; caller's `read_timeout` is
      restored.
- [x] Port `queryTerminalFilter` as `QueryTerminalFilter`
      (`Proc(String, Ansi::Parser, Bool)`).
- [x] Port `defaultQueryTimeout` as `DEFAULT_QUERY_TIMEOUT` (2 seconds).
- [x] Rebuild `queryBackgroundColor` on the loop: OSC 11 filter parses the
      reported color, DA1 (`CSI ? c`) stops it, query string is
      `RequestBackgroundColor + RequestPrimaryDeviceAttributes`.
- [x] Specs: query string, split response reassembly, DA1-only fallback, DA1
      after a color reply, timeout fallback.
- [x] Flip the four `terminal.go` ledger rows to `ported` (0 missing, 0 partial).

## Phase 6 — Adversarial signoff (Go suite vs Crystal suite) — done

- [x] Upstream suite at the pin: `go test ./...` green for the root package and
      `table`, `list`, `tree`.
- [x] Crystal suite: 177 examples green; `make inventory` green.
- [x] Golden audit: 113 of 115 shared goldens are byte-identical to Go's copies.
      `TestTableRowSeparators/with_overflow` is a stale Go fixture that no
      upstream test writes; `TestInnerBordersOnly` is normalised for trailing
      spaces because the repo pre-commit hook rejects whitespace in fixtures.
- [x] Ported Go's goldens and dropped helper normalisation for
      `TestInnerBordersOnly`, `TestTableANSI`, `TestTableExample`,
      `TestWrapPreStyledContent`, `TestWrapStyleFuncContent`, and
      `TestStyleFunc/MarginAndPaddingSet`.
- [x] Drift found and fixed: the table default border was rounded (Go uses
      `NormalBorder()`), data-row inner column separators ignored the border
      style, and named/indexed colors were expanded to RGB under a TrueColor
      profile (Go keeps `Color("99")` as `38;5;99` and `Color("1")` as `31`).
- [x] New regression specs lock all three fixes.

## Phase 7 — Resizer width distribution — done

No resizer change was needed: the two cases that looked like distribution drift
were a fixture mismatch in the new spec (only the padding variant uses the
empty-first language row; margins and column width use the lorem-first row, like
Go). All four wrapping variants now assert their goldens with no pending cases.

## Phase 8 — Table golden families — done

Go's remaining table goldens are now asserted directly from
`vendor/lipgloss/table/testdata` (no local copies to drift).

- [x] Bordered cells, all seven border styles, extra padding headings, no final
      empty row on overflow, overflow without wrap.
- [x] Content wrapping: base, with padding, with margins, with column widths
      (19 of 19 goldens asserted).
- [x] Drift found and fixed while porting these:
      - `Cellwrap` replaced with `ansi.Wrap` for style and resizer wrapping (Go
      parity); `Cellwrap` measured Arabic combining marks one cell too wide, so
      the Arabic cell wrapped early. The `cellwrap` dependency is now unused
      and removed.
      - resizer reserves `style.horizontal_frame_size` / `vertical_frame_size`
      (borders included) per cell, matching Go; bordered cell styles used to
      lose their content lines.
      - headers always truncate to one line in `truncate_cell`.
      - per-cell min/max updates removed from the resize pass (Go computes them
      once in the column setup pass).

## Phase 9 — Wrap pen parity — done

- [x] `WrapWriter` keeps a lossless SGR pen (attributes plus the original color
      tokens) instead of rebuilding from ultraviolet's RGB-only `Style`, so
      `31` stays `31` and `38;5;196` stays `38;5;196` across wrapped lines.
- [x] Pen emission matches Go's ordering (attributes sorted first, then
      foreground, background, underline colour) and partial resets (`22`-`29`,
      `39`, `49`, `59`) clear only their own state.
- [x] `Lipgloss.wrap` captures the buffer before `close`, mirroring Go's
      `defer w.Close()`, which runs after `buf.String()` is evaluated.
- [x] `spec/wrap_parity_spec.cr`: a 27-case corpus (English, unbreakable words,
      CJK, Korean, Arabic, ZWJ emoji, multi-line, ANSI, trailing spaces) and 10
      style-pen cases, all captured from Go.
- Mixed colon/semicolon SGR forms (e.g. `38;2::10:20:30`) are not asserted: Go
  misparses them into a different style, and Crystal preserves the color.

## Phase 10 — Render corpus — done

- [x] `spec/render_parity_spec.cr`: 16 `Render` cases captured from Go covering
      attribute order, colour kinds, borders, padding/margin characters,
      alignment, inline mode, tabs, transforms, hyperlinks, and whitespace
      styling.
- [x] Drift found and fixed:
      - SGR attribute order now matches Go: bold, italic, underline, reverse,
      blink, faint, colours, underline style, strikethrough (was sorted).
      - vertical padding appends bare newlines and lets the alignment pass pad
      them with spaces, so the padding character applies to horizontal sides
      only.
      - vertical margins style the whole block including its newlines (Go wraps
      `spaces+"\n"` / `"\n"+spaces`), and space styling uses Go's separate
      space pen.

## Phase 11 — Colour profile sweep — done

- [x] `spec/profile_parity_spec.cr`: 116 cases (ASCII/ANSI/ANSI256/TrueColor ×
      truecolor, basic and indexed colours, foreground-only and foreground +
      background) captured from Go rendering into a `colorprofile.Writer`.
- [x] No drift: Crystal's `Colorprofile::Writer` downsampling matches Go's for
      the corpus.
- [x] Architecture note: Go v2 renders raw SGR and downsamples in the writer.
      Crystal does the same by default (`StyleRenderer` profile TrueColor), but
      also exposes a render-time profile; specs that force a lower profile keep
      their own expectations.

## Phase 12 — Layout corpus — done

- [x] `spec/layout_parity_spec.cr`: 45 cases captured from Go covering
      `JoinHorizontal`/`JoinVertical` at every position, `Place` (fit and
      oversized), `PlaceHorizontal`/`PlaceVertical`, `StyleRanges`,
      `StyleRunes`, and the size helpers.
- [x] Drift found and fixed:
      - Go's `math.Round` rounds halves away from zero, while Crystal's
      `Float#round` rounds halves to even, so centred joins and placements
      were shifted by one. Added `Lipgloss.round_half_up` and used it in the
      join/place maths.
      - `place`/`place_horizontal`/`place_vertical` required at least one
      whitespace option (typed splat), so Go-style calls without options did
      not compile; explicit arities were added.
      - the module-level `join_*` functions in `style.cr` duplicated `join.cr`
      with different rounding; `src/join.cr` is now the single implementation
      (mapped to `join.go`), and the tree renderer calls it.
      - `Position.value()` parity lives in `Lipgloss.position_value`, recorded
      in the ledger.

## Phase 13 — Canvas, layers, whitespace options — done

- [x] `spec/canvas_layer_parity_spec.cr`: canvas sizing/resize/clear/cells,
      compositor rendering, hit testing, nested layers, `get_layer`, and layer
      geometry — all captured from Go.
- [x] Whitespace options added to `spec/layout_parity_spec.cr`:
      `WithWhitespaceChars`, `WithWhitespaceStyle` (styled blank block), and the
      vertical/horizontal variants.
- [x] No drift found in this sweep; these areas already matched Go.

## Phase 14 — ultraviolet 1.1.7 — done

- [x] Installed shard is v1.1.7 (`0266370`), byte-identical to upstream `main`;
      no local edits under `lib/`.
- [x] v1.1.7 keeps a style colour's kind (`31` stays `31`, `38;5;196` stays
      `38;5;196`) and renders attributes in Go's order, so the manual SGR pen
      added in Phase 9 was removed: `WrapWriter` is back to a single
      `Ultraviolet::Style`, and `spec/wrap_parity_spec.cr` still matches Go.
- [x] All differential corpora re-ran green after the bump: render (16), wrap
      (27 + 10), profiles (116), layout/place (45 + 4), canvas/layers (12), and
      every table/list/tree golden.

## Phase 3 — Shard patches (never edit `lib/` without this workflow)

- [x] Ultraviolet StyledString fixes: landed upstream as
      `dsisnero/ultraviolet` `bcdf389` (v1.1.2+); installed v1.1.6 matches
      upstream `main` byte-for-byte, so the vendored copy was dropped.
- [x] Colorprofile `writer.cr` workaround (`ac61b2b`): proven inert against
      upstream v0.1.1 (identical output on a 19-case SGR probe corpus, upstream
      spec suite green), so it was dropped instead of being upstreamed.
- [ ] Standing rule: a new shard fix starts in `temp/<shard>/` with a failing
      spec, not as an edit under `lib/`.

## Phase 4 — Gate wiring

- [x] Curated ledger + generated manifests under `plans/inventory/`.
- [x] `plans/parity_rules.yml` for Go→Crystal reconciliation.
- [x] `make inventory` runs the three drift checks with symbol validation.
- [x] `AGENTS.md`: **How to resume** and **Parity tooling** sections.

## Phase 5 — Divergence audit (divergence needs a language reason) — done

Rule: `intentional_divergence` is only for constructs Crystal cannot express or
replaces with a strictly better language mechanism.

- [x] Ported 15 rows that were diverging only because the helper was inlined:
      `abs`, `joinString`, `getLines`, `pad`/`padLeft`/`padRight`,
      `whichSidesBool`, `whichSidesInt`, `isBorderStyleSetWithoutSides`, `shift`,
      and the five `RGBA` methods.
- [x] `whichSidesInt` now drives variadic `padding`/`margin`, matching Go's
      `Padding(i ...int)` / `Margin(i ...int)`.
- [x] Horizontal margins use `margin_char` (Go parity; previously hardcoded
      spaces), and a border style set without sides now renders all sides.
- [x] Remaining 11 divergences are language-level only:
      the seven `getAs*` dispatchers (static typing replaces `any` getters),
      `Style.set` / `setFrom` (`with_attrs(**named)` generated by the
      `InitializeWith` macro, unions replace `any`), `colorOrNil` (unions),
      and `props.set` (`@[Flags] enum Props`).

## Intentional divergences

Only language-level differences remain; anything expressible either way is ported.

- Prop plumbing: Go's `propKey`/`props` type with `set`/`unset`/`has` becomes the
  Crystal `@[Flags] enum Props` with `|`, `&~` and `&`.
- Untyped plumbing: Go's `Style.set(key, any)`, `setFrom` and the `getAs*`
  dispatchers are replaced by typed setters/getters plus `with_attrs(**named)`
  generated by the `InitializeWith` macro; unions replace `any`, and
  `colorOrNil` is unnecessary because colors are `Color | NoColor | Nil`.
- Naming (Crystal/ameba over Go): `String()` -> `#to_s`; `tree.Style` ->
  `RenderStyle`; `isBorderStyleSetWithoutSides` ->
  `border_style_set_without_sides?`; `whichSidesBool` ->
  `which_sides_bool`; `LayerHit` accessors are struct getters.
