import SwiftUI

/// The settings page from src/extension/options.html, kept in the App Group
/// for the extension to fetch. Lines are saved as typed; the extension
/// normalises them.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    @State private var showingPacks = false
    @Environment(\.dynamicTypeSize) private var textSize
    /// Two columns of sites, or one when the text is too big for two.
    private var siteColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 20), count: textSize.isAccessibilitySize ? 1 : 2)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                ConnectedBanner()
                VStack(alignment: .leading, spacing: 27) {
                    Text("Settings")
                        .font(Brand.display(56))
                        .accessibilityAddTraits(.isHeader)

                    VStack(alignment: .leading, spacing: 40) {
                        section("Sites to use less") {
                            LazyVGrid(columns: siteColumns, alignment: .leading, spacing: 14) {
                                ForEach(model.data.presets, id: \.name) { preset in
                                    Toggle(preset.name, isOn: model.presetBinding(preset))
                                }
                                Toggle("Custom", isOn: model.binding(\.otherSitesOn))
                            }
                            if model.lists.otherSitesOn {
                                HelpText("Other sites, one per line.")
                                LinesField(placeholder: "example.com", lines: model.otherSitesBinding)
                            }
                            subsection("Allow exceptions") {
                                Toggle("Direct messages", isOn: model.binding(\.allowMessages))
                                Toggle("Custom", isOn: model.binding(\.exceptionsOn))
                                if model.lists.exceptionsOn {
                                    HelpText("Sub-pages that are never redirected, one per line.")
                                    LinesField(placeholder: "reddit.com/r/name", lines: model.binding(\.exceptions))
                                }
                            }
                        }

                        #if os(iOS)
                        AppsSection()
                        #endif

                        section("Instead, I’d like to", accessory: InfoButton(label: "See what’s in each one") { showingPacks = true }) {
                            ForEach(model.data.packs, id: \.name) { pack in
                                Toggle(pack.label, isOn: model.packBinding(pack))
                            }
                            Toggle("Custom", isOn: model.binding(\.customOn))
                            if model.lists.customOn {
                                HelpText("Add your own, one per line.")
                                LinesField(placeholder: "Water the plants", lines: model.binding(\.custom), autocapitalise: true)
                            }
                        }
                    }
                }
            }
            .toggleStyle(CheckStyle())
            .foregroundStyle(palette.ink)
            .column(top: 24)
        }
        .statusBarFade()
        .scrollDismissesKeyboard(.interactively)
        .sheet(isPresented: $showingPacks) {
            // Every suggestion under its pack's label, like src/page/list.html.
            InfoSheet(title: "Every suggestion") {
                ForEach(model.data.packs, id: \.name) { pack in
                    section(pack.label) { BulletList(pack.items.map(AppData.plainText)) }
                }
            }
        }
    }
}

/// At the top of settings, which only show while it's true: Safari has
/// Instead on with every website allowed.
struct ConnectedBanner: View {
    @Environment(\.palette) private var palette

    var body: some View {
        HStack(spacing: 8) {
            Image("Check")
                .resizable()
                .frame(width: 14, height: 14)
                .accessibilityHidden(true)
            Text("Safari extension is connected")
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .font(Brand.text(15, .semibold))
        .foregroundStyle(palette.ink)
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
        .glassEffect()
        .environment(\.colorScheme, .light) // as lightGlassButton()
    }
}

/// A settings section: a heading, with any accessory at the far end of its
/// line, then its controls.
func section<Content: View>(_ title: String, accessory: some View = EmptyView(), @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 14) {
        HStack {
            Text(title)
                .font(Brand.text(26, .bold, relativeTo: .title2))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 0)
            accessory
        }
        content()
    }
}

/// Controls that belong to the section they're in, under a smaller heading.
func subsection<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
    VStack(alignment: .leading, spacing: 14) {
        Text(title)
            .font(Brand.text(20, .bold, relativeTo: .title3))
            .accessibilityAddTraits(.isHeader)
        content()
    }
    .padding(.top, 14)
}

/// A line of help under a heading or above a field. A view rather than a
/// help() function, which inside a view's body would call SwiftUI's .help()
/// on the view itself and nest it inside itself forever.
struct HelpText: View {
    let text: String
    init(_ text: String) { self.text = text }
    var body: some View { Text(text).font(Brand.text(16)).opacity(0.85) }
}
