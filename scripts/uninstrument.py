import os, re

F = os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app/hermes_cli/web_routers/status.py")
s = open(F).read()
if "_perf" not in s:
    print("tidak ada instrumentasi"); raise SystemExit

# buang blok instrumentasi
s = re.sub(r"\n *_perf_t0 = time\.perf_counter\(\); _perf = \{\}", "", s)
s = re.sub(r"; _perf\['[a-z_]+'\] = round\(\(time\.perf_counter\(\)-_perf_t\)\*1000,1\)", "", s)
s = re.sub(r"\n *_perf\['total'\] = round\(\(time\.perf_counter\(\)-_perf_t0\)\*1000,1\)\n *status\['_perf'\] = _perf", "", s)
s = s.replace("local = await _cached_local_reads()", "local = await _cached_local_reads()")
open(F, "w").write(s)
print("sisa _perf:", s.count("_perf"))