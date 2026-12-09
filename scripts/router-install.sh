#!/bin/bash
# Dipasang di dalam proot Ubuntu HP. Memasang 9router.
set -e
export PATH=/opt/node/bin:$PATH
TARBALL=https://dl.dnstoreid.app/__dl/hp/router-hp.tar.gz
echo "[1/6] unduh bundle"
mkdir -p /root/dl && cd /root/dl
curl -fsSL --retry 3 -o router.tar.gz "$TARBALL"
ls -lh router.tar.gz
echo "[2/6] ekstrak"
rm -rf /root/dl/x && mkdir -p /root/dl/x
tar xzf router.tar.gz -C /root/dl/x
echo "[3/6] pasang ke /opt/9router + /root/.9router"
rm -rf /opt/9router
mv /root/dl/x/router /opt/9router
mkdir -p /root/.9router
cp -a /root/dl/x/state/. /root/.9router/ 2>/dev/null || true
if [ -f /root/.9router/runtime-package.json ]; then
  mkdir -p /root/.9router/runtime
  cp /root/.9router/runtime-package.json /root/.9router/runtime/package.json
  rm -f /root/.9router/runtime-package.json
fi
echo "[4/6] deps runtime (arm64)"
cd /root/.9router/runtime
npm i --no-audit --no-fund --loglevel=error
ls node_modules/@wreq-js 2>/dev/null || true
echo "[5/6] cek node addon"
node -e "import('wreq-js').then(m=>console.log('WREQ_OK')).catch(e=>{console.log('WREQ_ERR',e.message);process.exit(1)})"
echo "[6/6] versi"
node -e "console.log(require('/opt/9router/package.json').version)"
echo "SELESAI"