import SwiftUI

/// Turning Instead on: the live state from Safari, and a button to the place
/// in Settings where it's switched on and given access.
struct SetupView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    @Binding var showSettings: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                Text("Turn Instead on in Safari")
                    .font(Brand.display(48))
                    .foregroundStyle(palette.ink)
                    .accessibilityAddTraits(.isHeader)

                Status()

                Text(Self.steps)
                    .font(Brand.text(19))
                    .foregroundStyle(palette.ink)

                // Side by side when they fit, stacked on a narrow phone.
                ViewThatFits {
                    HStack(spacing: 12) { buttons }
                    VStack(alignment: .leading, spacing: 12) { buttons }
                }
            }
            .frame(maxWidth: 640, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 64)
            .frame(maxWidth: .infinity)
        }
    }

    #if os(macOS)
    private static let steps: LocalizedStringKey = "In Safari’s Settings, tick Instead in Extensions, then set Other Websites to Allow."
    #else
    private static let steps: LocalizedStringKey = "In Settings, turn Instead on, then set All Websites to Allow."
    #endif

    @ViewBuilder private var buttons: some View {
        OpenSettingsButton()
        Button("Change what’s redirected") { showSettings = true }
            .buttonStyle(OutlineButtonStyle())
    }
}

/// Whether Instead is on, and whether it can redirect on every website as
/// the extension last reported.
struct Status: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let enabled = model.enabled {
                line(enabled, enabled ? "Instead is on in Safari." : "Instead is off in Safari.")
            }
            if let report = model.report {
                line(report.allSites, report.allSites ? "It can redirect on every website." : "It can’t redirect on every website yet.")
            } else if model.enabled == true {
                line(nil, "Open any website in Safari so Instead can check its access.")
            }
        }
        .font(Brand.text(17, .semibold))
        .foregroundStyle(palette.ink)
    }

    private func line(_ ok: Bool?, _ text: String) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: ok == true ? "checkmark.circle.fill" : ok == false ? "xmark.circle" : "circle.dashed")
        }
    }
}

/// The way to Instead's page in Settings, where it's turned on.
struct OpenSettingsButton: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        Button { model.openSafariSettings() } label: {
            HStack(spacing: 8) {
                #if os(macOS)
                Text("Open Safari Settings")
                #else
                Text("Open Settings")
                #endif
                Image(systemName: "gear")
            }
        }
        .buttonStyle(CutOutButtonStyle())
    }
}
