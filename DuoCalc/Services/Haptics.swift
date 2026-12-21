import UIKit

enum Haptics {
    /// 复用已创建的震动生成器：每次按键新建实例有开销，官方建议长期持有
    private static let light = UIImpactFeedbackGenerator(style: .light)
    private static let medium = UIImpactFeedbackGenerator(style: .medium)
    private static let heavy = UIImpactFeedbackGenerator(style: .heavy)

    static func impact(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        let generator: UIImpactFeedbackGenerator
        switch style {
        case .medium: generator = medium
        case .heavy: generator = heavy
        default: generator = light
        }
        generator.prepare()
        generator.impactOccurred()
    }
}
