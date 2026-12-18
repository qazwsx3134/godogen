import SwiftUI
import SwiftGodot
import SwiftGodotKit
#if canImport(UIKit)
import UIKit
#endif

@main
struct LeviHostApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var coordinator = HostCoordinator.shared
    @State private var godotApp = GodotApp(packFile: "main.pck")

    init() {
        let bridge = NativeBridge.shared
        bridge.bind(to: HostCoordinator.shared)

        initHookCb = { level in
            guard level == .scene else { return }
            register(type: NativeBridge.self)
            Engine.registerSingleton(name: "NativeBridge", instance: bridge)
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView(coordinator: coordinator)
                .environment(\.godotApp, godotApp)
                .onAppear {
                    coordinator.bootServices()
                }
                .onChange(of: scenePhase) { _, newPhase in
                    switch newPhase {
                    case .active:
                        coordinator.notifyLifecycle("resume")
                    case .inactive, .background:
                        coordinator.notifyLifecycle("pause")
                    @unknown default:
                        break
                    }
                }
                #if canImport(UIKit)
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didReceiveMemoryWarningNotification)) { _ in
                    coordinator.notifyLifecycle("low_memory")
                }
                #endif
        }
    }
}
