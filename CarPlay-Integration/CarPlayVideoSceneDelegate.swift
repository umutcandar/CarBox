import Foundation
import CarPlay

/// Experimental CarPlay scene sketch, excluded from Xcode target pending SDK verification
/// and Apple video entitlement approval.
@available(iOS 27.0, *)
final class CarPlayVideoSceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private weak var interfaceController: CPInterfaceController?

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController

        let supported = templateApplicationScene.sessionConfiguration.supportsVideoPlayback
        let title = supported ? "Video destekli araç" : "Video desteklenmiyor"
        let detail = supported
            ? "Video oynatma yalnızca araç izin verdiğinde kullanılabilir."
            : "Bu CarPlay bağlantısı video oynatmayı desteklemiyor."

        let item = CPListItem(text: title, detailText: detail)
        let section = CPListSection(items: [item])
        let template = CPListTemplate(title: "CarBox", sections: [section])
        interfaceController.setRootTemplate(template, animated: false, completion: nil)
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = nil
    }
}
