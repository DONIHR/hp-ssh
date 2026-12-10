#!/usr/bin/env python3
"""Analisa hasil health.csv -> allowlist per provider (hanya model yang menjawab 200).
Jalankan di HP: python3 ~/analyze_models.py
Output: ~/probe-out/allow_<provider>.txt  + ringkasan stdout
Aturan:
  - 200  -> pakai
  - 400/404 -> model bukan chat (image/voice/video) -> buang
  - 402/403/401 -> kredit/hak akses -> buang
  - 503/429/000/502 -> bisa sementara -> masukkan daftar 'uji ulang'
"""
import csv, os, collections, pathlib

home = pathlib.Path.home()
out = home / "probe-out"
rows = list(csv.DictReader(open(out / "health.csv")))
by = collections.defaultdict(lambda: {"ok": set(), "retry": set(), "drop": collections.Counter()})
for r in rows:
    p, m, code = r["provider"], r["model"], r["code"]
    if code == "200":
        by[p]["ok"].add(m)
    elif code in ("503", "429", "000", "502"):
        by[p]["retry"].add(m)
    else:
        by[p]["drop"][code] += 1

for p, d in sorted(by.items()):
    (out / f"allow_{p}.txt").write_text("\n".join(sorted(d["ok"])) + "\n")
    print(f"[{p}] pakai={len(d['ok'])} uji-ulang={len(d['retry'])} buang={dict(d['drop'])}")
    if d["retry"]:
        (out / f"retry_{p}.txt").write_text("\n".join(sorted(d["retry"])) + "\n")
    print("   contoh dibuang:", ", ".join(sorted(set(m for m in [] ))) or "-")
# daftar prefix upstream 9router yang sehat/rusak (untuk rt)
rt = [r for r in rows if r["provider"] == "rt"]
pref = collections.defaultdict(lambda: {"ok": 0, "bad": 0})
for r in rt:
    k = r["model"].split("/")[0]
    pref[k]["ok" if r["code"] == "200" else "bad"] += 1
print("\n[rt] per upstream (sampel):")
for k, v in sorted(pref.items(), key=lambda kv: -kv[1]["ok"]):
    print(f"   {k:12s} ok={v['ok']:2d} gagal={v['bad']:2d}")