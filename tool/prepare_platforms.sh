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
  # Sürüm APK'sında internet (yazı tipleri, güncelleme) ve APK kurma izni
  if ! grep -q 'REQUEST_INSTALL_PACKAGES' "$MANIFEST"; then
    sed -i.bak 's#<application#<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES"/>\n    <application#' "$MANIFEST" && rm -f "$MANIFEST.bak"
  fi
  grep -q 'REQUEST_INSTALL_PACKAGES' "$MANIFEST"
  dart run flutter_launcher_icons
  # Her derleme aynı anahtarla imzalansın ki yeni sürüm eskisinin üstüne kurulabilsin.
  mkdir -p "$HOME/.android"
  cp android-signing/sideload.keystore "$HOME/.android/debug.keystore"
fi
