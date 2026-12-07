#if os(iOS)
import FamilyControls
import SwiftUI
import UserNotifications

/// Apps to block, chosen in Apple's picker. iPhone and iPad only.
struct AppsSection: View {
    @Environment(\.palette) private var palette
    @State private var selection = ScreenTime.selection
    @State private var off = ScreenTime.off
    @State private var picking = false
    @State private var failed = false

    var body: some View {
        section("Apps to block") {
            if !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(Array(selection.applicationTokens), id: \.self) { token in
                        row(Label(token), isOn: on(token, in: \.applicationTokens))
                    }
                    ForEach(Array(selection.categoryTokens), id: \.self) { token in
                        row(Label(token), isOn: on(token, in: \.categoryTokens))
                    }
                }
            }
            Button("Choose apps") { Task { await choose() } }
                .buttonStyle(OutlineButtonStyle())
            if failed {
                HelpText("Screen Time didn’t let Instead in. Check Screen Time is on in Settings, then try again.")
            }
        }
        .familyActivityPicker(isPresented: $picking, selection: $selection)
        .onChange(of: selection) { _, new in
            // Taken out in the picker, an app stops being switched off too.
            off.applicationTokens.formIntersection(new.applicationTokens)
            off.categoryTokens.formIntersection(new.categoryTokens)
            ScreenTime.selection = new
        }
        .onChange(of: off) { _, new in ScreenTime.off = new }
    }

    /// Whether a chosen app or category is shielded.
    private func on<T: Hashable>(_ token: T, in tokens: WritableKeyPath<FamilyActivitySelection, Set<T>>) -> Binding<Bool> {
        Binding(
            get: { !off[keyPath: tokens].contains(token) },
            set: { if $0 { off[keyPath: tokens].remove(token) } else { off[keyPath: tokens].insert(token) } }
        )
    }

    /// A chosen app or category. Screen Time draws its name in the system's
    /// text colour, so it's kept in light mode to stay dark on the palette.
    private func row<L: View>(_ label: L, isOn: Binding<Bool>) -> some View {
        Toggle(isOn: isOn) {
            label
                .labelStyle(AppLabelStyle())
                .environment(\.colorScheme, .light)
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
