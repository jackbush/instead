#if os(iOS)
import SwiftUI

/// Where the block screen's "Open Instead" leads: the redirect page for an
/// app. A suggestion over the gradient, "I'm on it", "Suggest something else",
/// and after five seconds a way into the app, or its whole group, for 15
/// minutes.
struct SuggestionView: View {
    let blocked: ScreenTime.Blocked
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var palette = Palette.random(from: .bundled)
    @State private var deck = SuggestionDeck(AppData.bundled.suggestions(for: Shared.lists ?? AppData.bundled.defaultLists))
    @State private var offered = false
    @State private var letThrough: ClosedRange<Date>?
    @State private var leaving = false

    var body: some View {
        ZStack(alignment: .bottom) {
            GradientBackground()
            if let letThrough {
                LowerColumn { countdown(letThrough) }
            } else {
                Suggestion(deck: $deck, palette: $palette) {
                    Button(action: leave) {
                        HStack(spacing: 8) {
                            Text("I’m on it")
                            Image(systemName: "checkmark")
                        }
                    }
                    .buttonStyle(CutOutButtonStyle())
                }
                allowLink
                    .opacity(offered ? 1 : 0)
                    .padding(.bottom, Brand.columnSide)
            }
        }
        .environment(\.palette, palette)
        .task {
            try? await Task.sleep(for: .seconds(5))
            withAnimation(.easeOut(duration: 0.4)) { offered = true }
        }
        // Once the app is let through, or the user is on it, this screen has
        // done its job. It closes out of sight, so what's behind doesn't show.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background, leaving || letThrough != nil { model.closeBlocked() }
        }
    }

    /// Goes to the Home Screen. iOS has no public call for it, so this asks for
    /// the one it suspends an app with. If that ever goes, it leads to
    /// Instead's home.
    private func leave() {
        let suspend = NSSelectorFromString("suspend")
        guard UIApplication.shared.responds(to: suspend) else { return model.closeBlocked() }
        leaving = true
        UIApplication.shared.perform(suspend)
    }

    private var allowLink: some View {
        Button(action: letThroughBlocked) {
            HStack(spacing: 8) {
                Text("Allow \(name ?? "it") for \(ScreenTime.letThroughMinutes) minutes")
                Image(systemName: "arrow.right")
            }
            .font(Brand.text(17, .semibold, relativeTo: .headline))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(palette.ink)
            .padding(.horizontal, Brand.columnSide)
            .padding(.vertical, 13)
        }
        .disabled(!offered)
    }

    /// The app's or group's name, from its block screen: Screen Time's own
    /// label for a token can't be measured, so it can't sit in a line of text.
    private var name: String? {
        ScreenTime.lastShown.flatMap { $0.blocked == blocked ? $0.name : nil }
    }

    private func letThroughBlocked() {
        let start = Date.now
        let end = start.addingTimeInterval(TimeInterval(ScreenTime.letThroughMinutes * 60))
        guard ScreenTime.letThrough(blocked) else { return }
        Countdown.start(until: end, primaryRGB: palette.hue.primaryRGB, inkRGB: palette.hue.inkRGB)
        withAnimation { letThrough = start...end }
    }

    private func countdown(_ range: ClosedRange<Date>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(name.map { "\($0) unblocked for the next" } ?? "Unblocked for the next")
                .font(Brand.text(19))
            Text(timerInterval: range, countsDown: true)
                .font(Brand.display(88))
                .monospacedDigit()
        }
    }
}
#endif
