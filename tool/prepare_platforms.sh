#!/usr/bin/env bash
# Platform klasörlerini üretir, uygulama adını ve ikonunu yerleştirir.
# Kullanım: tool/prepare_platforms.sh [android,web,ios]
set -euo pipefail
PLATFORMS="${1:-android}"
flutter create . --project-name kelime_avi --org com.kelimeavi --platforms="$PLATFORMS"
flutter pub get
MANIFEST=android/app/src/main/AndroidManifest.xml
if [ -f "$MANIFEST" ]; then
  sed -i.bak 's/android:label="[^"]*"/android:label="Söz Kutusu"/' "$MANIFEST" && rm -f "$MANIFEST.bak"
  grep -q 'android:label="Söz Kutusu"' "$MANIFEST"
  dart run flutter_launcher_icons
fi
