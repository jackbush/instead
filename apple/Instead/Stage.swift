#if os(iOS)
import ManagedSettings
#endif
import SwiftUI

/// The scene /design/screenshots asks for, which scripts/screenshots.mjs passes
/// in as it launches a debug build. The app then shows its own screens with
/// made-up data, and reads and saves nothing on the device or in iCloud.
struct Stage: Decodable {
    enum Scene: String, Decodable { case interruption, home, patterns, settings }

    let scene: Scene
    let suggestion: String
    let app: String
    let hue: Int
    let dark: Bool
    let arc: Arc

    #if DEBUG
    static let current = ProcessInfo.processInfo.environment["INSTEAD_STAGE"].map { try! JSONDecoder().decode(Stage.self, from: Data($0.utf8)) }
    #else
    static let current: Stage? = nil
    #endif

    var path: [AppModel.Screen] {
        switch scene {
        case .interruption, .home: []
        case .patterns: [.trends]
        case .settings: [.settings]
        }
    }

    /// The defaults, in light or dark.
    var lists: Lists {
        var lists = AppData.bundled.defaultLists
        lists.appearance = dark ? .dark : .light
        return lists
    }

    // MARK: Patterns

    var tracking: Tracking { Tracking(since: Calendar.current.date(byAdding: .day, value: -40, to: Calendar.current.startOfDay(for: .now))!) }

    /// A few interruptions a day, more of them in the evening, and fewer visits
    /// as the weeks go by. The same every time.
    var events: [TrendEvent] {
        var random = Repeatable()
        let hours = [7, 8, 8, 9, 11, 12, 13, 13, 15, 17, 18, 19, 20, 20, 21, 21, 21, 22, 22, 23]
        return (0...40).flatMap { day in
            (0..<Int.random(in: 3...7, using: &random)).flatMap { _ -> [TrendEvent] in
                let minutes = hours.randomElement(using: &random)! * 60 + Int.random(in: 0..<60, using: &random)
                let at = Calendar.current.date(byAdding: .minute, value: day * 24 * 60 + minutes, to: tracking.since)!
                let name = ["reddit.com", "instagram.com", "youtube.com"].randomElement(using: &random)!
                let visited = Double.random(in: 0..<1, using: &random) < 0.45 - 0.007 * Double(day)
                let event = { (kind: TrendEvent.Kind, at: Date) in
                    TrendEvent(at: at, utcOffset: TimeZone.current.secondsFromGMT(for: at), kind: kind, source: .site, name: name)
                }
                return [event(.interruption, at)] + (visited ? [event(.allow, at.addingTimeInterval(8))] : [])
            }
        }
        .sorted { $0.at < $1.at }
    }

    private struct Repeatable: RandomNumberGenerator {
        var state: UInt64 = 7
        mutating func next() -> UInt64 {
            state = state &* 6364136223846793005 &+ 1442695040888963407
            return state ^ (state >> 29)
        }
    }

    // MARK: Devices

    #if os(iOS)
    /// A block screen's "Open Instead" for the app named in the scene. Any data
    /// makes a token, and the name comes from the last block screen.
    var blocked: ScreenTime.Request? {
        guard scene == .interruption else { return nil }
        let blocked = ScreenTime.Blocked.app(try! JSONDecoder().decode(ApplicationToken.self, from: Data(#"{"data":"AAAA"}"#.utf8)))
        ScreenTime.lastShown = ScreenTime.Shown(blocked: blocked, name: app, app: app, at: .now)
        return ScreenTime.Request(blocked: blocked, at: .now)
    }
    #endif

    /// Says once the scene is up. On the Mac the window opens at its usual size,
    /// and its number is for `screencapture` to find it by.
    func present() async {
        #if os(iOS)
        while UIApplication.shared.applicationState != .active { try? await Task.sleep(for: .milliseconds(100)) }
        try? await Task.sleep(for: .seconds(1))
        print("staged")
        #else
        try? await Task.sleep(for: .seconds(1))
        guard let window = NSApplication.shared.windows.first(where: \.isVisible) else { return }
        window.setContentSize(NSSize(width: Brand.windowWidth, height: 760))
        window.center()
        while !window.isKeyWindow {
            NSApplication.shared.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            try? await Task.sleep(for: .milliseconds(100))
        }
        // Its buttons fade when another app comes to the front, so it closes for
        // the script to try again.
        NotificationCenter.default.addObserver(forName: NSWindow.didResignKeyNotification, object: window, queue: .main) { _ in exit(1) }
        print("staged \(window.windowNumber)")
        #endif
        fflush(stdout)
    }
}
