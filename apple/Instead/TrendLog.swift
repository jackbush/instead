import CloudKit
import Foundation

/// The Trends log on this device, and its copy in the user's private CloudKit
/// database. Events never change once they're written, so syncing is sending
/// this device's and fetching everyone else's.
///
/// Each log has a zone of its own. After a reset or a stop, every device drops
/// the old log and deletes its zone when it hears of it, so a device that was
/// offline at the time can't bring the old events back.
actor TrendLog {
    /// This device's events, in the order they're sent, and the other devices'.
    private var mine: [TrendEvent] = []
    private var others: [TrendEvent] = []
    private var known: Set<UUID> = []
    private var loaded = false

    private let mineFile = Trends.folder.appending(path: "mine.jsonl")
    private let othersFile = Trends.folder.appending(path: "others.jsonl")
    private lazy var database = CKContainer(identifier: "iCloud.io.github.jackbush.instead").privateCloudDatabase

    var events: [TrendEvent] { (mine + others).sorted { $0.at < $1.at } }

    // MARK: On this device

    /// Changes to the current log if another has started or this one has
    /// stopped, then collects what the extensions have left.
    func update(device: String) throws {
        try FileManager.default.createDirectory(at: Trends.inbox, withIntermediateDirectories: true)
        if !loaded {
            mine = Self.read(mineFile)
            others = Self.read(othersFile)
            known = Set((mine + others).map(\.id))
            loaded = true
        }
        let tracking = Trends.tracking
        if progress.log != tracking?.id {
            // What this device saw after the new log started belongs in it.
            let kept = tracking.map { t in mine.filter { $0.at >= t.since } } ?? []
            try Self.write(kept, to: mineFile)
            try Self.write([], to: othersFile)
            mine = kept
            others = []
            known = Set(kept.map(\.id))
            progress = Progress(log: tracking?.id, oldZones: progress.oldZones + (progress.log.map { [Self.zone($0).zoneName] } ?? []))
        }

        let files = try FileManager.default.contentsOfDirectory(at: Trends.inbox, includingPropertiesForKeys: nil)
            .filter { $0.pathExtension == "json" }
        let new = files.compactMap { file in (try? Data(contentsOf: file)).flatMap { try? JSONDecoder().decode(TrendEvent.self, from: $0) } }
            .filter { event in !known.contains(event.id) && tracking.map { event.at >= $0.since } ?? false }
            .sorted { $0.at < $1.at }
            .map { event in
                var event = event
                event.device = device
                return event
            }
        try Self.append(new, to: mineFile)
        mine += new
        known.formUnion(new.map(\.id))
        for file in files { try? FileManager.default.removeItem(at: file) }
    }

    // MARK: iCloud

    func sync() async throws {
        while let name = progress.oldZones.first {
            do { _ = try await database.deleteRecordZone(withID: CKRecordZone.ID(zoneName: name)) }
            catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {}
            progress.oldZones.removeFirst()
        }
        guard let log = progress.log else { return }
        do {
            try await exchange(log)
        } catch let error as CKError where error.code == .changeTokenExpired {
            progress.token = nil
            try await exchange(log)
        } catch let error as CKError where error.code == .zoneNotFound {
            // Gone, or never made on this iCloud account: send everything again.
            progress = Progress(log: log, oldZones: progress.oldZones)
            try await exchange(log)
        } catch let error as CKError where error.code == .userDeletedZone {
            // Deleted from iCloud's own settings, which is asking to stop.
            if Trends.tracking?.id == log { Trends.save(nil) }
        }
    }

    private func exchange(_ log: UUID) async throws {
        let zone = Self.zone(log)
        if !progress.zoneMade {
            _ = try await database.save(CKRecordZone(zoneID: zone))
            progress.zoneMade = true
        }
        while progress.sent < mine.count, Trends.tracking?.id == log {
            let batch = mine[progress.sent...].prefix(200)
            let results = try await database.modifyRecords(saving: batch.map { $0.record(in: zone) }, deleting: [], savePolicy: .allKeys)
            for result in results.saveResults.values { _ = try result.get() }
            progress.sent += batch.count
        }
        var more = true
        while more, Trends.tracking?.id == log {
            let token = progress.token.flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: $0) }
            let changes = try await database.recordZoneChanges(inZoneWith: zone, since: token)
            let new = changes.modificationResultsByID.values
                .compactMap { (try? $0.get()).flatMap { TrendEvent($0.record) } }
                .filter { !known.contains($0.id) }
            try Self.append(new, to: othersFile)
            others += new
            known.formUnion(new.map(\.id))
            progress.token = try NSKeyedArchiver.archivedData(withRootObject: changes.changeToken, requiringSecureCoding: true)
            more = changes.moreComing
        }
    }

    private static func zone(_ log: UUID) -> CKRecordZone.ID { CKRecordZone.ID(zoneName: "Trends-\(log)") }

    /// Which log the files hold, and how far it has got with iCloud.
    private struct Progress: Codable {
        var log: UUID?
        var zoneMade = false
        /// How many of `mine` are in iCloud, from the first.
        var sent = 0
        var token: Data?
        var oldZones: [String] = []
    }

    private var progress: Progress {
        get { Shared.defaults.data(forKey: "trendsProgress").flatMap { try? JSONDecoder().decode(Progress.self, from: $0) } ?? Progress() }
        set { Shared.defaults.set(try? JSONEncoder().encode(newValue), forKey: "trendsProgress") }
    }

    // MARK: Files, one event per line

    private static func read(_ file: URL) -> [TrendEvent] {
        guard let data = try? Data(contentsOf: file) else { return [] }
        let decoder = JSONDecoder()
        return data.split(separator: UInt8(ascii: "\n")).compactMap { try? decoder.decode(TrendEvent.self, from: $0) }
    }

    private static func lines(_ events: [TrendEvent]) throws -> Data {
        let encoder = JSONEncoder()
        return try events.reduce(into: Data()) { data, event in
            data += try encoder.encode(event)
            data.append(UInt8(ascii: "\n"))
        }
    }

    private static func write(_ events: [TrendEvent], to file: URL) throws {
        try lines(events).write(to: file, options: .atomic)
    }

    private static func append(_ events: [TrendEvent], to file: URL) throws {
        guard !events.isEmpty else { return }
        guard let handle = try? FileHandle(forWritingTo: file) else { return try write(events, to: file) }
        defer { try? handle.close() }
        try handle.seekToEnd()
        try handle.write(contentsOf: lines(events))
    }
}

/// An event as a CloudKit record. Every field is encrypted, and once the schema
/// is live its fields can be added to but not renamed or removed.
nonisolated private extension TrendEvent {
    func record(in zone: CKRecordZone.ID) -> CKRecord {
        let record = CKRecord(recordType: "TrendEvent", recordID: CKRecord.ID(recordName: id.uuidString, zoneID: zone))
        let values = record.encryptedValues
        values["at"] = at
        values["utcOffset"] = utcOffset
        values["kind"] = kind.rawValue
        values["source"] = source.rawValue
        values["name"] = name
        values["device"] = device
        return record
    }

    init?(_ record: CKRecord) {
        let values = record.encryptedValues
        guard let id = UUID(uuidString: record.recordID.recordName),
              let at = values["at"] as? Date,
              let utcOffset = values["utcOffset"] as? Int,
              let kind = (values["kind"] as? String).flatMap(Kind.init),
              let source = (values["source"] as? String).flatMap(Source.init)
        else { return nil }
        self.init(id: id, at: at, utcOffset: utcOffset, kind: kind, source: source, name: values["name"] as? String, device: values["device"] as? String)
    }
}
