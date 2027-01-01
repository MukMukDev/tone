import SwiftUI
#if canImport(UIKit)
import UIKit

final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        .portrait
    }

    func applicationWillTerminate(_ application: UIApplication) {
        LiveActivityManager.endAll()
    }
}
#endif

@main
struct ToneApp: App {
    #if canImport(UIKit)
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    #endif
    #if canImport(CoreBluetooth)
    @StateObject private var model: SoundbarViewModel = {
        if ProcessInfo.processInfo.arguments.contains("-ToneDemo") {
            return SimulatedSoundbar.screenshotModel()
        }
        return SoundbarViewModel(transport: BluetoothManager(), store: DeviceStore())
    }()
    #else
    @StateObject private var model = SimulatedSoundbar.model()
    #endif

    var body: some Scene {
        WindowGroup { SoundbarView(model: model) }
    }
}

#if canImport(CoreBluetooth)
#Preview("Simulated TAB5109") {
    SoundbarView(model: SimulatedSoundbar.model())
}
#endif
