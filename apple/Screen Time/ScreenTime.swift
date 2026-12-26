#if os(iOS)
import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings

/// App blocking with Screen Time, shared by the app and its Screen Time
/// extensions. iPhone and iPad only. The apps chosen in Apple's picker come back as tokens the app
/// can't read, so they're stored and applied as they are.
enum ScreenTime {
    static let store = ManagedSettingsStore(named: .init("instead"))
    /// How long "Allow" lets an app or a group through.
    static let letThroughMinutes = 10
    /// The shortest schedule Device Activity allows.
    private static let shortestSchedule = 15

    private static let selectionKey = "apps"
    private static let requestKey = "request"
    private static let letThroughKey = "letThrough"
    private static let lastShownKey = "lastShown"

    /// The apps and categories chosen in the picker.
    static var selection: FamilyActivitySelection {
        get { load(selectionKey) ?? FamilyActivitySelection() }
        set { save(newValue, selectionKey); apply() }
    }

    /// What a block screen is for: an app chosen by itself, or the group that
    /// an app is blocked through, since Screen Time only says which group.
    enum Blocked: Codable, Equatable {
        case app(ApplicationToken)
        case category(ActivityCategoryToken)
    }

    /// The block screen whose "Open Instead" was tapped, for the app to show a
    /// suggestion for when it next opens.
    struct Request: Codable {
        var blocked: Blocked
        var at: Date
    }

    static var request: Request? {
        get { load(requestKey) }
        set { save(newValue, requestKey) }
    }

    /// What the last block screen was for, its name, and the name of the app it
    /// covered, which differs when the app is blocked through its group. Only
    /// the last one is kept here; Trends has its own log, if it's on.
    struct Shown: Codable {
        var blocked: Blocked
        var name: String?
        var app: String?
        var at: Date?
    }

    static var lastShown: Shown? {
        get { load(lastShownKey) }
        set { save(newValue, lastShownKey) }
    }

    /// The app's or group's name, from its block screen: Screen Time's own
    /// label for a token can't be measured, so it can't sit in a line of text.
    static func name(of blocked: Blocked) -> String? {
        lastShown.flatMap { $0.blocked == blocked ? $0.name : nil }
    }

    /// The name of the app a block screen last covered.
    static func app(of blocked: Blocked) -> String? {
        lastShown.flatMap { $0.blocked == blocked ? $0.app : nil }
    }

    /// An app or a group that's let through for now.
    struct LetThrough: Codable {
        var blocked: Blocked
        /// The Device Activity that ends it.
        var activity: String
        var start: Date
        var end: Date
    }

    /// What's let through, while there's time left on it.
    static var currentLetThrough: LetThrough? {
        letThrough.flatMap { $0.end > .now ? $0 : nil }
    }

    /// Only one app or group at a time, so what's on the countdown is all
    /// that's let through.
    private static var letThrough: LetThrough? {
        get { load(letThroughKey) }
        set { save(newValue, letThroughKey); apply() }
    }

    /// Shields the chosen apps and categories, except what's let through.
    static func apply() {
        var apps = Set<ApplicationToken>(), groups = Set<ActivityCategoryToken>()
        if let letThrough {
            switch letThrough.blocked {
            case .app(let token): apps.insert(token)
            case .category(let token): groups.insert(token)
            }
        }
        let selection = self.selection
        let categories = selection.categoryTokens.subtracting(groups)
        store.shield.applications = selection.applicationTokens.subtracting(apps)
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories, except: apps)
    }

    /// Lets an app or a group through, and starts a Device Activity that
    /// shields it again (ActivityMonitorExtension). The schedule has to be
    /// longer than the time let through, so it's the warning before its end
    /// that does it. Whatever was let through before is shielded again. Returns
    /// nil if it couldn't.
    static func letThrough(_ blocked: Blocked) -> LetThrough? {
        // A schedule only goes down to the second, so the countdown does too.
        let start = Date(timeIntervalSinceReferenceDate: Date.now.timeIntervalSinceReferenceDate.rounded(.down))
        let pass = LetThrough(
            blocked: blocked,
            activity: "let-through-\(UUID().uuidString)",
            start: start,
            end: start.addingTimeInterval(TimeInterval(letThroughMinutes * 60))
        )
        let scheduleEnd = start.addingTimeInterval(TimeInterval(shortestSchedule * 60))
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let schedule = DeviceActivitySchedule(
            intervalStart: Calendar.current.dateComponents(parts, from: start),
            intervalEnd: Calendar.current.dateComponents(parts, from: scheduleEnd),
            repeats: false,
            warningTime: DateComponents(minute: shortestSchedule - letThroughMinutes)
        )
        let last = letThrough
        letThrough = pass
        do {
            try DeviceActivityCenter().startMonitoring(DeviceActivityName(pass.activity), during: schedule)
            if let last { DeviceActivityCenter().stopMonitoring([DeviceActivityName(last.activity)]) }
            return pass
        } catch {
            // Without the schedule nothing would shield it again, so don't let it through.
            letThrough = last
            return nil
        }
    }

    /// Shields what a Device Activity let through, unless something else has
    /// been let through since.
    static func endLetThrough(_ activity: String) {
        if letThrough?.activity == activity { letThrough = nil }
        DeviceActivityCenter().stopMonitoring([DeviceActivityName(activity)])
    }

    private static func load<T: Decodable>(_ key: String) -> T? {
        Shared.defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private static func save<T: Encodable>(_ value: T, _ key: String) {
        Shared.defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }
}
#endif
