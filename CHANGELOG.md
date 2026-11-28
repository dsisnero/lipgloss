# Changelog

All notable user-facing changes to this project will be documented in this file.

Changes are grouped by release and category. Only user-facing changes are
included — internal refactors, test updates, and CI changes are omitted.

## 2.1.1 — 2026-11-28

Tracks [lipgloss
v2.1.1](https://github.com/charmbracelet/lipgloss/releases/tag/v2.1.1). Every
upstream example program is ported and checked against Go except `ssh`, a Wish
SSH server (see [`plans/parity.md`](plans/parity.md), Phase 22).

### Added

- Colour setters (`foreground`, `background`, `margin_background`,
  `underline_color`, `border_foreground`, the per-side border foreground and
  background setters, `border_background` and `border_foreground_blend`) accept
  Go's whole `color.Color` surface: the result of `Lipgloss.lighten`/`darken`, a
  `Lipgloss.light_dark` pick, or an explicit `nil`. Previously only palette and
  compat colours compiled.
- `Lipgloss.blend2d` takes its stops as an array as well as a splat, matching
  `blend1d` and Go's `Blend2D(w, h, angle, stops...)`.
- 31 upstream demo programs are ported under `examples/`: the 26 library-facing
  ones (brightness, canvas, layout, color/compat standalone, the blending
  standalone gradients, list, table and tree demos) and the five Bubble Tea
  demos (`color`, `compat`, `blending/linear-1d`, `blending/linear-2d`,
  `blending/border-blend-rotation`). `ssh` stays out (see above).

### Changed

- Upstream pin moved v2.0.5 → v2.1.1 and the behavioural deltas are ported:
  inline-mode newlines become spaces, the space styler passes ANSI sequences
  through, margin backgrounds terminate per line, `UnsetUnderline` clears the
  rule, `Wrap` closes before reading the buffer, zero-width border runes advance
  the loop, `RGBColor#rgba` duplicates the 8-bit channel, dark-colour detection
  uses CIELAB lightness, `NO_COLOR` suppresses the compat background query,
  `List.alphabet` is bijective base-26, `Tree#offset` skips from both ends and
  clamps, and the table gains `FitContent`, the negative-`YOffset` clamp and the
  resizer column-width floor.
- Compat colours (`AdaptiveColor`, `CompleteColor`, `CompleteAdaptiveColor`)
  render the way Go does: through `RGBA`, so a chosen colour is written as a
  truecolor SGR, and `CompleteColor` selects its variant from the compat profile.
  The compat background query runs on first use instead of at package init.
- Examples are part of the gates: `make examples` compiles them,
  `tools/example_parity/run.sh` diffs programs against the pinned Go programs,
  and `tools/tui_parity/run.sh` diffs the Bubble Tea models' views.
