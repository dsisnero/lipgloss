#!/usr/bin/env bash
# Differential fuzz sweep for lists and trees.
#
# Usage: tools/parity_fuzz/list_run.sh [seed] [case-count]
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
seed=${1:-1}
count=${2:-300}
work="$root/temp/parity_fuzz"
probe="$root/vendor/lipgloss/zz_parity_fuzz_list_probe_test.go"

mkdir -p "$work"
trap 'rm -f "$probe"' EXIT

crystal run "$root/tools/parity_fuzz/list_gen.cr" -- "$work/list_cases.ndjson" "$seed" "$count"
cp "$root/tools/parity_fuzz/list_probe_test.go" "$probe"
(
  cd "$root/vendor/lipgloss"
  FUZZ_CASES="$work/list_cases.ndjson" FUZZ_OUT="$work/list_go.json" \
    go test -count=1 -run TestParityFuzzListProbe ./ >/dev/null
)
crystal run "$root/tools/parity_fuzz/list_run.cr" -- "$work/list_cases.ndjson" "$work/list_crystal.json"
python3 "$root/tools/parity_fuzz/diff.py" "$work/list_cases.ndjson" "$work/list_go.json" "$work/list_crystal.json"
