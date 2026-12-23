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
/// page.
struct LowerColumn<Content: View>: View {
    @Environment(\.palette) private var palette
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { geometry in
            VStack(alignment: .leading, spacing: 40) {
                Spacer(minLength: 0)
                content
            }
            .foregroundStyle(palette.ink)
            .frame(maxWidth: Brand.columnWidth, alignment: .leading)
            .padding(.horizontal, Brand.columnSide)
            .padding(.bottom, geometry.size.height * 0.2)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}
