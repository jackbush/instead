import SwiftUI

extension View {
    /// On a view that scrolls: once the page scrolls under the status bar, it
    /// fades out there so the two don't overlap, and the gradient behind shows
    /// through. The page carries on under the back button, which floats on top.
    /// Not on the Mac, whose windows have a title bar.
    /// - Parameter height: The status bar's. In here the safe area takes in the
    ///   back button too, so it has to come from outside the navigation stack.
    ///   A binding, because a screen that's open at launch is built before the
    ///   height is known, and isn't built again when it is.
    func statusBarFade(height: Binding<CGFloat>) -> some View {
        modifier(StatusBarFade(height: height))
    }
}

private struct StatusBarFade: ViewModifier {
    @Binding var height: CGFloat
    @State private var scrolled = false

    func body(content: Content) -> some View {
        #if os(iOS)
        content
            // iOS's own fade comes down past the back button.
            .scrollEdgeEffectHidden(true, for: .top)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 8 } action: { _, new in
                scrolled = new
            }
            .mask {
                ZStack {
                    // The time and battery are in the clear part.
                    VStack(spacing: 0) {
                        Color.clear.frame(height: height * 2 / 3)
                        LinearGradient(colors: [.clear, .black], startPoint: .top, endPoint: .bottom)
                            .frame(height: height / 3)
                        Color.black
                    }
                    Color.black
                        .opacity(scrolled ? 0 : 1)
                }
                .ignoresSafeArea()
                .animation(.easeOut(duration: 0.2), value: scrolled)
            }
            .overlay(alignment: .top) {
                // Without this, a tap would reach a control that has faded out
                // behind the status bar.
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {}
                    .frame(height: height)
                    .ignoresSafeArea(edges: .top)
                    .allowsHitTesting(scrolled)
                    .accessibilityHidden(true)
            }
        #else
        content
        #endif
    }
}
