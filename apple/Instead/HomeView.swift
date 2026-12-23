import SwiftUI

/// The redirect page as the app's home, and its first screen once Safari or an
/// app is set up: a suggestion, "I'm on it", "Suggest something else", and the
/// way to settings. The block screen's "Open Instead" leads here too, with a
/// link that lets the app through.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Binding var palette: Palette
    @State private var deck: SuggestionDeck
    @State private var turningOnTrends = false
    #if os(iOS)
    @Environment(\.scenePhase) private var scenePhase
    @State private var letThrough: ClosedRange<Date>?
    @State private var leaving = false
    #else
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// Light or dark as it's shown, which the binding isn't.
    @Environment(\.palette) private var shown
    #endif

    init(lists: Lists, palette: Binding<Palette>) {
        _palette = palette
        _deck = State(initialValue: SuggestionDeck(AppData.bundled.suggestions(for: lists)))
    }

    var body: some View {
        screens
            .sheet(isPresented: $turningOnTrends) { TurnOnTrendsView() }
            // Stopped, here or on another device.
            .onChange(of: model.trends.tracking == nil) { _, off in
                if off { model.path.removeAll { $0 == .trends } }
            }
            // The packs may have changed in settings, or on another device.
            .onChange(of: model.data.suggestions(for: model.lists)) { _, suggestions in
                deck = SuggestionDeck(suggestions)
            }
            #if os(iOS)
            .onChange(of: model.blocked?.at) { letThrough = nil }
            // Once the app is let through, or the user is on it, this suggestion
            // has done its job. It changes out of sight, for next time.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refreshDeck() }
                guard phase == .background else { return }
                guard leaving || letThrough != nil else { return reopenAtNight() }
                leaving = false
                letThrough = nil
                model.closeBlocked()
                deck.open()
            }
            #else
            // The scene stays active while another app is in front.
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                refreshDeck()
                reopenAtNight()
            }
            #endif
    }

    /// Night may have begun or ended while the app was away.
    private func refreshDeck() {
        let suggestions = model.data.suggestions(for: model.lists)
        if suggestions != deck.suggestions { deck = SuggestionDeck(suggestions) }
    }

    /// At night the app always opens on one of the openers, so if it was left
    /// on another suggestion, that changes.
    private func reopenAtNight() {
        let openers = deck.suggestions.openers
        if !openers.isEmpty, !openers.contains(deck.current) { deck.open() }
    }

    #if os(macOS)
    /// NavigationStack swaps its screens without animating on the Mac, so this
    /// slides them over home from the right edge.
    private var screens: some View {
        ZStack {
            content
                .background { GradientBackground() }
                .pageBar {
                    Spacer()
                    trendsButton.buttonStyle(RoundButtonStyle())
                    settingsButton
                }
                .disabled(!model.path.isEmpty)
                .accessibilityHidden(!model.path.isEmpty)
            ForEach(model.path, id: \.self) { screen in
                page(screen)
                    .pageBar {
                        homeButton
                        Spacer()
                    }
                    .transition(reduceMotion ? .opacity : .move(edge: .trailing))
                    // Without it, a screen drops behind home as it leaves.
                    .zIndex(1)
            }
        }
        .animation(.smooth(duration: 0.35), value: model.path)
    }

    private var homeButton: some View {
        Button { model.path = [] } label: {
            HStack(spacing: 8) {
                Icon(.house, fixed: 20)
                Text("Home").font(Brand.text(16, .semibold, relativeTo: .headline))
            }
            .foregroundStyle(shown.ink)
            .padding(.horizontal, 14)
        }
        .buttonStyle(RoundButtonStyle())
        .keyboardShortcut("[", modifiers: .command)
    }
    #else
    private var screens: some View {
        @Bindable var model = model
        return NavigationStack(path: $model.path) {
            content
                .background { GradientBackground() }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) { trendsButton }
                    // Without a gap the two buttons share one piece of glass.
                    ToolbarSpacer(.fixed, placement: .primaryAction)
                    ToolbarItem(placement: .primaryAction) { settingsButton }
                        // The toolbar's own glass clips what's on it to its shape
                        // as it animates, and the dot sticks out.
                        .sharedBackgroundVisibility(.hidden)
                }
                .navigationDestination(for: AppModel.Screen.self) { page($0) }
        }
    }
    #endif

    private func page(_ screen: AppModel.Screen) -> some View {
        Group {
            switch screen {
            case .settings: SettingsView()
            case .trends: TrendsView()
            }
        }
        .background { GradientBackground() }
    }

    private var trendsButton: some View {
        Button {
            if model.trends.tracking == nil { turningOnTrends = true } else { model.path = [.trends] }
        } label: {
            Icon(.chartLine, fixed: 22)
        }
        .accessibilityLabel("Trends")
    }

    private var settingsButton: some View {
        Button { model.path = [.settings] } label: { Icon(.gearSix, fixed: 22) }
            .buttonStyle(RoundButtonStyle())
            .overlay(alignment: .topTrailing) { if model.broken { BrokenDot() } }
            .accessibilityLabel("Settings")
            .accessibilityValue(model.broken ? "Something isn’t working" : "")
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
                        Icon(.check)
                    }
                }
                .buttonStyle(CutOutButtonStyle())
                Button {
                    deck.deal()
                    withAnimation(.easeOut(duration: 0.4)) { palette = palette.next() }
                } label: {
                    HStack(spacing: 8) {
                        Text("Suggest something else")
                        Icon(.shuffle)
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
    }
}
