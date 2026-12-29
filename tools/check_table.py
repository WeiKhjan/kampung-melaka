#!/usr/bin/env python3
"""The table of a night of checks (.github/workflows/nightly.yml), from what tools/check.sh leaves in its log folders.

    python3 tools/check_table.py FOLDER --seeds 11,12,13 --checks "deeds life"  >> "$GITHUB_STEP_SUMMARY"

FOLDER holds the *.result files of all rounds, however deep. Every check must be there with every seed: one that never
ran counts as failed. Ends with 1 if anything failed."""
import argparse
import pathlib
import sys

p = argparse.ArgumentParser()
p.add_argument("folder")
p.add_argument("--seeds", required=True)
p.add_argument("--checks", required=True)
a = p.parse_args()

got = {}
for f in sorted(pathlib.Path(a.folder).rglob("*.result")):
    name, seed, pace, result, took, bad = (f.read_text(errors="replace").rstrip("\n").split("\t") + [""] * 6)[:6]
    got[name, seed] = (pace, result, took, bad)

seeds = [s for s in a.seeds.replace(",", " ").split()]
checks = a.checks.split()
bad_rows, rows = [], []
for c in checks:
    cells = []
    for s in seeds:
        pace, result, took, bad = got.get((c, s), ("60", "never ran", "", "it never ran: see the log of that round"))
        good = result == "passed"
        cells.append(f"✅ {took} s" if good else f"❌ {result}")
        if not good:
            line = bad.replace("|", "\\|").replace("`", "'").replace("<", "&lt;")
            bad_rows.append(f"| {c} | {s} | {result} | {line} | `tools/check.sh --seed={s} --pace={pace} {c}` |")
    rows.append(f"| {c} | " + " | ".join(cells) + " |")

n = len(checks) * len(seeds)
print("## The night's checks: " + (f"all {n} passed" if not bad_rows else f"{len(bad_rows)} of {n} failed"))
print()
if bad_rows:
    print("| check | seed | | first bad line | to play it again |\n|---|---|---|---|---|")
    print("\n".join(bad_rows))
    print("\nThe whole logs of what failed are kept with this run (Artifacts, below).\n")
print("| check | " + " | ".join(f"seed {s}" for s in seeds) + " |\n|---|" + "---|" * len(seeds))
print("\n".join(rows))
sys.exit(1 if bad_rows or not n else 0)
