# CarBox — Proje Ana Dokümanı

> **Sürüm:** v1.5 (dal `carplay-window-scene`) · **Durum:** CarPlay pencere sahnesi kodu yazıldı, **henüz Xcode'da derlenmedi**; Apple CarPlay yetkisi, iPhone/TestFlight/araç testleri bekleniyor · **Güncelleme:** 8 Aralık 2026  
> **Temel hedef:** 2025 Opel Corsa'nın **kablosuz Apple CarPlay** bağlantısı üzerinden, uygun ve izinli koşullarda araç ekranında video izlenebilmesini sağlayan bir iPhone uygulaması geliştirmek.

## 1. Kullanıcı ne istiyor?

Kullanıcının asıl talebi, **CarBox** adlı uygulamayı iPhone'a kurup **2025 Opel Corsa** aracındaki **kablosuz CarPlay** ekranında kullanmak. Uygulamada özellikle:

- **YouTube** açılması ve içerik aranması,
- **internet tarayıcısı** ile web sitelerine girilmesi,
- video içeriğinin mümkünse **araç ekranında** görüntülenmesi,
- kablo veya harici CarPlay adaptörü gerekmemesi,
- uygulamanın **TestFlight üzerinden iPhone'a yüklenerek gerçek araçta denenmesi**,
- geliştirme sırasında işlerin olabildiğince asistan tarafından yapılması, yalnızca zorunlu Mac/Xcode/Apple hesabı işlemlerinin kullanıcıya bırakılması,
- proje kodunun eksiksiz, okunabilir ve gelecekte GitHub'a taşınabilir olması isteniyor.

Kullanıcı, App Store'daki **“Car TV Media: Cast & Widgets”** uygulamasını örnek gösterdi; bu uygulamanın CarPlay içinde YouTube ve tarayıcı gösterdiğini belirtti. **Bu üçüncü taraf uygulamanın teknik yöntemi veya Opel Corsa'da çalıştığı bağımsız olarak doğrulanmadı.** Rakibin yaptığı iddia edilen işlevi CarBox'ın yaptığı varsayılmamalıdır.

**Başarı ölçütü:** Yalnızca iPhone'da YouTube/MP4 açılması değil, uygun Apple izni ve araç desteğiyle **CarPlay ekranında** gerçek video gösteriminin çalışmasıdır. Bu hedef **henüz gerçekleşmedi**.

## 2. Ürünün kapsamı ve kullanıcı deneyimi

### iPhone uygulaması
1. **Ana sayfa:** CarBox başlığı, YouTube ve Google kısayolları, YouTube arama kutusu, video bağlantısı alanı.
2. **Tarayıcı:** Adres/arama kutusu, geri/ileri, yenile, favoriye ekleme, yükleme ve hata göstergesi.
3. **Favoriler:** Kaydedilen web adresleri, listeden yeniden açma ve silme.
4. **Geçmiş:** Başarıyla açılan HTTPS sayfalarının son 50 kaydı, tekrar açma ve temizleme.
5. **Doğrudan video:** HTTPS üzerinden **`.mp4` veya `.m3u8`** ile biten medya URL'lerini AVPlayer ile açma. Örnek HLS bağlantısı doldurma butonu.
6. **AirPlay:** Desteklenen alıcıları göstermek için sistemin `AVRoutePickerView` bileşeni. **AirPlay, CarPlay değildir.**

### İstenen ama henüz tamamlanmamış CarPlay deneyimi
- Araç ekranında CarBox'ın görünmesi;
- desteklenen araçta, izinli/park hâlinde video açılması;
- YouTube ve web deneyiminin Apple kurallarıyla uyumlu biçimde CarPlay'e sunulması;
- bağlantı kopması, araç hareketi, desteklenmeyen araç ve içerik kısıtlarında güvenli davranış.

**Not:** CarPlay'e genel amaçlı bir `WKWebView` koymak veya AirPlay seçicisi eklemek, CarPlay'de YouTube videosu çalıştıran bir uygulama üretmez. Apple izinleri, SDK API'leri, aracın multimedya ünitesi ve içerik sağlayıcı kuralları ayrı ayrı belirleyicidir. Hareket hâlindeyken sürücünün video izlemesine yönelik kısıtlamalar aşılmayacaktır.

## 3. Bugüne kadar neler yapıldı?

| Sürüm | Yapılan iş |
|---|---|
| v0.2 | SwiftUI ana ekranı, YouTube web görünümü, arama ve favori taslağı |
| v0.3 | Koyu arayüz, YouTube/Google, tarayıcı, favoriler ve geçmiş |
| v0.4 | Kalıcı `WKWebView`, geri/ileri/yenileme, ziyaret geçmişi |
| v0.5 | Xcode proje dosyalarıyla paketleme |
| v0.6 | Yükleme durumu ve tarayıcı hata mesajları |
| v0.7 | CarPlay uygunluk/koşul kontrolü taslağı; ilk paketleme girişiminde hata yaşandı |
| v0.8 | Doğrudan MP4/HLS oynatımı için AVPlayer altyapısı |
| v0.9 | Swift sözdizimi ve Xcode proje biçimi kontrolleri |
| v1.0 | AVPlayerViewController ve AirPlay rota seçicisi |
| v1.1 | Ayrı klasörde **deneysel**, derleme hedefine dahil olmayan CarPlay sahne delegesi örneği |
| v1.2 | `tools/preflight.sh` ile Mac'te Xcode derleme kontrolü, CarPlay kurulum notları |
| v1.3 | Proje grupları için düzenleme ve örnek HLS URL'si |
| v1.4 | Tarayıcı adres/hata/geçmiş iyileştirmeleri, TestFlight hazırlık rehberi |
| v1.5 | CarPlay pencere sahnesi (`UIWindowSceneSessionRoleCarPlay`, cafari-lite/DashMirror yöntemi): araç ekranında tarayıcı + MP4/HLS oynatıcı, büyük düğmeler, fail-closed park kapısı (GPS hızı < 1 km/sa + "Park hâlindeyim" onayı), telefondan "Araca gönder", CarPlay yetki dosyaları. Eski şablon taslağı (`CarPlay-Integration/`) ve `CarPlayVideoReadiness.swift` kaldırıldı. **Derlenmedi.** |
| v1.4 dokümantasyon güncellemesi | Bu kapsamlı README; hedef, yapılanlar, eksikler, test ve yayın planı |

**“Yapıldı” ifadesi, ilgili kaynak kodun yazıldığını anlatır; gerçek iOS derlemesi veya cihazda çalıştığı anlamına gelmez.**

## 4. Dosya ve modül haritası

```text
CarBox-v1.4/
├── CarBox.xcodeproj/project.pbxproj  # Xcode proje yapılandırması
├── CarBox/
│   ├── CarBoxApp.swift               # SwiftUI uygulama girişi
│   ├── ContentView.swift             # Sekmeler, arama, oynatıcı giriş ekranı
│   ├── BrowserModel.swift            # WKWebView, gezinme, UserDefaults kayıtları
│   ├── BrowserWebView.swift          # SwiftUI/WKWebView köprüsü
│   ├── ExternalVideoPlayer.swift     # AVPlayer + AirPlay rota seçicisi
│   ├── CarPlaySceneDelegate.swift    # v1.5: araç ekranı penceresi
│   ├── CarRootViewController.swift   # v1.5: araç arayüzü
│   ├── CarSession.swift              # v1.5: telefon ↔ araç ortak durumu
│   ├── ParkingGate.swift             # v1.5: fail-closed park kapısı
│   ├── CarPlayPhonePanel.swift       # v1.5: telefondaki CarPlay kartı
│   ├── Info.plist                    # v1.5: konum izni, sahne manifesti
│   └── CarBox(.PhoneOnly).entitlements # v1.5: CarPlay yetkileri
├── tools/preflight.sh               # Mac üzerinde Xcode kontrol/derleme betiği
├── CARPLAY-SETUP.md                 # CarPlay koşulları ve doğrulama planı
├── TESTFLIGHT.md                    # İmzalama, arşiv ve TestFlight rehberi
└── README.md                        # Bu dosya
```

### v1.5 ile eklenen dosyalar

```text
CarBox/CarPlaySceneDelegate.swift   # Araç ekranındaki UIWindowScene'in delegesi
CarBox/CarRootViewController.swift  # Araç arayüzü: Ana Sayfa/Geri/İleri/Yenile/Oynat, web, video, kilit ekranı
CarBox/CarSession.swift             # Telefon ↔ araç ortak durumu, aracın kendi WKWebView'i
CarBox/ParkingGate.swift            # Fail-closed park kapısı (CoreLocation)
CarBox/CarPlayPhonePanel.swift      # Telefondaki CarPlay kartı ve "Park hâlindeyim" düğmesi
CarBox/Info.plist                   # Konum izni metni, arka plan konum, CarPlay sahne manifesti
CarBox/CarBox.entitlements          # com.apple.developer.carplay-video + carplay-audio
CarBox/CarBox-PhoneOnly.entitlements# Yetki gelene kadar yalnızca telefon testi için
```

Ayrıntılar ve Mac adımları: `CARPLAY-SETUP.md`.

### Kullanılan teknolojiler
- Swift / SwiftUI; iOS uygulaması
- WebKit (`WKWebView`); web tarayıcı
- AVFoundation + AVKit (`AVPlayer`, `AVPlayerViewController`, `AVRoutePickerView`); doğrudan video ve AirPlay
- `UserDefaults`; yerel favoriler/geçmiş
- Xcode; derleme, iPhone testi, imzalama, arşivleme
- App Store Connect / TestFlight; dağıtım (henüz yapılmadı)

**Harici sunucu, Supabase, analitik, hesap sistemi, ödeme altyapısı veya YouTube API entegrasyonu bu sürümde yok.** YouTube araması web sayfasına yönlendirir; resmi YouTube Data API çağrısı değildir.

## 5. Gerçek durum tablosu

| Özellik | Kod durumu | Gerçek cihaz doğrulaması |
|---|---|---|
| SwiftUI ana ekran | Yazıldı | Yapılmadı |
| YouTube web sayfası / arama | Yazıldı | Yapılmadı |
| Web tarayıcısı | Yazıldı | Yapılmadı |
| Favoriler / geçmiş | Yazıldı | Yapılmadı |
| MP4 / HLS oynatıcı | Yazıldı | Yapılmadı |
| AirPlay cihaz seçici | Yazıldı | Yapılmadı |
| CarPlay uygunluk modeli | Taslak | Gerçek araç verisiyle bağlı değil |
| CarPlay pencere sahnesi (v1.5) | Yazıldı, hedefte | **Derlenmedi**, araçta denenmedi |
| CarPlay ekranında video (v1.5) | Yazıldı (park kapılı) | **Yok** — Apple yetkisi bekleniyor |
| Apple CarPlay video yetkisi | Alınmadı / doğrulanmadı | Yok |
| 2025 Opel Corsa video desteği | Bilinmiyor | Doğrulanmadı |
| Xcode tam derleme | Bekliyor | Yapılmadı |
| TestFlight yüklemesi | Yapılmadı | Yapılmadı |

### Kritik teknik belirsizlikler
1. **Apple yetkisi:** CarPlay video için Apple'ın ilgili geliştirici izni ve provisioning onayı gerekip gerekmediği, güncel resmi belgeler ve geliştirici hesabında doğrulanmalı. İzin metnini projeye yazmak onay anlamına gelmez.
2. **SDK/API uyumu:** Deneysel CarPlay örneğindeki sınıf ve özellikler kurulu Xcode SDK'sında gerçek derlemeyle doğrulanmadı; bu kaynak dosyası bu nedenle uygulama hedefine eklenmedi.
3. **Araç desteği:** Kablosuz CarPlay'in bulunması, araç ekranının video uygulamalarını desteklediğini kanıtlamaz. 2025 Corsa'nın multimedya sistemi ayrıca test edilmeli.
4. **İçerik hakları:** YouTube sayfasını tarayıcıda açabilmek, içeriği başka ekrana herhangi bir yöntemle aktarabilme hakkı veya teknik olanağı vermez.
5. **Güvenlik:** Park durumu ve araç uygunluğu gerçek sistem verisiyle doğrulanmadıkça video araç ekranında etkinleştirilmemeli.

## 6. MacBook açılınca yapılacaklar

**Gerekenler:** MacBook, güncel Xcode, Apple ID; gerçek iPhone testi ve TestFlight için uygun Apple Developer hesabı.

1. ZIP dosyasını aç ve `CarBox.xcodeproj` dosyasını Xcode'da aç.
2. Terminal'de projenin kök dizininde şu komutu çalıştır:
   ```bash
   bash tools/preflight.sh
   ```
3. Betik proje/plist denetimi yapar ve iOS Simulator için Xcode derlemesi dener. **Hata olursa ilk hata satırlarını kaydet; başarılı olmadan TestFlight aşamasına geçme.**
4. Xcode > Signing & Capabilities altında geliştirici takımını seç; `com.carbox.app.placeholder` paket kimliğini kendi hesabında benzersiz bir kimlikle değiştir.
5. Uygulama ikonu, sürüm, gizlilik beyanı ve App Store Connect metadata gereksinimlerini tamamla.
6. iPhone'da ana ekran, YouTube, tarayıcı, favoriler, geçmiş, MP4/HLS ve AirPlay'i tek tek test et.
7. Product > Archive > Distribute App > App Store Connect ile yükle; TestFlight test grubunu oluştur.
8. **CarPlay testi ayrı aşamadır:** Yetki, SDK ve araç desteği doğrulanırsa CarPlay kodu uygun API'lerle derleme hedefine alınır; park hâlinde gerçek araçta test edilir.

> TestFlight'ta iPhone uygulamasının çalışması, CarPlay video özelliğinin çalıştığı anlamına gelmez.

## 7. Test senaryoları / kabul kriterleri

| Test | Beklenen sonuç |
|---|---|
| Uygulama açılışı | Çökmeden ana ekran açılır |
| YouTube kısayolu | YouTube sayfası tarayıcı sekmesinde açılır |
| YouTube arama | Sorgu sonuç sayfasına yönlendirir |
| Web adresi | Geçerli HTTPS sayfasını açar |
| Metin arama | Google arama sonuçlarına yönlendirir |
| Geri / ileri / yenile | Tarayıcı gezinmesi çalışır |
| Favoriye ekleme | URL kaydedilir, yeniden açılabilir, silinebilir |
| Geçmiş | Başarıyla açılan sayfalar kaydolur, temizlenebilir |
| MP4/HLS URL | Uyumlu doğrudan medya oynatıcıda açılır |
| Geçersiz video URL | Kullanıcıya hata gösterilir |
| AirPlay | Varsa uyumlu alıcılar sistem seçicisinde listelenir |
| İnternet yok | Uygulama çökmeden hata gösterir |
| Uygulama kapanıp açılır | Favoriler ve geçmiş korunur |
| CarPlay bağlantısı | Araç ekranında CarBox açılır (yalnızca Apple yetkileriyle imzalı derlemede) |
| Park kapısı | Araç hareket edince, konum yok/eskiyse veya izin yoksa araç ekranında "Sürüş sırasında video kapalı" görünür, medya durur |
| Araç hareket hâli | Video güvenlik kuralları ihlal edilmez |

## 8. Eksikler ve öncelikli geliştirme sırası

**P0 — Önce çalışır iPhone derlemesi**
- Xcode ile gerçek derleme, hataların giderilmesi, imzalama ve iPhone testi
- Proje ayarları, ikon/asset kataloğu, erişilebilirlik ve cihaz ekran boyutları
- Medya URL'si yüklenemediğinde oynatıcı hata/boş ekran durumları

**P1 — TestFlight kalitesi**
- Kalıcı hata yönetimi, yükleme/bağlantı durumu, oynatma kontrolleri
- Favori/geçmiş testleri, temel UI testleri ve sürümleme
- Gizlilik politikası, Apple inceleme gereklilikleri, uygulama ikonu
- TestFlight iç test, hata kayıtları ve düzeltmeler

**P2 — Gerçek CarPlay video araştırma/entegrasyon**
- Resmi Apple dokümantasyonu ve gerekli entitlement başvuru süreci
- Kurulu SDK'da desteklenen sahne/video API'lerinin doğrulanması
- 2025 Corsa donanım/yazılım desteğinin teyidi
- Destekleniyorsa izinli oynatma hattının kurulması ve park hâli testi
- Desteklenmiyorsa kullanıcıya açık, doğru uyumluluk mesajı

**P3 — Ürünleştirme**
- Daha iyi tasarım, lokalizasyon, otomatik test/CI, sürüm notları
- GitHub deposuna düzenli aktarım (kullanıcı depo bağlantısını sonra verecek)

## 9. Güvenlik, gizlilik ve sınırlamalar

- Uygulama web sayfalarını `WKWebView` ile açar; sitelerin kendi çerezleri/oturumları olabilir.
- Favoriler ve geçmiş bu prototipte `UserDefaults` ile **cihazda** saklanır; bulut senkronizasyonu yoktur.
- Tarayıcı yalnızca HTTPS adreslerini doğrudan yükler.
- Video oynatıcı URL uzantısına göre `.mp4` ve `.m3u8` kabul eder; bu, her URL'nin gerçekten oynatılacağı garantisi değildir.
- Üçüncü taraf video sitelerinin DRM, kimlik doğrulama, gömme ve yayın politikaları geçerlidir.
- Uygulama sürüş sırasında sürücünün video izlemesini sağlamak için güvenlik engellerini aşmayı hedeflemez.
- Apple CarPlay video erişimi, TestFlight'a yükleme veya aracın uyumluluğu **garanti edilmez**.

## 10. Doğrulama kayıtları

8 Aralık 2026 itibarıyla mevcut ortamda:
- `plutil -lint` ile `project.pbxproj` ve örnek `.plist` biçimi kontrol edildi.
- Yedi Swift dosyası `swiftc -frontend -parse` ile **sözdizimi** açısından kontrol edildi.
- ZIP arşivinin bütünlüğü kontrol edildi.

**Bunlar iOS SDK type-check, Xcode build, imzalama, TestFlight veya gerçek Opel Corsa testinin yerine geçmez.**

**v1.5 (8 Aralık 2026):** 10 Swift dosyası Swift 6.0.3 (Linux) `swiftc -parse` ile sözdizimi açısından geçti; `Info.plist` ve yetki dosyaları Python `plistlib` ile, `project.pbxproj` Python `pbxproj` kütüphanesiyle ayrıştırıldı. iOS SDK type-check / Xcode derlemesi **yapılmadı**.

## 11. Bir sonraki geliştirici / asistan için görev tanımı

Bu projeyi devralırken:
1. Kullanıcının **birinci hedefini CarPlay ekranında video** olarak koru; iPhone/AirPlay özelliklerini hedefle karıştırma.
2. Önce mevcut kaynakları incele; her konuşmada sıfırdan proje oluşturma.
3. Kodun yazıldığını, derlendiğini, imzalandığını ve araçta çalıştığını **ayrı statüler** olarak raporla.
4. Desteklenmeyen CarPlay API'leri, uydurma entitlement veya çalışıyormuş gibi görünen sahte kontroller ekleme.
5. Mac'te test edilmeden “TestFlight'a hazır ve çalışıyor” deme.
6. Gerçek Xcode hata çıktısını esas alarak onarım yap.
7. Kullanıcı somut ilerleme istiyor; tekrar tekrar genel açıklama yerine kod, test, düzeltme ve doğrulanmış çıktı üret.
8. Araçta video oynatma ancak izinli, uyumlu ve güvenli koşullarda hedeflenmelidir.

## 12. Başarı tanımı

**Aşama A:** iPhone uygulaması Xcode'da derlenir ve cihazda çalışır.  
**Aşama B:** TestFlight üzerinden yüklenir ve iPhone fonksiyonları testten geçer.  
**Aşama C:** Apple izni + CarPlay SDK desteği + Opel Corsa araç desteği teyit edilir.  
**Aşama D:** CarPlay ekranında park hâlinde video oynatımı gerçek araçta kanıtlanır.

**Şu anda A, B, C ve D aşamalarının hiçbiri tamamlanmış olarak doğrulanmadı.** Mevcut teslimat, bu aşamalara ilerlemek için hazırlanmış kaynak kod ve dokümantasyondur.