import SwiftUI

/// The redirect page as the app's home, and its first screen once Safari or an
/// app is set up: a suggestion, "I'm on it", "Suggest something else", and the
/// way to settings. The block screen's "Open Instead" leads here too, with a
/// link that lets the app through.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Binding var palette: Palette
    @State private var deck: SuggestionDeck
    @State private var statusBar: CGFloat = 0
    #if os(iOS)
    @Environment(\.scenePhase) private var scenePhase
    @State private var letThrough: ClosedRange<Date>?
    @State private var leaving = false
    #endif

    init(lists: Lists, palette: Binding<Palette>) {
        _palette = palette
        _deck = State(initialValue: SuggestionDeck(AppData.bundled.suggestions(for: lists)))
    }

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.path) {
            content
                .background { GradientBackground() }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button { model.path = [.settings] } label: {
                            // A Label would lose the dot: a toolbar only
                            // takes its icon. The frame keeps the button round.
                            ZStack(alignment: .topTrailing) {
                                Image(systemName: "gearshape")
                                    .frame(width: 20, height: 20)
                                if model.broken { BrokenDot() }
                            }
                        }
                        .accessibilityLabel("Settings")
                        .accessibilityValue(model.broken ? "Something isn’t working" : "")
                    }
                }
                .lightToolbar()
                .navigationDestination(for: AppModel.Screen.self) { screen in
                    switch screen {
                    case .settings:
                        SettingsView()
                            .statusBarFade(height: $statusBar)
                            .background { GradientBackground() }
                            .lightToolbar()
                    }
                }
        }
        .onGeometryChange(for: CGFloat.self) { $0.safeAreaInsets.top } action: { statusBar = $0 }
        // The packs may have changed in settings, or on another device.
        .onChange(of: model.data.suggestions(for: model.lists)) { _, suggestions in
            deck = SuggestionDeck(suggestions)
        }
        #if os(iOS)
        .onChange(of: model.blocked?.at) { letThrough = nil }
        // Once the app is let through, or the user is on it, this suggestion
        // has done its job. It changes out of sight, for next time.
        .onChange(of: scenePhase) { _, phase in
            guard phase == .background, leaving || letThrough != nil else { return }
            leaving = false
            letThrough = nil
            model.closeBlocked()
            deck.deal()
        }
        #endif
    }

    @ViewBuilder private var content: some View {
        #if os(iOS)
        ZStack(alignment: .bottom) {
            if let blocked = model.blocked, let letThrough {
                UnblockedCountdown(blocked: blocked.blocked, range: letThrough)
            } else {
                suggestion
                if let blocked = model.blocked {
                    AllowLink(blocked: blocked.blocked) { range in
                        withAnimation { letThrough = range }
                    }
                    .id(blocked.at)
                }
            }
        }
        #else
        suggestion
        #endif
    }

    private var suggestion: some View {
        LowerColumn {
            // Each suggestion is a text of its own, which fades where it stands.
            // As one text whose words change, a longer suggestion is cropped to
            // the height of the shorter one after it.
            ZStack(alignment: .bottomLeading) {
                Text(deck.current)
                    .font(Brand.display(44))
                    .accessibilityAddTraits(.isHeader)
                    .id(deck.current)
                    .transition(.opacity)
            }
            .animation(.easeOut(duration: 0.12), value: deck.current)
            // At the gradient's pace, the change of ink fades the text out and
            // back in.
            .animation(nil, value: palette)
            VStack(spacing: 12) {
                Button(action: leave) {
                    HStack(spacing: 8) {
                        Text("I’m on it")
                        Image(systemName: "checkmark")
                    }
                }
                .buttonStyle(CutOutButtonStyle())
                Button {
                    deck.deal()
                    withAnimation(.easeOut(duration: 0.4)) { palette = palette.next() }
                } label: {
                    HStack(spacing: 8) {
                        Text("Suggest something else")
                        Image(systemName: "shuffle")
                    }
                }
                .buttonStyle(OutlineButtonStyle())
            }
        }
    }

    /// Goes to the Home Screen, or hides the app on the Mac. iOS has no public
    /// call for it, so this asks for the one it suspends an app with. If that
    /// ever goes, the button only takes the "Allow" link away.
    private func leave() {
        #if os(iOS)
        let suspend = NSSelectorFromString("suspend")
        guard UIApplication.shared.responds(to: suspend) else { return model.closeBlocked() }
        leaving = true
        UIApplication.shared.perform(suspend)
        #else
        NSApplication.shared.hide(nil)
        #endif
    }
}

/// On the settings button while something in settings needs fixing.
private struct BrokenDot: View {
    @Environment(\.palette) private var palette

    var body: some View {
        Circle()
            .fill(palette.ink)
            .frame(width: 12, height: 12)
            // The corner of the round button, outside its icon.
            .offset(x: 12, y: -12)
    }
}

private extension View {
    /// The gradient is light whatever the device's appearance, so the glass
    /// buttons and the status bar over it are too. On the Mac the whole window
    /// is light, and setting it here would paint the title bar white.
    func lightToolbar() -> some View {
        #if os(iOS)
        toolbarColorScheme(.light, for: .navigationBar)
        #else
        self
        #endif
    }
}
