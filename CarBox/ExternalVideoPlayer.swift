import SwiftUI
import AVKit

/// Direct MP4/HLS playback with system-managed AirPlay output selection.
/// This does not provide a CarPlay scene or a CarPlay video entitlement.
struct ExternalVideoPlayer: UIViewControllerRepresentable {
    let url: URL

    func makeUIViewController(context: Context) -> VideoHostController {
        VideoHostController(url: url)
    }

    func updateUIViewController(_ controller: VideoHostController, context: Context) {
        controller.loadIfNeeded(url)
    }
}

final class VideoHostController: UIViewController {
    private let playerController = AVPlayerViewController()
    private let routePicker = AVRoutePickerView()
    private var loadedURL: URL?

    init(url: URL) {
        super.init(nibName: nil, bundle: nil)
        loadedURL = url
    }

    required init?(coder: NSCoder) { fatalError("Use init(url:)") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black

        addChild(playerController)
        view.addSubview(playerController.view)
        playerController.view.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            playerController.view.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            playerController.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            playerController.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            playerController.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        playerController.didMove(toParent: self)

        // Native route picker displays only actual supported AirPlay destinations.
        routePicker.prioritizesVideoDevices = true
        routePicker.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(routePicker)
        NSLayoutConstraint.activate([
            routePicker.trailingAnchor.constraint(equalTo: view.safeAreaLayoutGuide.trailingAnchor, constant: -16),
            routePicker.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            routePicker.widthAnchor.constraint(equalToConstant: 44),
            routePicker.heightAnchor.constraint(equalToConstant: 44)
        ])
        if let url = loadedURL { installPlayer(url) }
    }

    func loadIfNeeded(_ url: URL) {
        guard loadedURL != url else { return }
        loadedURL = url
        if isViewLoaded { installPlayer(url) }
    }

    private func installPlayer(_ url: URL) {
        let player = AVPlayer(url: url)
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        playerController.player?.pause()
        playerController.player = player
    }

    override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        playerController.player?.pause()
    }
}
