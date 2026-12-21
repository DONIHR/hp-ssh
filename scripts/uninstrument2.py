import os, re

F = os.path.join(os.environ["PREFIX"], "lib/hermes-agent/app/hermes_cli/web_routers/status.py")
s = open(F).read()
# buang sisa赋值 instrumentasi
s = re.sub(r";\s*_perf\['[a-z_]+'\]\s*=\s*round\(.*?\)\s*", "", s)
s = re.sub(r"_perf_t\s*=\s*time\.perf_counter\(\);\s*", "", s)
s = re.sub(r"_perf_t0\s*=\s*time\.perf_counter\(\);\s*", "", s)
s = re.sub(r"_perf\s*=\s*\{\}\s*", "", s)
open(F, "w").write(s)
print("sisa _perf:", s.count("_perf"))
for i, ln in enumerate(s.splitlines(), 1):
    if "_perf" in ln:
        print(i, ln.strip()[:120])