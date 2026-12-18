import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        OrientationLock.shared.mask
    }
}

/// 控制折叠态与展开态允许的屏幕方向：折叠时只允许竖屏，展开后允许旋转。
final class OrientationLock {
    static let shared = OrientationLock()

    private var folded = true

    var mask: UIInterfaceOrientationMask {
        folded ? .portrait : .allButUpsideDown
    }

    func setFolded(_ value: Bool) {
        guard folded != value else { return }
        folded = value
        apply()
    }

    private func apply() {
        for scene in UIApplication.shared.connectedScenes {
            guard let windowScene = scene as? UIWindowScene else { continue }
            windowScene.requestGeometryUpdate(.iOS(interfaceOrientations: mask)) { _ in }
            for window in windowScene.windows {
                window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations()
            }
        }
    }
}
