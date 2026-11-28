# tui_parity

Differential parity for the Bubble Tea examples. Each target drives the upstream
Go model and the Crystal port through the same scripted message sequence and
diffs the views they produce.

```bash
tools/tui_parity/run.sh                     # every target
tools/tui_parity/run.sh color/bubbletea     # one
make tui-parity                             # same as the first
```

Targets today: `color/bubbletea`, `compat/bubbletea`,
`blending/linear-1d/bubbletea`, `blending/linear-2d/bubbletea`,
`blending/border-blend-rotation/bubbletea` (`blending/linear-1d` and `linear-2d`
need a `WindowSizeMsg` to produce a view; the rotation demo's ticks are sent
directly, so no timer runs; `compat/bubbletea` pins the compat background flag and
renders dark then light). `ssh` is not ported: it is a Wish SSH server and has no
lipgloss surface beyond the page renderer, which the place/whitespace corpora
already cover.

Exit code is non-zero when any target differs. Outputs land in
`temp/tui_parity/out/` (`<slug>.go.txt`, `<slug>.crystal.txt`, `<slug>.diff`).

## What is compared

The model's `view` output plus its state flags (which styles/text are set, the
`cmd` the update returned, `alt_screen`, the cursor position and the mouse mode),
one report block per scripted message.
Each view is rendered as one quoted line (`\e` for ESC, `\n` for newlines), so a
frame that ends in padding spaces never leaves trailing whitespace in the
report or its golden — the repo hook rejects that in fixtures.
**Not** a whole-program capture: the terminal renderer belongs to bubbletea, so
a byte diff of a Program run would compare bubbletea.cr with Go's bubbletea. The
parity target here is what lipgloss renders, which is exactly `View`.

The script is explicit and slow-moving — window size, background colour messages
and keys — so the frames are deterministic: no timers, no TTY, no colour-profile
detection. Both sides are run the same way, so a diff means a real view
difference.

## Adding a target

Per target (`<path>` under `examples/`, slug is the path with `/` → `_`):

1. `examples/<path>/model.cr` — the Go file's style definitions and model
   (`update`/`view`), 1:1 with the Go declarations, wrapped in a module named
   after the example (each Go file is its own `package main`; the module keeps the
   models from colliding when the spec requires several at once).
2. `examples/<path>/main.cr` — the program wiring only.
3. `tools/tui_parity/<slug>_probe_test.go` — `package main`, so it can see the
   example's unexported model; builds the report into `$TUI_OUT`.
4. `tools/tui_parity/<slug>_frames.cr` — `module TuiParity::<Name>` with the same
   sequence, printing under `-Dtui_probe`.
5. `<slug>` in `targets.txt`.

The Go probe is copied into the cached copy of the pinned examples module as
`<path>/zz_tui_probe_test.go`, run, and deleted, so the submodule stays clean
(the same trick as `tools/parity_fuzz`).

## Snapshots

`spec/tui_example_parity_spec.cr` asserts the same reports from
`spec/testdata/tui/*.golden` (the `golden` shard), so `crystal spec` covers the
TUI views without `go` on PATH. Capture them only after a clean differential run:

```bash
# tools/tui_parity/run.sh, then GOLDEN_UPDATE=1 crystal spec ...
make tui-capture
```

Treat a golden as Go output: re-capture after a pin bump or a new scripted step,
never edit one to match Crystal. `*.golden.meta` sidecars are gitignored (they
carry a capture timestamp).

## Notes

- TUI examples require the library by shard name (`require "lipgloss"`), not
  by a relative path: bubbletea depends on the published lipgloss shard, and
  `shard.override.yml` maps that dependency to the repository root so both
  sides resolve to the same files. `spec/spec_helper.cr` fails loudly if
  `lib/lipgloss` does not point at the checkout.
- `background` messages are scripted rather than queried, so the runs do not
  depend on the terminal. Script pure black/white: Go's `IsDark()` and the port's
  luminance test agree there, and neither needs an OSC 11 round trip.
