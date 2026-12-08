import Foundation
import CoreLocation
import Combine

/// Araç ekranındaki içeriğin (web ve video) gösterilip gösterilemeyeceğine karar veren kapı.
///
/// Kural "fail-closed": içerik YALNIZCA şu koşulların hepsi aynı anda sağlanınca açılır:
///  1. Konum izni verilmiş ve "tam konum" açık,
///  2. son konum ölçümü taze (en fazla `maxFixAge` saniye) ve hız ölçümü geçerli,
///  3. ölçülen hız `parkedMaxKmh` altında ve en az `stillSecondsBeforeUnlock` saniyedir öyle,
///  4. kullanıcı telefonda "Park hâlindeyim" onayını vermiş.
/// Herhangi bir koşul bozulursa (hareket, eski/eksik konum, izin yok) içerik hemen gizlenir.
///
/// CarPlay araçtan park/vites bilgisi vermediği için hız telefonun GPS'inden gelir. Bu, aracın kendi
/// "park" sinyalinden daha zayıftır; bu yüzden eşikler bilerek sıkı tutuldu. Gevşetmeyin.
enum ParkingBlockReason: Equatable {
    case locationPermissionMissing
    case reducedAccuracy
    case noRecentFix
    case moving
    case waitingAfterMovement
    case notConfirmed

    /// Araç ekranında ve telefonda gösterilen açıklama.
    var message: String {
        switch self {
        case .locationPermissionMissing:
            return "Konum izni yok. Telefonda Ayarlar › CarBox › Konum bölümünden “Uygulamayı Kullanırken” seç."
        case .reducedAccuracy:
            return "“Tam Konum” kapalı. Park durumunu doğrulamak için tam konum gerekli."
        case .noRecentFix:
            return "Güncel GPS ölçümü yok. Park durumu doğrulanamadığı için içerik kapalı."
        case .moving:
            return "Araç hareket ediyor."
        case .waitingAfterMovement:
            return "Araç durdu; içerik birkaç saniye içinde açılacak."
        case .notConfirmed:
            return "Telefondaki CarBox ekranında “Park hâlindeyim” onayını ver."
        }
    }
}

final class ParkingGate: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = ParkingGate()

    /// Bu hızın altı "duruyor" sayılır (km/sa).
    static let parkedMaxKmh: Double = 1.0
    /// Bu hızın üstü "gerçekten sürüyor" sayılır ve "Park hâlindeyim" onayını geri alır (km/sa).
    static let drivingKmh: Double = 5.0
    /// Hız ölçümünün güvenilir sayılması için azami belirsizlik (km/sa).
    static let maxSpeedAccuracyKmh: Double = 5.0
    /// Konumun güvenilir sayılması için azami yatay belirsizlik (metre).
    static let maxHorizontalAccuracy: CLLocationAccuracy = 65
    /// Bundan eski konum ölçümü "yok" sayılır (saniye).
    static let maxFixAge: TimeInterval = 5
    /// Hareketten sonra içeriğin yeniden açılması için gereken kesintisiz duruş süresi (saniye).
    static let stillSecondsBeforeUnlock: TimeInterval = 5

    /// nil = içerik gösterilebilir. Başlangıç değeri kapalıdır.
    @Published private(set) var blockReason: ParkingBlockReason? = .noRecentFix
    @Published private(set) var userConfirmedParked = false
    @Published private(set) var lastSpeedKmh: Double?
    @Published private(set) var isRunning = false

    var isContentAllowed: Bool { blockReason == nil }

    private let manager = CLLocationManager()
    private var lastLocation: CLLocation?
    /// Son kez "durmuyor" görüldüğü an. nil = başlatıldığından beri hareket görülmedi.
    private var lastNotStillDate: Date? = Date()
    private var timer: Timer?

    private override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBestForNavigation
        manager.distanceFilter = kCLDistanceFilterNone
        manager.activityType = .automotiveNavigation
        manager.pausesLocationUpdatesAutomatically = false
    }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        if manager.authorizationStatus == .notDetermined {
            manager.requestWhenInUseAuthorization()
        }
        enableBackgroundUpdatesIfPossible()
        manager.startUpdatingLocation()
        timer?.invalidate()
        let timer = Timer(timeInterval: 1, repeats: true) { [weak self] _ in self?.evaluate() }
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        evaluate()
    }

    func stop() {
        guard isRunning else { return }
        isRunning = false
        manager.stopUpdatingLocation()
        timer?.invalidate()
        timer = nil
        lastLocation = nil
        userConfirmedParked = false
        evaluate()
    }

    /// Kullanıcı telefonda "Park hâlindeyim" düğmesine bastı.
    func confirmParked() {
        userConfirmedParked = true
        evaluate()
    }

    /// Kullanıcı onayı geri aldı ya da araç bağlantısı koptu.
    func revokeConfirmation() {
        userConfirmedParked = false
        evaluate()
    }

    // MARK: - Karar

    private func evaluate(now: Date = Date()) {
        let reason = currentBlockReason(now: now)
        if reason != blockReason { blockReason = reason }
    }

    private func currentBlockReason(now: Date) -> ParkingBlockReason? {
        switch manager.authorizationStatus {
        case .authorizedWhenInUse, .authorizedAlways:
            break
        default:
            return .locationPermissionMissing
        }
        if manager.accuracyAuthorization == .reducedAccuracy { return .reducedAccuracy }

        guard let location = lastLocation,
              now.timeIntervalSince(location.timestamp) <= Self.maxFixAge,
              location.horizontalAccuracy >= 0,
              location.horizontalAccuracy <= Self.maxHorizontalAccuracy,
              location.speed >= 0,
              location.speedAccuracy >= 0,
              location.speedAccuracy * 3.6 <= Self.maxSpeedAccuracyKmh else {
            lastNotStillDate = now
            return .noRecentFix
        }

        let speedKmh = location.speed * 3.6
        if speedKmh >= Self.parkedMaxKmh {
            lastNotStillDate = now
            return .moving
        }
        if let since = lastNotStillDate, now.timeIntervalSince(since) < Self.stillSecondsBeforeUnlock {
            return .waitingAfterMovement
        }
        guard userConfirmedParked else { return .notConfirmed }
        return nil
    }

    private func enableBackgroundUpdatesIfPossible() {
        // Telefon kilitliyken veya CarBox arka plandayken de ölçüm sürsün diye. Info.plist'te
        // UIBackgroundModes=location yoksa bu özelliği açmak uygulamayı çökertir; o yüzden kontrol ediliyor.
        let modes = Bundle.main.object(forInfoDictionaryKey: "UIBackgroundModes") as? [String] ?? []
        if modes.contains("location") {
            manager.allowsBackgroundLocationUpdates = true
            manager.showsBackgroundLocationIndicator = true
        }
    }

    // MARK: - CLLocationManagerDelegate

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }
        lastLocation = location
        if location.speed >= 0 {
            let kmh = location.speed * 3.6
            lastSpeedKmh = kmh
            if kmh > Self.drivingKmh, userConfirmedParked {
                // Gerçek sürüş: onay geri alınır, araç tekrar durunca yeniden onay gerekir.
                userConfirmedParked = false
            }
        } else {
            lastSpeedKmh = nil
        }
        evaluate()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        // Ölçüm yoksa park durumu bilinemez: kapalı kal.
        lastLocation = nil
        evaluate()
    }

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        if isRunning {
            enableBackgroundUpdatesIfPossible()
            manager.startUpdatingLocation()
        }
        evaluate()
    }
}
