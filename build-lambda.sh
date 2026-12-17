#!/usr/bin/env bash
# Membuat zip layer + semua Lambda ke folder ./dist (tidak mengubah source asli).
# Pemakaian (dari folder yang berisi build-lambda.sh):  bash build-lambda.sh
set -euo pipefail

HERE="$(cd "$(dirname "$0")" && pwd)"
REPO="${1:-$HERE/lks-serverless-main}"
OUT="$HERE/dist"
rm -rf "$OUT"; mkdir -p "$OUT"

# 1) Layer: node_modules + utilities.js di root zip (kode memanggil /opt/node_modules dan /opt/utilities)
L="$(mktemp -d)"
cp "$REPO/services/layer/package.json" "$REPO/services/layer/utilities.js" "$L/"
( cd "$L" && npm install --omit=dev --no-audit --no-fund \
  && rm -rf node_modules/aws-sdk \
  && zip -qr "$OUT/lks-layer.zip" node_modules utilities.js )

# 2) Salin source, ganti stage websocket /dev -> /prod
S="$(mktemp -d)"
cp -r "$REPO/services/src" "$S/src"
sed -i 's#amazonaws.com/dev#amazonaws.com/prod#' \
  "$S/src/lib/controller.js" "$S/src/websocket/service.js"
cd "$S/src"

# 3) Zip per fungsi (nama zip = nama fungsi Lambda)
zip -q  "$OUT/lks-auth.zip"          auth.js
zip -q  "$OUT/lks-token.zip"         token.js
zip -qr "$OUT/lks-read-event.zip"    eventRead.js lib
zip -qr "$OUT/lks-write-event.zip"   eventWrite.js lib
zip -qr "$OUT/lks-ticket.zip"        ticket.js lib
zip -qr "$OUT/lks-read-order.zip"    orderRead.js lib
zip -qr "$OUT/lks-write-order.zip"   orderWrite.js lib
zip -qr "$OUT/lks-queue-order.zip"   orderQueue.js lib
zip -qr "$OUT/lks-queue-payment.zip" paymentQueue.js lib
zip -qr "$OUT/lks-payment.zip"       payment.js lib
( cd websocket && zip -q "$OUT/lks-websocket.zip" index.js service.js )

echo "Selesai. Hasil di: $OUT"; ls -lh "$OUT"
