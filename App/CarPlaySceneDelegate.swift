import CarPlay
import CarPlayLayer

/// The CarPlay scene (Bear note 06, "CarPlay"), declared in Info.plist's scene manifest.
/// It runs inside the iPhone app, next to the SwiftUI window, shares its `AppDependencies` and
/// hands the screen to `CarPlayController`.
final class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate {
    private var controller: CarPlayController?

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didConnect interfaceController: CPInterfaceController) {
        // The app can't run without its stores; the phone window shows that error.
        guard let dependencies = try? AppDependencies.shared.get() else { return }
        let controller = CarPlayController(
            interface: interfaceController, viewModel: dependencies.makeCarPlayViewModel()
        ) { [weak templateApplicationScene] url in
            templateApplicationScene?.open(url, options: nil, completionHandler: nil)
        }
        controller.start()
        self.controller = controller
    }

    func templateApplicationScene(_ templateApplicationScene: CPTemplateApplicationScene,
                                  didDisconnectInterfaceController interfaceController: CPInterfaceController) {
        controller?.stop()
        controller = nil
    }
}
