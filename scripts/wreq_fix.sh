#!/bin/bash
# Di dalam proot: pasang binding wreq-js untuk arm64 (dipakai provider opencode).
export PATH=/opt/node/bin:$PATH
cd /root/.9router/runtime || exit 1
npm i @wreq-js/binding-linux-arm64-gnu@3.3.0 --no-audit --no-fund --loglevel=error 2>&1 | tail -3
ls -l node_modules/@wreq-js/ 2>/dev/null
echo "=== uji muat wreq-js ==="
node -e "const w=require('wreq-js'); console.log('wreq-js OK, kunci ekspor:', Object.keys(w).slice(0,8).join(','));" 2>&1 | tail -3
echo "=== uji muat binding arm64 ==="
node -e "const b=require('@wreq-js/binding-linux-arm64-gnu'); console.log('binding arm64 OK:', Object.keys(b).slice(0,6).join(','));" 2>&1 | tail -3