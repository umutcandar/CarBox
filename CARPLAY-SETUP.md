# CarBox CarPlay kurulumu (v1.5, dal `carplay-window-scene`)

> **Durum:** Kod yazıldı, Linux'ta yalnızca `swiftc -parse` (sözdizimi) ve plist/pbxproj biçim kontrolü yapıldı.
> **Xcode'da derlenmedi, iPhone'da ve Opel Corsa'da denenmedi.**

## Ne eklendi?

- **Araç ekranı penceresi:** CarPlay şablonları yerine `UIWindowSceneSessionRoleCarPlay` rolündeki düz bir
  `UIWindowScene` (açık kaynak [cafari-lite](https://github.com/rPlayAI/cafari-lite) ve
  [DashMirror](https://github.com/developer2013/dashmirror) yöntemi). Böylece `WKWebView` ve `AVPlayerLayer`
  araç ekranında çizilir ve dokunmatiği alır. Rol Apple tarafından **belgelenmemiştir**; her iOS sürümünde değişebilir.
- **Araç arayüzü:** Ana Sayfa (YouTube / Google), Geri, İleri, Yenile, Oynat/Duraklat. Arama ve oturum açma
  telefondan yapılır; telefonda **"Araca gönder"** (tarayıcı) ve **"Araç ekranında oynat"** (MP4/HLS) düğmeleri var.
  Araç tarayıcısının çerezleri telefonla ortaktır (varsayılan `WKWebsiteDataStore`).
- **Park kapısı (fail-closed), `ParkingGate.swift`:** araç ekranında içerik yalnızca
  konum izni + tam konum + son 5 sn içinde geçerli GPS hızı + hız < 1 km/sa (en az 5 sn kesintisiz) +
  telefonda **"Park hâlindeyim"** onayı varken görünür. Aksi hâlde içerik gizlenir, web medyası askıya alınır,
  video durur ve "Sürüş sırasında video kapalı" ekranı çıkar. 5 km/sa üstü hareket onayı geri alır;
  CarPlay bağlantısı kopunca da onay silinir. CarPlay aracın vites/park bilgisini vermediği için hız
  telefonun GPS'inden gelir; bu, aracın kendi sinyalinden zayıftır.
- **Yetkiler:** `CarBox/CarBox.entitlements` → `com.apple.developer.carplay-video` ve
  `com.apple.developer.carplay-audio` (ikisi birden gerekli; yalnızca video ile uygulama araçta hiç görünmez).
  Proje ayarı: `CODE_SIGN_ENTITLEMENTS = $(CARBOX_ENTITLEMENTS)`, varsayılan `CarBox/CarBox.entitlements`.

## Mac'te yapılacaklar

1. **Xcode 27** (iOS 27 SDK) kur. *Additional Tools for Xcode* paketinden **CarPlay Simulator**'ı indir.
2. Bu dalı aç: `git fetch && git checkout carplay-window-scene`, sonra `bash tools/preflight.sh`
   (imzasız Simulator derlemesi). İlk derleme hatasını olduğu gibi gönder.
3. Xcode › CarBox hedefi › Signing & Capabilities: Team'i seç, `com.carbox.app.placeholder` yerine kendi
   paket kimliğini yaz (Debug + Release).
4. **Apple yetkisi gelmeden:** cihazda imzalama, CarPlay yetkileri profilde olmadığı için **başarısız olur**.
   Telefon testi için Build Settings'te `CARBOX_ENTITLEMENTS` değerini `CarBox/CarBox-PhoneOnly.entitlements`
   yap (araç ekranı bu durumda açılmaz).
5. **Yetki başvurusu:** https://developer.apple.com/contact/carplay/ — CarPlay **Video** ve **Audio** iste
   (hazır metin: depo dışında, asistan tarafından verildi).
6. **Yetki gelince:** developer.apple.com › Certificates, IDs & Profiles › Identifiers › App ID'de iki
   CarPlay yetkisini aç; `CARBOX_ENTITLEMENTS`'i `CarBox/CarBox.entitlements`'e geri al; Xcode'un yeni
   provisioning profile indirmesi için bir kez Xcode'dan derle (eski profil "Entitlements … not found" verir).
7. **CarPlay Simulator** ile test et (Mac'e kabloyla bağlı iPhone): araç penceresi, düğmeler, kilit ekranı.
8. **Opel Corsa'da test (yalnızca park hâlinde):** konum izni "Uygulamayı Kullanırken" + Tam Konum açık;
   telefonda "Park hâlindeyim"e bas; araç ekranında CarBox'ı aç. Sonra yavaşça hareket edip içeriğin hemen
   kapandığını doğrula.

## Bilinen riskler

- Apple yetkiyi vermeyebilir. Verse bile bu yöntem App Store'a uygun değildir (Apple, 2026 sonunda benzer
  uygulamaları mağazadan kaldırdı); hedef kişisel kullanım (geliştirici derlemesi / TestFlight iç test).
- iOS 27.2 ve sonrasında yöntemin çalışıp çalışmadığı belirsiz.
- Corsa'da hiç denenmedi; yalnızca başka projelerin BMW'de çalıştığı raporlandı.
- Park eşikleri (1 km/sa, hız belirsizliği ≤ 5 km/sa, 5 sn) araçta ayarlanması gerekebilir; dururken GPS hızı
  geçersiz gelirse içerik kapalı kalır (bilerek böyle).
- `AirPlay` ile araç seçimi ayrı bir yoldur ve Corsa üreticisi "CarPlay video" desteği vermedikçe görünmez.
