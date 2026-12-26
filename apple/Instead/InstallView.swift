import SwiftUI

/// The two things to do in Safari's settings before Instead can redirect
/// sites, each ticked as Safari reports it done. Closes once both are.
struct InstallView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Interstitial(
            title: "Connect Safari",
            intro: Self.intro,
            steps: [
                .init(done: model.enabled == true, text: Self.turnOn),
                .init(done: model.report?.allSites == true, text: Self.allow),
            ]
        ) {
            OpenSettingsButton()
            Button { model.askExtensionToReport() } label: {
                HStack(spacing: 8) {
                    Text("I’ve done this")
                    Icon(.check)
                }
            }
            .buttonStyle(ActionButtonStyle(.secondary))
            // Easier to say, as for "I'll do this" on home.
            .accessibilityInputLabels(["I’ve done this", "I've done this", "I have done this", "Done this"])
        }
        .onChange(of: model.safari) { _, safari in
            if safari == .connected { dismiss() }
        }
        // The extension reports its access a moment after it's turned on, and
        // on the Mac Safari's settings can sit beside this window, so the
        // steps keep checking while they're on screen.
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(1))
                await model.checkSafari()
            }
        }
    }

    #if os(macOS)
    private static let intro: LocalizedStringKey = "To set up Instead, turn on its extension in Safari’s settings."
    private static let turnOn: LocalizedStringKey = "Tick the box next to Instead in the left-hand column."
    private static let allow: LocalizedStringKey = "Choose Always Allow on Every Website, so Instead can see which sites you open."
    #else
    private static let intro: LocalizedStringKey = "To set up Instead, turn on its extension in Settings."
    private static let turnOn: LocalizedStringKey = "Turn on the switch at the top of Instead’s page."
    private static let allow: LocalizedStringKey = "Under Permissions, set Other Websites to Allow, so Instead can see which sites you open."
    #endif
}

/// The way to Instead's page in Safari's settings, where it's turned on and
/// given access.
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
                Icon(.gearSix)
            }
        }
        .buttonStyle(ActionButtonStyle(.primary))
    }
}
