import SwiftUI

@main
struct DuoCalcApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var settings: SettingsStore
    @StateObject private var model: CalculatorModel

    init() {
        let store = SettingsStore()
        _settings = StateObject(wrappedValue: store)
        _model = StateObject(wrappedValue: CalculatorModel(settings: store))
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(settings)
                .environmentObject(model)
                .preferredColorScheme(settings.theme.isLight ? .light : .dark)
        }
    }
}
