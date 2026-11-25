#!/usr/bin/env bash
# Differential fuzz sweep for tables: render random tables with the pinned Go
# implementation (vendor/lipgloss/table) and with the Crystal port, then compare.
#
# Usage: tools/parity_fuzz/table_run.sh [seed] [case-count]
#
# The Go probe is copied into vendor/lipgloss for the run and removed afterwards,
# leaving the submodule clean.
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
seed=${1:-1}
count=${2:-400}
work="$root/temp/parity_fuzz"
probe="$root/vendor/lipgloss/zz_parity_fuzz_table_probe_test.go"

mkdir -p "$work"
trap 'rm -f "$probe"' EXIT

crystal run "$root/tools/parity_fuzz/table_gen.cr" -- "$work/table_cases.ndjson" "$seed" "$count"
cp "$root/tools/parity_fuzz/table_probe_test.go" "$probe"
(
  cd "$root/vendor/lipgloss"
  # -count=1 disables the test cache: the case file arrives through the
  # environment, which Go does not hash.
  FUZZ_CASES="$work/table_cases.ndjson" FUZZ_OUT="$work/table_go.json" \
    go test -count=1 -run TestParityFuzzTableProbe ./ >/dev/null
)
crystal run "$root/tools/parity_fuzz/table_run.cr" -- "$work/table_cases.ndjson" "$work/table_crystal.json"
python3 "$root/tools/parity_fuzz/diff.py" "$work/table_cases.ndjson" "$work/table_go.json" "$work/table_crystal.json"
