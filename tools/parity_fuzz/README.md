# parity_fuzz

Differential fuzz sweep for the Go → Crystal port. Random styles (attributes,
colour kinds, borders and sides, border foreground blends and their offset,
underline styles, padding/margins, width/height, max sizes, alignment, tabs,
transforms, hyperlinks, inline mode, whitespace colouring) and random wrap
inputs are rendered by the pinned Go implementation and by the Crystal port,
then compared byte for byte.

The sweeps in `plans/parity.md` (Phases 16, 17 and 19) found sixteen drift bugs
that the hand-picked corpora missed, so run them whenever the upstream pin moves
and after touching `Style#render`, `Style#apply_border`, the table renderer, the
list/tree renderer, measuring, truncation or the colour conversions.

## Running

```bash
tools/parity_fuzz/run.sh            # styles + wrap: seed 1, 1500 cases
tools/parity_fuzz/run.sh 7 2500     # another seed, more cases
tools/parity_fuzz/table_run.sh 1 1200   # tables
tools/parity_fuzz/list_run.sh 1 400     # lists and trees
```

Exit code is non-zero when any case differs. Results land in
`temp/parity_fuzz/` (`cases.ndjson`, `go.json`, `crystal.json`).

The Go probe (`probe_test.go`) is copied into `vendor/lipgloss` for the run so
the pinned module's dependencies resolve, then deleted again — the submodule
stays clean.

## Shrinking a failure

```bash
python3 tools/parity_fuzz/reduce.py
```

Greedily removes ops, shrinks text and wrap widths for every failing case, then
prints the distinct minimal repros and writes `temp/parity_fuzz/minimal.json`.
Feed the survivors into `spec/*_parity_spec.cr` with Go's output.

## Pieces

| File | Role |
|------|------|
| `gen.cr` / `probe_test.go` / `run.cr` | styles and wrap: generator, Go probe, Crystal runner |
| `table_gen.cr` / `table_probe_test.go` / `table_run.cr` | tables |
| `list_gen.cr` / `list_probe_test.go` / `list_run.cr` | lists and trees |
| `diff.py` | compares both sides and reports mismatches |
| `reduce.py` | delta-debugger for the render mismatches |
