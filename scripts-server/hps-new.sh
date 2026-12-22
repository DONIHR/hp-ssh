#!/bin/bash
# ssh ke VPS baru (port 22 terblokir dari VPS ini -> lewat Cloudflare Worker WS bridge)
exec sshpass -f /root/.hermes/secrets/vps/root.pass ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=30 -o "ProxyCommand=node /root/.hermes/scripts/wsproxy.mjs %h %p" "$@"
