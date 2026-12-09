# Deneme imzası

`sideload.keystore`, Play Store öncesi dönemde APK'ların hep aynı anahtarla imzalanması için burada. Böylece GitHub'dan inen yeni sürüm telefondaki eski sürümün üstüne kurulabiliyor.

- Bu bir deneme anahtarı: parolası Android'in standart debug parolası (`android`), takma adı `androiddebugkey`.
- Derleme sırasında `~/.android/debug.keystore` yerine kopyalanır (`tool/prepare_platforms.sh`).
- Anahtar repoda durduğu sürece repoyu herkese açık yapma; açarsan anahtarı değiştir.
- Play Store için ayrı, gizli tutulan bir yükleme anahtarı gerekir. O sürüme geçerken uygulama bir kez kaldırılıp yeniden kurulur.
