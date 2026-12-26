#if os(iOS)
import FamilyControls
import SwiftUI

/// The way into a blocked app, or its whole group, for a few minutes, over
/// the buttons on home. It shows after five seconds, in space it had all along.
struct AllowLink: View {
    let blocked: ScreenTime.Blocked
    let onAllowed: (ScreenTime.LetThrough) -> Void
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
            try? await Task.sleep(for: .seconds(Stage.current == nil ? 5 : 0))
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
        guard let letThrough = ScreenTime.letThrough(blocked) else { return }
        Trends.record(.allow, .app, name: ScreenTime.app(of: blocked))
        Countdown.start(from: letThrough.start, until: letThrough.end, primaryRGB: palette.colours.primaryRGB, inkRGB: palette.colours.inkRGB)
        onAllowed(letThrough)
    }
}

/// The name of a blocked app or group, drawn by Screen Time from its token, for
/// when the block screen couldn't save it. It can't be measured, so it goes at
/// the end of a line.
struct BlockedName: View {
    let blocked: ScreenTime.Blocked
    /// Draws the name at the size of the eyebrow's text.
    @ScaledMetric(relativeTo: .body) private var line: CGFloat = 24

    var body: some View {
        Group {
            switch blocked {
            case .app(let token): Label(token)
            case .category(let token): Label(token)
            }
        }
        .labelStyle(.titleOnly)
        .modifier(ScreenTimeName(height: line, weight: 0.5))
    }
}
#endif
