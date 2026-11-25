#!/usr/bin/env bash
# Differential fuzz sweep: render/wrap random styles with the pinned Go
# implementation (vendor/lipgloss) and with the Crystal port, then compare.
#
# Usage: tools/parity_fuzz/run.sh [seed] [case-count]
#
# The Go probe is copied into vendor/lipgloss for the run (so the pinned module's
# dependencies resolve) and removed afterwards, leaving the submodule clean.
set -euo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
seed=${1:-1}
count=${2:-1500}
work="$root/temp/parity_fuzz"
probe="$root/vendor/lipgloss/zz_parity_fuzz_probe_test.go"

mkdir -p "$work"
trap 'rm -f "$probe"' EXIT

crystal run "$root/tools/parity_fuzz/gen.cr" -- "$work/cases.ndjson" "$seed" "$count"
cp "$root/tools/parity_fuzz/probe_test.go" "$probe"
(
  cd "$root/vendor/lipgloss"
  # -count=1 disables the test cache: the case file is passed through the
  # environment, which Go does not hash, so a cached PASS would leave a stale
  # result file behind.
  FUZZ_CASES="$work/cases.ndjson" FUZZ_OUT="$work/go.json" \
    go test -count=1 -run TestParityFuzzProbe ./ >/dev/null
)
crystal run "$root/tools/parity_fuzz/run.cr" -- "$work/cases.ndjson" "$work/crystal.json"
python3 "$root/tools/parity_fuzz/diff.py" "$work/cases.ndjson" "$work/go.json" "$work/crystal.json"
