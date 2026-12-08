# CarBox Android (Android Auto)

Kişisel kullanım için: Samsung Galaxy A20 (Android 11) + 2025 Opel Corsa Android Auto ekranında **yalnızca park hâlindeyken** web/YouTube ve MP4/HLS video gösteren Android sürümü.

- Paket: `com.candarnetwork.carbox` · minSdk 30 (Android 11) · targetSdk 36 · Kotlin · Gradle 8.14.8 / AGP 8.13.2
- Telefon ve araç arayüzü Türkçe. YouTube (m.youtube.com) ve Google kısayolları, WebView (geri/ileri/yenile), Media3 ExoPlayer (MP4/HLS).

## Nasıl çalışıyor?

Fermata Auto, Google'ın hiç herkese açılmamış eski "Android Auto SDK" (`aauto.aar`, `CarActivity`, `CATEGORY_PROJECTION`) kütüphanesini kullanıyor. Bu kütüphane dağıtım lisansı olmadığı için (GitHub kopyası Google talebiyle kaldırıldı) ve yeni Android Auto sürümlerinde zayıfladığı için **kullanılmadı; Fermata kodu kopyalanmadı.**

Bunun yerine açık kaynak `androidx.car.app` 1.7.0 kullanıldı:

1. `CarBoxCarAppService` **NAVIGATION** kategorisinde bir Car App olarak kaydolur (`NAVIGATION_TEMPLATES` + `ACCESS_SURFACE` izinleri).
2. `CarBoxScreen` bir `NavigationTemplate` döndürür; Android Auto "harita" için bir `Surface` verir.
3. `CarSurfaceRenderer` bu Surface üzerinde özel bir `VirtualDisplay` açar ve `CarPresentation` ile normal Android view'larını (WebView + ExoPlayer `PlayerView`) çizer.
4. Ekrana dokunma (`SurfaceCallback.onClick`, Car API 5+) sanal dokunma olayına, kaydırma (`onScroll`) WebView kaydırmasına çevrilir. Üstte büyük Ana Sayfa / Geri / İleri / Yenile düğmeleri, haritada Oynat-Duraklat ve Kaydır (PAN) düğmesi vardır.

Android Auto 17.x, "Bilinmeyen kaynaklar"dan yüklenen şablon uygulamalarını reddedebiliyor; Play Store'un kaydettiği yükleyici (ör. **Play Console dahili test kanalı**) bu kontrolü geçer. Bu yüzden kurulum yolu dahili testtir.

## Park kilidi (fail-closed, kapatılamaz)

`ParkingGate.kt` araç ekranındaki içeriği yalnızca şu koşulların **hepsi** sağlanınca gösterir:

- konum izni var ve GPS açık,
- son GPS konumu **5 sn'den yeni**, hız bilgisi var, doğruluk yeterli,
- hız **5 saniye boyunca < 1 km/sa**,
- kullanıcı telefonda **"Park hâlindeyim"** düğmesine basmış.

Aksi hâlde araç ekranında **"Sürüş sırasında video kapalı"** yazar, video/ses duraklatılır, içerik gizlenir. Hız 5 km/sa'i geçerse veya araç bağlantısı koparsa onay iptal edilir; tekrar park edip yeniden onaylamak gerekir. Bu kilidi kapatan hiçbir ayar, gizli menü veya derleme bayrağı yoktur ve eklenmemelidir.

> Not: Android Auto, navigasyon yüzeyini sürüş sırasında kendisi engellemez. Tek güvenlik katmanı bu uygulamanın GPS kilididir.

## Derleme

```bash
cd android
echo "sdk.dir=/path/to/Android/sdk" > local.properties   # depoya girmez
./gradlew assembleDebug          # app/build/outputs/apk/debug/app-debug.apk
./gradlew bundleRelease          # app/build/outputs/bundle/release/app-release.aab
```

Yayın imzası için `keystore.properties` dosyası (anahtarlar: `storeFile`, `storePassword`, `keyAlias`, `keyPassword`) varsayılan olarak `/workspace/carbox-keys/keystore.properties` konumundan veya `CARBOX_KEYSTORE_PROPERTIES` ortam değişkeninden okunur. **Anahtar ve şifre dosyaları depoya asla eklenmez** (`.gitignore`). Dosya yoksa release derlemesi imzasız üretilir.

## Kurulum (kullanıcı adımları)

1. **Play Console** (hesap "Candar") → Uygulama oluştur → paket `com.candarnetwork.carbox` → *Test et ve yayınla › Dahili test* → yeni sürüm → `app-release.aab` yükle (Play App Signing'i kabul et).
2. Test kullanıcıları listesine kendi Google hesabını ekle, katılım bağlantısını A20'de aç → "Test kullanıcısı ol" → Play Store'dan CarBox'ı yükle.
3. A20'de CarBox'ı aç → konum iznini **Kesin** ve "Uygulamayı kullanırken" ver, bildirim iznini ver.
4. Android Auto ayarları → en alttaki **Sürüm**'e 10 kez dokun → Geliştirici ayarları → **Bilinmeyen kaynaklar** açık (ek güvence).
5. Arabaya **USB veri kablosuyla** bağlan (A20'nin 5 GHz Wi-Fi desteği bölgeye göre belirsiz; kablosuz AA 5 GHz ister).
6. Android Auto → Başlatıcıyı özelleştir → CarBox'ın göründüğünü kontrol et. Corsa ekranında CarBox'ı aç.
7. Araç dururken telefonda **"Park hâlindeyim"**e dokun; 5 sn sonra araç ekranında içerik açılır.
