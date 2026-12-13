#!/bin/bash
# Compila la versione web da pubblicare (cartella build/web).
# Tutto (motore grafico, caratteri, icone) viene servito dal tuo sito: la
# pagina non fa richieste a servizi di terzi, come dichiarato nella privacy
# policy. Usa sempre questo script invece di `flutter build web`.
set -euo pipefail
cd "$(dirname "$0")/.."
dart run tool/genera_privacy.dart
flutter build web --release --no-web-resources-cdn
echo "Pronta in build/web (privacy: privacy.html e privacy-en.html, supporto: supporto.html e support.html)."
