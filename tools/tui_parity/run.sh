#!/usr/bin/env bash
# Differential parity for the Bubble Tea examples: drives the upstream Go model
# and the Crystal port through the same scripted message sequence and compares
# the views they produce.
#
# Usage: tools/tui_parity/run.sh [target ...]
#
#   tools/tui_parity/run.sh                     # every target below
#   tools/tui_parity/run.sh color/bubbletea     # one
#
# A target is the upstream example path. Per target the harness needs
#   tools/tui_parity/<slug>_probe_test.go   Go side (package main, so it can see
#                                           the example's unexported model)
#   tools/tui_parity/<slug>_frames.cr       Crystal side, prints under -Dtui_probe
# where <slug> is the path with slashes replaced by underscores.
#
# The Go probe is copied into the cached copy of the pinned examples module for
# the run and removed afterwards, so the submodule stays clean. The report is the
# model's `view` output plus its state flags, not a whole-program capture: the
# renderer belongs to bubbletea, so the parity target is what lipgloss renders.
set -uo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
work="$root/temp/tui_parity"
. "$root/tools/example_parity/prepare_go_module.sh" "$root" "$work"
goexamples="$GOEXAMPLES"

declare -a targets=("$@")
if [ ${#targets[@]} -eq 0 ]; then
  while IFS= read -r line; do
    line="${line%%#*}"
    line="$(printf '%s' "$line" | tr -d '[:space:]')"
    [ -n "$line" ] && targets+=("$line")
  done <"$root/tools/tui_parity/targets.txt"
fi

if [ ${#targets[@]} -eq 0 ]; then
  echo "no targets: pass one or list it in tools/tui_parity/targets.txt" >&2
  exit 2
fi

fail=0
for target in "${targets[@]}"; do
  slug=$(printf '%s' "$target" | tr '/' '_')
  go_probe="$root/tools/tui_parity/${slug}_probe_test.go"
  crystal_frames="$root/tools/tui_parity/${slug}_frames.cr"
  go_pkg="$goexamples/$target"
  injected="$go_pkg/zz_tui_probe_test.go"

  if [ ! -f "$go_probe" ] || [ ! -f "$crystal_frames" ]; then
    echo "MISS $target (needs ${slug}_probe_test.go and ${slug}_frames.cr)"
    fail=1
    continue
  fi
  if [ ! -d "$go_pkg" ]; then
    echo "MISS $target (no vendor/lipgloss/examples/$target)"
    fail=1
    continue
  fi

  rm -f "$injected"
  cp "$go_probe" "$injected"
  if ! ( cd "$goexamples" && TUI_OUT="$work/out/$slug.go.txt" GOFLAGS=-mod=mod \
    go test -count=1 -run TestTUIProbe "./$target" ) >"$work/out/$slug.gotest.log" 2>&1; then
    echo "FAIL $target (go probe)"
    sed 's/^/    /' "$work/out/$slug.gotest.log" | tail -15
    rm -f "$injected"
    fail=1
    continue
  fi
  rm -f "$injected"

  if ! CRYSTAL_CACHE_DIR="$root/.crystal-cache" \
    crystal build -Dtui_probe -o "$work/bin/$slug" "$crystal_frames" \
    >"$work/out/$slug.build.log" 2>&1; then
    echo "FAIL $target (crystal build)"
    sed 's/^/    /' "$work/out/$slug.build.log" | tail -15
    fail=1
    continue
  fi

  "$work/bin/$slug" >"$work/out/$slug.crystal.txt" 2>"$work/out/$slug.crystal.err"

  if diff -u "$work/out/$slug.go.txt" "$work/out/$slug.crystal.txt" >"$work/out/$slug.diff"; then
    echo "ok   $target"
  else
    echo "FAIL $target (views differ)"
    sed 's/^/    /' "$work/out/$slug.diff" | head -40
    fail=1
  fi
done

exit $fail
