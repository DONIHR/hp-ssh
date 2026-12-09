#!/bin/bash
export PATH=/opt/node/bin:$PATH
APP=/opt/9router/app; RT=/root/.9router/runtime/node_modules
rm -rf "$APP/node_modules/sql.js"
cp -r "$RT/sql.js" "$APP/node_modules/sql.js" && echo "sql.js disalin lengkap ke app"
ls -l "$APP/node_modules/sql.js/dist/sql-wasm.wasm" | awk '{print "wasm:",$5,"byte"}'
