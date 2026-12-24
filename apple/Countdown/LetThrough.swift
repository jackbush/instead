#if os(iOS)
import ActivityKit
import Foundation

/// The countdown in the Dynamic Island and on the Lock Screen while a blocked
/// app is let through. Started by the app, which has to be on screen to start
/// one, and drawn by the Countdown extension.
nonisolated struct LetThroughAttributes: ActivityAttributes {
    /// Nothing changes while it runs: the clock counts down by itself.
    struct ContentState: Codable, Hashable {}

    var start: Date
    var end: Date
    /// The colours of the screen it was started from.
    var primaryRGB: [Double]
    var inkRGB: [Double]
}

nonisolated enum Countdown {
    /// Opens the app on the countdown.
    static let link = URL(string: "instead://countdown")!

    static func start(from start: Date, until end: Date, primaryRGB: [Double], inkRGB: [Double]) {
        endAll()
        let attributes = LetThroughAttributes(start: start, end: end, primaryRGB: primaryRGB, inkRGB: inkRGB)
        _ = try? Activity.request(attributes: attributes, content: .init(state: .init(), staleDate: end))
    }

    /// Ends the countdowns that have run out. The Activity Monitor calls this
    /// when an app is shielded again, and the app each time it opens in case
    /// that didn't reach them.
    static func endFinished() {
        for activity in Activity<LetThroughAttributes>.activities where activity.attributes.end <= .now {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }

    static func endAll() {
        for activity in Activity<LetThroughAttributes>.activities {
            Task { await activity.end(nil, dismissalPolicy: .immediate) }
        }
    }
}
#endif
