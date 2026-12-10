#!/bin/bash
# Isolasi: matikan binding wreq arm64 (dugaan penyebab 9router crash-loop).
set -x
D=/root/.9router/runtime/node_modules/@wreq-js
if [ -d "$D/binding-linux-arm64-gnu" ]; then
  mv "$D/binding-linux-arm64-gnu" "$D/binding-linux-arm64-gnu.disabled"
  echo "binding arm64 dimatikan"
else
  echo "binding arm64 sudah tidak ada"
fi
ls "$D"