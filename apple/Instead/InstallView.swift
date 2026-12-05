import SwiftUI

/// The first screen: the two things to do in Safari's settings before Instead
/// can work, each ticked as Safari reports it done.
struct InstallView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                VStack(alignment: .leading, spacing: 12) {
                    Text("Install")
                        .font(Brand.display(56))
                        .accessibilityAddTraits(.isHeader)
                    Text(Self.intro)
                        .font(Brand.text(19))
                }

                VStack(alignment: .leading, spacing: 14) {
                    step(done: model.enabled == true, Self.turnOn)
                    step(done: model.report?.allSites == true, Self.allow)
                }
                .font(Brand.text(19))

                VStack(spacing: 12) {
                    OpenSettingsButton()
                    Link(destination: URL(string: "https://jackbush.github.io/instead/privacy.html")!) {
                        HStack(spacing: 8) {
                            Text("Read the privacy policy")
                            Image(systemName: "arrow.up.right")
                        }
                    }
                    .buttonStyle(OutlineButtonStyle())
                }
            }
            .foregroundStyle(palette.ink)
            .column()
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
    private static let allow: LocalizedStringKey = "Under Permissions, set All Websites to Allow, so Instead can see which sites you open."
    #endif

    private func step(done: Bool, _ text: LocalizedStringKey) -> some View {
        Label {
            Text(text)
        } icon: {
            Image(systemName: done ? "checkmark.circle.fill" : "circle")
        }
        .accessibilityValue(done ? "Done" : "Not done")
    }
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
                Image(systemName: "gear")
            }
        }
        .buttonStyle(CutOutButtonStyle())
    }
}
