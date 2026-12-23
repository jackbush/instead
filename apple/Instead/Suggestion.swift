import SwiftUI

/// Suggestions dealt in a shuffled order, as the redirect page deals them: each
/// one shows before any repeats, and a new round doesn't start with the last
/// one shown.
struct SuggestionDeck: Codable {
    let suggestions: Suggestions
    private var left: [String] = []
    private(set) var current = ""

    init(_ suggestions: Suggestions) {
        self.suggestions = suggestions
        open()
    }

    /// Deals the first suggestion someone sees as they arrive. If there are
    /// openers, it starts a new round with two of them.
    mutating func open() {
        guard !suggestions.openers.isEmpty else { return deal() }
        var first = suggestions.openers.shuffled()
        if first.count > 1, first.first == current { first.append(first.removeFirst()) }
        first = Array(first.prefix(2))
        left = first + suggestions.all.shuffled().filter { !first.contains($0) }
        deal()
    }

    mutating func deal() {
        if left.isEmpty {
            left = suggestions.all.shuffled()
            if left.count > 1, left.first == current { left.append(left.removeFirst()) }
        }
        current = left.removeFirst()
    }
}

/// Brand's column, ending a fifth of the way up the screen, as on the redirect
/// page. A footer goes in the space below, at the bottom of the screen. When they
/// don't all fit, the column scrolls.
struct LowerColumn<Content: View, Footer: View>: View {
    @Environment(\.palette) private var palette
    @State private var position = ScrollPosition(edge: .top)
    /// Goes back to the top when this changes.
    let shown: String
    @ViewBuilder let content: Content
    @ViewBuilder let footer: Footer

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Spacer(minLength: 24)
                    VStack(alignment: .leading, spacing: 40) { content }
                        // Scrolls rather than cutting the suggestion short to fit.
                        .fixedSize(horizontal: false, vertical: true)
                    // The stack keeps the space when there's no footer.
                    ZStack { footer }
                        .frame(maxWidth: .infinity, minHeight: geometry.size.height * 0.2, alignment: .bottom)
                }
                .foregroundStyle(palette.ink)
                .frame(maxWidth: Brand.columnWidth, alignment: .leading)
                .padding(.horizontal, Brand.columnSide)
                .frame(maxWidth: .infinity, minHeight: geometry.size.height)
            }
            .scrollPosition($position)
            .scrollBounceBehavior(.basedOnSize)
            // The default style can draw a line under the bar.
            .scrollEdgeEffectStyle(.soft, for: .top)
        }
        .onChange(of: shown) { withAnimation { position.scrollTo(edge: .top) } }
    }
}
