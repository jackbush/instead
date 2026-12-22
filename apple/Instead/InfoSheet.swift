import SwiftUI

/// The round (i) at the end of a section's heading, which opens an InfoSheet.
struct InfoButton: View {
    /// What VoiceOver reads.
    let label: String
    let action: () -> Void

    var body: some View {
        Button(label, systemImage: "info", action: action)
            .labelStyle(.iconOnly)
            .fontWeight(.semibold)
            .buttonBorderShape(.circle)
            .controlSize(.large)
            .buttonStyle(.glass)
    }
}

/// Sections to read over the gradient, under a big title.
struct InfoSheet<Content: View>: View {
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    let title: LocalizedStringKey
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    PageTitle(title)
                    content
                }
                .foregroundStyle(palette.ink)
                .column(top: 24)
            }
            .background { GradientBackground() }
            .sheetBar(dismiss: dismiss)
        }
        #if os(macOS)
        .frame(width: 440, height: 600)
        #endif
    }
}

/// The big title at the top of settings and every sheet.
struct PageTitle: View {
    let title: LocalizedStringKey
    init(_ title: LocalizedStringKey) { self.title = title }

    var body: some View {
        Text(title)
            .font(Brand.display(56))
            // Any bigger and a long word breaks in two on a narrow iPhone.
            .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
            .accessibilityAddTraits(.isHeader)
    }
}

extension View {
    /// A sheet's bar: a close button in the top right corner, over text that
    /// blurs as it scrolls under. The Mac puts the button with the sheet's
    /// others, where Escape presses it.
    func sheetBar(dismiss: DismissAction) -> some View {
        #if os(iOS)
        let placement = ToolbarItemPlacement.topBarTrailing
        #else
        let placement = ToolbarItemPlacement.cancellationAction
        #endif
        // The default style can draw a line under the bar.
        return scrollEdgeEffectStyle(.soft, for: .top)
            .toolbar {
                ToolbarItem(placement: placement) {
                    Button(role: .close) { dismiss() }
                }
            }
    }
}

struct BulletList: View {
    let items: [String]
    init(_ items: [String]) { self.items = items }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items, id: \.self) { item in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    // Hanken Grotesk's own bullet is square.
                    Circle()
                        .frame(width: 5, height: 5)
                        .alignmentGuide(.firstTextBaseline) { $0[.bottom] + 3.5 }
                        .accessibilityHidden(true)
                    Text(item)
                }
            }
        }
        .font(Brand.text(17))
    }
}
