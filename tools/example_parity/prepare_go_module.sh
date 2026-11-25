# Shared preparation for the differential harnesses that run Go code from the
# pinned upstream tree (example_parity, tui_parity).
#
# Sources into the caller's shell: sets PARITY_WORK to the caller's work dir and
# GOEXAMPLES to a tidy copy of vendor/lipgloss/examples whose `replace` directive
# points at the absolute pinned checkout. `go build`/`go test` rewrite the
# examples module (it is not tidy upstream), so it is copied instead of built in
# place: the submodule stays clean and no run can race on it. The copy is cached
# under the work dir with a stamp over the pinned go.mod/go.sum, and tidied once.
#
# Usage:
#   . "$root/tools/example_parity/prepare_go_module.sh" "$root" "$work"
set -uo pipefail

PARITY_ROOT=${1:?root directory required}
PARITY_WORK=${2:?work directory required}
mkdir -p "$PARITY_WORK" "$PARITY_WORK/bin" "$PARITY_WORK/out"

GOLDEN_STAMP_INPUT=$(cat "$PARITY_ROOT/vendor/lipgloss/examples/go.mod" "$PARITY_ROOT/vendor/lipgloss/examples/go.sum" "$PARITY_ROOT/tools/example_parity/prepare_go_module.sh" | shasum | cut -d' ' -f1)

if [ -z "${GOEXAMPLES:-}" ] \
  || [ ! -d "$GOEXAMPLES" ] \
  || [ ! -f "$PARITY_WORK/goexamples.stamp" ] \
  || [ "$(cat "$PARITY_WORK/goexamples.stamp")" != "$GOLDEN_STAMP_INPUT" ]; then
  lock="$PARITY_WORK/.goexamples.lock"
  tries=0
  until mkdir "$lock" 2>/dev/null; do
    sleep 0.2
    tries=$((tries + 1))
    if [ $tries -gt 900 ]; then
      echo "could not lock $lock" >&2
      exit 2
    fi
  done
  if [ ! -d "$PARITY_WORK/goexamples" ] \
    || [ ! -f "$PARITY_WORK/goexamples.stamp" ] \
    || [ "$(cat "$PARITY_WORK/goexamples.stamp")" != "$GOLDEN_STAMP_INPUT" ]; then
    tmp="$PARITY_WORK/goexamples.build.$$"
    rm -rf "$tmp"
    cp -R "$PARITY_ROOT/vendor/lipgloss/examples" "$tmp"
    perl -pi -e "s|=> \\.\\./|=> $PARITY_ROOT/vendor/lipgloss|" "$tmp/go.mod"
    ( cd "$tmp" && GOFLAGS=-mod=mod go mod tidy ) >"$PARITY_WORK/goexamples.tidy.log" 2>&1 || true
    rm -rf "$PARITY_WORK/goexamples"
    mv "$tmp" "$PARITY_WORK/goexamples"
    printf '%s' "$GOLDEN_STAMP_INPUT" >"$PARITY_WORK/goexamples.stamp"
  fi
  rmdir "$lock"
  GOEXAMPLES="$PARITY_WORK/goexamples"
fi
