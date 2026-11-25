#!/usr/bin/env python3
"""Normalise the brightness example output.

The Go program iterates a map, so the four colour blocks come out in a random
order on every run. Both outputs are split into blocks at blank lines and the
blocks are sorted, which leaves the colour values (the thing the port has to
match) as the only thing under comparison.
"""

import sys

blocks = sys.stdin.read().strip("\n").split("\n\n")
print("\n\n".join(sorted(blocks)))
