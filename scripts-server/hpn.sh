#!/bin/bash
# ssh langsung ke VPS baru (port 8080, key-only) — dipakai setelah bootstrap
exec ssh -p 8080 -i /root/.ssh/id_ed25519 -o StrictHostKeyChecking=accept-new -o ConnectTimeout=20 "$@"
