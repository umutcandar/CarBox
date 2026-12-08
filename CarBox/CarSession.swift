import Foundation
import UIKit
import Combine

/// Telefon ile araç ekranı arasında paylaşılan durum.
///
/// Bir WKWebView aynı anda yalnızca bir pencerede bulunabilir; bu yüzden araç ekranının kendi
/// tarayıcısı (`carBrowser`) vardır. Çerezler ve oturumlar varsayılan WKWebsiteDataStore üzerinden
/// telefondaki tarayıcıyla paylaşılır (ör. telefonda YouTube'a giriş yapınca araçta da geçerli olur).
final class CarSession: ObservableObject {
    static let shared = CarSession()

    enum Content: Equatable {
        case home
        case web
        case video(URL)
    }

    @Published private(set) var isCarConnected = false
    @Published private(set) var carScreenDescription = ""
    @Published var content: Content = .home

    /// Araç ekranının tarayıcısı. Geçmiş kaydı tutmaz (telefonun geçmişini ezmesin diye).
    lazy var carBrowser = BrowserModel(recordsHistory: false)

    private init() {}

    func carDidConnect(screen: UIScreen) {
        isCarConnected = true
        let size = screen.bounds.size
        carScreenDescription = "\(Int(size.width))×\(Int(size.height)) pt"
        ParkingGate.shared.start()
    }

    func carDidDisconnect() {
        isCarConnected = false
        carScreenDescription = ""
        ParkingGate.shared.revokeConfirmation()
    }

    /// Telefondaki sayfayı araç ekranında aç.
    func sendPage(_ url: URL) {
        guard url.scheme == "https" else { return }
        carBrowser.open(url.absoluteString)
        content = .web
    }

    /// Doğrudan HTTPS MP4/HLS videoyu araç ekranındaki oynatıcıda aç.
    func playVideo(_ url: URL) {
        guard url.scheme == "https" else { return }
        content = .video(url)
    }

    func openOnCar(_ address: String) {
        carBrowser.open(address)
        content = .web
    }

    func showHome() {
        content = .home
    }
}
