import AppIntents
import SwiftUI
import WidgetKit

/// A suggestion on the Home Screen, or the Mac's desktop, with a button that
/// shuffles to another. It follows the device's light and dark mode, whatever
/// Appearance is set to.
struct SuggestionWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "suggestion", provider: SuggestionProvider()) { entry in
            SuggestionWidgetView(shown: entry.shown, monochrome: false)
        }
        .configurationDisplayName("Suggestion")
        .description("Something to do instead.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

/// The same suggestion in black and white.
struct MonochromeSuggestionWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "suggestion-monochrome", provider: SuggestionProvider()) { entry in
            SuggestionWidgetView(shown: entry.shown, monochrome: true)
        }
        .configurationDisplayName("Suggestion, black and white")
        .description("Something to do instead.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge])
    }
}

/// What the widgets are showing. It's kept in the App Group because the system
/// redraws them whenever it likes, and only a shuffle, a new day, or night
/// beginning or ending should change it.
private struct ShownSuggestion: Codable {
    var deck: SuggestionDeck
    var palette: Palette
    var arc = Arc.random()
    var dealtAt = Date.now

    private static let key = "suggestionWidget"

    /// The saved one, or another once its day is over or the suggestions have
    /// changed, as they do when night begins and ends.
    static func current() -> ShownSuggestion {
        let suggestions = AppData.bundled.suggestions(for: Shared.lists ?? AppData.bundled.defaultLists)
        let saved = Shared.defaults.data(forKey: key).flatMap { try? JSONDecoder().decode(ShownSuggestion.self, from: $0) }
        guard var shown = saved, shown.deck.suggestions == suggestions else {
            let new = ShownSuggestion(deck: SuggestionDeck(suggestions), palette: .random(from: .bundled))
            new.save()
            return new
        }
        if !Calendar.current.isDateInToday(shown.dealtAt) { shown.change { $0.open() } }
        return shown
    }

    mutating func change(_ deal: (inout SuggestionDeck) -> Void) {
        deal(&deck)
        palette = palette.next()
        arc = .random()
        dealtAt = .now
        save()
    }

    private func save() {
        Shared.defaults.set(try? JSONEncoder().encode(self), forKey: Self.key)
    }
}

struct ShuffleSuggestion: AppIntent {
    static let title: LocalizedStringResource = "Shuffle"
    static let isDiscoverable = false

    func perform() async throws -> some IntentResult {
        var shown = ShownSuggestion.current()
        shown.change { $0.deal() }
        // The system only reloads the widget that was tapped.
        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }
}

private struct SuggestionProvider: TimelineProvider {
    struct Entry: TimelineEntry {
        let date = Date.now
        let shown: ShownSuggestion
    }

    func placeholder(in context: Context) -> Entry { Entry(shown: .current()) }

    func getSnapshot(in context: Context, completion: @escaping (Entry) -> Void) {
        completion(Entry(shown: .current()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<Entry>) -> Void) {
        let night = AppData.bundled.night
        let next = [0, night.from, night.to]
            .compactMap { Calendar.current.nextDate(after: .now, matching: DateComponents(hour: $0), matchingPolicy: .nextTime) }
            .min()!
        completion(Timeline(entries: [Entry(shown: .current())], policy: .after(next)))
    }
}

private struct SuggestionWidgetView: View {
    let shown: ShownSuggestion
    let monochrome: Bool
    @Environment(\.widgetFamily) private var family
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.widgetRenderingMode) private var renderingMode
    /// False in StandBy and on tinted or clear Home Screens, which take the
    /// gradient away and need light text, and in black and white.
    private var onGradient: Bool { !monochrome && showsBackground && renderingMode == .fullColor }

    private var dark: Bool { colorScheme == .dark }
    private var palette: Palette { shown.palette.dark(dark) }

    private var hasDarkText: Bool {
        !dark && (onGradient || (monochrome && renderingMode == .fullColor))
    }

    private var ink: Color {
        if monochrome { .primary } else if onGradient { palette.ink } else { .white }
    }

    private var glass: GlassCircle {
        if monochrome { GlassCircle(tint: .primary, fill: 0.08, edge: 0.3) } else { GlassCircle(tint: .white, fill: hasDarkText ? 0.4 : 0.15, edge: 1) }
    }

    private var size: CGFloat {
        switch family {
        case .systemSmall: 23
        case .systemMedium: 32
        default: 48
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                // The icon file has a wide margin round the hand.
                HandIcon(size: 34, ink: hasDarkText ? ink : nil)
                    .padding(.horizontal, -7)
                    .padding(.vertical, -5)
                Text("Instead")
                    .font(Brand.display(family == .systemSmall ? 16 : 18))
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Spacer(minLength: 0)
                Button(intent: ShuffleSuggestion()) {
                    Icon(.shuffle, fixed: 16)
                        .frame(width: 32, height: 32)
                        .background { glass }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Shuffle")
            }
            Spacer(minLength: 0)
            Text(shown.deck.current)
                .font(Brand.display(size))
                // Otherwise the letters both suggestions share slide to their new places.
                .contentTransition(.opacity)
                .minimumScaleFactor(0.6)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(ink)
        .containerBackground(for: .widget) {
            if monochrome {
                // iOS 27 lightens a dark widget, most at the top, so black
                // comes out dark grey.
                dark ? Color.black : .white
            } else {
                GradientBackground(arc: shown.arc).environment(\.palette, palette)
            }
        }
    }
}

/// Looks like the app's glass buttons. The system's glass doesn't draw in a
/// widget.
private struct GlassCircle: View {
    let tint: Color
    let fill: Double
    let edge: Double

    var body: some View {
        Circle()
            .fill(tint.opacity(fill))
            .strokeBorder(
                LinearGradient(colors: [tint.opacity(edge), tint.opacity(edge * 0.2), tint.opacity(edge * 0.7)], startPoint: .topLeading, endPoint: .bottomTrailing),
                lineWidth: 1
            )
    }
}
