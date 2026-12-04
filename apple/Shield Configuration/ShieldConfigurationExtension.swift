import ManagedSettings
import ManagedSettingsUI
import UIKit

/// The screen a blocked app shows: like the redirect page, a suggestion on a
/// random hue. iOS asks again each time the shield is drawn, so "Suggest
/// something else" (ShieldActionExtension) gets a new one by asking iOS to
/// redraw it.
class ShieldConfigurationExtension: ShieldConfigurationDataSource {

    override func configuration(shielding application: Application) -> ShieldConfiguration {
        shield(for: application.localizedDisplayName, canLetThrough: true)
    }

    override func configuration(shielding application: Application, in category: ActivityCategory) -> ShieldConfiguration {
        shield(for: application.localizedDisplayName, canLetThrough: true)
    }

    override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration {
        shield(for: webDomain.domain, canLetThrough: false)
    }

    override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory) -> ShieldConfiguration {
        shield(for: webDomain.domain, canLetThrough: false)
    }

    private func shield(for name: String?, canLetThrough: Bool) -> ShieldConfiguration {
        let data = AppData.bundled
        let hue = data.hues.randomElement()!
        let primary = UIColor(rgb: hue.primaryRGB), ink = UIColor(rgb: hue.inkRGB)
        let suggestion = data.suggestions(for: Shared.lists ?? data.defaultLists).randomElement() ?? ""
        return ShieldConfiguration(
            backgroundBlurStyle: nil,
            backgroundColor: primary,
            icon: Bundle.main.path(forResource: "icon-128", ofType: "png").flatMap(UIImage.init(contentsOfFile:)),
            title: .init(text: suggestion, color: ink),
            subtitle: name.map { .init(text: "Instead of \($0)", color: ink) },
            primaryButtonLabel: .init(text: "Suggest something else", color: primary),
            primaryButtonBackgroundColor: ink,
            secondaryButtonLabel: canLetThrough ? .init(text: "Take me to \(name ?? "it") for \(ScreenTime.letThroughMinutes) minutes", color: ink) : nil
        )
    }
}

extension UIColor {
    /// An sRGB colour from app.json's [r, g, b], each 0 to 1.
    convenience init(rgb: [Double]) { self.init(red: rgb[0], green: rgb[1], blue: rgb[2], alpha: 1) }
}
