import ManagedSettings
import UserNotifications

/// The block screen's buttons. "Close the app" closes it. "Open Instead"
/// closes it too, and leaves a notification that opens Instead on a
/// suggestion for that app or its group: a shield can't open another app itself.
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
        if action == .secondaryButtonPressed {
            ScreenTime.request = .init(blocked: blocked, at: .now)
            Self.notify()
        }
        completionHandler(.close)
    }

    private static func notify() {
        let content = UNMutableNotificationContent()
        content.body = "Tap to open Instead."
        // A new request replaces the last one rather than stacking up.
        let request = UNNotificationRequest(identifier: "open-instead", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
