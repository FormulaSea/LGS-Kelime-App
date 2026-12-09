# Söz Kutusu

Eski adı Kelime Avı. Paket adı `kelime_avi` olarak kaldı.

LGS Türkçe için günlük 10-15 dakikalık sözcük, deyim ve atasözü çalışması. Flutter ile yazıldı; içerik ve ilerleme tamamen cihazda, hesap ve sunucu yok.

## Çalıştırma

Platform klasörleri (android, ios, web) repoda yok; ilk seferde üretmek gerekir:

```bash
bash tool/prepare_platforms.sh android,ios,web
flutter run
```

Betik `flutter create .` çalıştırır (mevcut `lib/`, `pubspec.yaml` ve `test/` dosyalarına dokunmaz), Android'de uygulama adını "Söz Kutusu" yapar ve `assets/icon/` altındaki ikonu yerleştirir. Üretilen klasörleri sonra repoya ekleyebilirsin.

Testler: `flutter test`

Her push'ta GitHub Actions analiz ve testleri çalıştırır, bir debug APK üretir (Actions > son çalışma > Artifacts).

## Güncelleme, imza ve Play Store

Play Store'a çıkana kadar uygulama kendini GitHub sürümlerinden günceller (`lib/updater.dart`): açılışta son sürüme bakar, yenisi varsa Bugün ekranında "İndir ve kur" bandı çıkar.

- Repo özel olduğu için uygulamanın sürümleri görebilmesi gerekir. Veli > Güncelleme > "Anahtar gir" alanına bu repo için salt okunur (Contents: Read-only) bir fine-grained erişim anahtarı yapıştırılır. Anahtar yalnızca cihazda saklanır, yedeğe girmez.
- APK'lar `android-signing/sideload.keystore` ile imzalanır; ayrıntı o klasördeki README'de.
- Play Store sürümünde bu güncelleme kodu ve `REQUEST_INSTALL_PACKAGES` izni kaldırılmalı; mağaza kendi dışından güncellenen uygulamaları kabul etmez.

## İçerik

| Katman | Kaynak | Madde |
|---|---|---|
| 0 | Kullanıcının eklediği kelimeler ve `assets/data/lgs.json` (LGS'de sorulanlar) | değişir |
| 1 | 8. sınıf MEB ders kitabı listesi | 136 |
| 2 | dilbilgisi.net sık kullanılan deyim, atasözü ve eş sesliler | ~600 |
| 3 | dilbilgisi.net tam deyim, atasözü ve yabancı kelime listeleri | ~4.600 |
| 4-6 | TDK Güncel Türkçe Sözlük (sade, birleşik, özel/terim) | ~97.000 |

- `assets/data/core.json`: katman 1-3 ve ders kitabı sözcüklerinin TDK anlamları.
- `assets/tdk/index.json`: TDK başlık listesi. Anlamlar `assets/tdk/tdk_<harf>.json` dosyalarından gerektiğinde okunur.
- `assets/data/lgs.json`: `[["kelime","sözcük","anlam"], ...]` biçiminde satırlar. Tür `kelime`, `deyim`, `ata`, `essesli` ya da `yabanci` olabilir. Buradakiler derslerde en öne alınır ve "LGS'de soruldu" etiketi taşır.

TDK verisi `github.com/anezih/guncel-turkce-sozluk-kindle-kobo-stardict` dökümünden gelir. Uygulamayı mağazada yayımlamadan önce TDK ve dilbilgisi.net içeriklerinin kullanım koşullarını netleştirmek gerekir.

## Nasıl çalışır

- **Ders:** `lib/session.dart`. Önce vadesi gelen tekrarlar (dersin en çok %60'ı), sonra katman sırasıyla yeni maddeler.
- **Tekrar:** beş kutu; doğru bilinen madde 1, 3, 7, 14, 30 gün sonra geri gelir, yanlış bilinen ertesi gün.
- **Soru tipleri:** anlamı bul, sözcüğü bul, deyimde boşluk, TDK örnek cümlesinde boşluk, hangi anlamda?, TDK'ya göre anlam, harf diz, eşleştir. Kutu yükseldikçe bağlam soruları öne çıkar.
- **Ayarlar:** Veli sekmesinde tema (sistem, açık, koyu), vurgu rengi, ses efektleri, ders boyu, ad ve LGS tarihi.
- **İlerleme:** `shared_preferences` içinde JSON. Biçim web sürümüyle aynı; Veli sekmesindeki "Yedek al / Yedek yükle" ile iki sürüm arasında taşınır.

## Klasörler

```
lib/
  main.dart          uygulama kabuğu ve sekmeler
  app_state.dart     ilerleme, ayarlar, kaydetme
  repository.dart    içerik yükleme, TDK harf dosyaları
  session.dart       ders kurucu, soru üretici, sonuç işleme
  models.dart        veri sınıfları
  text.dart          Türkçe metin yardımcıları
  theme.dart         açık/koyu palet, vurgu renkleri, yazı stilleri
  sfx.dart           ses efektleri
  updater.dart       GitHub sürümlerinden güncelleme
  widgets.dart       ortak bileşenler
  screens/           Bugün, ders, ders sonu, Sözlük, Veli
```
