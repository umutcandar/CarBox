import Foundation
import WebKit
import Combine

final class BrowserModel: NSObject, ObservableObject, WKNavigationDelegate {
    @Published private(set) var currentURL: URL?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?
    @Published private(set) var canGoBack = false
    @Published private(set) var canGoForward = false
    @Published private(set) var favorites: [String] = []
    @Published private(set) var history: [String] = []

    let webView = WKWebView()
    /// Araç ekranının tarayıcısı geçmiş tutmaz; telefondaki geçmiş listesini ezmesin diye.
    private let recordsHistory: Bool

    init(recordsHistory: Bool = true) {
        self.recordsHistory = recordsHistory
        super.init()
        webView.navigationDelegate = self
        webView.allowsBackForwardNavigationGestures = true
        favorites = UserDefaults.standard.stringArray(forKey: "carbox.favorites") ?? []
        history = UserDefaults.standard.stringArray(forKey: "carbox.history") ?? []
    }

    func open(_ address: String) {
        guard let url = URL(string: address),
              url.scheme == "https" else { return }
        webView.load(URLRequest(url: url))
    }

    func goBack() { if webView.canGoBack { webView.goBack() } }
    func goForward() { if webView.canGoForward { webView.goForward() } }
    func reload() { webView.reload() }

    func addFavorite() {
        guard let value = currentURL?.absoluteString else { return }
        if !favorites.contains(value) {
            favorites.append(value)
            UserDefaults.standard.set(favorites, forKey: "carbox.favorites")
        }
    }

    func removeFavorites(at offsets: IndexSet) {
        favorites.remove(atOffsets: offsets)
        UserDefaults.standard.set(favorites, forKey: "carbox.favorites")
    }

    func clearHistory() {
        history = []
        UserDefaults.standard.set(history, forKey: "carbox.history")
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        isLoading = false
        update(webView)
        recordVisitedPage(webView.url)
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        if (error as NSError).code != NSURLErrorCancelled {
            errorMessage = error.localizedDescription
        }
    }

    func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
        isLoading = false
        if (error as NSError).code != NSURLErrorCancelled {
            errorMessage = error.localizedDescription
        }
    }

    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        isLoading = true
        errorMessage = nil
        update(webView)
    }

    private func update(_ webView: WKWebView) {
        currentURL = webView.url
        canGoBack = webView.canGoBack
        canGoForward = webView.canGoForward
    }

    private func recordVisitedPage(_ pageURL: URL?) {
        guard recordsHistory else { return }
        if let url = pageURL, url.scheme == "https" {
            let value = url.absoluteString
            history.removeAll { $0 == value }
            history.insert(value, at: 0)
            history = Array(history.prefix(50))
            UserDefaults.standard.set(history, forKey: "carbox.history")
        }
    }
}
