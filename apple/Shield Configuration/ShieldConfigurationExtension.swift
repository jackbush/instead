import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The screen a blocked app shows, in iOS's own dark style apart from the
/// hand. Its buttons are in ShieldActionExtension.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        remember(application.token.map(ScreenTime.Blocked.app), application.localizedDisplayName)
        return shield(for: application.localizedDisplayName, canOpenInstead: true)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        remember(category.token.map(ScreenTime.Blocked.category), category.localizedDisplayName)
        return shield(for: application.localizedDisplayName, canOpenInstead: true)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        shield(for: webDomain.domain, canOpenInstead: false)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        shield(for: webDomain.domain, canOpenInstead: false)
    }

    /// Only a block screen is told the name of what it's blocking, so it
    /// leaves it for the app to use if "Open Instead" is tapped.
    private func remember(_ blocked: ScreenTime.Blocked?, _ name: String?) {
        ScreenTime.lastShown = blocked.flatMap { blocked in name.map { .init(blocked: blocked, name: $0) } }
    }

    /// iOS tints coloured buttons and their labels, and draws a bright glass
    /// edge round them, so the primary button is white.
    private func shield(for name: String?, canOpenInstead: Bool) -> ShieldConfiguration {
        ShieldConfiguration(
            backgroundBlurStyle: .systemThickMaterialDark,
            backgroundColor: .black,
            icon: Bundle.main.path(forResource: "icon-128", ofType: "png").flatMap(UIImage.init(contentsOfFile:)),
            title: .init(text: "\(name ?? "This app") is blocked", color: .white),
            subtitle: canOpenInstead ? .init(text: "Open Instead to turn the app on for \(ScreenTime.letThroughMinutes) minutes.", color: .white.withAlphaComponent(0.7)) : nil,
            primaryButtonLabel: .init(text: "Close \(name ?? "the app")", color: .black),
            primaryButtonBackgroundColor: .white,
            secondaryButtonLabel: canOpenInstead ? .init(text: "Open Instead", color: .white) : nil
        )
    }
}
