#!/usr/bin/env python3
"""Ringkas kesehatan per upstream (prefix) untuk provider rt, dari health*.csv."""
import csv, pathlib, collections
out = pathlib.Path.home() / "probe-out"
d = collections.defaultdict(lambda: {"ok": 0, "bad": 0, "badcodes": collections.Counter()})
for n in ("health.csv", "health2.csv"):
    f = out / n
    if not f.exists():
        continue
    for r in csv.DictReader(open(f)):
        if r["provider"] != "rt":
            continue
        k = r["model"].split("/")[0]
        if r["code"] == "200":
            d[k]["ok"] += 1
        else:
            d[k]["bad"] += 1
            d[k]["badcodes"][r["code"]] += 1
all_ids = [l.strip() for l in open(out / "rt_all.txt") if l.strip()]
print("upstream     ok bad  total  kode-gagal")
for k, v in sorted(d.items(), key=lambda kv: -(kv[1]["ok"] - kv[1]["bad"])):
    tot = sum(1 for m in all_ids if m.startswith(k + "/"))
    print("%-12s %2d %3d  %5d  %s" % (k, v["ok"], v["bad"], tot, dict(v["badcodes"])))
print("\ntotal model rt:", len(all_ids))
health = [k for k, v in d.items() if v["ok"] > 0 and v["bad"] == 0]
print("upstream 100%% sehat:", ", ".join(sorted(health)))
n = sum(1 for m in all_ids if m.split("/")[0] in health)
print("model dari upstream sehat:", n)