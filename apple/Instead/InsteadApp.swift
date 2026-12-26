import SwiftUI

@main
struct InsteadApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor private var delegate: AppDelegate
    #endif
    @State private var model = AppModel()
    @State private var palette = Stage.current.map { Palette(degree: $0.hue) } ?? .random(from: .bundled)
    @Environment(\.scenePhase) private var scenePhase

    init() {
        Brand.registerFonts()
        Arc.fixed = Stage.current?.arc
    }

    var body: some Scene {
        #if os(macOS)
        // One window, not a group, so a link from Safari comes to it instead
        // of opening another. It can be made as big as the screen.
        Window("Instead", id: "main") { content }
            .defaultSize(width: Brand.windowWidth, height: 760)
            .windowResizability(.contentMinSize)
        #else
        WindowGroup { content }
        #endif
    }

    private var content: some View {
        ZStack {
            GradientBackground()
            if model.setUp || model.checked {
                HomeView(lists: model.lists, palette: $palette)
            }
        }
        .environment(model)
        .task { await Stage.current?.present() }
        .cappedTextSize()
        .modifier(PaletteInScheme(palette: palette, appearance: model.lists.appearance))
        #if os(macOS)
        // preferredColorScheme leaves SwiftUI on the last scheme it was given
        // when it goes back to Auto.
        .onChange(of: model.lists.appearance, initial: true) { _, appearance in
            NSApplication.shared.appearance = appearance.nsAppearance
        }
        #else
        .preferredColorScheme(model.lists.appearance.colorScheme)
        #endif
        // instead://settings and instead://trends, from the extension's pages
        // and the website's connect page, and the countdown's own link.
        .onOpenURL { url in
            #if os(iOS)
            if url == Countdown.link { return model.openCountdown() }
            #endif
            if let screen = url.host().flatMap(AppModel.Screen.init) { model.open(screen) }
        }
        // Settings change in Safari's Settings while the app is away.
        .onChange(of: scenePhase, initial: true) { _, phase in
            guard phase == .active else { return }
            Task { await model.refresh() }
            #if os(iOS)
            model.checkBlocked()
            #endif
        }
        #if os(macOS)
        // On the Mac the scene stays active while another app is in front,
        // so coming back from Safari only shows as the app becoming active.
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            Task { await model.refresh() }
        }
        // The gradient runs up behind the title.
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .frame(minWidth: Brand.windowWidth, minHeight: 600)
        #endif
    }
}

/// Gives the screens the light or dark palette. It goes by the setting before
/// the colour scheme, which can still be the device's on the first frame.
private struct PaletteInScheme: ViewModifier {
    @Environment(\.colorScheme) private var colorScheme
    let palette: Palette
    let appearance: Appearance

    func body(content: Content) -> some View {
        let shown = palette.dark((appearance.colorScheme ?? colorScheme) == .dark)
        content
            .environment(\.palette, shown)
            .tint(shown.ink)
    }
}

#if os(macOS)
/// The app is its one window, so closing it quits.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
#endif
