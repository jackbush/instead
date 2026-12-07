#if os(iOS)
import FamilyControls
import ManagedSettings
import SwiftUI

/// Where the block screen's "Open Instead" leads: the redirect page for an
/// app. A suggestion over the gradient, "I'm on it", "Suggest something else",
/// and after five seconds a way into the app for 15 minutes.
struct SuggestionView: View {
    let app: ApplicationToken
    @Environment(AppModel.self) private var model
    @Environment(\.scenePhase) private var scenePhase
    @State private var palette = Palette.random(from: .bundled)
    @State private var suggestions = AppData.bundled.suggestions(for: Shared.lists ?? AppData.bundled.defaultLists)
    /// The suggestions still to show this round, as the page deals them.
    @State private var deck: [Int] = []
    @State private var current = -1
    @State private var offered = false
    @State private var letThrough: ClosedRange<Date>?

    var body: some View {
        GeometryReader { geometry in
            ZStack(alignment: .bottom) {
                GradientBackground()
                VStack(alignment: .leading, spacing: 40) {
                    Spacer(minLength: 0)
                    if let letThrough {
                        countdown(letThrough)
                    } else {
                        Text(current >= 0 ? suggestions[current] : "")
                            .font(Brand.display(44))
                            .accessibilityAddTraits(.isHeader)
                        VStack(spacing: 12) {
                            Button { model.blocked = nil } label: {
                                HStack(spacing: 8) {
                                    Text("I’m on it")
                                    Image(systemName: "checkmark")
                                }
                            }
                            .buttonStyle(CutOutButtonStyle())
                            Button { show(); withAnimation(.easeOut(duration: 0.4)) { palette = palette.next() } } label: {
                                HStack(spacing: 8) {
                                    Text("Suggest something else")
                                    Image(systemName: "shuffle")
                                }
                            }
                            .buttonStyle(OutlineButtonStyle())
                        }
                    }
                }
                .foregroundStyle(palette.ink)
                .frame(maxWidth: Brand.columnWidth, alignment: .leading)
                .padding(.horizontal, Brand.columnSide)
                // The buttons sit a fifth of the way up, as on the page.
                .padding(.bottom, geometry.size.height * 0.2)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                if letThrough == nil {
                    takeMeThere
                        .opacity(offered ? 1 : 0)
                        .padding(.bottom, Brand.columnSide)
                }
            }
        }
        .environment(\.palette, palette)
        .onAppear(perform: show)
        .task {
            try? await Task.sleep(for: .seconds(5))
            withAnimation(.easeOut(duration: 0.4)) { offered = true }
        }
        // Once the app is let through, this screen has done its job.
        .onChange(of: scenePhase) { _, phase in
            if phase == .background, letThrough != nil { model.blocked = nil }
        }
    }

    /// Deals the suggestions in a shuffled order, so each one shows before any
    /// repeats, and a new round doesn't start with the last one shown.
    private func show() {
        if deck.isEmpty {
            deck = suggestions.indices.shuffled()
            if deck.count > 1, deck.first == current { deck.append(deck.removeFirst()) }
        }
        current = deck.removeFirst()
    }

    /// "Take me to <app> for 15 minutes". Screen Time draws the app's name
    /// itself, in the system's text colour, so it's kept in light mode.
    private var takeMeThere: some View {
        Button(action: letAppThrough) {
            HStack(spacing: 5) {
                Text("Take me to")
                Label(app).labelStyle(.titleOnly).environment(\.colorScheme, .light)
                Text("for \(ScreenTime.letThroughMinutes) minutes")
                Image(systemName: "arrow.right")
            }
            .font(Brand.text(17, .semibold, relativeTo: .headline))
            .foregroundStyle(palette.ink)
            .padding(.vertical, 13)
        }
        .disabled(!offered)
    }

    private func letAppThrough() {
        let start = Date.now
        let end = start.addingTimeInterval(TimeInterval(ScreenTime.letThroughMinutes * 60))
        guard ScreenTime.letThrough(app) else { return }
        Countdown.start(until: end, primaryRGB: palette.hue.primaryRGB, inkRGB: palette.hue.inkRGB)
        withAnimation { letThrough = start...end }
    }

    private func countdown(_ range: ClosedRange<Date>) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Blocked again in")
                .font(Brand.text(19))
            Text(timerInterval: range, countsDown: true)
                .font(Brand.display(88))
                .monospacedDigit()
            Text("Go back to it from the Home Screen.")
                .font(Brand.text(19))
        }
    }
}
#endif
