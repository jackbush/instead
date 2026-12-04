#if os(iOS)
import FamilyControls
import SwiftUI

/// Apps to block, chosen in Apple's picker. iPhone and iPad only.
struct AppsSection: View {
    @Environment(\.palette) private var palette
    @State private var selection = ScreenTime.selection
    @State private var picking = false
    @State private var failed = false

    var body: some View {
        section("Apps to block", help: "Apple keeps the list to itself, so Instead can’t see which apps you chose.") {
            if !selection.applicationTokens.isEmpty || !selection.categoryTokens.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(Array(selection.applicationTokens), id: \.self) { Label($0) }
                    ForEach(Array(selection.categoryTokens), id: \.self) { Label($0) }
                }
                .font(Brand.text(17))
            }
            Button("Choose apps") { Task { await choose() } }
                .buttonStyle(OutlineButtonStyle())
            if failed {
                HelpText("Screen Time didn’t let Instead in. Check Screen Time is on in Settings, then try again.")
            }
        }
        .familyActivityPicker(isPresented: $picking, selection: $selection)
        .onChange(of: selection) { _, new in ScreenTime.selection = new }
    }

    private func choose() async {
        do {
            try await AuthorizationCenter.shared.requestAuthorization(for: .individual)
            failed = false
            picking = true
        } catch {
            failed = true
        }
    }
}
#endif
