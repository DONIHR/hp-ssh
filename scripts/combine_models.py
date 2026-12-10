#!/usr/bin/env python3
"""Gabung health.csv + health2.csv -> allowlist final (union model yang pernah balas 200)."""
import csv, pathlib, collections
out = pathlib.Path.home() / "probe-out"
ok = collections.defaultdict(set)
seen = collections.defaultdict(set)
for name in ("health.csv", "health2.csv"):
    f = out / name
    if not f.exists():
        continue
    for r in csv.DictReader(open(f)):
        seen[r["provider"]].add(r["model"])
        if r["code"] == "200":
            ok[r["provider"]].add(r["model"])
for p in sorted(seen):
    ids = sorted(ok[p])
    (out / f"allow_{p}.txt").write_text("\n".join(ids) + "\n")
    print(f"[{p}] diuji={len(seen[p])} hidup={len(ids)}")
    print("   " + "\n   ".join(ids[:12]) + ("\n   ..." if len(ids) > 12 else ""))