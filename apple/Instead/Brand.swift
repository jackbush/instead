import CoreText
import SwiftUI
import WidgetKit

/// The colours for one launch, from one random hue, as the pages pick theirs
/// (DESIGN.md: The One Hue Rule). The values come from app.json, so they're
/// the ones okhsl.js computes for the pages.
struct Palette: Codable, Equatable {
    /// app.json lists a hue for each degree of the hue param's range.
    let degree: Int
    /// Set for the screen it's drawn on, so not saved with the hue.
    private(set) var dark = false
    private enum CodingKeys: CodingKey { case degree }

    var colours: AppData.Colours {
        let hue = AppData.bundled.hues[degree]
        return dark ? hue.dark : hue.light
    }

    /// The same hue in light or dark.
    func dark(_ dark: Bool) -> Palette {
        var palette = self
        palette.dark = dark
        return palette
    }

    static func random(from data: AppData) -> Palette {
        Palette(degree: data.hues.indices.randomElement()!)
    }

    /// Another hue at least 30° round the wheel, either way, as the redirect
    /// page's "Shuffle" moves.
    func next() -> Palette {
        let count = AppData.bundled.hues.count
        let far = (0..<count).filter { abs($0 - degree) >= 30 && count - abs($0 - degree) >= 30 }
        return Palette(degree: far.randomElement() ?? degree)
    }

    var primary: Color { Color(rgb: colours.primaryRGB) }
    var ink: Color { Color(rgb: colours.inkRGB) }
    /// White, or black in dark: ticks and labels on ink.
    var plain: Color { dark ? .black : .white }
}

extension Appearance {
    /// The colour scheme to ask for; nil follows the device.
    var colorScheme: ColorScheme? {
        switch self {
        case .auto: nil
        case .light: .light
        case .dark: .dark
        }
    }

    #if os(macOS)
    /// The same for the whole app on the Mac.
    var nsAppearance: NSAppearance? {
        switch self {
        case .auto: nil
        case .light: NSAppearance(named: .aqua)
        case .dark: NSAppearance(named: .darkAqua)
        }
    }
    #endif
}

private struct PaletteKey: EnvironmentKey {
    static let defaultValue = Palette.random(from: .bundled)
}

extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

// MARK: Type

/// Gloock for anything read from across the room, Hanken Grotesk for the
/// rest. The app bundles the pages' own font files (src/shared/fonts).
enum Brand {
    static func registerFonts() {
        for url in Bundle.main.urls(forResourcesWithExtension: "woff2", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }

    #if os(macOS)
    /// The narrowest the window goes, and the width it opens at.
    static let windowWidth: CGFloat = 528
    /// Narrower than the window, which shows either side of a sheet.
    static let sheetSize = CGSize(width: 440, height: 600)
    #endif

    /// Every screen is one column, left-aligned like the pages. On the Mac it
    /// keeps the width of the window it opens in, and stays in the middle of a
    /// bigger one.
    #if os(macOS)
    static let columnWidth = windowWidth - 2 * columnSide
    static let columnAlignment = Alignment.center
    #else
    static let columnWidth: CGFloat = 640
    static let columnAlignment = Alignment.leading
    #endif
    static let columnSide: CGFloat = 24
    static let columnTop: CGFloat = 64

    static func display(_ size: CGFloat) -> Font { .custom("Gloock", size: size, relativeTo: .largeTitle) }
    static func text(_ size: CGFloat, _ weight: Font.Weight = .medium, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Hanken Grotesk", size: size, relativeTo: style).weight(weight)
    }
}

extension View {
    /// Text grows to a little over twice the usual size. Past that a line only
    /// has room for a word or two. Sheets don't inherit it from the window, so
    /// they set it too.
    func cappedTextSize() -> some View { dynamicTypeSize(...DynamicTypeSize.accessibility3) }

    /// Gloock at a size that's big to begin with, so it stops growing at the
    /// largest ordinary text size. Any bigger and a long word breaks in two on a
    /// narrow iPhone.
    func displayText(_ size: CGFloat) -> some View {
        font(Brand.display(size)).dynamicTypeSize(...DynamicTypeSize.xxxLarge)
    }

    /// Brand's column: its width, then the page's margins.
    func column(top: CGFloat = Brand.columnTop) -> some View {
        frame(maxWidth: Brand.columnWidth, alignment: .leading)
            .padding(.horizontal, Brand.columnSide)
            .padding(.top, top)
            .padding(.bottom, Brand.columnTop)
            .frame(maxWidth: .infinity, alignment: Brand.columnAlignment)
    }
}

// MARK: Background

/// The arc gradient from src/shared/background.js: a circular arc from a
/// random height on the left edge to a random height on the right guides a
/// vertical gradient, secondary above and primary below, through the stops
/// app.json mixes in OKLCH.
/// Drawn as thin columns, each a linear gradient centred on the arc.
struct GradientBackground: View {
    @Environment(\.palette) private var palette
    @State private var arc: Arc
    private let width = AppData.bundled.params["width"]!.value / 100
    private static let column: CGFloat = 2

    init(arc: Arc = .random()) { _arc = State(initialValue: arc) }

    var body: some View {
        Canvas { context, size in
            let g = arc.geometry(width: size.width, height: size.height)
            let band = width * size.height
            let stops = palette.colours.gradient
            let gradient = Gradient(stops: stops.indices.map { i in
                .init(color: Color(rgb: stops[i]), location: Double(i) / Double(stops.count - 1))
            })
            var x: CGFloat = 0
            while x < size.width {
                let dx = x + Self.column / 2 - g.center.x
                let arcY = g.center.y + g.branch * sqrt(max(g.radius * g.radius - dx * dx, 0))
                context.fill(
                    Path(CGRect(x: x, y: 0, width: Self.column + 0.5, height: size.height)),
                    with: .linearGradient(gradient, startPoint: CGPoint(x: x, y: arcY - band / 2), endPoint: CGPoint(x: x, y: arcY + band / 2))
                )
                x += Self.column
            }
        }
        .background(palette.primary)
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// randomArc() and arcGeometry() from background.js.
struct Arc: Codable {
    var left: Double, right: Double, bend: Double, side: Double

    /// Drawn every time instead of a random one, for screenshots.
    static var fixed: Arc?

    static func random() -> Arc {
        fixed ?? Arc(left: .random(in: 0...1), right: .random(in: 0...1), bend: 1 + .random(in: 0...2), side: Bool.random() ? 1 : -1)
    }

    // Circle through (0, yL) and (w, yR). Both ends must sit on the same half
    // of the circle so the arc spans the full width as one curve; grow the
    // radius until they do.
    func geometry(width w: Double, height h: Double) -> (center: CGPoint, radius: Double, branch: Double) {
        guard w > 0, h > 0 else { return (.zero, 1, 1) }
        let yL = left * h, yR = right * h
        let dy = yR - yL
        let chord = hypot(w, dy)
        let nx = -dy / chord, ny = w / chord
        var r = bend * chord / 2
        while true {
            let off = side * sqrt(r * r - (chord / 2) * (chord / 2))
            let cx = w / 2 + nx * off, cy = (yL + yR) / 2 + ny * off
            if side > 0 ? cy > max(yL, yR) : cy < min(yL, yR) {
                return (CGPoint(x: cx, y: cy), r, -side)
            }
            r *= 1.1
        }
    }
}

// MARK: Bars

#if os(macOS)
extension View {
    /// A row of buttons at the top of a page or sheet, over text that blurs as
    /// it scrolls under. A toolbar would put them in the window's title bar, or
    /// in a grey strip along the bottom of a sheet.
    func pageBar(top: CGFloat = 12, bottom: CGFloat = 12, @ViewBuilder _ buttons: () -> some View) -> some View {
        safeAreaBar(edge: .top) {
            HStack(spacing: 8, content: buttons)
                .padding(.horizontal, Brand.columnSide)
                .padding(.top, top)
                .padding(.bottom, bottom)
        }
    }
}
#endif

// MARK: Controls

/// A Phosphor icon from Icons.xcassets, in the colour of the text around it.
/// It says nothing to VoiceOver, so a button with only an icon needs a label.
struct Icon: View {
    private let image: ImageResource
    private let fixed: CGFloat?
    @ScaledMetric private var scaled: CGFloat

    /// Grows with the text size.
    init(_ image: ImageResource, size: CGFloat = 19) {
        self.image = image
        fixed = nil
        _scaled = ScaledMetric(wrappedValue: size)
    }

    /// Stays the same, for a box that does too.
    init(_ image: ImageResource, fixed: CGFloat) {
        self.image = image
        self.fixed = fixed
        _scaled = ScaledMetric(wrappedValue: fixed)
    }

    var body: some View {
        let size = fixed ?? scaled
        Image(image)
            .resizable()
            .frame(width: size, height: size)
            // Sits on a line of text with its middle at the middle of the
            // capitals.
            .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + size * 0.3 }
            .accessibilityHidden(true)
    }
}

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

/// The checkbox's square, which app icons and text fields share, and the app
/// icons' ink border.
enum Box {
    static let size: CGFloat = 24
    static let shape = RoundedRectangle(cornerRadius: 7)
    static let border: CGFloat = 1.5
}

/// The buttons that do what a screen is for, in the system's glass. The primary
/// one is tinted with ink, and the secondary one is plain.
struct ActionButtonStyle: PrimitiveButtonStyle {
    enum Kind { case primary, secondary }
    @Environment(\.palette) private var palette
    private let kind: Kind
    init(_ kind: Kind) { self.kind = kind }

    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label
                .modifier(ActionLabel())
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 22)
                .foregroundStyle(kind == .primary ? palette.primary : palette.ink)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.tint(kind == .primary ? palette.ink : nil).interactive(), in: .capsule)
    }
}

/// The type and height of a button's label, with or without a pill round it, so
/// a link lines up with the buttons it's under.
struct ActionLabel: ViewModifier {
    func body(content: Content) -> some View {
        content
            .font(Brand.text(17, .semibold, relativeTo: .headline))
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.vertical, 13)
    }
}

/// A button's words with an icon after them. The icon goes when the two don't
/// fit on one line, so big text has the whole width before it wraps.
struct IconLabel: View {
    let title: LocalizedStringKey
    let icon: ImageResource
    init(_ title: LocalizedStringKey, _ icon: ImageResource) { self.title = title; self.icon = icon }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                Text(title)
                Icon(icon)
            }
            Text(title).lineLimit(2).multilineTextAlignment(.center)
        }
    }
}

/// One of a list of actions that are all as important as each other: the same
/// pill in the system's glass.
struct GlassPillButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label
                .font(Brand.text(17, .semibold, relativeTo: .headline))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .frame(maxWidth: .infinity)
        }
        .controlSize(.large)
        .buttonStyle(.glass)
    }
}

/// A round glass button, the size of the ones the toolbar makes, or a pill as
/// tall when its label is wide.
struct RoundButtonStyle: PrimitiveButtonStyle {
    @Environment(\.palette) private var palette
    #if os(iOS)
    private static let size: CGFloat = 44
    #else
    private static let size: CGFloat = 36
    #endif

    func makeBody(configuration: Configuration) -> some View {
        Button(role: configuration.role, action: configuration.trigger) {
            configuration.label
                .foregroundStyle(palette.ink)
                .frame(minWidth: Self.size)
                .frame(height: Self.size)
                .contentShape(.capsule)
        }
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
    }
}

/// The drawn checkbox from options.css, in glass, and filled with ink and a
/// white tick (black in dark) when on.
struct CheckStyle: ToggleStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                ZStack {
                    Box.shape.fill(configuration.isOn ? palette.ink : .clear)
                    if configuration.isOn {
                        Icon(.check, fixed: 16).foregroundStyle(palette.plain)
                    }
                }
                .frame(width: Box.size, height: Box.size)
                .glassEffect(.regular, in: Box.shape)
                .alignmentGuide(.firstTextBaseline) { $0[VerticalAlignment.center] + 6 }
                configuration.label
                    .font(Brand.text(17))
                    .foregroundStyle(palette.ink)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

/// One choice of a few: a glass bar with a line between its segments, and the
/// chosen one filled with ink.
struct SegmentedBar<Value: Hashable>: View {
    @Environment(\.palette) private var palette
    let options: [(value: Value, title: String)]
    @Binding var selection: Value

    var body: some View {
        HStack(spacing: 0) {
            ForEach(options, id: \.value) { option in
                let chosen = option.value == selection
                Button { selection = option.value } label: {
                    Text(option.title)
                        .font(Brand.text(16, .semibold, relativeTo: .headline))
                        .lineLimit(1)
                        .minimumScaleFactor(0.5)
                        .foregroundStyle(chosen ? palette.plain : palette.ink)
                        .padding(.horizontal, 4)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity, minHeight: 44) // Apple's minimum to tap
                        .background(chosen ? palette.ink : .clear)
                        .overlay(alignment: .leading) {
                            if option.value != options.first?.value {
                                palette.ink.opacity(0.25).frame(width: 1)
                            }
                        }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(chosen ? .isSelected : [])
            }
        }
        .clipShape(Capsule())
        .glassEffect(.regular, in: .capsule)
    }
}

/// A list typed one item per line, like the settings page's textareas.
struct LinesField: View {
    @Environment(\.palette) private var palette
    let placeholder: String
    @Binding var lines: [String]
    var autocapitalise = false
    @State private var text = ""

    var body: some View {
        TextField(placeholder, text: $text, prompt: Text(placeholder).foregroundStyle(palette.ink.opacity(0.7)), axis: .vertical)
            .textFieldStyle(.plain) // the glass below is its only edge
            .lineLimit(2...)
            .font(Brand.text(17))
            .foregroundStyle(palette.ink)
            #if os(iOS)
            .textInputAutocapitalization(autocapitalise ? .sentences : .never)
            #endif
            .autocorrectionDisabled(!autocapitalise)
            .padding(12)
            .glassEffect(.regular, in: Box.shape)
            .onAppear { text = lines.joined(separator: "\n") }
            // The text stays as typed; only the list it gives is saved, so a
            // half-typed line or a blank one doesn't jump around.
            .onChange(of: text) { _, new in
                let parsed = new.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                if parsed != lines { lines = parsed }
            }
    }
}
