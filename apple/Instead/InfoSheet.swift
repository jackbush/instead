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
            .lightGlassButton()
    }
}

/// Sections to read over the gradient. The bar at the top is the system's, so
/// its close button is Liquid Glass like the title.
struct InfoSheet<Content: View>: View {
    @Environment(\.palette) private var palette
    @Environment(\.dismiss) private var dismiss
    let title: String
    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 40) {
                    #if os(macOS)
                    // A sheet on the Mac has no title bar.
                    Text(title)
                        .font(Brand.display(44))
                        .accessibilityAddTraits(.isHeader)
                    #endif
                    content
                }
                .foregroundStyle(palette.ink)
                .column(top: 24)
            }
            .background { GradientBackground() }
            .navigationTitle(title)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                #if os(iOS)
                ToolbarItem(placement: .principal) {
                    Text(title)
                        .font(Brand.text(17, .semibold, relativeTo: .headline))
                        .foregroundStyle(palette.ink)
                        .padding(.horizontal, 18)
                        .frame(height: 44)
                        // Keeps it readable over the text scrolling behind.
                        .glassEffect()
                        .accessibilityAddTraits(.isHeader)
                }
                #endif
            }
            #if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
            #endif
        }
        // The background is light whatever the device's appearance, so the
        // glass over it is too.
        .preferredColorScheme(.light)
        #if os(macOS)
        .frame(width: 440, height: 600)
        #endif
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
