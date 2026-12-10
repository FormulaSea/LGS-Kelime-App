# İmza anahtarı

APK'lar her sürümde aynı anahtarla imzalanır; böylece GitHub'dan inen yeni sürüm telefondaki eskisinin üstüne kurulur.

- Anahtar repoda tutulmaz. GitHub'da Settings > Secrets and variables > Actions altında `ANDROID_KEYSTORE_B64` adlı gizli ayarda, base64 olarak durur.
- Derlemede `tool/prepare_platforms.sh` onu `~/.android/debug.keystore` yerine yazar. Takma ad `androiddebugkey`, parola Android'in standart debug parolası.
- Sürüm iş akışı anahtar yoksa derlemeyi durdurur; yanlış anahtarla imzalı bir sürüm yayımlanmaz.
- Anahtarın yedeği repo sahibinde. Kaybolursa yeni sürümler eskisinin üstüne kurulamaz; Play Store'a geçerken de bu anahtar Play App Signing için kullanılabilir.
- v0.3.0'a kadar kullanılan eski deneme anahtarı repo herkese açılınca geçersiz sayıldı ve kaldırıldı.
