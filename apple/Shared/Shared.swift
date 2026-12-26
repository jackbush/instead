import Foundation
import WidgetKit

/// What the app and its extensions share through the App Group. The app owns
/// the Safari settings; the Safari extension fetches them through its native
/// handler, because the app can't send it anything.
///
/// The settings are also kept in iCloud, so every device on the account has
/// the same ones. The last device to save replaces them everywhere, except
/// that a device joining for the first time takes iCloud's.
nonisolated enum Shared {
    static let group = "group.io.github.jackbush.instead"
    static let safariExtension = "io.github.jackbush.instead.extension"
    static let defaults = UserDefaults(suiteName: group)!
    static let cloud = NSUbiquitousKeyValueStore.default

    private static let listsKey = "lists"
    private static let savedAtKey = "savedAt"
    private static let joinedKey = "joined"
    private static let reportKey = "report"
    private static let connectedKey = "safariConnected"
    private static let cloudKey = "settings"

    /// The saved settings, or nil until the app or the extension saves some.
    static var lists: Lists? { local?.lists }

    /// Saves the settings here and in iCloud.
    static func save(_ lists: Lists) {
        let saved = Saved(lists: lists, savedAt: .now)
        local = saved
        upload(saved)
    }

    /// Takes iCloud's settings if they're newer, or if this device has never
    /// synced; sends this device's up if they're newer. Returns whether this
    /// device's settings changed.
    @discardableResult
    static func sync() -> Bool {
        cloud.synchronize()
        let mine = local
        let theirs = cloud.data(forKey: cloudKey).flatMap { try? JSONDecoder().decode(Saved.self, from: $0) }
        let joined = defaults.bool(forKey: joinedKey)
        if let theirs, !joined || mine.map({ theirs.savedAt > $0.savedAt }) ?? true {
            local = theirs
            defaults.set(true, forKey: joinedKey)
            return theirs.lists != mine?.lists
        }
        if let mine, theirs.map({ mine.savedAt > $0.savedAt }) ?? true {
            upload(mine)
        }
        return false
    }

    /// What the extension last said about its access in Safari.
    static var report: Report? {
        get { defaults.data(forKey: reportKey).flatMap { try? JSONDecoder().decode(Report.self, from: $0) } }
        set { defaults.set(newValue.flatMap { try? JSONEncoder().encode($0) }, forKey: reportKey) }
    }

    /// Whether Safari has ever had Instead on with every website allowed, which
    /// tells access that has been lost from access never given.
    static var safariConnected: Bool {
        get { defaults.bool(forKey: connectedKey) }
        set { defaults.set(newValue, forKey: connectedKey) }
    }

    private struct Saved: Codable {
        var lists: Lists
        var savedAt: Date
    }

    /// The settings in the App Group. Settings saved before they had a date
    /// count as the oldest.
    private static var local: Saved? {
        get {
            defaults.data(forKey: listsKey)
                .flatMap { try? JSONDecoder().decode(Lists.self, from: $0) }
                .map { Saved(lists: $0, savedAt: defaults.object(forKey: savedAtKey) as? Date ?? .distantPast) }
        }
        set {
            defaults.set(newValue.flatMap { try? JSONEncoder().encode($0.lists) }, forKey: listsKey)
            defaults.set(newValue?.savedAt, forKey: savedAtKey)
            // The packs may have changed.
            WidgetCenter.shared.reloadAllTimelines()
        }
    }

    private static func upload(_ saved: Saved) {
        cloud.set(try? JSONEncoder().encode(saved), forKey: cloudKey)
        cloud.synchronize()
        defaults.set(true, forKey: joinedKey)
    }
}

/// The Safari settings, with the keys and meanings of DEFAULT_LISTS in
/// src/shared/settings.js. The app keeps lines as typed; the extension
/// normalises them when it fetches them.
nonisolated struct Lists: Codable, Equatable {
    var sites: [String]
    var otherSitesOn = false
    var exceptions: [String] = []
    var exceptionsOn = false
    var allowMessages = false
    var packsOff: [String] = []
    var customOn = false
    var custom: [String] = []
    var appearance = Appearance.auto

    init(sites: [String]) { self.sites = sites }

    // The extension sends only the keys it has, so each one may be missing.
    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        sites = try c.decodeIfPresent([String].self, forKey: .sites) ?? []
        otherSitesOn = try c.decodeIfPresent(Bool.self, forKey: .otherSitesOn) ?? false
        exceptions = try c.decodeIfPresent([String].self, forKey: .exceptions) ?? []
        exceptionsOn = try c.decodeIfPresent(Bool.self, forKey: .exceptionsOn) ?? false
        allowMessages = try c.decodeIfPresent(Bool.self, forKey: .allowMessages) ?? false
        packsOff = try c.decodeIfPresent([String].self, forKey: .packsOff) ?? []
        customOn = try c.decodeIfPresent(Bool.self, forKey: .customOn) ?? false
        custom = try c.decodeIfPresent([String].self, forKey: .custom) ?? []
        if let saved = try? c.decodeIfPresent(Appearance.self, forKey: .appearance) { appearance = saved }
    }
}

/// What to suggest. The first two come from `openers`, or from them all if
/// there are none.
nonisolated struct Suggestions: Codable, Equatable {
    var all: [String]
    var openers: [String]
}

/// Whether the brand's colours are light, dark or the device's choice.
nonisolated enum Appearance: String, Codable, CaseIterable {
    case auto, light, dark
}

/// Whether the extension could redirect on every website when it last ran.
nonisolated struct Report: Codable, Equatable {
    var allSites: Bool
    var at: Date
}

/// dist/app.json, which scripts/app-data.mjs writes from the same files the
/// pages read: the background's params, the brand's light and dark colours for
/// each hue, the site presets, the suggestion packs and which one is for the
/// night.
nonisolated struct AppData: Decodable {
    struct Param: Decodable { let min: Double; let max: Double; let value: Double }
    struct Colours: Decodable { let gradient: [[Double]]; let primaryRGB: [Double]; let inkRGB: [Double] }
    struct Hue: Decodable { let light: Colours; let dark: Colours }
    struct Preset: Decodable { let name: String; let sites: [String]; let `default`: Bool? }
    struct Pack: Decodable { let name: String; let label: String; let items: [String] }

    /// NIGHT in src/shared/shared.js: the pack that's only suggested at night,
    /// and gives the first two suggestions then.
    struct Night: Decodable {
        let pack: String
        let from: Int
        let to: Int
        let note: String

        func contains(_ date: Date) -> Bool {
            let hour = Calendar.current.component(.hour, from: date)
            return hour >= from || hour < to
        }
    }

    let params: [String: Param]
    let hues: [Hue]
    let presets: [Preset]
    let packs: [Pack]
    let night: Night

    static let bundled: AppData = {
        let url = Bundle.main.url(forResource: "app", withExtension: "json")!
        return try! JSONDecoder().decode(AppData.self, from: Data(contentsOf: url))
    }()

    var defaultLists: Lists {
        Lists(sites: presets.filter { $0.default == true }.flatMap(\.sites))
    }

    /// The suggestions to show, as suggestionsFor() and openersFor() in
    /// src/shared/shared.js pick them: the packs that are on, then the user's
    /// own if they're on; with nothing left, every pack. The night pack is only
    /// among them at night, when it gives the openers. Links show as their text.
    func suggestions(for lists: Lists, at date: Date = .now) -> Suggestions {
        let isNight = night.contains(date)
        let current = packs.filter { $0.name != night.pack || isNight }
        let on = current.filter { !lists.packsOff.contains($0.name) }
        let chosen = on.flatMap(\.items) + (lists.customOn ? lists.custom : [])
        return Suggestions(
            all: (chosen.isEmpty ? current.flatMap(\.items) : chosen).map(Self.plainText),
            openers: on.filter { $0.name == night.pack }.flatMap(\.items).map(Self.plainText)
        )
    }

    /// "[text](url)" as "text", like plainText() in src/shared/shared.js.
    static func plainText(_ line: String) -> String {
        line.replacingOccurrences(of: #"\[([^\[\]]+)\]\(((?:[^()\s]|\([^()\s]*\))+)\)"#, with: "$1", options: .regularExpression)
    }
}
