#!/usr/bin/env python3
"""Tulis allowlist model ke ~/.hermes/config.yaml (satu blok `models:` per provider).
Pakai: python3 ~/apply_models.py <provider> <file_allowlist>
Penanda __explicit_model_allowlist__: true -> Hermes hanya menampilkan model itu.
Backup: config.yaml.bak-<provider>
"""
import pathlib, shutil, sys, time

prov, listfile = sys.argv[1], sys.argv[2]
ids = [l.strip() for l in open(listfile) if l.strip()]
cfg = pathlib.Path.home() / ".hermes" / "config.yaml"
shutil.copy2(cfg, f"{cfg}.bak-{prov}-{time.strftime('%H%M%S')}")
lines = cfg.read_text().splitlines()

# temukan blok provider: "  <prov>:" di bawah "providers:"
start = None
for i, l in enumerate(lines):
    if l == f"  {prov}:":
        start = i
        break
if start is None:
    sys.exit(f"provider {prov} tidak ada di config")
# akhir blok provider = baris berikutnya dengan indentasi 2 spasi
end = len(lines)
for j in range(start + 1, len(lines)):
    l = lines[j]
    if l and not l.startswith("    "):
        end = j
        break
# hapus blok models lama di dalam provider ini
kept, k = [], start + 1
while k < end:
    if lines[k].startswith("    models:"):
        k += 1
        while k < end and (lines[k].startswith("      ") or not lines[k].strip()):
            k += 1
        continue
    kept.append(lines[k])
    k += 1
new = ["    models:"] + [f"      {m}: {{}}" for m in ids] + ["      __explicit_model_allowlist__: true"]
lines = lines[:start + 1] + new + kept + lines[end:]
cfg.write_text("\n".join(lines) + "\n")
print(f"[{prov}] models ditulis: {len(ids)} entri + penanda allowlist")