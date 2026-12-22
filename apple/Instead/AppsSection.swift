#if os(iOS)
import FamilyControls
import SwiftUI
import UserNotifications

/// Apps to block, chosen in Apple's picker. iPhone and iPad only.
struct AppsSection: View {
    @State private var selection = ScreenTime.selection
    @State private var picking = false
    @State private var failed = false

    var body: some View {
        section("Apps to block") {
            if !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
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
            if failed {
                HelpText("Screen Time didn’t let Instead in. Check Screen Time is on in Settings, then try again.")
            }
        }
        .familyActivityPicker(isPresented: $picking, selection: $selection)
        .onChange(of: selection) { _, new in ScreenTime.selection = new }
    }

    /// A chosen app or category, all of which are blocked. Screen Time draws
    /// its name in the system's text colour, so it's kept in light mode to
    /// stay dark on the palette.
    private func row<L: View>(_ label: L, remove: @escaping () -> Void) -> some View {
        HStack {
            label
                .labelStyle(AppLabelStyle())
                .environment(\.colorScheme, .light)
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
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            failed = false
            // The block screen's "Open Instead" leaves a notification to tap.
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])
            picking = true
        } catch {
            failed = true
        }
    }
}

/// A bigger icon than Label's own, beside its name.
private struct AppLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 14) {
            configuration.icon
                .font(.system(size: 40))
            configuration.title
                .font(Brand.text(19))
        }
    }
}
#endif
