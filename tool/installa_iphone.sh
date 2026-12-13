#!/bin/bash
# Installa la versione release sull'iPhone collegato (si apre anche senza
# cavo). Con --pro sblocca Pro senza acquisto: SOLO per il tuo telefono,
# mai per TestFlight/App Store (lì si usa `flutter build ipa` senza opzioni).
#
# Con --senza-salute si firma senza Apple Salute: serve solo se il profilo
# di sviluppo non include ancora la capability (vedi README).
#
# Uso: ./tool/installa_iphone.sh [--pro] [--senza-salute]
set -euo pipefail
cd "$(dirname "$0")/.."

DEFINE=()
for arg in "$@"; do
  case "$arg" in
    --pro)
      DEFINE=(--dart-define=PRO_SVILUPPATORE=true)
      echo "Versione sviluppatore con Pro sbloccato."
      ;;
    --senza-salute)
      export FLUTTER_XCODE_CODE_SIGN_ENTITLEMENTS=Runner/RunnerSenzaSalute.entitlements
      echo "Firma senza Apple Salute."
      ;;
    *)
      echo "Opzione sconosciuta: $arg" >&2
      exit 1
      ;;
  esac
done

DEVICE=$(xcrun devicectl list devices 2>/dev/null | awk '/iPhone/ && /available|connected/ && !/unavailable/ {for(i=1;i<=NF;i++) if ($i ~ /^[0-9A-F-]{36}$/) {print $i; exit}}')
if [[ -z "$DEVICE" ]]; then
  echo "Nessun iPhone collegato e sbloccato." >&2
  exit 1
fi

flutter build ios --release ${DEFINE[@]+"${DEFINE[@]}"}
xcrun devicectl device install app --device "$DEVICE" build/ios/iphoneos/Runner.app
xcrun devicectl device process launch --device "$DEVICE" com.pietroplati.schedaPalestra >/dev/null
echo "Installata e avviata."
