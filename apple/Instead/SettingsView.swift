import SwiftUI

/// The settings page from src/extension/options.html, kept in the App Group
/// for the extension to fetch. Lines are saved as typed; the extension
/// normalises them.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 40) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Settings")
                        .font(Brand.display(56))
                        .accessibilityAddTraits(.isHeader)
                    Status()
                    if !model.ready {
                        OpenSettingsButton()
                    }
                }

                section("Sites to redirect", help: "Subdomains are included.") {
                    ForEach(model.data.presets, id: \.name) { preset in
                        Toggle(preset.name, isOn: model.presetBinding(preset))
                    }
                    Toggle("Custom", isOn: model.binding(\.otherSitesOn))
                    if model.lists.otherSitesOn {
                        HelpText("Other sites, one per line.")
                        LinesField(placeholder: "example.com", lines: model.otherSitesBinding)
                    }
                }

                #if os(iOS)
                AppsSection()
                #endif

                section("Always allowed") {
                    Toggle("Direct messages on redirected sites", isOn: model.binding(\.allowMessages))
                    Toggle("Allow specific pages, like a group or subreddit", isOn: model.binding(\.exceptionsOn))
                    if model.lists.exceptionsOn {
                        HelpText("Pages that are never redirected, one per line.")
                        LinesField(placeholder: "reddit.com/r/name", lines: model.binding(\.exceptions))
                    }
                }

                section("Suggestions", help: "Choose the kinds you’d like.") {
                    ForEach(model.data.packs, id: \.name) { pack in
                        Toggle(pack.name, isOn: model.packBinding(pack))
                    }
                    Toggle("Custom", isOn: model.binding(\.customOn))
                    if model.lists.customOn {
                        HelpText("Add your own, one per line.")
                        LinesField(placeholder: "Water the plants", lines: model.binding(\.custom), autocapitalise: true)
                    }
                }

                Text("Instead is free but you can [buy me a coffee](https://ko-fi.com/jjjack).")
                    .font(Brand.text(15))
            }
            .toggleStyle(CheckStyle())
            .foregroundStyle(palette.ink)
            .frame(maxWidth: 640, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 64)
            .frame(maxWidth: .infinity)
        }
        .scrollDismissesKeyboard(.interactively)
    }
}

/// A settings section: a heading, an optional line of help, then its controls.
func section<Content: View>(_ title: String, help text: String? = nil, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 14) {
        Text(title)
            .font(Brand.text(26, .bold, relativeTo: .title2))
            .accessibilityAddTraits(.isHeader)
        if let text { HelpText(text) }
        content()
    }
}

/// A line of help under a heading or above a field. A view rather than a
/// help() function, which inside a view's body would call SwiftUI's .help()
/// on the view itself and nest it inside itself forever.
struct HelpText: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(Brand.text(16)).opacity(0.85) }
}
