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
    /// How long "Take me to" lets an app through. Also the shortest schedule
    /// Device Activity allows.
    static let letThroughMinutes = 15

    private static let selectionKey = "apps"
    private static let offKey = "appsOff"
    private static let requestKey = "request"
    private static let letThroughKey = "letThrough"

    /// The apps and categories chosen in the picker.
    static var selection: FamilyActivitySelection {
        get { load(selectionKey) ?? FamilyActivitySelection() }
        set { save(newValue, selectionKey); apply() }
    }

    /// The chosen apps and categories switched off in settings, which stay in
    /// the list but aren't shielded.
    static var off: FamilyActivitySelection {
        get { load(offKey) ?? FamilyActivitySelection() }
        set { save(newValue, offKey); apply() }
    }

    /// A blocked app whose block screen's "Open Instead" was tapped, for the
    /// app to show a suggestion for when it next opens.
    struct Request: Codable {
        var app: ApplicationToken
        var at: Date
    }

    static var request: Request? {
        get { load(requestKey) }
        set { save(newValue, requestKey) }
    }

    /// Apps let through for now, by the Device Activity that ends it.
    private static var letThrough: [String: ApplicationToken] {
        get { load(letThroughKey) ?? [:] }
        set { save(newValue, letThroughKey) }
    }

    /// Shields the chosen apps and categories, except those switched off and
    /// the apps let through.
    static func apply() {
        let open = Set(letThrough.values)
        let selection = self.selection, off = self.off
        let categories = selection.categoryTokens.subtracting(off.categoryTokens)
        store.shield.applications = selection.applicationTokens.subtracting(off.applicationTokens).subtracting(open)
        store.shield.applicationCategories = categories.isEmpty ? nil : .specific(categories, except: open)
    }

    /// Lets an app through, and starts a Device Activity whose end shields it
    /// again (ActivityMonitorExtension). Returns whether it did.
    static func letThrough(_ token: ApplicationToken) -> Bool {
        let name = DeviceActivityName("let-through-\(UUID().uuidString)")
        let now = Date.now
        let end = now.addingTimeInterval(TimeInterval(letThroughMinutes * 60))
        let parts: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
        let schedule = DeviceActivitySchedule(
            intervalStart: Calendar.current.dateComponents(parts, from: now),
            intervalEnd: Calendar.current.dateComponents(parts, from: end),
            repeats: false
        )
        letThrough[name.rawValue] = token
        apply()
        do {
            try DeviceActivityCenter().startMonitoring(name, during: schedule)
            return true
        } catch {
            // Without the schedule nothing would shield it again, so don't let it through.
            letThrough[name.rawValue] = nil
            apply()
            return false
        }
    }

    static func endLetThrough(_ name: DeviceActivityName) {
        letThrough[name.rawValue] = nil
        apply()
        DeviceActivityCenter().stopMonitoring([name])
    }

    private static func load<T: Decodable>(_ key: String) -> T? {
        Shared.defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(T.self, from: $0) }
    }

    private static func save<T: Encodable>(_ value: T, _ key: String) {
        Shared.defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }
}
#endif
