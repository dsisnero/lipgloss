# Parity Plan — lipgloss (Crystal)

Curated roadmap for the Go → Crystal port. `plans/inventory/go_port_inventory.tsv`
holds per-symbol state; `plans/inventory/go_source_parity.tsv` and
`go_test_parity.tsv` are generated reference manifests. Gates and repo rules live
in `AGENTS.md`.

## Where we are

**State: parity is green, idle and released.** Shard `v2.1.1` (shard.yml,
`Lipgloss::VERSION` and the `v2.1.1` tag, matching the upstream tag) is pushed.
The port matches Go at the pinned revision in every area the ledger and the
corpora cover, and the upstream example programs are ported and diffed against Go
byte for byte. Nothing is half-done: the ledger has no `missing` or `partial`
rows, and every differential sweep (styles/wrap, tables, lists/trees, examples,
TUI views) is clean. `main` carries one commit past the tag (the post-pin table
spec below), which is expected.

**Resume from a cold clone** (each must be clean before touching anything):

```bash
make install                 # also creates the lib/lipgloss -> repo symlink
crystal spec                 # 232 examples, 0 failures
make inventory               # 731 ledger items / 311 tests
tools/parity_fuzz/run.sh 1 1500   # plus table_run.sh / list_run.sh
tools/example_parity/run.sh  # 26 ok + 5 skipped (~4 min, needs go)
make tui-parity              # 5 ok (needs go)
```

- **Next up (pick one; nothing is blocking):**
  1. **Upstream pin bump.** We are at `v2.1.1`; when upstream tags again, follow
     `AGENTS.md` → "Parity tooling": move the submodule, regenerate the
     *generated* manifests, re-base the curated ledger by hand, port each
     behavioural delta, re-capture any corpus that encodes Go output **from the
     new pin** (never edit an expectation to fit Crystal), then run every sweep
     plus the 729-colour profile grid. Phase 20 is the worked example.
     **Checked 2026-11-28: no newer tag** (`v2.1.1` is still the newest), but
     `origin/main` is two commits ahead — `7d3aa33` (#786: a table with nil data
     renders its headers) and `22b09d7` (#746: background-query cancellation plus
     a Windows console reopen that avoids hangs for non-terminals). Both were
     compared against main: the table behaviour already matches (Crystal's data
     is never nil and a headers-only table renders Go's post-fix expectations,
     locked in `spec/table_spec.cr`), and the query change is a Windows hang fix
     plus a cancel-reader rewrite whose Unix rule (both sides a tty) and
     timeout-then-dark fallback the port already has. The pin therefore stays at
     the tag; fold both in when upstream tags again.
  2. **Nothing left in `examples/` unless `ssh` is wanted.** Phase 21 ported every
     library-facing program and Phase 22 the five Bubble Tea demos; only the Wish
     SSH server (`examples/ssh`, 4 ledger rows) stays skipped, and porting it
     means porting Wish first. The optional next step there is a whole-Program
     smoke through `with_input`/`with_output` (a bubbletea.cr concern, to be filed
     against that shard rather than here).
  3. **Re-audit the 11 `intentional_divergence` rows** only if Crystal gains a
     closer mechanism. They are the Go `any`-plumbing shapes (`getAs*`, `set`,
     `setFrom`, `colorOrNil`, `props.set`); static types, unions, the
     `InitializeWith` macro and the `@[Flags]` enum are the replacement, and were
     re-audited in Phases 15 and 20 with no change.
  4. **Widen the sweeps** if a new feature lands: the generator vocabulary is the
     thing that decides what the differential sweep can catch. Table/list/tree
     and the compat colour types all became covered only after their knobs were
     added (Phases 19 and 20).
- **Status by area** (731 curated symbols against `vendor/lipgloss` @ `v2.1.1`):
  - 716 `ported`, 4 `skipped` (all `examples/ssh`), 11
    `intentional_divergence` (all language-level, listed under **Intentional
    divergences**).
  - Style core (`style.go`, `set.go`, `get.go`, `unset.go`, `borders.go`,
    `color.go`, `wrap.go`, `query.go`): ported, including the v2.1.1 render
    deltas (inline spaces, ANSI-aware space styling, per-line margin resets,
    CIELAB dark detection) and the compat colour rendering. The colour setters
    take Go's whole `color.Color` surface: `Lipgloss::StyleColor` also accepts
    `RGBAColor` (`Lighten`/`Darken` results, `LightDark` picks) and an explicit
    nil, normalized the way Go's `colorOrNil` handles them.
  - Table: ported, including the v2.1.1 `FitContent`, the negative-`YOffset`
    guard, the resizer column floor and the full golden families.
  - List / tree: ported, including bijective base-26 labels and the v2.1.1
    `Offset` skip semantics; specs read Go's goldens directly.
  - Canvas / layer / ranges / runes / whitespace / wrap / writer / join / place:
    ported (Go-captured specs).
  - Query: ported — OSC 11 + DA1 loop with a 2 s deadline.
  - Examples: 31 of the 32 upstream programs ported — 26 diffed as programs
    against Go (Phase 21), the five Bubble Tea demos checked at the model level
    (Phase 22). Only `ssh` (a Wish server) is skipped.
- **Verification suite (all green, 232 examples):**
  - `spec/render_parity_spec.cr` 16 + 17 whitespace-fill/hyperlink cases,
    `spec/grapheme_width_parity_spec.cr` 4, `spec/wrap_parity_spec.cr` 27 + 16
    pen cases, `spec/profile_parity_spec.cr` 116, `spec/layout_parity_spec.cr`
    45 + 4, `spec/canvas_layer_parity_spec.cr` 12, `spec/blend_parity_spec.cr` 3,
    `spec/v2_1_1_upstream_spec.cr` 13 (the tests upstream added with the pin),
    `spec/compat_color_spec.cr` 3, `spec/color_spec.cr` 14 (including the
    `color.Color` surface of the colour setters),
    `spec/tui_example_parity_spec.cr` 5 (Bubble Tea views from goldens), plus
    `spec/table_spec.cr` (including the two cases upstream added after the pin,
    #786: headers-only tables render and keep existing rows),
    `table_content_wrapping_spec.cr`, `list_spec.cr` and `tree_spec.cr` against
    Go's fixtures. Every 113 local golden copy is byte-identical to Go's.
  - `tools/parity_fuzz/`: three sweeps (styles/wrap, tables, lists/trees) that
    render with both implementations and diff the bytes. ~230,000 cases have run
    across all phases; the largest single runs are 25,000 per seed.
  - `tools/example_parity/`: builds each ported example next to its upstream Go
    program and diffs stdout; 26 targets, five TUI programs explicitly skipped.
  - `tools/tui_parity/`: drives all five Bubble Tea models and the Go models
    through the same scripted messages and diffs the views; the spec snapshots
    them with `golden`.
  - A 729-colour RGB grid through the `colorprofile` writer matches Go at ANSI
    and ANSI256 (1458/1458), and the render-time profile agrees with the writer
    (1458/1458).
- **Scoping notes / gotchas:**
  - Upstream pin: `vendor/lipgloss` submodule @ `v2.1.1` (`a79c946`); Go module
    path is `charm.land/lipgloss/v2`. `docs/porting-parity.md` carries the pin and
    a per-change porting table.
  - Ledger is keyed on the tree-sitter backend (Chiasmus v0.3.4). Never
    regenerate `go_port_inventory.tsv`; refresh only the generated manifests.
  - `examples/**` scope exclusion is not honored by discovery on this tree, so
    those rows stay in the ledger as `skipped` instead of being filtered.
  - No file under `lib/` is tracked. Installed shards: ultraviolet `v1.1.11`
    (carries the Phase 18 SGR pen fix), ansi `bd66c99` (upstream `main`),
    colorprofile `v0.1.1`. A shard fix goes through the shard-patch workflow
    (disposable clone in `temp/`, failing spec first, PR, tag) — never a hand
    edit under `lib/`. When ultraviolet is bumped, refresh its own dependency set
    too (`shards update ultraviolet ansi`): `shards update <name>` only
    re-resolves the names you give it.
  - Dev dependencies `golden` and `bubbletea` (`dsisnero/bubbletea.cr`) track
    `main`, so `shard.lock` records their branch commits. `bubbletea` depends on
    `dsisnero/lipgloss`, so that dependency has to resolve to this checkout:
    `shard.override.yml` (committed) maps it to `.` and `shards install` makes
    `lib/lipgloss` a symlink to the repository root. Consequence: **never mix**
    `require "lipgloss"` with a relative `require "../src/lipgloss"` in the same
    program — Crystal expands the two paths differently and loads the library
    twice (`alias ColorProfile is already defined`). The rule: `spec_helper` and
    TUI examples use `require "lipgloss"`; plain examples stay relative and
    self-contained. `spec/spec_helper.cr` checks `File.realpath` and refuses to
    run against a stale installed copy.
  - `golden`'s `shard.yml` on `main` still says `0.2.0` even though `main` is
    past the `v0.3.0` tag; the lock's commit is the truth (specs pass either
    way).
  - Go `*Key` prop constants are realized as the `Style::Props` flag enum, so
    those rows carry file refs rather than symbol refs.
  - The generated test manifest lists each Go test twice
    (`file::function::TestX` from tree-sitter, `file::test::TestX` from the regex
    pass). It is a generated snapshot: regenerate, do not hand-edit.
  - One deliberate timing deviation, recorded at the compat row: Go queries the
    terminal background in the compat package's `init`; Crystal memoises that
    query on first use, because a single require graph would otherwise make every
    consumer (and every `crystal spec`) pay for it. The value, the `NO_COLOR`
    short-circuit and "failed query means dark" are Go's. Do not "fix" this
    into a require-time query.
  - Example diffing runs both sides piped, so both strip colour and the diff
    exercises layout, not SGR. Colour fidelity is covered by the corpora and the
    fuzz sweeps instead; keep the colour arguments faithful anyway, because a
    wrong colour kind (`Color("5")` vs `Color("240")`) is invisible in the diff
    but wrong everywhere else.
- **Last commit:** `test(table): lock the post-pin headers-only behaviour`
  (`git log -1 -- plans/` resolves the hash).
- **Gates (all clean, re-run from a cold start — `lib/` and the Crystal cache
  deleted, then `make install`):** `crystal tool format --check src spec tools
  examples`; `ameba src spec examples tools` (109 files); `crystal spec` (232
  examples, 0 failures); `make examples` (31 programs); `make tui-parity` (5
  targets); `make inventory` (731 items / 311 tests, symbol-validated refs);
  `crystal build --no-codegen src/lipgloss.cr`; upstream `go test ./...` green for
  root/table/list/tree at the pin; `tools/example_parity/run.sh` clean on all 26
  targets (5 skipped, ~4 min); fuzz sweeps clean on seed 604 (render 2,000, tables
  300, lists 120).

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
- Mixed colon/semicolon SGR forms (e.g. `38;2::10:20:30`) are a documented
  divergence, not a parity case: Go's ansiparser and the upstream `ansi` shard
  both misread them, in different ways. Crystal's readings are locked in a
  "malformed mixed-separator sgr" spec with Go's output in comments (Phase 15).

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

## Phase 15 — Malformed mixed-separator SGR — resolved by Phase 18

Phase 15 originally recorded these forms as a deliberate divergence: both sides
misread SGR that mixes `;` and `:`, so exact parity looked unreachable. Phase 18
showed the misread was a port bug in ultraviolet, not a Go bug to copy, and fixed
it. All five forms below are now parity cases in `spec/wrap_parity_spec.cr`.

| input                       | Go pen          | Crystal pen (before) | Crystal pen (now) |
|-----------------------------|-----------------|----------------------|-------------------|
| `38;2::10:20:30`            | `30`            | `2`                  | `30`              |
| `38;2;10:20:30`             | `2;30`          | `2`                  | `2;30`            |
| `1;31:4`                    | `1;4;31`        | `1;31`               | `1;4;31`          |
| `38;5::196`                 | (pen dropped)   | `5`                  | (pen dropped)     |
| `38:2:10:20:30` (ITU-T)     | `38;2;10;20;30` | `38;2;10;20;30`      | `38;2;10;20;30`   |

## Phase 16 — Differential fuzz sweep — done

The hand-picked corpora were all green, so this phase attacked the gap from the
other side: a differential fuzzer that renders random styles with both
implementations and compares bytes (`tools/parity_fuzz/`).

- [x] Harness: `gen.cr` (seeded cases over attributes, colour kinds, borders and
      sides, padding/margins, width/height, max sizes, alignment, tabs,
      transforms, hyperlinks, inline mode, whitespace colouring, unicode text
      pool) → Go probe → Crystal runner → `diff.py`, with `reduce.py` to shrink
      failures. The Go probe is injected into `vendor/lipgloss` for the run and
      removed afterwards, so the submodule stays clean.
- [x] First sweep (510 cases) found 98 differences; the reducer collapsed them
      to seven distinct bugs, all now fixed:
      1. The horizontal alignment pass only ran when a width was set and the
      block did not end in a newline, and it never styled the fill. Go runs
      it on every multi-line block, pads every line (empty ones included) to
      `max(widest, width)` and wraps the fill in the whitespace pen. This is
      why padding-only, height and margin blocks lost their fill entirely.
      2. The underline colour joined the whitespace pen on `style_whitespace`
      instead of `color_whitespace`, so `UnderlineColor` + `Width` left the
      fill unstyled.
      3. Empty lines inside a styled block skipped the pen; Go emits
      open/reset for them (`\e[40m\e[m`).
      4. Inline mode skipped the border-size subtraction from width/height; Go
      subtracts it and only skips drawing the border. Sizes now come from the
      glyph sizes and the "style set without sides" default.
      5. Hyperlinks wrapped the whole rendered block; Go links only the text,
      before padding, alignment, borders and margins.
      6. Width was summed per code point, so a ZWJ sequence measured 8 cells
      instead of 2, VS16 emoji 1 instead of 2, and flags 4 instead of 2.
      `Text.width` now widths grapheme clusters (ZWJ chains, VS16, regional
      indicator pairs, modifiers, keycaps) and ends a cluster at an escape,
      like `ansi.StringWidth`.
      7. `MaxWidth` truncation cut mid-cluster and dropped the closing reset.
      `Text.truncate` now follows `ansi.Truncate`: whole clusters, escapes
      passed through after the cut, and keycap sequences measured as one cell
      (an inconsistency inside x/ansi that is mirrored deliberately so the
      cut points match).
- [x] Regression specs: 17 whitespace-fill/hyperlink render cases and
      `spec/grapheme_width_parity_spec.cr` (widths, truncation, block sizing) —
      all expectations dumped from Go at the pin.
- [x] Re-ran the sweep after the fixes: 1,800 (seed 2), 2,500 (seed 7), 1,200
      each on seeds 1, 3, 21 and 42, and 800 on seed 11 — 9,300 cases, zero
      differences. `crystal spec` stayed green throughout, so none of the fixes
      regressed an existing expectation.
- [x] Harness gotcha: the Go probe must run with `go test -count=1`. The case
      file arrives through the environment, which the test cache does not hash,
      so a cached PASS leaves the previous run's result file in place and every
      case looks like a difference.
- [ ] Standing rule: run `tools/parity_fuzz/run.sh` on a couple of fresh seeds
      after any change to `Style#render`, `Text.width`, `Text.truncate` or on a
      pin bump.

## Phase 17 — Large sweep, border blend parity — done

The large sweep scaled Phase 16 up and widened the op vocabulary to the two
render features the generator had never touched: border foreground blends and
underline styles.

- [x] `gen.cr` gained `blend:` (1-3 stops), `blendoff:` and `ustyle:` ops, so
      every sweep now covers `BorderForegroundBlend` and `UnderlineStyle`.
- [x] Ran 25,000 cases each on seeds 101-107 (175,000) and 4,000 on seed 201,
      then re-ran seeds 101 and 107 after the profile refactor: 179,000 cases
      with the extended vocabulary, zero differences. With Phase 16 that is
      ~193,000 rendered cases in total.
- [x] The blends found three real drifts, all in the Phase 1 feature:
      1. The CIELAB conversion used the classic rounded sRGB matrices
      (`0.4124564`...) while the pinned stack uses go-colorful's
      high-precision ones (`0.41239079926595948`...), and Crystal kept L*a*b*
      in 0..100 where go-colorful uses 0..1. Both shifted individual gradient
      steps by 1/255. `rgb_to_lab`/`lab_to_rgb` now mirror go-colorful v1.4.0
      including `lab_f`/`lab_finv`.
      2. Named colours resolved through the xterm palette (`Color("1")` =
      #cd0000); Go resolves them through x/ansi's `ansiHex`, the VGA palette
      (#800000). `Color#to_rgb` and `ansi256_index_to_rgb` now use an
      `ANSI_HEX_PALETTE` table copied from `ansiHex`.
      3. x/ansi writes a 16-bit channel with `v > 0xff ? v >> 8 : v`, so a nearly
      black channel is emitted as its raw 16-bit value (`38;2;210;1;3`).
      `float_channel_to_u8` mirrors that, which is what makes the darkest
      blend cells match byte for byte.
- [x] Found while splitting the palettes: the render-time profile
      (`StyleRenderer#color_profile`) had its own nearest-neighbour quantiser
      that disagreed with the shard's faithful `Profile#convert` on 519 of 1458
      grid colours. It now delegates to the shard, so both Crystal entry points
      give Go's colours; the approximate `rgb_to_ansi16_index` /
      `rgb_to_ansi256_index` helpers and their palette are gone.
- [x] Verified the profile path against Go directly: a 729-colour RGB grid
      through the `colorprofile` writer matches Go's writer at the ANSI and
      ANSI256 profiles (1458/1458), and the render-time path now matches the
      shard (1458/1458).
- [x] Regression specs: `spec/blend_parity_spec.cr` (gradient + VGA palette +
      underline style) and a render-time downsampling block in
      `spec/color_spec.cr`, all expectations dumped from Go.
- [ ] Standing rule from Phase 16 still applies, and now covers blends: run
      `tools/parity_fuzz/run.sh` after touching `Style#apply_border`,
      `Style#render`, `Text.width`, `Text.truncate`, the colour conversions or on
      a pin bump.

## Phase 18 — SGR pen reading (ultraviolet 1.1.10) — done

Phase 15 left mixed-separator SGR as a divergence on the assumption that Go's
parser was at fault. It was not: Go reads the pen from the parser's parameters,
and the Crystal port re-split a parameter string, which loses the structure the
reader depends on.

- [x] Root cause: Go's `WrapWriter` calls `uv.ReadStyle(params, &pen)` with
      `ansi.Params`, where every parameter carries a `HasMore` flag for
      sub-parameters and an empty parameter is a real entry. ultraviolet's port
      took a `String` and re-split it on `;` then `:`, so
      `ansi.ReadStyleColor` never saw the ambiguous group and the remaining
      numbers landed on different attributes.
- [x] Verified `ansi` itself was already correct — its parser produces exactly
      Go's parameters for all five forms (`[0:38 more=false] [1:2 more=true]
      [2:0 more=true] …`), and `read_style_color` is a faithful port. The fix
      belongs one layer up, in ultraviolet; no `ansi` change was needed.
- [x] Upstream fix: `dsisnero/ultraviolet` PR #5, released as **v1.1.10**
      (`fc2fac7`). `read_style(params : Ansi::Params, pen)` is now a direct port
      of Go's `ReadStyle` (same attribute table, same `HasMore` rule for
      underline styles, `Ansi.read_style_color` for the 38/48/58 groups); the
      string overload tokenises through the parser and delegates. New
      `spec/read_style_parity_spec.cr` pins Go's pen field for field; 479 specs
      green in the shard.
- [x] lipgloss bumped to ultraviolet **1.1.10** and `WrapWriter`
      (`src/wrap.cr`) now passes the parser's params straight through; the lossy
      `params_to_style_string` helper is gone.
- [x] `spec/wrap_parity_spec.cr`: the four "locked divergence" cases became
      ordinary parity cases and the ITU-T colon form joined them.
- [x] Gates after the bump: format, ameba, 208 examples, `make inventory`,
      `crystal build --no-codegen`, and a 6,000-case fuzz sweep — all clean.

## Phase 19 — Table, list and tree sweeps — done

The render sweep never touched the table, list or tree renderers, which were
pinned only by Go's goldens. This phase gave them the same differential
treatment: random tables (`table_run.sh`) and random nested lists and trees
(`list_run.sh`).

- [x] Table sweep found six drifts, all fixed:
      1. `style(row, col)` ignored the base style. Go returns
      `styleFunc(row, col).Inherit(baseStyle)`, and without a style function
      the base style is the cell style.
      2. `BaseStyle` did not inherit into `BorderStyle`, and `BorderStyle` did
      not inherit the base, so borders lost the base style's colours.
      3. The final pass rendered through `@base_style`, applying it twice; Go
      clamps with a fresh empty style carrying only MaxHeight/MaxWidth, and
      MaxHeight uses the configured height (0 = off).
      4. `YOffset` applied even without a manual height. Go's resizer reports
      every row visible in that case.
      5. The trailing newline was never trimmed before the clamp, so the last
      empty line was padded by the alignment pass and appeared as trailing
      spaces.
      6. `construct_row` skipped its newline on the last row when the bottom
      border was off, and the top border/header newlines were conditional.
      Go writes all of them unconditionally and trims one at the very end.
- [x] Supporting `Text` work: `sum_width` (ansi.StringWidth semantics, summed
      across newlines) feeds `Text.truncate`, which now takes a tail, inserts it
      at the cut point like ansi.Truncate and keeps the keycap-as-one-cell quirk.
      The table's private grapheme-loop copy delegates to it.
- [x] List/tree sweep found two drifts, fixed in the tree renderer: Go wraps the
      parent prefix and the alignment padding in the enumerator's background-only
      style (`enumBgStyle`), so an empty prefix still emits a styled run, and the
      padded root line is rendered through the root style twice.
      `normalize_sgr_reset` (which rewrote input `\e[0m` to `\e[m`) is gone: Go
      never rewrites resets that came from the input.
- [x] Specs and fixtures now mirror Go's tests exactly. Every file under
      `spec/**/testdata` is byte-identical to Go's copy (verified by comparing
      each against `vendor/lipgloss`); the inner-borders case reads Go's golden
      with no normaliser, the y-offset case reads `TestTableHeightWithYOffset`,
      the duplicated width-shrink specs are gone in favour of the existing
      `TestTableWidthShrink` subtests, and the invented `with_overflow` case (no
      Go test, stale fixture) is dropped — the randomised sweep covers overflow
      with row borders continuously.
- [x] Sweeps after the fixes: tables 1,500 cases each on seeds 7, 9 and 10 plus
      earlier seeds (10,200 total), lists/trees 300 each on seeds 1-4 and 400
      each on 3-4 (1,700 total), zero differences. 206 examples green throughout.
- [ ] Standing rule: run `table_run.sh` and `list_run.sh` after touching
      `src/style_table.cr`, `src/lipgloss/renderer.cr`, `Text.truncate` or on a
      pin bump.

## Phase 20 — Pin bump: v2.0.5 → v2.1.1 — done

The vendor pin moved three tags (28 commits, 13 non-test files in the root
package). The refresh flow from `AGENTS.md` was followed: move the submodule,
regenerate the generated manifests (never the curated ledger), re-base the
ledger, port the deltas, then re-run every corpus and sweep.

- [x] Submodule moved to `v2.1.1` (`a79c946`); `docs/porting-parity.md` records
      the new pin and a per-change porting table.
- [x] Ledger: three new upstream symbols recorded (`Table.FitContent`,
      `isSpaceSequence`, `resizer.minWidth`) and one removed row dropped
      (`color.go::const::shift`, which v2.1.1 inlines). 731 items, 311 tests.
- [x] Ported behaviour (details in `docs/porting-parity.md`): the compat
      background query now really runs (`Lipgloss.has_dark_background?` queries
      OSC 11 once, honours `NO_COLOR`, and treats a failed query as dark, exactly
      like Go's compat `init`) — it previously returned the static default, so
      `AdaptiveColor` always resolved to its dark variant. The compat colour
      types now also render the way Go does: through RGBA, so the chosen colour's
      channels are written as a truecolor SGR, and `CompleteColor` selects its
      variant from the compat profile (the detected terminal profile) instead of
      the per-style renderer; inline newlines
      become spaces; the space styler walks ANSI sequences and passes escapes
      through; margin backgrounds terminate per line; `UnsetUnderline` unsets the
      rule; `Wrap` closes before reading the buffer; zero-width border runes
      advance the loop; `RGBColor#rgba` duplicates the 8-bit channel; dark-colour
      detection uses CIELAB lightness; `NO_COLOR` suppresses the background;
      `List.alphabet` is bijective base-26; `Tree#offset` skips from both ends
      and clamps; nil tree values become ""; table `FitContent`, the negative
      `YOffset` guard and the column width floor with fallback passes.
- [x] Re-captured the corpora the pin changed, from Go: the 16 wrap pen cases
      (the `Close` ordering adds a trailing reset) and the margin-background
      render case. The table content-wrapping failure resolved with the resizer
      floor port, not a spec change.
- [x] Ported the 11 tests Go added for these changes
      (`spec/v2_1_1_upstream_spec.cr`), each mirroring its Go test including
      `TestFitContent`'s four goldens, which are read from the vendor tree.
- [x] Sweeps on the new pin: 12,000 + 8,000 render/wrap cases, 2,500 tables,
      600 lists/trees, zero differences. The harness grew `mbg:` (margin
      background), `fitc` (FitContent) and `afg:`/`cfg:` (compat adaptive and
      complete colours) ops so the new features stay covered.
- [x] Gates: format, ameba (56 files), 219 examples, whole inventory set, build.
- [ ] Standing note: the next bump follows the same flow; the corpora that
      encode Go output must be re-captured from the new pin rather than edited
      to fit Crystal.

## Phase 21 — Upstream examples — done

Next-up item 2 from the previous resume block: the 115 `skipped` ledger rows were
the upstream demo programs under `examples/`. All library-facing programs are now
ported 1:1 and diffed against Go; the six Bubble Tea TUI programs (the three
`blending/*/bubbletea` frame demos, `color/bubbletea`, `compat/bubbletea` and the
`ssh` wish server) are the only rows left skipped.

- [x] `tools/example_parity/`: a differential harness for programs rather than
      styles. It builds each upstream Go example (from a copy of the pinned
      examples module in `temp/`, so `go build`'s `go.mod` rewrite never touches
      the submodule and parallel runs cannot interfere) and the Crystal port,
      runs both from the same scratch directory with stdin on `/dev/null` and
      stdout piped, and diffs the bytes. Targets are upstream paths
      (`list/simple`, `blending/linear-1d/standalone`, …); `skip.txt` records the
      programs with no differential target; `normalize/<slug>.py` normalises
      Go-side nondeterminism (`brightness` iterates a map). `make examples`
      compiles every port, `make examples-parity` runs the diff.
- [x] 26 ports, each with a header naming the upstream file: `brightness`,
      `canvas`, `layout`, `color/standalone`, `compat/standalone`,
      `blending/linear-1d/standalone`, `blending/linear-2d/standalone`, `list`
      (simple, roman, duckduckgoose, grocery, sublist, glow), `table` (ansi,
      chess, languages, mindy, pokemon), `tree` (simple, styles, rounded,
      background, makeup, toggle, selection, files).
- [x] API gap the examples exposed: Go's colour setters take any `color.Color`,
      so `Foreground(Lighten(...))`, `Background(LightDark(...))` and
      `BorderForeground(LightDark(...))` are legal Go. The port's setters only
      accepted the palette and compat kinds, which left `RGBAColor` — what
      `Lighten`/`Darken` return and what `LightDark` can pick — and an explicit
      nil unassignable. Added `Lipgloss::StyleColor` and a `normalize_color`
      helper: `RGBAColor` becomes its 8-bit `Color` (Go writes the value's
      `RGBA()` through the writer, which yields the same channels) and nil keeps
      the property set without a colour (Go's `colorOrNil(nil)`). Applied to
      `foreground`, `background`, `margin_background`, `underline_color`, the
      four `border_*_foreground` / `border_*_background` setters,
      `border_foreground` / `border_background` and `border_foreground_blend`.
      New spec block in `spec/color_spec.cr` locks all of it from Go's output.
- [x] Fixed three stale examples that nothing compiled: the `blending/*/bubbletea`
      variants called `.r/.g/.b` on a `Lipgloss::Color` (the blend functions
      return colours now) and `list/glow` printed with `puts` instead of
      `Lipgloss.print`, so it kept escape codes Go strips.
- [x] Ledger: the 73 rows under the 26 ported programs flipped to `ported` with
      file refs and a note naming the realization (`WIDTH`, `color_grid`,
      `DirNode#to_s`, …); the 42 rows under the six TUI programs stay `skipped`
      with the Bubble Tea rationale. 731 items: 678 `ported`, 42 `skipped`, 11
      `intentional_divergence`.
- [x] `skip.txt` explains the five skipped Bubble Tea targets: the Go side opens
      `/dev/tty` and exits non-zero under the harness, and the Crystal files there
      are static one-frame variants with nothing to diff. (`ssh` has no Crystal
      file at all, so it is not discovered.)
- [x] Harness gotchas: piped stdout strips colour on both sides, so the diff
      covers layout/composition and *not* SGR sequence fidelity (the corpora and
      fuzz sweeps cover that; keep colour kinds faithful anyway). Go's
      `os.ReadDir` order is sorted, so `tree/files` sorts `Dir.children`; both
      sides run in the same fixture directory because that example prints its
      working directory.
- [x] Harness performance: the prepared copy of the examples module is cached
      under `temp/` with a stamp over the pinned `go.mod`/`go.sum`, and tidied
      once. A copy per run made every `go build` re-resolve the module graph,
      which dominated the run: a full pass went from ~12 minutes to ~4.
- [x] Gates: `crystal tool format --check src spec tools examples`, `ameba src
      spec examples` (89 files, green), `crystal spec` (225 examples), `make
      examples` (31 programs), `make inventory`, a full
      `tools/example_parity/run.sh` pass (26 ok, 5 skipped), and the three fuzz
      sweeps on seed 602 (2,000 render/wrap, 400 tables, 160 lists/trees).

## Phase 22 — Bubble Tea examples (model-level parity) — done

Phase 21 left the six Bubble Tea programs skipped: they read terminal events, need
a TTY and exit non-zero under a pipe, so a program run cannot be diffed. With
`bubbletea` and `golden` available as dev dependencies, the layer lipgloss owns
(the model's `view`) is now tested against the Go model, scripted and headless.
All five Bubble Tea demos are ported and covered; only the `ssh` Wish server
stays skipped.

- [x] `shard.override.yml` maps the `lipgloss` dependency (pulled in by
      `bubbletea`) to the repository root, so `require "lipgloss"` in TUI code
      resolves to this checkout rather than the published shard. The override is
      committed; `shards install` turns `lib/lipgloss` into a symlink to the repo.
- [x] `spec/spec_helper.cr` now loads the library by shard name for the same
      reason, and fails loudly (`File.realpath` check) if `lib/lipgloss` does not
      point at the checkout, instead of silently testing an installed copy.
- [x] `examples/color/bubbletea` is a real port: `model.cr` (Styles, Model with
      `init`/`update`/`view`, 1:1 with `main.go`) and `main.cr` (program wiring,
      including the exit message). The old static one-frame variant is gone.
      Go's `Init` sets `m.yes = true` through a value receiver, so the store is
      lost; the port keeps that behaviour and says so in a comment.
- [x] `tools/tui_parity/`: per target a Go probe (`package main` test that sees
      the unexported model, injected into the cached examples module and removed
      after the run) and a Crystal frames module (`-Dtui_probe`), both printing
      the same report: state flags, returned `cmd`, `alt_screen` and the view
      content, one block per scripted message. The script is window size,
      background colour and keys — no timers, no TTY, no profile detection — so
      the frames are deterministic. It diffs the views, not a Program run: the
      renderer belongs to bubbletea, so a Program byte diff would test that port.
- [x] `spec/tui_example_parity_spec.cr` + five goldens under `spec/testdata/tui/`
      (captured with `make tui-capture`, which verifies against Go first; each is
      byte-identical to the Go report) so `crystal spec` covers the frames without
      `go` on PATH. `Golden.init` is required for `GOLDEN_UPDATE=1` to take
      effect; `*.golden.meta` is gitignored (capture timestamp).
- [x] Shared module preparation: `tools/example_parity/prepare_go_module.sh`
      holds the cached, tidied `goexamples` copy used by both harnesses.
- [x] The other four demos ported the same way — `compat/bubbletea`,
      `blending/linear-1d/bubbletea`, `blending/linear-2d/bubbletea`,
      `blending/border-blend-rotation/bubbletea` — each as `model.cr` + `main.cr`
      with a Go probe, a frames module and a golden. The scripts cover what each
      model does: window size before the gradient exists (both `linear-*`),
      angle/width/height keys and gradient selection plus a mouse click
      (`linear-2d`), tick messages at 5/10/355/360/725 so the rotation offset
      wraps (`border-blend-rotation`), and the compat background flag pinned dark
      then light on an already-built style set (`compat/bubbletea`).
- [x] Each model lives in a module named after its example
      (`ColorBubbleteaExample`, `Linear2DBubbleteaExample`, …) because each Go
      file is its own `package main`: without it the five `Model`/`Styles`/constants
      collide as soon as one program requires more than one example (the spec does).
- [x] Ledger: 38 rows under the five programs flipped to `ported` (class Model,
      class Styles, newStyles, init/update/view, updateGradient, clamp, the tick
      message/function/consts, main.cr). 731 items: 716 `ported`, 4 `skipped`, 11
      `intentional_divergence`; the four skipped rows are `ssh`.
- [ ] `ssh` stays skipped on purpose: it is a Wish SSH server (`ssh.Session`
      plumbing, host key, `ListenAndServe`) with no Crystal Wish port, and the only
      lipgloss surface is a `Place` with whitespace chars/style that the
      layout/whitespace corpora already pin. The row rationale records this.
- [ ] Optional, if the renderer ever becomes a target: one whole-Program smoke
      through `with_input`/`with_output` for `color/bubbletea`. A mismatch there
      is a bubbletea.cr bug to upstream with the shard-patch workflow, not a
      lipgloss one.

## Phase 23 — Release v2.1.1 — done

The port has been feature-complete since Phase 22: all of `src/` is ported and
every upstream example except `ssh` is checked against Go. This phase ties the
shard version to the pin and tags it.

- [x] `shard.yml` `version: 2.0.4` → `2.1.1` and `Lipgloss::VERSION` `"2.0.0"` →
      `"2.1.1"`, so the shard version tracks the pinned upstream revision instead
      of lagging four releases behind.
- [x] `CHANGELOG.md`: one section for the release covering the v2.0.5 → v2.1.1
      upstream deltas (they had no release of their own), the widened colour
      setters, the `blend2d` array overload and the ported examples.
- [x] `docs/porting-parity.md` records that the shard version tracks the pin and
      that `examples/ssh` is the single deliberate exclusion.
- [x] Tag `v2.1.1` on the release commit, matching upstream's tag (the repository
      already tags `v2.0.1` … `v2.0.4`); the tag message names the `ssh`
      exclusion.
- [ ] Publishing is the only step left: `git push origin main v2.1.1`.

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
- None in parsing any more: mixed-separator SGR used to be a divergence and is
  now a parity case (Phase 18, ultraviolet 1.1.10).
- Timing, not value: the compat background query runs on first use instead of in
  the compat package's `init` (see the gotchas above). Crystal's single require
  graph makes an init-time query a cost every consumer pays; the value, the
  `NO_COLOR` skip and the failure rule are Go's.
