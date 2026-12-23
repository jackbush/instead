import Foundation

/// One line of the Trends log: Instead got in the way of a site or an app, or
/// the user went there anyway.
nonisolated struct TrendEvent: Codable, Identifiable {
    enum Kind: String, Codable { case interruption, allow }
    enum Source: String, Codable { case site, app }

    var id = UUID()
    var at: Date
    /// Seconds from UTC where it happened, so 9am stays 9am after a flight.
    var utcOffset: Int
    var kind: Kind
    var source: Source
    /// The site as it's listed in settings, never the page. An app's name is
    /// missing if iOS didn't give one.
    var name: String?
    /// Added by the app when it collects the event.
    var device: String?
}

/// The user's agreement to keep a log, and which log it is. Resetting starts
/// another, with a new id.
nonisolated struct Tracking: Codable, Equatable {
    var id = UUID()
    var since = Date.now
}

/// Whether Trends is on, the way in for new events and a way to read them all.
/// Only the app writes the log (TrendLog); the extensions leave each event in a
/// file of its own, so no two processes write to the same one.
nonisolated enum Trends {
    static let folder = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: Shared.group)!
        .appending(path: "Library/Application Support/Trends", directoryHint: .isDirectory)
    static let inbox = folder.appending(path: "inbox", directoryHint: .isDirectory)
    /// This device's events and the other devices', one to a line.
    static let mineFile = folder.appending(path: "mine.jsonl")
    static let othersFile = folder.appending(path: "others.jsonl")

    private static let key = "trends"

    /// Nil while Trends is off.
    static var tracking: Tracking? { local?.tracking }

    /// Turns Trends on, off (nil) or over to a new log, on every device.
    static func save(_ tracking: Tracking?) {
        let saved = Saved(tracking: tracking, changedAt: .now)
        local = saved
        upload(saved)
    }

    /// Takes iCloud's answer if it's newer than this device's, or sends this
    /// device's up.
    static func sync() {
        let theirs = Shared.cloud.data(forKey: key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
        let mine = local
        if let theirs, mine.map({ theirs.changedAt > $0.changedAt }) ?? true {
            local = theirs
        } else if let mine, theirs.map({ mine.changedAt > $0.changedAt }) ?? true {
            upload(mine)
        }
    }

    static func record(_ kind: TrendEvent.Kind, _ source: TrendEvent.Source, name: String?) {
        guard tracking != nil else { return }
        let event = TrendEvent(at: .now, utcOffset: TimeZone.current.secondsFromGMT(), kind: kind, source: source, name: name)
        try? FileManager.default.createDirectory(at: inbox, withIntermediateDirectories: true)
        try? JSONEncoder().encode(event).write(to: inbox.appending(path: "\(event.id).json"), options: .atomic)
    }

    /// Every event in the current log, oldest first, with the ones the app hasn't
    /// collected yet. Nil while Trends is off.
    static var events: [TrendEvent]? {
        guard let tracking else { return nil }
        // Before the log, as the app may be moving them there right now.
        let waiting = inboxFiles.compactMap(event)
        let mine = read(mineFile)
        let known = Set(mine.map(\.id))
        let new = waiting.filter { !known.contains($0.id) }.map { event in
            // Only the app knows the device's name, and a visit has to have the
            // same one as its interruption.
            var event = event
            event.device = mine.last?.device
            return event
        }
        return (mine + new + read(othersFile)).filter { $0.at >= tracking.since }.sorted { $0.at < $1.at }
    }

    static var inboxFiles: [URL] {
        ((try? FileManager.default.contentsOfDirectory(at: inbox, includingPropertiesForKeys: nil)) ?? [])
            .filter { $0.pathExtension == "json" }
    }

    static func event(in file: URL) -> TrendEvent? {
        (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(TrendEvent.self, from: $0) }
    }

    static func read(_ file: URL) -> [TrendEvent] {
        guard let data = try? Data(contentsOf: file) else { return [] }
        let decoder = JSONDecoder()
        return data.split(separator: UInt8(ascii: "\n")).compactMap { try? decoder.decode(TrendEvent.self, from: $0) }
    }

    private struct Saved: Codable {
        var tracking: Tracking?
        var changedAt: Date
    }

    private static var local: Saved? {
        get { Shared.defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) } }
        set { Shared.defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: key) }
    }

    private static func upload(_ saved: Saved) {
        Shared.cloud.set(try? JSONEncoder().encode(saved), forKey: key)
        Shared.cloud.synchronize()
    }
}
