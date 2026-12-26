import SwiftUI

/// Suggestions dealt in a shuffled order, as the redirect page deals them: each
/// one shows before any repeats, and a new round doesn't start with the last
/// one shown.
struct SuggestionDeck: Codable {
    let suggestions: Suggestions
    private var left: [String] = []
    private(set) var current = ""

    init(_ suggestions: Suggestions, showing: String? = nil) {
        self.suggestions = suggestions
        if let showing { current = showing } else { open() }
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

/// Brand's column from a sixth of the way down, set by eye, to the bottom of the
/// screen, where a sheet has its buttons (Interstitial). It starts higher when it needs
/// more room, and scrolls when even the whole screen isn't enough.
struct LowerColumn<Content: View>: View {
    @Environment(\.palette) private var palette
    @State private var position = ScrollPosition(edge: .top)
    /// Goes back to the top when this changes.
    let shown: String
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Spacer(minLength: 24)
                    VStack(alignment: .leading, spacing: 0) { content }
                        .frame(minHeight: geometry.size.height * 0.827 - Brand.columnSide, alignment: .top)
                        // Scrolls rather than cutting the suggestion short to fit.
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(palette.ink)
                .frame(maxWidth: Brand.columnWidth, alignment: .leading)
                .padding(.horizontal, Brand.columnSide)
                .padding(.bottom, Brand.columnSide)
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

/// A suggestion, in as much space as the tallest one takes, so its top stays
/// where it is whichever one is showing.
struct SuggestionText: View {
    let shown: String
    let all: [String]

    var body: some View {
        // Each suggestion is a text of its own, which fades where it stands. As
        // one text whose words change, a longer suggestion is cropped to the
        // height of the shorter one after it.
        ZStack(alignment: .topLeading) {
            ZStack { ForEach(all, id: \.self) { Text($0) } }.hidden()
            Text(shown)
                .accessibilityAddTraits(.isHeader)
                .id(shown)
                .transition(.opacity)
        }
        .displayText(44)
        .animation(.easeOut(duration: 0.12), value: shown)
    }
}
