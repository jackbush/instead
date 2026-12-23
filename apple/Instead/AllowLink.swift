#if os(iOS)
import SwiftUI

/// The way into a blocked app, or its whole group, for 15 minutes, at the
/// bottom of home. It shows after five seconds, in space it had all along.
struct AllowLink: View {
    let blocked: ScreenTime.Blocked
    /// Called with how long it's let through for.
    let onAllowed: (ClosedRange<Date>) -> Void
    @Environment(\.palette) private var palette
    @State private var offered = false

    var body: some View {
        Button(action: allow) {
            IconLabel("Allow for \(ScreenTime.letThroughMinutes) minutes", .arrowRight)
                .modifier(ActionLabel())
                .foregroundStyle(palette.ink)
        }
        // The eyebrow over the suggestion names it for anyone who can see it.
        .accessibilityLabel(names[0])
        .accessibilityInputLabels(names)
        .disabled(!offered)
        .opacity(offered ? 1 : 0)
        .task {
            try? await Task.sleep(for: .seconds(5))
            withAnimation(.easeOut(duration: 0.4)) { offered = true }
        }
    }

    /// What's let through, which is the group for an app that's blocked by one,
    /// then the words shown, since Voice Control goes by the label.
    private var names: [String] {
        let shown = "Allow for \(ScreenTime.letThroughMinutes) minutes"
        return [ScreenTime.name(of: blocked).map { "Allow \($0) for \(ScreenTime.letThroughMinutes) minutes" }, shown].compactMap { $0 }
    }

    private func allow() {
        let start = Date.now
        let end = start.addingTimeInterval(TimeInterval(ScreenTime.letThroughMinutes * 60))
        guard ScreenTime.letThrough(blocked) else { return }
        Trends.record(.allow, .app, name: ScreenTime.app(of: blocked))
        Countdown.start(until: end, primaryRGB: palette.colours.primaryRGB, inkRGB: palette.colours.inkRGB)
        onAllowed(start...end)
    }
}

/// Home once an app or group is let through: how long it has left.
struct UnblockedCountdown: View {
    let blocked: ScreenTime.Blocked
    let range: ClosedRange<Date>

    var body: some View {
        LowerColumn(shown: "") {
            VStack(alignment: .leading, spacing: 12) {
                Text(ScreenTime.name(of: blocked).map { "\($0) unblocked for the next" } ?? "Unblocked for the next")
                    .font(Brand.text(19))
                Text(timerInterval: range, countsDown: true)
                    .displayText(88)
                    .monospacedDigit()
            }
        }
    }
}
#endif
