import UIKit
import WebKit
import AVFoundation
import Combine

/// Araç ekranının arayüzü: üstte büyük düğmeler, altında ana sayfa / web / video.
/// Park kapısı (ParkingGate) izin vermediği sürece içerik gizlenir ve tüm medya durdurulur.
final class CarRootViewController: UIViewController {
    private let session = CarSession.shared
    private let gate = ParkingGate.shared
    private var browser: BrowserModel { session.carBrowser }
    private var cancellables = Set<AnyCancellable>()

    private let toolbar = UIStackView()
    private let homeButton = CarRootViewController.makeButton(title: "Ana Sayfa", symbol: "house.fill")
    private let backButton = CarRootViewController.makeButton(title: "Geri", symbol: "chevron.left")
    private let forwardButton = CarRootViewController.makeButton(title: "İleri", symbol: "chevron.right")
    private let reloadButton = CarRootViewController.makeButton(title: "Yenile", symbol: "arrow.clockwise")
    private let playPauseButton = CarRootViewController.makeButton(title: "Oynat", symbol: "playpause.fill")

    private let contentContainer = UIView()
    private let homeView = UIStackView()
    private let videoView = PlayerView()
    private var player: AVPlayer?
    private var playingURL: URL?

    private let blockedView = UIView()
    private let blockedTitle = UILabel()
    private let blockedDetail = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        buildToolbar()
        buildContent()
        buildBlockedView()
        bind()
    }

    // MARK: - Arayüz

    private static func makeButton(title: String, symbol: String) -> UIButton {
        var config = UIButton.Configuration.filled()
        config.title = title
        config.image = UIImage(systemName: symbol)
        config.imagePadding = 6
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var attributes = attributes
            attributes.font = UIFont.systemFont(ofSize: 16, weight: .semibold)
            return attributes
        }
        config.baseBackgroundColor = UIColor(white: 0.18, alpha: 1)
        config.baseForegroundColor = .white
        config.cornerStyle = .large
        config.contentInsets = NSDirectionalEdgeInsets(top: 8, leading: 10, bottom: 8, trailing: 10)
        let button = UIButton(configuration: config)
        button.accessibilityLabel = title
        button.translatesAutoresizingMaskIntoConstraints = false
        button.heightAnchor.constraint(greaterThanOrEqualToConstant: 52).isActive = true
        return button
    }

    private func buildToolbar() {
        toolbar.axis = .horizontal
        toolbar.distribution = .fillEqually
        toolbar.spacing = 8
        toolbar.translatesAutoresizingMaskIntoConstraints = false
        [homeButton, backButton, forwardButton, reloadButton, playPauseButton].forEach(toolbar.addArrangedSubview)
        view.addSubview(toolbar)

        homeButton.addAction(UIAction { [weak self] _ in self?.session.showHome() }, for: .touchUpInside)
        backButton.addAction(UIAction { [weak self] _ in self?.browser.goBack() }, for: .touchUpInside)
        forwardButton.addAction(UIAction { [weak self] _ in self?.browser.goForward() }, for: .touchUpInside)
        reloadButton.addAction(UIAction { [weak self] _ in self?.reload() }, for: .touchUpInside)
        playPauseButton.addAction(UIAction { [weak self] _ in self?.togglePlayPause() }, for: .touchUpInside)

        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            toolbar.topAnchor.constraint(equalTo: guide.topAnchor, constant: 8),
            toolbar.leadingAnchor.constraint(equalTo: guide.leadingAnchor, constant: 8),
            toolbar.trailingAnchor.constraint(equalTo: guide.trailingAnchor, constant: -8),
            toolbar.heightAnchor.constraint(equalToConstant: 56)
        ])
    }

    private func buildContent() {
        contentContainer.translatesAutoresizingMaskIntoConstraints = false
        contentContainer.backgroundColor = .black
        contentContainer.clipsToBounds = true
        view.addSubview(contentContainer)
        let guide = view.safeAreaLayoutGuide
        NSLayoutConstraint.activate([
            contentContainer.topAnchor.constraint(equalTo: toolbar.bottomAnchor, constant: 8),
            contentContainer.leadingAnchor.constraint(equalTo: guide.leadingAnchor),
            contentContainer.trailingAnchor.constraint(equalTo: guide.trailingAnchor),
            contentContainer.bottomAnchor.constraint(equalTo: guide.bottomAnchor)
        ])

        // Ana sayfa
        homeView.axis = .vertical
        homeView.spacing = 16
        homeView.alignment = .fill
        homeView.translatesAutoresizingMaskIntoConstraints = false
        let title = UILabel()
        title.text = "CarBox"
        title.font = .systemFont(ofSize: 30, weight: .bold)
        title.textColor = .systemCyan
        title.textAlignment = .center
        let youTube = Self.makeButton(title: "YouTube", symbol: "play.rectangle.fill")
        youTube.configuration?.baseBackgroundColor = .systemRed
        youTube.addAction(UIAction { [weak self] _ in self?.session.openOnCar("https://m.youtube.com") }, for: .touchUpInside)
        let google = Self.makeButton(title: "Google", symbol: "globe")
        google.configuration?.baseBackgroundColor = .systemBlue
        google.addAction(UIAction { [weak self] _ in self?.session.openOnCar("https://www.google.com") }, for: .touchUpInside)
        let hint = UILabel()
        hint.text = "Arama ve giriş telefondan yapılır. Telefondaki “Araca gönder” ile sayfa veya video buraya gelir."
        hint.font = .systemFont(ofSize: 15)
        hint.textColor = .secondaryLabel
        hint.numberOfLines = 0
        hint.textAlignment = .center
        [title, youTube, google, hint].forEach(homeView.addArrangedSubview)
        contentContainer.addSubview(homeView)
        NSLayoutConstraint.activate([
            homeView.centerXAnchor.constraint(equalTo: contentContainer.centerXAnchor),
            homeView.centerYAnchor.constraint(equalTo: contentContainer.centerYAnchor),
            homeView.widthAnchor.constraint(equalTo: contentContainer.widthAnchor, multiplier: 0.6),
            youTube.heightAnchor.constraint(equalToConstant: 64),
            google.heightAnchor.constraint(equalToConstant: 64)
        ])

        // Web
        let webView = browser.webView
        webView.translatesAutoresizingMaskIntoConstraints = false
        webView.backgroundColor = .black
        webView.isOpaque = false
        contentContainer.addSubview(webView)
        pin(webView, to: contentContainer)

        // Video
        videoView.translatesAutoresizingMaskIntoConstraints = false
        videoView.backgroundColor = .black
        contentContainer.addSubview(videoView)
        pin(videoView, to: contentContainer)
    }

    private func buildBlockedView() {
        blockedView.translatesAutoresizingMaskIntoConstraints = false
        blockedView.backgroundColor = .black
        view.addSubview(blockedView)
        pin(blockedView, to: view)

        let icon = UIImageView(image: UIImage(systemName: "car.fill"))
        icon.tintColor = .systemOrange
        icon.contentMode = .scaleAspectFit
        icon.translatesAutoresizingMaskIntoConstraints = false
        icon.heightAnchor.constraint(equalToConstant: 56).isActive = true

        blockedTitle.text = "Sürüş sırasında video kapalı"
        blockedTitle.font = .systemFont(ofSize: 26, weight: .bold)
        blockedTitle.textColor = .white
        blockedTitle.textAlignment = .center
        blockedTitle.numberOfLines = 0

        blockedDetail.font = .systemFont(ofSize: 17)
        blockedDetail.textColor = .lightGray
        blockedDetail.textAlignment = .center
        blockedDetail.numberOfLines = 0

        let stack = UIStackView(arrangedSubviews: [icon, blockedTitle, blockedDetail])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        blockedView.addSubview(stack)
        NSLayoutConstraint.activate([
            stack.centerXAnchor.constraint(equalTo: blockedView.safeAreaLayoutGuide.centerXAnchor),
            stack.centerYAnchor.constraint(equalTo: blockedView.safeAreaLayoutGuide.centerYAnchor),
            stack.widthAnchor.constraint(equalTo: blockedView.safeAreaLayoutGuide.widthAnchor, multiplier: 0.8)
        ])
    }

    private func pin(_ child: UIView, to parent: UIView) {
        NSLayoutConstraint.activate([
            child.topAnchor.constraint(equalTo: parent.topAnchor),
            child.leadingAnchor.constraint(equalTo: parent.leadingAnchor),
            child.trailingAnchor.constraint(equalTo: parent.trailingAnchor),
            child.bottomAnchor.constraint(equalTo: parent.bottomAnchor)
        ])
    }

    // MARK: - Durum bağlama

    private func bind() {
        gate.$blockReason
            .combineLatest(gate.$userConfirmedParked)
            .receive(on: RunLoop.main)
            .sink { [weak self] reason, _ in self?.applyGate(reason) }
            .store(in: &cancellables)

        session.$content
            .receive(on: RunLoop.main)
            .sink { [weak self] content in self?.show(content) }
            .store(in: &cancellables)

        browser.$canGoBack
            .combineLatest(browser.$canGoForward)
            .receive(on: RunLoop.main)
            .sink { [weak self] back, forward in
                guard let self else { return }
                let isWeb = self.session.content == .web
                self.backButton.isEnabled = isWeb && back
                self.forwardButton.isEnabled = isWeb && forward
            }
            .store(in: &cancellables)
    }

    /// Fail-closed: izin yoksa içerik gizlenir, web medyası askıya alınır, video durdurulur.
    private func applyGate(_ reason: ParkingBlockReason?) {
        if let reason {
            pauseEverything()
            browser.webView.setAllMediaPlaybackSuspended(true, completionHandler: nil)
            contentContainer.isHidden = true
            toolbar.isHidden = true
            blockedDetail.text = reason.message
            blockedView.isHidden = false
        } else {
            browser.webView.setAllMediaPlaybackSuspended(false, completionHandler: nil)
            blockedView.isHidden = true
            contentContainer.isHidden = false
            toolbar.isHidden = false
        }
    }

    private func show(_ content: CarSession.Content) {
        homeView.isHidden = content != .home
        browser.webView.isHidden = content != .web
        videoView.isHidden = true

        switch content {
        case .home:
            browser.webView.pauseAllMediaPlayback(completionHandler: nil)
            player?.pause()
        case .web:
            player?.pause()
        case .video(let url):
            browser.webView.pauseAllMediaPlayback(completionHandler: nil)
            videoView.isHidden = false
            if playingURL != url {
                // Sessiz moddayken de sesin araç hoparlörlerinden gelmesi için.
                try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
                try? AVAudioSession.sharedInstance().setActive(true)
                let newPlayer = AVPlayer(url: url)
                newPlayer.allowsExternalPlayback = false
                player?.pause()
                player = newPlayer
                playingURL = url
                videoView.playerLayer.player = newPlayer
            }
            // Yalnızca kapı açıkken oynat; kapalıysa kullanıcı açıldıktan sonra Oynat'a basar.
            if gate.isContentAllowed { player?.play() }
        }
        backButton.isEnabled = content == .web && browser.canGoBack
        forwardButton.isEnabled = content == .web && browser.canGoForward
        reloadButton.isEnabled = content == .web
    }

    // MARK: - Eylemler

    func pauseEverything() {
        player?.pause()
        browser.webView.pauseAllMediaPlayback(completionHandler: nil)
    }

    private func reload() {
        if session.content == .web { browser.reload() }
    }

    private func togglePlayPause() {
        guard gate.isContentAllowed else { return }
        switch session.content {
        case .video:
            guard let player else { return }
            if player.timeControlStatus == .paused { player.play() } else { player.pause() }
        case .web:
            let script = """
            (function() {
              var v = document.querySelector('video');
              if (!v) { return; }
              if (v.paused) { v.play(); } else { v.pause(); }
            })();
            """
            browser.webView.evaluateJavaScript(script, completionHandler: nil)
        case .home:
            break
        }
    }
}

/// AVPlayerLayer taşıyan basit görünüm.
final class PlayerView: UIView {
    override class var layerClass: AnyClass { AVPlayerLayer.self }
    var playerLayer: AVPlayerLayer {
        // layerClass AVPlayerLayer olduğu için bu dönüşüm her zaman başarılıdır.
        // swiftlint:disable:next force_cast
        let layer = self.layer as! AVPlayerLayer
        layer.videoGravity = .resizeAspect
        return layer
    }
}
