import Foundation
import ManagedSettings

/// The block screen's buttons. "Close" closes the app. "Open Instead" opens
/// Instead on a suggestion for that app or its group.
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
        completionHandler(.openParentalControlsApp)
    }
}
