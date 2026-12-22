import SwiftUI

@main
struct InsteadApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    #endif
    @State private var model = AppModel()
    @State private var palette = Palette.random(from: .bundled)
    @Environment(\.scenePhase) private var scenePhase

    init() { Brand.registerFonts() }

    var body: some Scene {
        #if os(macOS)
        // One window, not a group, so a link from Safari comes to it instead
        // of opening another. It opens as wide as a phone, and can be made as
        // big as the screen.
        Window("Instead", id: "main") { content }
            .defaultSize(width: 440, height: 760)
            .windowResizability(.contentMinSize)
        #else
        WindowGroup { content }
        #endif
    }

    /// Home while Safari has Instead on with every website allowed, and Connect
    /// Safari whenever it hasn't.
    @ViewBuilder private var main: some View {
        if model.ready {
            HomeView(lists: model.lists, palette: $palette)
        } else if model.checked {
            InstallView()
        }
    }

    private var content: some View {
        ZStack {
            GradientBackground()
            #if os(iOS)
            if let blocked = model.blocked {
                SuggestionView(blocked: blocked.blocked)
                    .id(blocked.at)
                    .transition(.opacity)
            } else {
                main
            }
            #else
            main
            #endif
        }
        .environment(model)
        .environment(\.palette, palette)
        .tint(palette.ink)
        // instead://settings, from the extension's settings page and the
        // website's connect page.
        .onOpenURL { url in
            if url.host() == "settings" { model.path = [.settings] }
        }
        // Settings change in Safari's Settings while the app is away.
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            Task { await model.refresh() }
            #if os(iOS)
            // Not in withAnimation: on the first run of this onChange that
            // keeps InstallView and HomeView from ever appearing.
            model.checkBlocked()
            #endif
        }
        #if os(iOS)
        .animation(.default, value: model.blocked?.at)
        #endif
        #if os(macOS)
        // On the Mac the scene stays active while another app is in front,
        // so coming back from Safari only shows as the app becoming active.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await model.refresh() }
        }
        .frame(minWidth: 440, minHeight: 600)
        // The screens are light whatever the Mac's appearance, so the title
        // bar over them is too.
        .preferredColorScheme(.light)
        #endif
    }
}

#if os(macOS)
/// The app is its one window, so closing it quits.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
#endif
