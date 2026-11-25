# example_parity

Differential parity for the ported examples. Each Crystal port under `examples/`
is built and run next to the upstream Go program it ports, from the same scratch
directory with stdin on `/dev/null` and stdout piped, and the two outputs are
compared byte for byte.

```bash
tools/example_parity/run.sh                  # every ported example
tools/example_parity/run.sh list/simple      # one
tools/example_parity/run.sh list table tree  # groups
```

Targets are upstream example paths: `list/simple` is
`vendor/lipgloss/examples/list/simple/main.go` and `examples/list/simple/main.cr`.
The command prints `ok <target>` or `FAIL <target>` with a unified diff, and
exits non-zero when anything differs. Outputs land in `temp/example_parity/out/`.

Notes:

- The upstream examples module is copied to `temp/` for the run with its
  `replace` directive pointing at the absolute pinned checkout, so `go build`
  never dirties the submodule and parallel runs are safe.
- Both sides run in the same directory, a copy of `fixtures/`, so examples that
  walk the working directory (and print it) see identical paths.
- `normalize/<slug>.py` is applied to both outputs before the diff, for
  examples whose Go original is not byte-for-byte reproducible (map iteration
  order in `brightness`).
- `skip.txt` lists the paths with no differential target: the upstream Bubble Tea
  programs open `/dev/tty` and exit non-zero under the harness, and the Crystal
  files there are static one-frame variants of the same demo.
