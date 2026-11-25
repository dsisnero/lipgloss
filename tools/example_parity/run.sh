#!/usr/bin/env bash
# Differential parity for the ported examples: builds the Go example from
# vendor/lipgloss/examples and the Crystal port under examples/, runs both with
# stdin attached to /dev/null and stdout piped (so neither side sees a tty),
# then compares the bytes.
#
# Usage: tools/example_parity/run.sh [example ...]
#
#   tools/example_parity/run.sh                 # every ported example
#   tools/example_parity/run.sh list/simple     # one
#   tools/example_parity/run.sh list table tree # groups
#
# A target is the upstream example path without the `examples/` prefix:
# `list/simple` maps to vendor/lipgloss/examples/list/simple/main.go and to
# examples/list/simple/main.cr.
#
# The upstream examples module is not tidy and `go build` rewrites its go.mod,
# so the module is copied into temp/ with its `replace` pointing at the absolute
# pinned checkout: the submodule stays clean and no run can race on it. The copy
# is tidied once and reused (a fresh copy per run makes every `go build`
# re-resolve the module graph, which dominates the run time). An example whose
# Go side is not reproducible byte for byte (map iteration order) can ship a
# normaliser in normalize/<slug>.py, applied to both outputs.
set -uo pipefail

root=$(cd "$(dirname "$0")/../.." && pwd)
work="$root/temp/example_parity"
mkdir -p "$work/bin" "$work/out"

goexamples="$work/goexamples"
stamp="$work/goexamples.stamp"
want=$(cat "$root/vendor/lipgloss/examples/go.mod" "$root/vendor/lipgloss/examples/go.sum" "$0" | shasum | cut -d' ' -f1)

if [ ! -d "$goexamples" ] || [ ! -f "$stamp" ] || [ "$(cat "$stamp")" != "$want" ]; then
  lock="$work/.goexamples.lock"
  tries=0
  until mkdir "$lock" 2>/dev/null; do
    sleep 0.2
    tries=$((tries + 1))
    if [ $tries -gt 900 ]; then
      echo "could not lock $lock" >&2
      exit 2
    fi
  done
  if [ ! -d "$goexamples" ] || [ ! -f "$stamp" ] || [ "$(cat "$stamp")" != "$want" ]; then
    tmp="$work/goexamples.build.$$"
    rm -rf "$tmp"
    cp -R "$root/vendor/lipgloss/examples" "$tmp"
    perl -pi -e "s|=> \\.\\./|=> $root/vendor/lipgloss|" "$tmp/go.mod"
    ( cd "$tmp" && GOFLAGS=-mod=mod go mod tidy ) >"$work/goexamples.tidy.log" 2>&1 || true
    rm -rf "$goexamples"
    mv "$tmp" "$goexamples"
    printf '%s' "$want" >"$stamp"
  fi
  rmdir "$lock"
fi

# Expand "list" or "list/simple" selectors into concrete example paths.
declare -a targets=()
for arg in "$@"; do
  if [ -f "$root/examples/$arg/main.cr" ]; then
    targets+=("${arg%/}")
    continue
  fi
  while IFS= read -r file; do
    targets+=("$file")
  done < <(cd "$root" && find "examples/$arg" -name main.cr 2>/dev/null | sed 's|^examples/||; s|/main.cr$||' | sort)
done

if [ ${#targets[@]} -eq 0 ] && [ $# -eq 0 ]; then
  while IFS= read -r file; do
    targets+=("$file")
  done < <(cd "$root" && find examples -name main.cr | sed 's|^examples/||; s|/main.cr$||' | sort)
fi

if [ ${#targets[@]} -eq 0 ]; then
  echo "no examples matched: $*" >&2
  exit 2
fi

skipped_file="$root/tools/example_parity/skip.txt"
skipped=""
if [ -f "$skipped_file" ]; then
  skipped=" $(sed 's/#.*//; s/[[:space:]]//g' "$skipped_file" | grep -v '^$' | tr '\n' ' ') "
fi

fail=0
for rel in "${targets[@]}"; do
  slug=$(printf '%s' "$rel" | tr '/' '_')
  crystal_src="$root/examples/$rel/main.cr"
  go_dir="$root/vendor/lipgloss/examples/$rel"

  case "$skipped" in
    *" $rel "*)
      echo "skip $rel (see tools/example_parity/skip.txt)"
      continue
      ;;
  esac

  if [ ! -f "$crystal_src" ]; then
    echo "MISS $rel (no $crystal_src)"
    fail=1
    continue
  fi
  if [ ! -f "$go_dir/main.go" ]; then
    echo "MISS $rel (no vendor/lipgloss/examples/$rel/main.go)"
    fail=1
    continue
  fi

  if ! CRYSTAL_CACHE_DIR="$root/.crystal-cache" \
    crystal build -o "$work/bin/$slug.crystal" "$crystal_src" 2>"$work/out/$slug.build.err"; then
    echo "FAIL $rel (crystal build)"
    sed 's/^/    /' "$work/out/$slug.build.err" | tail -20
    fail=1
    continue
  fi

  if ! (cd "$goexamples" && GOFLAGS=-mod=mod go build -o "$work/bin/$slug.go" "./$rel") \
    >"$work/out/$slug.gobuild.log" 2>&1; then
    echo "FAIL $rel (go build)"
    sed 's/^/    /' "$work/out/$slug.gobuild.log" | tail -20
    fail=1
    continue
  fi

  # Both sides run from the same scratch directory (a copy of the shared
  # fixtures), so examples that walk the working directory — and print it —
  # see the same paths. The binaries themselves live elsewhere.
  run_dir="$work/run/$rel"
  rm -rf "$run_dir"
  mkdir -p "$run_dir"
  cp -R "$root/tools/example_parity/fixtures/." "$run_dir/" 2>/dev/null || true
  for side in go crystal; do
    ( cd "$run_dir" && "$work/bin/$slug.$side" </dev/null >"$work/out/$slug.$side.txt" 2>"$work/out/$slug.$side.err" )
    status=$?
    if [ $status -ne 0 ]; then
      echo "FAIL $rel ($side exited $status)"
      sed 's/^/    /' "$work/out/$slug.$side.err" | tail -10
      fail=1
    fi
  done

  normaliser="$root/tools/example_parity/normalize/$slug.py"
  for side in go crystal; do
    if [ -f "$normaliser" ]; then
      python3 "$normaliser" <"$work/out/$slug.$side.txt" >"$work/out/$slug.$side.norm.txt"
    else
      cp "$work/out/$slug.$side.txt" "$work/out/$slug.$side.norm.txt"
    fi
  done

  if diff -u "$work/out/$slug.go.norm.txt" "$work/out/$slug.crystal.norm.txt" >"$work/out/$slug.diff"; then
    echo "ok   $rel"
  else
    echo "FAIL $rel (bytes differ)"
    sed 's/^/    /' "$work/out/$slug.diff" | head -40
    fail=1
  fi
done

exit $fail
