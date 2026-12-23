import Foundation

/// The numbers behind Trends. For the charts, times are the clock on the wall where
/// each event happened, written as if it were UTC, so every calendar here is
/// in UTC too.
nonisolated struct TrendStats {
    /// A bar or a point. Nil where there's no data, which isn't the same as none.
    struct Slot: Identifiable {
        let start: Date
        var interruptions: Double?
        var allows: Double?
        var id: Date { start }
    }

    enum Average { case daily, weekly }
    enum Range { case week, month, all }

    /// Oldest first.
    let events: [TrendEvent]
    let since: Date
    let now: Date
    /// `now` before it's moved to the clock on the wall, to compare with events.
    private let realNow: Date
    private let calendar: Calendar

    /// `since` and `now` are real times, read on this device's clock.
    init(events: [TrendEvent], since: Date, now: Date = .now, firstWeekday: Int = Calendar.current.firstWeekday, zone: TimeZone = .current) {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        calendar.firstWeekday = firstWeekday
        self.calendar = calendar
        self.events = events
        self.since = since.addingTimeInterval(TimeInterval(zone.secondsFromGMT(for: since)))
        realNow = now
        self.now = now.addingTimeInterval(TimeInterval(zone.secondsFromGMT(for: now)))
    }

    /// Interruptions that didn't turn into a visit, and the share of all of them
    /// that is: over the last seven days, and since Trends was turned on. A
    /// share is nil when there was nothing to divert.
    struct Diversions {
        var total: Int
        var lastWeek: Double?
        var average: Double?
    }

    var diversions: Diversions {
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
        func share(of some: [(at: Date, visited: Bool)]) -> Double? {
            some.isEmpty ? nil : Double(some.count { !$0.visited }) / Double(some.count)
        }
        let weekAgo = realNow.addingTimeInterval(-7 * 24 * 60 * 60)
        return Diversions(
            total: interruptions.count { !$0.visited },
            lastWeek: share(of: interruptions.filter { $0.at > weekAgo }),
            average: share(of: interruptions)
        )
    }

    /// The average for each hour of the day, or each day of the week, over the
    /// times that hour or day has come round since Trends was turned on.
    func averages(_ average: Average) -> [Slot] {
        let unit: Calendar.Component = average == .daily ? .hour : .weekday
        let counts = counted(by: average == .daily ? .hour : .day)
        var totals: [Int: (times: Double, interruptions: Double, allows: Double)] = [:]
        for start in starts(of: average == .daily ? .hour : .day, from: since, before: now) {
            let count = counts[start] ?? (0, 0)
            let total = totals[calendar.component(unit, from: start)] ?? (0, 0, 0)
            totals[calendar.component(unit, from: start)] = (total.times + 1, total.interruptions + count.interruptions, total.allows + count.allows)
        }
        // Any day, or any week, gives the axis its hours or weekdays.
        let first = calendar.dateInterval(of: average == .daily ? .day : .weekOfYear, for: now)!.start
        return (0..<(average == .daily ? 24 : 7)).map { i in
            let start = calendar.date(byAdding: average == .daily ? .hour : .day, value: i, to: first)!
            let total = totals[calendar.component(unit, from: start)]
            return Slot(start: start, interruptions: total.map { $0.interruptions / $0.times }, allows: total.map { $0.allows / $0.times })
        }
    }

    /// The slots a range is drawn in. All goes by the day until there are
    /// enough weeks to draw, and by the month once there are too many.
    func unit(of range: Range) -> Calendar.Component {
        switch range {
        case .week, .month: .day
        case .all:
            if calendar.date(byAdding: .year, value: 1, to: since)! < now { .month }
            else if calendar.date(byAdding: .weekOfYear, value: 3, to: since)! < now { .weekOfYear }
            else { .day }
        }
    }

    /// The totals for each day of this week or this month, with the days still
    /// to come left empty. Over all time it's each day at first, then a day's
    /// average for each week or month, so the one that isn't over yet doesn't
    /// look low.
    func history(_ range: Range) -> [Slot] {
        let unit = unit(of: range)
        let span = switch range {
        case .week: calendar.dateInterval(of: .weekOfYear, for: now)!
        case .month: calendar.dateInterval(of: .month, for: now)!
        // At least three slots, so the first day isn't one bar as wide as the
        // chart. Another device whose clock is ahead can have started it in the
        // future.
        case .all: DateInterval(start: min(since, calendar.date(byAdding: unit, value: -2, to: now)!), end: max(since, now))
        }
        let averaged = unit != .day
        let counts = counted(by: unit)
        let firstWithData = calendar.dateInterval(of: unit, for: since)!.start
        return starts(of: unit, from: span.start, before: span.end).map { start in
            guard start >= firstWithData, start <= now else { return Slot(start: start) }
            let count = counts[start] ?? (0, 0)
            let days = averaged ? days(from: max(start, since), to: min(calendar.date(byAdding: unit, value: 1, to: start)!.addingTimeInterval(-1), now)) : 1
            return Slot(start: start, interruptions: count.interruptions / days, allows: count.allows / days)
        }
    }

    private func counted(by unit: Calendar.Component) -> [Date: (interruptions: Double, allows: Double)] {
        events.reduce(into: [:]) { counts, event in
            let wall = event.at.addingTimeInterval(TimeInterval(event.utcOffset))
            let start = calendar.dateInterval(of: unit, for: wall)!.start
            var count = counts[start] ?? (0, 0)
            switch event.kind {
            case .interruption: count.interruptions += 1
            case .allow: count.allows += 1
            }
            counts[start] = count
        }
    }

    private func starts(of unit: Calendar.Component, from first: Date, before end: Date) -> [Date] {
        var starts: [Date] = []
        var start = calendar.dateInterval(of: unit, for: first)!.start
        while start < end {
            starts.append(start)
            start = calendar.date(byAdding: unit, value: 1, to: start)!
        }
        return starts
    }

    /// How many dates it touches, counting the first and last. At least one.
    private func days(from: Date, to: Date) -> Double {
        Double(max(1, calendar.dateComponents([.day], from: calendar.startOfDay(for: from), to: calendar.startOfDay(for: to)).day! + 1))
    }
}

/// The log as a CSV file, one event per line.
nonisolated enum TrendCSV {
    static func data(_ events: [TrendEvent]) -> Data {
        let rows = events.map { event in
            let time = event.at.formatted(.iso8601.year().month().day().time(includingFractionalSeconds: false).timeZone(separator: .colon).withZone(event.utcOffset))
            return [time, event.kind.rawValue, event.source.rawValue, event.name ?? "", event.device ?? ""].map(quoted).joined(separator: ",")
        }
        return Data((["time,event,type,name,device"] + rows).joined(separator: "\r\n").appending("\r\n").utf8)
    }

    private static func quoted(_ field: String) -> String {
        field.contains(where: { ",\"\r\n".contains($0) }) ? "\"\(field.replacing("\"", with: "\"\""))\"" : field
    }
}

nonisolated private extension Date.ISO8601FormatStyle {
    func withZone(_ secondsFromGMT: Int) -> Self {
        var style = self
        style.timeZone = TimeZone(secondsFromGMT: secondsFromGMT) ?? .gmt
        return style
    }
}
