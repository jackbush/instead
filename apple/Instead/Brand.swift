import CoreText
import SwiftUI

/// The colours for one launch, from one random hue, as the pages pick theirs
/// (DESIGN.md: The One Hue Rule). The values come from app.json, so they're
/// the ones okhsl.js computes for the pages.
struct Palette {
    /// app.json lists a hue for each degree of the hue param's range.
    let degree: Int
    var hue: AppData.Hue { AppData.bundled.hues[degree] }

    static func random(from data: AppData) -> Palette {
        Palette(degree: data.hues.indices.randomElement()!)
    }

    /// Another hue at least 30° round the wheel, either way, as the redirect
    /// page's "Suggest something else" moves.
    func next() -> Palette {
        let count = AppData.bundled.hues.count
        let far = (0..<count).filter { abs($0 - degree) >= 30 && count - abs($0 - degree) >= 30 }
        return Palette(degree: far.randomElement() ?? degree)
    }

    var primary: Color { Color(rgb: hue.primaryRGB) }
    var ink: Color { Color(rgb: hue.inkRGB) }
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

    /// Every screen is one column, left-aligned like the pages. On the Mac it
    /// keeps the width of the window it opens in, however big the window gets.
    #if os(macOS)
    static let columnWidth: CGFloat = 392
    #else
    static let columnWidth: CGFloat = 640
    #endif
    static let columnSide: CGFloat = 24
    static let columnTop: CGFloat = 64

    static func display(_ size: CGFloat) -> Font { .custom("Gloock", size: size, relativeTo: .largeTitle) }
    static func text(_ size: CGFloat, _ weight: Font.Weight = .medium, relativeTo style: Font.TextStyle = .body) -> Font {
        .custom("Hanken Grotesk", size: size, relativeTo: style).weight(weight)
    }
}

extension View {
    /// Brand's column: its width, then the page's margins.
    func column(top: CGFloat = Brand.columnTop) -> some View {
        frame(maxWidth: Brand.columnWidth, alignment: .leading)
            .padding(.horizontal, Brand.columnSide)
            .padding(.top, top)
            .padding(.bottom, Brand.columnTop)
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: Background

/// The arc gradient from src/shared/background.js: a circular arc from a
/// random height on the left edge to a random height on the right guides a
/// vertical gradient, secondary above and primary below, mixed in OKLab.
/// Drawn as thin columns, each a linear gradient centred on the arc.
struct GradientBackground: View {
    @Environment(\.palette) private var palette
    @State private var arc = Arc.random()
    private let width = AppData.bundled.params["width"]!.value / 100
    private static let column: CGFloat = 2
    private static let stops = 24

    var body: some View {
        Canvas { context, size in
            let g = arc.geometry(width: size.width, height: size.height)
            let band = width * size.height
            let gradient = Gradient(stops: (0...Self.stops).map { i in
                let t = Double(i) / Double(Self.stops)
                return .init(color: Color(rgb: oklabToSrgb(mix(palette.hue.secondary, palette.hue.primary, t))), location: t)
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

private func mix(_ a: [Float], _ b: [Float], _ t: Double) -> [Double] {
    zip(a, b).map { Double($0) + (Double($1) - Double($0)) * t }
}

/// oklabToLinearSrgb() from okhsl.js, then the sRGB curve, clipped.
private func oklabToSrgb(_ c: [Double]) -> [Double] {
    let l = pow(c[0] + 0.3963377774 * c[1] + 0.2158037573 * c[2], 3)
    let m = pow(c[0] - 0.1055613458 * c[1] - 0.0638541728 * c[2], 3)
    let s = pow(c[0] - 0.0894841775 * c[1] - 1.291485548 * c[2], 3)
    let linear = [
        4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s,
        -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s,
        -0.0041960863 * l - 0.7034186147 * m + 1.707614701 * s,
    ]
    return linear.map { x in
        let v = x <= 0.0031308 ? 12.92 * x : 1.055 * pow(x, 1 / 2.4) - 0.055
        return min(1, max(0, v))
    }
}

/// randomArc() and arcGeometry() from background.js.
struct Arc {
    var left: Double, right: Double, bend: Double, side: Double

    static func random() -> Arc {
        Arc(left: .random(in: 0...1), right: .random(in: 0...1), bend: 1 + .random(in: 0...2), side: Bool.random() ? 1 : -1)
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

// MARK: Controls

/// The primary action: an ink pill with its label cut out, so the gradient
/// shows through the letters.
struct CutOutButtonStyle: ButtonStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Brand.text(17, .semibold, relativeTo: .headline))
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 22)
            .padding(.vertical, 13)
            .foregroundStyle(.black)
            .blendMode(.destinationOut)
            .background(Capsule().fill(palette.ink))
            .compositingGroup()
            .opacity(configuration.isPressed ? 0.75 : 1)
    }
}

/// The secondary action: the same pill as a 1.5pt ink outline.
struct OutlineButtonStyle: ButtonStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Brand.text(17, .semibold, relativeTo: .headline))
            .lineLimit(1)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 22)
            .padding(.vertical, 13)
            .foregroundStyle(palette.ink)
            .background(Capsule().fill(palette.ink.opacity(configuration.isPressed ? 0.12 : 0)))
            .overlay(Capsule().strokeBorder(palette.ink, lineWidth: 1.5))
    }
}

/// The drawn checkbox from options.css: Field White with an ink border, and
/// filled with ink and a white tick when on.
struct CheckStyle: ToggleStyle {
    @Environment(\.palette) private var palette

    func makeBody(configuration: Configuration) -> some View {
        Button { configuration.isOn.toggle() } label: {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 7).fill(configuration.isOn ? palette.ink : .white)
                    RoundedRectangle(cornerRadius: 7).strokeBorder(palette.ink, lineWidth: 1.5)
                    if configuration.isOn {
                        Image(systemName: "checkmark").font(.system(size: 13, weight: .bold)).foregroundStyle(.white)
                    }
                }
                .frame(width: 24, height: 24)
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

/// A list typed one item per line, like the settings page's textareas.
struct LinesField: View {
    @Environment(\.palette) private var palette
    let placeholder: String
    @Binding var lines: [String]
    var autocapitalise = false
    @State private var text = ""

    var body: some View {
        TextField(placeholder, text: $text, axis: .vertical)
            .textFieldStyle(.plain) // the ink border below is the only one
            .lineLimit(2...)
            .font(Brand.text(17))
            .foregroundStyle(palette.ink)
            #if os(iOS)
            .textInputAutocapitalization(autocapitalise ? .sentences : .never)
            #endif
            .autocorrectionDisabled(!autocapitalise)
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 7).fill(.white))
            .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(palette.ink, lineWidth: 1.5))
            .onAppear { text = lines.joined(separator: "\n") }
            // The text stays as typed; only the list it gives is saved, so a
            // half-typed line or a blank one doesn't jump around.
            .onChange(of: text) { _, new in
                let parsed = new.split(whereSeparator: \.isNewline).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                if parsed != lines { lines = parsed }
            }
    }
}
