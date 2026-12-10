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
  # Anahtar repoda değil, GitHub'da ANDROID_KEYSTORE_B64 gizli ayarında durur.
  if [ -n "${ANDROID_KEYSTORE_B64:-}" ]; then
    mkdir -p "$HOME/.android"
    printf '%s' "$ANDROID_KEYSTORE_B64" | base64 -d > "$HOME/.android/debug.keystore"
  elif [ "${REQUIRE_SIGNING_KEY:-0}" = "1" ]; then
    echo "ANDROID_KEYSTORE_B64 gizli ayarı yok; sürüm imzalanamaz." >&2
    exit 1
  else
    echo "Uyarı: imza anahtarı yok, bu derleme cihazın kendi debug anahtarıyla imzalanacak." >&2
  fi
fi
