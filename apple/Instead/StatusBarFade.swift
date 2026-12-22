import SwiftUI

extension View {
    /// On a scroll view: once the page scrolls under the status bar, it fades
    /// out there so the two don't overlap, and the gradient behind shows
    /// through. Not on the Mac, whose windows have a title bar.
    func statusBarFade() -> some View {
        modifier(StatusBarFade())
    }
}

private struct StatusBarFade: ViewModifier {
    @State private var scrolled = false

    func body(content: Content) -> some View {
        #if os(iOS)
        content
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 8 } action: { _, new in
                scrolled = new
            }
            .mask {
                ZStack {
                    // Starts below the status bar, so nothing shows behind it.
                    VStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                            .frame(height: 32)
                        Color.black.ignoresSafeArea(edges: .bottom)
                    }
                    Color.black
                        .ignoresSafeArea()
                        .opacity(scrolled ? 0 : 1)
                }
                .animation(.easeOut(duration: 0.2), value: scrolled)
            }
            .overlay(alignment: .top) {
                // Without this, a tap would reach a control that has faded out
                // behind the status bar.
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {}
                    .ignoresSafeArea(edges: .top)
                    .frame(height: 0)
                    .allowsHitTesting(scrolled)
                    .accessibilityHidden(true)
            }
        #else
        content
        #endif
    }
}
