# CarBox iOS — TestFlight

Bu derleme **yalnızca telefon** yetki dosyasıyla (`CarBox/CarBox-PhoneOnly.entitlements`) imzalanır. Apple carplay-video + carplay-audio yetkilerini verene kadar CarBox CarPlay ekranında görünmez; telefonda tarayıcı, video ve park kapısı test edilebilir.

- Bundle ID: `com.candarnetwork.carbox` · Sürüm 1.5.0 · Yapı numarası = 100 + iş akışı çalıştırma numarası
- iş akışı: `.github/workflows/ios-testflight.yml` (GitHub macOS 26 / Xcode 26.6)

## Bir kez yapılacaklar

1. **App Store Connect API anahtarı:** App Store Connect › Kullanıcılar ve Erişim › Entegrasyonlar › App Store Connect API › Takım Anahtarları › **+**. Ad: `CarBox CI`, erişim: **App Manager** (veya Admin). `.p8` dosyasını indir (yalnızca bir kez indirilebilir). Sayfadaki **Issuer ID** ve **Key ID**'yi not al.
2. **Team ID:** developer.apple.com › Account › Membership details › Team ID.
3. GitHub › umutcandar/CarBox › Settings › Secrets and variables › Actions › **New repository secret**:
   - `ASC_KEY_ID` — Key ID
   - `ASC_ISSUER_ID` — Issuer ID
   - `ASC_PRIVATE_KEY` — `.p8` dosyasının tüm içeriği (`-----BEGIN PRIVATE KEY-----` dahil)
   - `APPLE_TEAM_ID` — Team ID
   - `TESTFLIGHT_TESTER_EMAILS` (isteğe bağlı) — App Store Connect hesabının e-postası
4. **Uygulama kaydı** (Apple API'si bunu yapmaya izin vermiyor): App Store Connect › Uygulamalar › **+ › Yeni Uygulama** › iOS, Ad: `CarBox` (alınmışsa `CarBox Candar`), dil: Türkçe, Bundle ID: `com.candarnetwork.carbox` (listede yoksa önce iş akışını bir kez çalıştır; Bundle ID'yi o kaydeder), SKU: `carbox-ios`, Tam Erişim.

## Her yükleme

GitHub › Actions › **iOS derleme ve TestFlight** › Run workflow (dal: `carplay-window-scene`). İş akışı Bundle ID'yi kaydeder, otomatik imzalar, yükler, Apple'ın işlemesini bekler ve "Candar Dahili" dahili test grubunu (tüm derlemelere erişim) kurar.

iPhone'da **TestFlight** uygulamasını kur, aynı Apple hesabıyla giriş yap ve CarBox'ı yükle.

## Sınırlar
- CarPlay ekranı Apple yetkileri gelmeden açılmaz; App Store meta verisinde CarPlay desteği iddia etme.
- YouTube oynatma kısıtlamaları geçerli; video indirme/atlama yok.
- Sürücü araç hareket ederken video izlememeli; park kapısı gevşetilmemeli.
