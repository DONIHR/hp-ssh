#!/bin/bash
DB=/root/.openclaw/workspace/dns-apikey-bot/data/store.db
rm -f /root/store.sync3.db
sqlite3 "$DB" ".backup '/root/store.sync3.db'"
echo "== VPS store.db =="
sqlite3 /root/store.sync3.db "select 'users', count(*) from users; select 'requests', count(*), max(rowid) from requests; select 'api_logs', count(*) from api_logs; select 'payment_events', count(*) from payment_events; select 'invoices', count(*) from invoices; select 'webapp_sessions', count(*) from webapp_sessions;" 2>&1
echo "-- ts terakhir:"
sqlite3 /root/store.sync3.db "select 'requests', max(created_at) from requests; select 'api_logs', max(created_at) from api_logs;" 2>&1
ls -la /root/store.sync3.db | awk '{print $5}'
cp /root/store.sync3.db /var/www/dl/migrate/store-sync3.db
ls -la /var/www/dl/migrate/store-sync3.db | awk '{print $5, $9}'