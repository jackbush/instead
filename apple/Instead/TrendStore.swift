import SwiftUI

/// Trends as the app shows it: whether it's on, and every event in the log.
@Observable
final class TrendStore {
    private(set) var tracking = Stage.current?.tracking ?? Trends.tracking
    private(set) var events: [TrendEvent] = Stage.current?.events ?? []

    /// Nil while it's off.
    var stats: TrendStats? { tracking.map { TrendStats(events: events, since: $0.since) } }

    private let log = TrendLog()
    private var last: Task<Void, Never>?

    func turnOn() { change(to: Tracking()) }

    /// Deletes everything and turns Trends off.
    func stop() { change(to: nil) }

    /// Deletes everything and starts again from now.
    func reset() { change(to: Tracking()) }

    private func change(to tracking: Tracking?) {
        Trends.save(tracking)
        self.tracking = tracking
        events = []
        refresh()
    }

    /// Picks up what's new on this device, then what's new in iCloud. Refreshes
    /// run one after another, since each moves the log on.
    func refresh() {
        last = Task { [last] in
            await last?.value
            Trends.sync()
            await show()
            // Offline or signed out of iCloud, it waits for the next refresh.
            try? await log.sync()
            await show()
        }
    }

    private func show() async {
        try? await log.update(device: Self.device)
        let events = await log.events
        // It may have been reset or stopped while the log was busy.
        tracking = Trends.tracking
        self.events = tracking.map { t in events.filter { $0.at >= t.since } } ?? []
    }

    private static var device: String {
        #if os(macOS)
        "Mac"
        #else
        UIDevice.current.model
        #endif
    }
}
