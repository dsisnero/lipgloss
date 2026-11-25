#!/usr/bin/env python3
"""Compare the Go and Crystal outputs of one parity fuzz sweep.

Usage: diff.py <cases.ndjson> <go.json> <crystal.json> [max-report]
Exits non-zero when any case differs, so it can gate a pin bump.
"""
import json
import sys


def main():
    cases_path, go_path, cr_path = sys.argv[1:4]
    limit = int(sys.argv[4]) if len(sys.argv) > 4 else 10

    cases = {}
    with open(cases_path) as fh:
        for line in fh:
            if line.strip():
                case = json.loads(line)
                cases[case["id"]] = case

    go = json.load(open(go_path))
    crystal = json.load(open(cr_path))

    missing = [cid for cid in cases if cid not in go or cid not in crystal]
    diffs = [cid for cid in cases if go.get(cid) != crystal.get(cid)]

    print(f"cases={len(cases)} diffs={len(diffs)} missing={len(missing)}")
    for cid in diffs[:limit]:
        case = cases[cid]
        print(f"\n{cid} kind={case['kind']} text={case['text']!r} "
              f"ops={case['ops']} width={case['width']}")
        print(f"  go:  {go.get(cid)!r}")
        print(f"  cr:  {crystal.get(cid)!r}")
    if len(diffs) > limit:
        print(f"\n... {len(diffs) - limit} more")

    return 1 if diffs or missing else 0


if __name__ == "__main__":
    sys.exit(main())
