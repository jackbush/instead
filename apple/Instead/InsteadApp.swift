import SwiftUI

@main
struct InsteadApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    #endif
    @State private var model = AppModel()
    @State private var palette = Palette.random(from: .bundled)
    @State private var showSettings = false
    @Environment(\.scenePhase) private var scenePhase

    init() { Brand.registerFonts() }

    var body: some Scene {
        #if os(macOS)
        // One window, not a group, so a link from Safari comes to it instead
        // of opening another.
        Window("Instead", id: "main") { content }
            .windowResizability(.contentSize)
        #else
        WindowGroup { content }
        #endif
    }

    private var content: some View {
        ZStack {
            GradientBackground()
            // Setup until Instead is on with access to every site, then settings.
            if model.ready || showSettings {
                SettingsView()
            } else {
                SetupView(showSettings: $showSettings)
            }
        }
        .environment(model)
        .environment(\.palette, palette)
        .tint(palette.ink)
        // Settings change in Safari's Settings while the app is away.
        .onChange(of: scenePhase, initial: true) { _, phase in
            if phase == .active { Task { await model.refresh() } }
        }
        // Safari's settings page links here (instead://settings).
        .onOpenURL { _ in showSettings = true }
        #if os(macOS)
        // The phone's screens, in a window as wide as a phone.
        .frame(width: 440, height: 760)
        #endif
    }
}

#if os(macOS)
/// The app is its one window, so closing it quits.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
#endif
