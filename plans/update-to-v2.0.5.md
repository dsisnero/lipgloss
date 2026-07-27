# Update Vendor to v2.0.5 — Porting Plan

**Upstream:** charmbracelet/lipgloss `v2.0.0` → `v2.0.5`
**Branch:** `5bd778d` (tag `v2.0.5`, 24 commits ahead of `v2.0.0`)

## Phase 1 — Style: `underline_color` in `get_as_color` (1 file, 30 min)

**Go change:** `vendor/lipgloss/get.go:553` — added `underlineColorKey` case returning `s.ulColor` in `getAsColor`.

**Crystal target:** `src/style.cr` — find the `get_as_color` equivalent method and add the missing `underline_color_key` case.

**Test impact:** Crystal `get_spec.cr` likely doesn't test this path; add a spec mirroring `TestGetUnderlineColor` from Go `style_test.go`.

**Verification:** `crystal spec spec/get_spec.cr`

---

## Phase 2 — Query: terminal check in `BackgroundColor` (1 file, 15 min)

**Go change:** `vendor/lipgloss/query.go:57-59` — added early return when `!term.IsTerminal(in.Fd()) || !term.IsTerminal(out.Fd())` on Unix to prevent hangs.

**Crystal target:** `src/query.cr` — add a guard in `query_background_response` (or in `background_color`) to return nil/fallback when input or output isn't a terminal.

**Test impact:** `spec/writer_query_spec.cr` may need updating.

**Verification:** `crystal spec spec/writer_query_spec.cr`

---

## Phase 3 — Terminal: ANSI buffering fix (new file or patch, 30 min)

**Go change:** `vendor/lipgloss/terminal.go:97-123` — accumulates partial sequences in an `acc` buffer before filtering, only calling `filter` when `newState == ansi.NormalState`.

**Crystal target:** The existing `src/query.cr` reads byte-by-byte in a loop. There's no separate `terminal.cr`. This fix applies to how response sequences are accumulated — need to verify whether the Crystal implementation already handles split sequences correctly (it reads one byte at a time, which avoids the issue). This may be a no-op if the byte-by-byte approach is inherently safe.

**Action:** Verify that the Crystal byte-by-byte read loop doesn't suffer from the same partial-sequence bug. If safe, add a comment documenting why. If not safe, refactor to accumulate and filter.

**Verification:** `crystal spec spec/writer_query_spec.cr`

---

## Phase 4 — WrapWriter: nil parser guard after close (1 file, 10 min)

**Go change:** `vendor/lipgloss/wrap.go:66-68` — added nil check for `w.p` before advancing parser in `Write` after `Close` has returned it to the pool.

**Crystal target:** `src/wrap.cr:49-73` — add a nil guard for `@parser` in `WrapWriter#write`:

```crystal
def write(p : Bytes) : Int32
  parser = @parser
  return p.size unless parser  # <-- add this guard
  # ... rest unchanged
end
```

**Test impact:** Add a spec mirroring `TestWrapWriterWriteAfterClose` from Go `wrap_test.go`.

**Verification:** `crystal spec spec/wrap_spec.cr`

---

## Phase 5 — Table: `overflowHeight` + `visibleRowIndexes` refactor (1 file, 2-3h)

**This is the biggest change.** The Go `table/resizing.go` and `table/table.go` had significant changes:

### 5a — Resizer changes (`resizing.go`)

| Change | Description |
|--------|-------------|
| `expandRowHeights` | Mutates `r.rowHeights` in-place instead of returning new slice |
| `expandTableWidth` | Returns only `colWidths` (rowHeights via in-place mutation) |
| `shrinkTableWidth` | Returns only `colWidths` (rowHeights via in-place mutation) |
| `optimizedWidths` | Returns `(colWidths, rowHeights)` — rowHeights reads from `r.rowHeights` |
| `visibleRowIndexes` | Now returns 3 values: `(firstVisibleRowIndex, lastVisibleRowIndex, overflowHeight)` |
| `visibleRowIndexes` logic | Completely rewritten: bottom-up then top-down approach with `available` height budget, replaces old incremental printed-rows approach |

### 5b — Table changes (`table.go`)

| Change | Description |
|--------|-------------|
| Added `overflowHeight` field | Stored from `visibleRowIndexes` |
| `constructRow` signature | Now takes `isOverflow bool` parameter |
| Overflow row | Renders an "..." overflow row when not all rows fit, using `constructRow(overflowIdx, true)` with height from `overflowHeight` |
| `String()` | Calls `constructRow(r+1, true)` for overflow when `lastVisibleRowIndex != -2` |

### Crystal target: `src/style_table.cr`

**Sub-steps:**

1. Change `expand_row_heights` to mutate `@row_heights` in-place (return void)
2. Change `expand_table_width` and `shrink_table_width` to return only `col_widths`
3. Update `optimized_widths` to return `{col_widths, @row_heights}`
4. Rewrite `visible_row_indexes` to return `{Int32, Int32, Int32}` with the new bottom-up → top-down algorithm
5. Add `@overflow_height` property to `Table`
6. Update `resize` to capture all 3 return values
7. Update `construct_row` to accept `is_overflow` boolean, use `@overflow_height` when true
8. Update `string` / `construct_rows` to render overflow row when `@last_visible_row_index != -2`

### Golden file impacts

Go golden files that changed or were added:
- `TestTableHeightShrink/WithBorderRowPadding/HeightOf*.golden` — 25 new golden files for height shrink test
- `TestContentWrapping_WithHeight/LongHeaderContentLongAndShortRows/HeightOf*.golden` — 4 new golden files
- `TestTableHeightWithYOffset.golden` → `TestTableHeightWithOffset.golden` (renamed)
- `TestTableRowSeparators.golden` → now dir `TestTableRowSeparators/no_overflow.golden` + `TestTableRowSeparators/with_overflow.golden`
- `TestTableWidthShrink/DefaultBorders.golden`, `TestTableWidthShrink/NoBorders.golden`, `TestTableWidthShrink/OutlineBordersOnly.golden`
- `TestTableShrinkWithYOffset/WithHeaders.golden`, `TestTableShrinkWithYOffset/WithBorderRow.golden`, `TestTableShrinkWithYOffset/NoHeaders.golden`

Will need to generate Go golden files first, then copy to Crystal testdata, then port.

**Verification:** `crystal spec spec/table_spec.cr`

---

## Phase 6 — Regenerate golden files (30 min)

Run the full Go test suite to regenerate goldens for v2.0.5, then copy them into `spec/table/testdata/`. The new goldens include:
- `TestContentWrapping_WithHeight/` subdirectory
- `TestTableHeightShrink/` subdirectory  
- `TestTableWidthShrink/` subdirectory
- Updated `TestTableRowSeparators/` (was a single file, now a directory)
- Various individual goldens for new scenarios

---

## Phase 7 — Full verification (15 min)

1. `crystal tool format src spec`
2. `ameba src spec`
3. `crystal spec`
4. Run `go test ./...` in `vendor/lipgloss` to confirm all Go tests pass

---

## Phase 8 — Update `docs/porting-parity.md`

Update the pinned revision from `v2.0.0` to `v2.0.5` (will be managed by the `initialize-crystal-porting-project` skill or manually).

---

## Summary of Crystal files to modify

| File | Phases | Complexity |
|------|--------|------------|
| `src/style.cr` | 1 | Easy |
| `src/query.cr` | 2, 3 | Easy |
| `src/wrap.cr` | 4 | Trivial |
| `src/style_table.cr` | 5 | Complex |
| `spec/get_spec.cr` | 1 | Easy |
| `spec/wrap_spec.cr` | 4 | Easy |
| `spec/writer_query_spec.cr` | 2, 3 | Easy |
| `spec/table_spec.cr` + goldens | 5, 6 | Complex |
| `docs/porting-parity.md` | 6 | Trivial |

## Go golden files to regenerate (Phase 6)

```bash
cd vendor/lipgloss && go test ./table/ -update
```
