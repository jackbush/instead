#if os(iOS)
import SwiftUI

/// The way into a blocked app, or its whole group, for 15 minutes, at the
/// bottom of home. It shows after five seconds.
struct AllowLink: View {
    let blocked: ScreenTime.Blocked
    /// Called with how long it's let through for.
    let onAllowed: (ClosedRange<Date>) -> Void
    @Environment(\.palette) private var palette
    @State private var offered = false

    var body: some View {
        Button(action: allow) {
            HStack(spacing: 8) {
                Text("Allow \(ScreenTime.name(of: blocked) ?? "it") for \(ScreenTime.letThroughMinutes) minutes")
                Icon(.arrowRight)
            }
            .font(Brand.text(17, .semibold, relativeTo: .headline))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .foregroundStyle(palette.ink)
            .padding(.horizontal, Brand.columnSide)
            .padding(.vertical, 13)
        }
        .disabled(!offered)
        .opacity(offered ? 1 : 0)
        .padding(.bottom, Brand.columnSide)
        .task {
            try? await Task.sleep(for: .seconds(5))
            withAnimation(.easeOut(duration: 0.4)) { offered = true }
        }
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
        LowerColumn {
            VStack(alignment: .leading, spacing: 12) {
                Text(ScreenTime.name(of: blocked).map { "\($0) unblocked for the next" } ?? "Unblocked for the next")
                    .font(Brand.text(19))
                Text(timerInterval: range, countsDown: true)
                    .font(Brand.display(88))
                    .monospacedDigit()
            }
        }
    }
}
#endif
