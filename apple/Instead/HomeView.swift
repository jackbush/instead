import SwiftUI

/// The app's first screen once Safari is connected: a suggestion, and the way
/// to settings.
struct HomeView: View {
    @Environment(AppModel.self) private var model
    @Binding var palette: Palette
    @State private var deck: SuggestionDeck

    init(lists: Lists, palette: Binding<Palette>) {
        _palette = palette
        _deck = State(initialValue: SuggestionDeck(AppData.bundled.suggestions(for: lists)))
    }

    var body: some View {
        @Bindable var model = model
        NavigationStack(path: $model.path) {
            Suggestion(deck: $deck, palette: $palette) {}
                .background { GradientBackground() }
                .toolbar {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Settings", systemImage: "gearshape") { model.path = [.settings] }
                    }
                }
                .lightToolbar()
                .navigationDestination(for: AppModel.Screen.self) { screen in
                    switch screen {
                    case .settings:
                        SettingsView()
                            .background { GradientBackground() }
                            .lightToolbar()
                    }
                }
        }
        // The packs may have changed in settings, or on another device.
        .onChange(of: model.data.suggestions(for: model.lists)) { _, suggestions in
            deck = SuggestionDeck(suggestions)
        }
    }
}

private extension View {
    /// The gradient is light whatever the device's appearance, so the glass
    /// buttons and the status bar over it are too. On the Mac the whole window
    /// is light, and setting it here would paint the title bar white.
    func lightToolbar() -> some View {
        #if os(iOS)
        toolbarColorScheme(.light, for: .navigationBar)
        #else
        self
        #endif
    }
}
