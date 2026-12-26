import SwiftUI

/// The redirect page as the app's home, and its first screen once Safari or an
/// app is set up: a suggestion, "I'll do this", "Shuffle", and the
/// way to settings. The block screen's "Open Instead" leads here too, with a
/// link that lets the app through. While it's let through, home counts down the
/// time left instead of suggesting anything.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Binding var palette: Palette
    @State private var deck: SuggestionDeck
    #if os(iOS)
    @Environment(\.scenePhase) private var scenePhase
    @State private var leaving = false
    #else
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    #endif

    init(lists: Lists, palette: Binding<Palette>) {
        _palette = palette
        _deck = State(initialValue: SuggestionDeck(AppData.bundled.suggestions(for: lists), showing: Stage.current?.suggestion))
    }

    #if os(iOS)
    /// The toolbar adds its own.
    private static let pillPadding: CGFloat = 4
    #else
    private static let pillPadding: CGFloat = 14
    #endif

    var body: some View {
        @Bindable var model = model
        return screens
            .sheet(isPresented: $model.turningOnTrends) { TurnOnTrendsView() }
            // Stopped, here or on another device.
            .onChange(of: model.trends.tracking == nil) { _, off in
                if off { model.path.removeAll { $0 == .trends } }
            }
            // The packs may have changed in settings, or on another device.
            .onChange(of: model.data.suggestions(for: model.lists)) { _, suggestions in
                deck = SuggestionDeck(suggestions)
            }
            #if os(iOS)
            // Leaving answers a block screen, whether or not anything was
            // tapped. Once the user is on it, the suggestion has done its job
            // too, and it changes out of sight for next time.
            .onChange(of: scenePhase) { _, phase in
                if phase == .active { refreshDeck() }
                guard phase == .background else { return }
                if model.blocked != nil { model.closeBlocked() }
                guard leaving else { return reopenAtNight() }
                leaving = false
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
        guard Stage.current == nil else { return }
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
                    if !trendsOnLeft { Spacer() }
                    trendsButton.buttonStyle(RoundButtonStyle())
                    if trendsOnLeft { Spacer() }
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
            .padding(.horizontal, Self.pillPadding)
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
                    if trendsOnLeft {
                        ToolbarItem(placement: .topBarLeading) { trendsButton }
                    } else {
                        ToolbarItem(placement: .primaryAction) { trendsButton }
                        // Without a gap the two buttons share one piece of glass.
                        ToolbarSpacer(.fixed, placement: .primaryAction)
                    }
                    ToolbarItem(placement: .primaryAction) { settingsButton }
                        // The toolbar's own glass clips what's on it to its shape
                        // as it animates, and the dot sticks out.
                        .sharedBackgroundVisibility(.hidden)
                }
                .navigationDestination(for: AppModel.Screen.self) { screen in
                    page(screen)
                        .navigationBarBackButtonHidden()
                        .background { SwipeBack() }
                        .toolbar {
                            ToolbarItem(placement: .topBarLeading) { backButton }
                        }
                }
        }
    }

    private var backButton: some View {
        Button { model.path = [] } label: { Icon(.caretLeft, fixed: 26) }
            .accessibilityLabel("Back")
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

    /// What the settings button says while nothing is set up, or something that
    /// was has stopped working.
    private var toFix: LocalizedStringKey? {
        guard model.broken else { return nil }
        return model.setUp ? "Missing permissions" : "Finish setting up"
    }

    /// Whichever button has words, the two are in opposite corners.
    private var trendsOnLeft: Bool { toFix != nil || betterThings != nil }

    /// What the patterns button says, once there has been a diversion.
    /// There's no room for it beside the settings button's own words.
    private var betterThings: String? { model.trends.stats?.diversions.betterThings }

    /// What Voice Control can call the patterns button. It goes by the label,
    /// so it also needs the words shown.
    private var trendsNames: [String] {
        guard toFix == nil, let betterThings else { return ["Patterns"] }
        return [betterThings, "Better things done", "Patterns"]
    }

    private var trendsButton: some View {
        Button { model.open(.trends) } label: {
            HStack(spacing: 8) {
                Icon(.chartLine, fixed: 22)
                if toFix == nil, let betterThings { barText(Text(betterThings)) }
            }
            .padding(.horizontal, toFix == nil && betterThings != nil ? Self.pillPadding : 0)
        }
        .accessibilityLabel("Patterns")
        .accessibilityValue(betterThings ?? "")
        .accessibilityInputLabels(trendsNames)
    }

    private var settingsButton: some View {
        Button { model.open(.settings) } label: {
            HStack(spacing: 8) {
                if let toFix { barText(Text(toFix)) }
                Icon(.gearSix, fixed: 22)
            }
            .padding(.horizontal, toFix == nil ? 0 : 14)
        }
        .buttonStyle(RoundButtonStyle())
        .overlay(alignment: .topTrailing) { if toFix != nil { BrokenDot() } }
        .accessibilityLabel("Settings")
        .accessibilityValue(toFix.map { Text($0) } ?? Text(verbatim: ""))
        .accessibilityInputLabels([toFix, "Settings"].compactMap { $0 })
    }

    private func barText(_ text: Text) -> some View {
        text
            .font(Brand.text(16, .semibold, relativeTo: .headline))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            // Any bigger and it runs into the button in the other corner.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    private var content: some View {
        LowerColumn(shown: deck.current) {
            VStack(alignment: .leading, spacing: 12) {
                InsteadOf { eyebrow }
                #if os(iOS)
                if let countdown { timer(countdown) } else { suggestion }
                #else
                suggestion
                #endif
            }
            Spacer(minLength: 40)
            #if os(iOS)
            if countdown != nil { finishedButton } else { buttons }
            #else
            buttons
            #endif
        }
    }

    private var suggestion: some View {
        SuggestionText(shown: deck.current, all: deck.suggestions.all)
            // At the gradient's pace, the change of ink fades the text out and
            // back in.
            .animation(nil, value: palette)
    }

    private var buttons: some View {
        VStack(spacing: 12) {
            #if os(iOS)
            if let blocked = model.blocked {
                AllowLink(blocked: blocked.blocked) { letThrough in
                    withAnimation { model.allowed(letThrough) }
                    // For when the time is up.
                    deck.open()
                }
                .id(blocked.at)
            }
            #endif
            Button(action: leave) {
                HStack(spacing: 8) {
                    Text("I’ll do this")
                    Icon(.check)
                }
            }
            .buttonStyle(ActionButtonStyle(.primary))
            // Voice Control can mishear "I'll", so it takes easier names too.
            .accessibilityInputLabels(["I’ll do this", "I'll do this", "I will do this", "Do this"])
            Button {
                deck.deal()
                withAnimation(.easeOut(duration: 0.4)) { palette = palette.next() }
            } label: {
                HStack(spacing: 8) {
                    Text("Shuffle")
                    Icon(.shuffle)
                }
            }
            .buttonStyle(ActionButtonStyle(.secondary))
        }
    }

    #if os(iOS)
    /// What home counts down. Another app's block screen comes first, so it can
    /// be let through instead.
    private var countdown: ScreenTime.LetThrough? { model.blocked == nil ? model.letThrough : nil }

    private func timer(_ letThrough: ScreenTime.LetThrough) -> some View {
        Text(timerInterval: letThrough.start...letThrough.end, countsDown: true)
            .displayText(88)
            .monospacedDigit()
            .task(id: letThrough.activity) {
                try? await Task.sleep(for: .seconds(letThrough.end.timeIntervalSinceNow))
                if !Task.isCancelled { withAnimation { model.checkLetThrough() } }
            }
    }

    private var finishedButton: some View {
        Button { withAnimation { model.endCountdown() } } label: {
            HStack(spacing: 8) {
                Text("I’m finished")
                Icon(.check)
            }
        }
        .buttonStyle(ActionButtonStyle(.secondary))
        .accessibilityInputLabels(["I’m finished", "I'm finished", "I am finished", "Finished"])
    }

    @ViewBuilder private var eyebrow: some View {
        if countdown != nil {
            Text("Instead is off")
        } else if let blocked = model.blocked?.blocked {
            // The app's own name, even when it's blocked through its group.
            if let name = ScreenTime.app(of: blocked) ?? ScreenTime.name(of: blocked) {
                Text("Instead of \(name)")
            } else {
                HStack(spacing: 5) {
                    Text("Instead of").fixedSize()
                    BlockedName(blocked: blocked)
                }
            }
        } else {
            Text("Instead")
        }
    }
    #else
    private var eyebrow: some View { Text("Instead") }
    #endif

    /// Goes to the Home Screen, or hides the app on the Mac. iOS has no public
    /// call for it, so this asks for the one it suspends an app with. If that
    /// ever goes, the button only takes the "Allow" link away.
    private func leave() {
        #if os(iOS)
        // Something else may still be let through, if another app's block
        // screen led here. Being on it is the end of that too.
        model.endCountdown()
        let suspend = NSSelectorFromString("suspend")
        guard UIApplication.shared.responds(to: suspend) else { return model.closeBlocked() }
        leaving = true
        UIApplication.shared.perform(suspend)
        #else
        NSApplication.shared.hide(nil)
        #endif
    }
}

#if os(iOS)
/// Hiding iOS's back button, to draw one in ink, also turns off the swipes that
/// go back. This lets them through on the screen it's on, and gives them back to
/// iOS when the screen goes: on home, with nothing to go back to, they'd lock the
/// stack up.
private struct SwipeBack: UIViewControllerRepresentable {
    func makeUIViewController(context: Context) -> Controller { Controller() }
    func updateUIViewController(_ controller: Controller, context: Context) {}

    final class Controller: UIViewController, UIGestureRecognizerDelegate {
        private var taken: [(swipe: UIGestureRecognizer, from: UIGestureRecognizerDelegate?)] = []

        override func viewDidAppear(_ animated: Bool) {
            super.viewDidAppear(animated)
            guard taken.isEmpty, let stack = navigationController else { return }
            taken = [stack.interactivePopGestureRecognizer, stack.interactiveContentPopGestureRecognizer]
                .compactMap { $0 }
                .map { ($0, $0.delegate) }
            for (swipe, _) in taken { swipe.delegate = self }
        }

        override func viewDidDisappear(_ animated: Bool) {
            super.viewDidDisappear(animated)
            for (swipe, owner) in taken { swipe.delegate = owner }
            taken = []
        }
    }
}
#endif

/// The line over the suggestion or the countdown: the hand, outlined in ink, and
/// what it says.
private struct InsteadOf<Words: View>: View {
    @Environment(\.palette) private var palette
    @ViewBuilder let words: Words

    var body: some View {
        HStack(spacing: 6) {
            // The icon file has a wide margin round the hand.
            HandIcon(size: 32, ink: palette.dark ? nil : palette.ink)
                // Turns the white outline to ink and leaves the black alone.
                .colorMultiply(palette.dark ? palette.ink : .white)
                // Shuffling would fade it out and back in, like the suggestion.
                .animation(nil, value: palette)
                .padding(-5)
            words.font(Brand.text(19, .semibold))
        }
        .accessibilityElement(children: .combine)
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
