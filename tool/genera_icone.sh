#!/bin/bash
# Rigenera tutte le icone dell'app dal marchio in lib/ui/widgets/app_logo.dart.
# Uso: ./tool/genera_icone.sh   (serve Python 3 con Pillow)
set -euo pipefail
cd "$(dirname "$0")/.."
TMP="$(mktemp -d)"
flutter test test/icon_render_test.dart --update-goldens --dart-define=ICON_OUT="$TMP" >/dev/null
python3 - "$TMP" <<'PY'
import sys
from PIL import Image, ImageDraw
tmp = sys.argv[1]
ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
# iOS: 1024×1024 senza canale alfa (richiesto dall'App Store).
for style, name in [('normal', 'AppIcon'), ('dark', 'AppIcon-Dark'), ('tinted', 'AppIcon-Tinted')]:
    Image.open(f'{tmp}/{style}.png').convert('RGB').save(f'{ios}/{name}.png')
base = Image.open(f'{tmp}/normal.png').convert('RGBA')
# Web: icone a tutto campo (anche "maskable": il disegno sta nella zona sicura).
for size in (192, 512):
    icon = base.resize((size, size), Image.LANCZOS)
    icon.save(f'web/icons/Icon-{size}.png')
    icon.save(f'web/icons/Icon-maskable-{size}.png')
# Favicon con angoli arrotondati.
fav = base.resize((64, 64), Image.LANCZOS)
mask = Image.new('L', (256, 256), 0)
ImageDraw.Draw(mask).rounded_rectangle((0, 0, 255, 255), radius=58, fill=255)
fav.putalpha(mask.resize((64, 64), Image.LANCZOS))
fav.save('web/favicon.png')
PY
rm -rf "$TMP"
echo "Icone aggiornate."
