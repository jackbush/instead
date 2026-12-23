import SwiftUI

/// The settings page from src/extension/options.html, kept in the App Group
/// for the extension to fetch. Lines are saved as typed; the extension
/// normalises them.
struct SettingsView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.palette) private var palette
    @State private var showingPacks = false
    @State private var connectingSafari = false
    @Environment(\.dynamicTypeSize) private var textSize
    /// The presets, then nil for Custom, in rows of two, or of one when the text
    /// is too big for two.
    private var siteRows: [[AppData.Preset?]] {
        let boxes = model.data.presets + [nil]
        let columns = textSize.isAccessibilitySize ? 1 : 2
        return stride(from: 0, to: boxes.count, by: columns).map { Array(boxes[$0..<min($0 + columns, boxes.count)]) }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 27) {
                PageTitle("Settings")

                VStack(alignment: .leading, spacing: 40) {
                    section("Sites to use less") {
                        switch model.safari {
                        case .notSetUp: AddButton("Connect Safari") { connectingSafari = true }
                        case .turnedOff: BrokenButton("Instead is off in Safari") { connectingSafari = true }
                        case .noAccess: BrokenButton("Instead can’t see every website") { connectingSafari = true }
                        case .connected: sites
                        }
                    }

                    #if os(iOS)
                    AppsSection()
                    #endif

                    section("Instead, I’d rather", accessory: InfoButton(label: "See what’s in each one") { showingPacks = true }) {
                        ForEach(model.data.packs, id: \.name) { pack in
                            Toggle(pack.label, isOn: model.packBinding(pack))
                        }
                        Toggle("Custom", isOn: model.binding(\.customOn))
                        if model.lists.customOn {
                            HelpText("Add your own, one per line.")
                            LinesField(placeholder: "Water the plants", lines: model.binding(\.custom), autocapitalise: true)
                        }
                    }

                    section("Appearance") {
                        SegmentedBar(options: [(.auto, "Auto"), (.light, "Light"), (.dark, "Dark")], selection: model.binding(\.appearance))
                    }
                }
            }
            .toggleStyle(CheckStyle())
            .foregroundStyle(palette.ink)
            .column(top: 16)
        }
        .scrollDismissesKeyboard(.interactively)
        // The default style can draw a line under the bar.
        .scrollEdgeEffectStyle(.soft, for: .top)
        .sheet(isPresented: $connectingSafari) { InstallView() }
        .sheet(isPresented: $showingPacks) {
            // Every suggestion under its pack's label, like src/page/list.html.
            InfoSheet(title: "Every suggestion") {
                ForEach(model.data.packs, id: \.name) { pack in
                    section(pack.label) {
                        if pack.name == model.data.night.pack { HelpText(model.data.night.note) }
                        BulletList(pack.items.map(AppData.plainText))
                    }
                }
            }
        }
    }

    @ViewBuilder private var sites: some View {
        // A lazy grid would stop drawing its rows beside the back button.
        Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 14) {
            ForEach(siteRows, id: \.first??.name) { row in
                GridRow {
                    ForEach(row, id: \.?.name) { preset in
                        if let preset {
                            Toggle(preset.name, isOn: model.presetBinding(preset))
                        } else {
                            Toggle("Custom", isOn: model.binding(\.otherSitesOn))
                        }
                    }
                }
            }
        }
        if model.lists.otherSitesOn {
            HelpText("Other sites, one per line.")
            LinesField(placeholder: "example.com", lines: model.otherSitesBinding)
        }
        subsection("Exceptions") {
            Toggle("Direct messages", isOn: model.binding(\.allowMessages))
            Toggle("Custom", isOn: model.binding(\.exceptionsOn))
            if model.lists.exceptionsOn {
                HelpText("Sub-pages that are never redirected, one per line.")
                LinesField(placeholder: "reddit.com/r/name", lines: model.binding(\.exceptions))
            }
        }
    }
}

/// Opens the way to set up or add to a section.
struct AddButton: View {
    let title: LocalizedStringKey
    let action: () -> Void
    init(_ title: LocalizedStringKey, action: @escaping () -> Void) { self.title = title; self.action = action }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Icon(.plus)
                Text(title)
            }
        }
        .buttonStyle(GlassPillButtonStyle())
    }
}

/// In place of a section's controls when its access has been lost: what's
/// wrong, and the way to fix it.
struct BrokenButton: View {
    let title: LocalizedStringKey
    let action: () -> Void
    init(_ title: LocalizedStringKey, action: @escaping () -> Void) { self.title = title; self.action = action }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                Icon(.warningCircle)
                Text(title)
                Spacer(minLength: 0)
                Icon(.caretRight)
            }
        }
        .buttonStyle(CutOutButtonStyle())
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
