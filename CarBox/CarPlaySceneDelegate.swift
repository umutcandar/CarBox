import UIKit

/// CarPlay ekranındaki pencere.
///
/// Bu bir CarPlay şablon sahnesi (CPTemplateApplicationScene) değil; "UIWindowSceneSessionRoleCarPlay"
/// rolündeki düz bir UIWindowScene'dir. Böylece UIKit'in çizebildiği her şey (WKWebView, AVPlayerLayer)
/// araç ekranında görünür ve dokunmaları alır. Yöntem açık kaynak cafari-lite ve DashMirror
/// projelerinden alınmıştır.
///
/// iOS bu sahneyi YALNIZCA uygulama Apple'ın verdiği com.apple.developer.carplay-video VE
/// com.apple.developer.carplay-audio yetkileriyle imzalandığında oluşturur. Rol Apple tarafından
/// belgelenmemiştir ve herhangi bir iOS sürümünde değişebilir.
final class CarPlaySceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var root: CarRootViewController?

    func scene(_ scene: UIScene,
               willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        CarSession.shared.carDidConnect(screen: windowScene.screen)
        let window = UIWindow(windowScene: windowScene)
        let root = CarRootViewController()
        window.rootViewController = root
        window.overrideUserInterfaceStyle = .dark
        window.makeKeyAndVisible()
        self.window = window
        self.root = root
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        root?.pauseEverything()
        CarSession.shared.carDidDisconnect()
        window = nil
        root = nil
    }

    // Araçta Haritalar'a veya başka bir uygulamaya geçilince oynatmayı durdur.
    func sceneDidEnterBackground(_ scene: UIScene) {
        root?.pauseEverything()
    }
}

/// UIKit bu rolü Swift'te adlandırmıyor (UISceneSession.Role.carPlay yok); Info.plist'teki metinle aynı.
let carPlayWindowRole = UISceneSession.Role(rawValue: "UIWindowSceneSessionRoleCarPlay")
