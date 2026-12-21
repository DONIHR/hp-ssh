#!/bin/bash
python3 - "$HOME/.hermes/state.db" <<'PY'
import sqlite3, sys, os
p = sys.argv[1]
c = sqlite3.connect('file:' + p + '?mode=ro', uri=True)
ps = c.execute('pragma page_size').fetchone()[0]
pc = c.execute('pragma page_count').fetchone()[0]
fl = c.execute('pragma freelist_count').fetchone()[0]
print('state.db %.0f MB | page=%d | pages=%d | freelist=%d (%.0f%% kosong)' % (
    os.path.getsize(p)/1e6, ps, pc, fl, 100.0*fl/max(pc,1)))
print('sessions WAL:', [f for f in os.listdir(os.path.dirname(p)) if f.startswith('state.db')])
PY
cat /proc/meminfo | head -3