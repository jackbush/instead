import ManagedSettings
import UserNotifications

/// The block screen's buttons. "Close" closes the app. "Open Instead" opens
/// Instead on a suggestion for that app or its group. Before iOS 26.5 a block
/// screen can't open an app, so it closes the blocked one and leaves a
/// notification to tap.
class ShieldActionExtension: ShieldActionDelegate {

    override func handle(action: ShieldAction, for application: ApplicationToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        handle(action, for: .app(application), completionHandler)
    }

    override func handle(action: ShieldAction, for webDomain: WebDomainToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        completionHandler(.close)
    }

    override func handle(action: ShieldAction, for category: ActivityCategoryToken, completionHandler: @escaping (ShieldActionResponse) -> Void) {
        handle(action, for: .category(category), completionHandler)
    }

    private func handle(_ action: ShieldAction, for blocked: ScreenTime.Blocked, _ completionHandler: (ShieldActionResponse) -> Void) {
        guard action == .secondaryButtonPressed else { return completionHandler(.close) }
        ScreenTime.request = .init(blocked: blocked, at: .now)
        if let openInstead = ScreenTime.openInstead {
            completionHandler(openInstead)
        } else {
            Self.notify()
            completionHandler(.close)
        }
    }

    private static func notify() {
        let content = UNMutableNotificationContent()
        content.body = "Tap to open Instead."
        // A new request replaces the last one rather than stacking up.
        let request = UNNotificationRequest(identifier: "open-instead", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
