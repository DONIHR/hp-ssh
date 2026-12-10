#!/usr/bin/env python3
"""Allowlist final rt: model yang terbukti 200 UNION semua model dari upstream 100% sehat."""
import csv, pathlib, collections
out = pathlib.Path.home() / "probe-out"
ok, st = set(), collections.defaultdict(lambda: {"ok": 0, "bad": 0})
for n in ("health.csv", "health2.csv"):
    f = out / n
    if not f.exists():
        continue
    for r in csv.DictReader(open(f)):
        if r["provider"] != "rt":
            continue
        k = r["model"].split("/")[0]
        if r["code"] == "200":
            ok.add(r["model"])
            st[k]["ok"] += 1
        else:
            st[k]["bad"] += 1
healthy = {k for k, v in st.items() if v["ok"] > 0 and v["bad"] == 0}
all_ids = [l.strip() for l in open(out / "rt_all.txt") if l.strip()]
keep = sorted(set(ok) | {m for m in all_ids if m.split("/")[0] in healthy})
(out / "allow_rt.txt").write_text("\n".join(keep) + "\n")
print("upstream sehat:", ", ".join(sorted(healthy)))
print("allow_rt:", len(keep), "model dari", len(all_ids))