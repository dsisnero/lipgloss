"""Greedy delta-debugger for the Go-vs-Crystal fuzz differences.

Rounds: for every still-failing case, propose one-op removals and smaller
texts, run both implementations over the whole batch, keep whatever still
fails, repeat until nothing shrinks.
"""
import json
import os
import subprocess
import sys

ROOT = "/Volumes/extreme_ssd/repos/github.com/dsisnero/lipgloss"
CASES = f"{ROOT}/temp/fuzz/cases.ndjson"
GO = f"{ROOT}/temp/fuzz/go.json"
CR = f"{ROOT}/temp/fuzz/crystal.json"

TEXT_CANDIDATES = ["x", "ab", "a b", "a\nb", "\t", " ", "", "日本", "\x1b[31mr\x1b[0m"]


def run_both(cases, tag):
    path = f"{ROOT}/temp/fuzz/round_{tag}.ndjson"
    with open(path, "w") as f:
        for c in cases:
            f.write(json.dumps(c) + "\n")
    subprocess.run(
        ["go", "test", "-run", "TestZZFuzzProbe", "./"],
        cwd=f"{ROOT}/vendor/lipgloss",
        env={**os.environ, "FUZZ_CASES": path, "FUZZ_OUT": GO},
        check=True,
        capture_output=True,
    )
    subprocess.run(
        ["crystal", "run", "temp/fuzz/run.cr", "--", path, CR],
        cwd=ROOT,
        check=True,
        capture_output=True,
    )
    go = json.load(open(GO))
    cr = json.load(open(CR))
    return {c["id"]: go.get(c["id"]) != cr.get(c["id"]) for c in cases}


def shrink(case, tag):
    ops = list(case["ops"])
    text = case["text"]
    width = case["width"]
    n = 0
    while True:
        candidates = []
        for i in range(len(ops)):
            candidates.append({**case, "id": f"{tag}_o{i}_{n}", "ops": ops[:i] + ops[i + 1 :]})
        for t in TEXT_CANDIDATES:
            if t != text:
                candidates.append({**case, "id": f"{tag}_t{n}_{len(candidates)}", "text": t})
        if case["kind"] == "wrap" and width > 1:
            for w in (1, 2, 3, 5, 8):
                if w < width:
                    candidates.append({**case, "id": f"{tag}_w{w}_{n}", "width": w})
        if not candidates:
            break
        fails = run_both(candidates, tag)
        for cand in candidates:
            if fails.get(cand["id"]):
                ops = list(cand["ops"])
                text = cand["text"]
                width = cand["width"]
                n += 1
                break
        else:
            break
    return {**case, "ops": ops, "text": text, "width": width}


def main():
    cases = [json.loads(line) for line in open(CASES) if line.strip()]
    fails = run_both(cases, "start")
    failing = [c for c in cases if fails.get(c["id"])]
    print(f"{len(failing)} failing cases to shrink", file=sys.stderr)
    out = []
    for i, c in enumerate(failing):
        out.append(shrink(c, f"s{i}"))
        print(f"  shrunk {i + 1}/{len(failing)}: {out[-1]['ops']} {out[-1]['text']!r}", file=sys.stderr)
    json.dump(out, open(f"{ROOT}/temp/fuzz/minimal.json", "w"), indent=1)
    # regroup identical minimal cases
    seen = {}
    for c in out:
        key = (c["kind"], tuple(c["ops"]), c["text"], c["width"])
        seen.setdefault(key, 0)
        seen[key] += 1
    print(f"\n{len(seen)} distinct minimal repros:")
    for key, n in sorted(seen.items(), key=lambda kv: -kv[1]):
        kind, ops, text, width = key
        print(f"  x{n}  {kind} text={text!r} width={width} ops={list(ops)}")


main()
