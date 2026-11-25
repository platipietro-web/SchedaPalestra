#!/bin/bash
# Installa la versione release sull'iPhone collegato (si apre anche senza
# cavo). Con --pro sblocca Pro senza acquisto: SOLO per il tuo telefono,
# mai per TestFlight/App Store (lì si usa `flutter build ipa` senza opzioni).
#
# Uso: ./tool/installa_iphone.sh [--pro]
set -euo pipefail
cd "$(dirname "$0")/.."

DEFINE=()
if [[ "${1:-}" == "--pro" ]]; then
  DEFINE=(--dart-define=PRO_SVILUPPATORE=true)
  echo "Versione sviluppatore con Pro sbloccato."
fi

DEVICE=$(xcrun devicectl list devices 2>/dev/null | awk '/iPhone/ && /available/ {for(i=1;i<=NF;i++) if ($i ~ /^[0-9A-F-]{36}$/) {print $i; exit}}')
if [[ -z "$DEVICE" ]]; then
  echo "Nessun iPhone collegato e sbloccato." >&2
  exit 1
fi

flutter build ios --release "${DEFINE[@]}"
xcrun devicectl device install app --device "$DEVICE" build/ios/iphoneos/Runner.app
xcrun devicectl device process launch --device "$DEVICE" com.pietroplati.schedaPalestra >/dev/null
echo "Installata e avviata."
