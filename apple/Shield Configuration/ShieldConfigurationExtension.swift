import ManagedSettings
import ManagedSettingsUI
import SwiftUI
import UIKit

/// The screen a blocked app shows: like the redirect page, a suggestion on a
/// random hue. Its buttons are in ShieldActionExtension.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        shield(for: application.localizedDisplayName, canOpenInstead: true)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        shield(for: application.localizedDisplayName, canOpenInstead: true)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        shield(for: webDomain.domain, canOpenInstead: false)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        shield(for: webDomain.domain, canOpenInstead: false)
    }

    private func shield(for name: String?, canOpenInstead: Bool) -> ShieldConfiguration {
        let data = AppData.bundled
        let hue = data.hues.randomElement()!
        let primary = UIColor(Color(rgb: hue.primaryRGB)), ink = UIColor(Color(rgb: hue.inkRGB))
        let suggestion = data.suggestions(for: Shared.lists ?? data.defaultLists).randomElement() ?? ""
        return ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: primary,
            icon: Bundle.main.path(forResource: "icon-128", ofType: "png").flatMap(UIImage.init(contentsOfFile:)),
            title: .init(text: suggestion, color: ink),
            subtitle: name.map { .init(text: "Instead of \($0)", color: ink) },
            primaryButtonLabel: .init(text: "Close the app", color: primary),
            primaryButtonBackgroundColor: ink,
            secondaryButtonLabel: canOpenInstead ? .init(text: "Open Instead", color: ink) : nil
        )
    }
}
