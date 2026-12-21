#!/bin/bash
python3 - "$HOME/.hermes/state.db" <<'PY'
import sqlite3, sys
c = sqlite3.connect('file:' + sys.argv[1] + '?mode=ro', uri=True)
print('HP: sessions=%d messages=%d terakhir=%s' % (
    c.execute('select count(*) from sessions').fetchone()[0],
    c.execute('select count(*) from messages').fetchone()[0],
    c.execute('select max(last_activity_at) from sessions').fetchone()[0]))
print('sessions row (id,title):')
for r in c.execute('select id, substr(coalesce(title,""),1,40), message_count from sessions order by last_activity_at desc limit 5'):
    print('  ', r)
PY
echo "-- skills dirs: $(ls "$HOME/.hermes/skills" | wc -l)"; du -sh "$HOME/.hermes/skills" 2>/dev/null