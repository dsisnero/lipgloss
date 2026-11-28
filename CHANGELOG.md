# Changelog

All notable user-facing changes to this project will be documented in this file.

Changes are grouped by release date and category. Only user-facing changes are included — internal refactors, test updates, and CI changes are omitted.

## 2026-11-24

### Added

- Colour setters (`foreground`, `background`, `margin_background`,
  `underline_color`, `border_foreground`, the per-side border foreground and
  background setters, `border_background` and `border_foreground_blend`) accept
  Go's whole `color.Color` surface: the result of `Lipgloss.lighten`/`darken`, a
  `Lipgloss.light_dark` pick, or an explicit `nil`. Previously only palette and
  compat colours compiled.
- 26 upstream demo programs are ported under `examples/` (brightness, canvas,
  layout, color/compat standalone, the blending standalone gradients, list,
  table and tree demos), each diffed against the Go program by
  `tools/example_parity/run.sh`.
- The five Bubble Tea demos are ported as real programs (`color`, `compat`,
  `blending/linear-1d`, `blending/linear-2d`, `blending/border-blend-rotation`).
  The TUIs cannot be diffed as programs, so `tools/tui_parity/` drives each Go
  model and Crystal model through the same scripted messages and compares the
  views; `make tui-parity` runs it and `golden` snapshots keep them in
  `crystal spec`.