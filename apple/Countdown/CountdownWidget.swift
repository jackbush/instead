import SwiftUI
import WidgetKit
#if os(iOS)
import ActivityKit
#endif

@main
struct InsteadWidgets: WidgetBundle {
    #if os(macOS)
    /// UIAppFonts in Info.plist does this on iOS.
    init() { Brand.registerFonts() }
    #endif

    var body: some Widget {
        SuggestionWidget()
        MonochromeSuggestionWidget()
        #if os(iOS)
        CountdownWidget()
        #endif
    }
}

#if os(iOS)
/// How long a blocked app has left before it's blocked again.
struct CountdownWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: LetThroughAttributes.self) { context in
            HStack(spacing: 14) {
                HandIcon(size: 36)
                Text(context.isStale ? "Blocked again" : "Blocked again in")
                    .font(.headline)
                Spacer(minLength: 0)
                Clock(context: context, width: 120)
                    .font(.system(.title, design: .rounded, weight: .semibold))
            }
            .foregroundStyle(Color(rgb: context.attributes.inkRGB))
            .padding(18)
            .activityBackgroundTint(Color(rgb: context.attributes.primaryRGB))
            .activitySystemActionForegroundColor(Color(rgb: context.attributes.inkRGB))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HandIcon(size: 36).padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Clock(context: context, width: 100)
                        .font(.system(.title, design: .rounded, weight: .semibold))
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(context.isStale ? "Blocked again" : "Blocked again in")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
            } compactLeading: {
                HandIcon(size: 22)
            } compactTrailing: {
                Clock(context: context, width: 56)
            } minimal: {
                HandIcon(size: 22)
            }
            .keylineTint(Color(rgb: context.attributes.primaryRGB))
        }
    }
}

/// Minutes and seconds to the end, stopping at 0:00.
private struct Clock: View {
    let context: ActivityViewContext<LetThroughAttributes>
    let width: CGFloat

    var body: some View {
        Text(timerInterval: context.attributes.start...context.attributes.end, countsDown: true)
            .monospacedDigit()
            .lineLimit(1)
            .multilineTextAlignment(.trailing)
            // A timer's text is as wide as the longest it could be, which
            // pushes it off the edge of the island unless it's given a width.
            .frame(width: width, alignment: .trailing)
    }
}
#endif

/// Instead's hand, from src/shared/icons: black with a white outline, or white
/// with an outline in `ink` to go with dark text.
struct HandIcon: View {
    let size: CGFloat
    var ink: Color?

    var body: some View {
        if let image = Self.image {
            let hand = image
                .resizable()
                // Tinted Home Screens would fill the hand in with one colour.
                .widgetAccentedRenderingMode(.fullColor)
            Group {
                if let ink {
                    // Screening turns the inverted outline from black to ink
                    // and leaves the white alone.
                    hand
                        .colorInvert()
                        .overlay { ink.blendMode(.screen) }
                        .mask { hand }
                } else {
                    hand
                }
            }
            .frame(width: size, height: size)
        }
    }

    private static var image: Image? {
        guard let file = Bundle.main.path(forResource: "icon-128", ofType: "png") else { return nil }
        #if os(macOS)
        return NSImage(contentsOfFile: file).map(Image.init(nsImage:))
        #else
        return UIImage(contentsOfFile: file).map(Image.init(uiImage:))
        #endif
    }
}
