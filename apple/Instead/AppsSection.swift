#if os(iOS)
import FamilyControls
import SwiftUI

/// Apps to block, chosen in Apple's picker. iPhone and iPad only.
struct AppsSection: View {
    @State private var selection = ScreenTime.selection
    @State private var picking = false
    /// Watched so its status has loaded by the time "Choose apps" is tapped:
    /// the first read says Screen Time was never asked for, even when it's
    /// allowed.
    @ObservedObject private var screenTime = AuthorizationCenter.shared
    @State private var askingAccess = false
    /// Set when access is given, so the picker opens once its sheet has gone.
    @State private var pickNext = false

    var body: some View {
        section("Apps to block") {
            if !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty {
                VStack(alignment: .leading, spacing: 14) {
                    ForEach(Array(selection.applicationTokens), id: \.self) { token in
                        row(Label(token)) { selection.applicationTokens.remove(token) }
                    }
                    ForEach(Array(selection.categoryTokens), id: \.self) { token in
                        row(Label(token)) { selection.categoryTokens.remove(token) }
                    }
                }
            }
            Button { Task { await choose() } } label: {
                Label("Choose apps", systemImage: "plus")
                    .font(Brand.text(17, .semibold, relativeTo: .headline))
                    .frame(maxWidth: .infinity)
            }
            .controlSize(.large)
            .lightGlassButton()
        }
        .sheet(isPresented: $askingAccess, onDismiss: {
            if pickNext { picking = true }
            pickNext = false
        }) {
            AppsAccessView {
                // The sheet can be closed while iOS is still asking.
                guard askingAccess else { return }
                pickNext = true
                askingAccess = false
            }
        }
        .familyActivityPicker(isPresented: $picking, selection: $selection)
        .onChange(of: selection) { _, new in ScreenTime.selection = new }
    }

    /// A chosen app or category, all of which are blocked.
    private func row<L: View>(_ label: L, remove: @escaping () -> Void) -> some View {
        HStack {
            label
                .labelStyle(AppLabelStyle())
            Spacer(minLength: 0)
            Button { withAnimation { remove() } } label: {
                Image(systemName: "xmark")
                    .fontWeight(.semibold)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Remove")
        }
    }

    private func choose() async {
        if await AppsAccessView.isNeeded() { askingAccess = true } else { picking = true }
    }
}

/// The icon and name laid out like CheckStyle's box and label.
private struct AppLabelStyle: LabelStyle {
    @Environment(\.palette) private var palette
    /// The line height of the system font at the size of CheckStyle's label.
    @ScaledMetric(relativeTo: .body) private var line: CGFloat = 20.3

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 12) {
            // The icon has a clear margin and its own rounded corners, so it's
            // drawn bigger than the box, which crops them.
            configuration.icon
                .fixedSize()
                .modifier(ScaledToHeight(height: Box.size * 1.25, anchor: .center))
                .frame(width: Box.size, height: Box.size)
                .clipShape(Box.shape)
                .overlay(Box.shape.strokeBorder(palette.ink, lineWidth: Box.border))
            configuration.title
                .lineLimit(1)
                .fixedSize(horizontal: false, vertical: true)
                .modifier(ScaledToHeight(height: line, anchor: .leading))
                // Screen Time ignores a colour or weight too. Its text is white
                // in dark mode, which multiplies to ink, and a hard shadow
                // thickens it to about the medium weight of the other labels.
                .environment(\.colorScheme, .dark)
                .colorMultiply(palette.ink)
                .shadow(color: palette.ink, radius: 0, x: 0.35)
        }
    }
}

/// Screen Time draws an app's icon and name itself and ignores the font, so
/// they're scaled from the size they come out at.
private struct ScaledToHeight: ViewModifier {
    let height: CGFloat
    let anchor: UnitPoint
    @State private var natural: CGFloat = 0

    func body(content: Content) -> some View {
        content
            .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { natural = $0 }
            .scaleEffect(natural > 0 ? height / natural : 1, anchor: anchor)
            .frame(height: height)
    }
}
#endif
