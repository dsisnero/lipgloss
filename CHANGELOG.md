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
- `examples/color/bubbletea` is ported as a real Bubble Tea program. The TUIs
  cannot be diffed as programs, so `tools/tui_parity/` drives the Go model and
  the Crystal model through the same scripted messages and compares the views;
  `make tui-parity` runs it and `golden` snapshots keep it in `crystal spec`.