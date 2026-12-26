import Foundation

/// Interruptions that didn't turn into a visit since Trends was turned on,
/// and the share of the last seven days' that didn't, which is nil when
/// there were none.
nonisolated struct Diversions {
    let total: Int
    let lastWeek: Double?
    /// Whether there have been any interruptions at all.
    let started: Bool

    /// `events` go oldest first.
    init(_ events: [TrendEvent], now: Date = .now) {
        struct Place: Hashable { var source: TrendEvent.Source, name: String?, device: String? }
        var interruptions: [(at: Date, visited: Bool)] = []
        // A visit belongs to the last interruption at the same place. Going
        // back to Instead's page and through again is the same visit.
        var latest: [Place: Int] = [:]
        for event in events {
            let place = Place(source: event.source, name: event.name, device: event.device)
            switch event.kind {
            case .interruption:
                latest[place] = interruptions.count
                interruptions.append((event.at, false))
            case .allow:
                if let i = latest[place] { interruptions[i].visited = true }
            }
        }
        let weekAgo = now.addingTimeInterval(-7 * 24 * 60 * 60)
        let recent = interruptions.filter { $0.at > weekAgo }
        total = interruptions.count { !$0.visited }
        lastWeek = recent.isEmpty ? nil : Double(recent.count { !$0.visited }) / Double(recent.count)
        started = !interruptions.isEmpty
    }

    /// What the patterns button says, in the app and in Safari, once there has
    /// been one.
    var betterThings: String? {
        total > 0 ? "\(total.formatted()) better \(total == 1 ? "thing" : "things") done" : nil
    }
}
