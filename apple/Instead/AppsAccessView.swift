#if os(iOS)
import FamilyControls
import SwiftUI

/// Shown before the first apps are chosen, or once access has been turned off,
/// to say why iOS is about to ask for Screen Time.
struct AppsAccessView: View {
    /// Called once Screen Time is allowed.
    let onAllowed: () -> Void
    @ObservedObject private var screenTime = AuthorizationCenter.shared
    @State private var asking = false
    @State private var failed = false

    var body: some View {
        Interstitial(
            title: "Connect Screen Time",
            intro: "To block apps, Instead needs access to Screen Time.",
            steps: [
                .init(done: screenTime.authorizationStatus == .approved, text: "Allow Screen Time, so Instead can block apps."),
            ]
        ) {
            Button { Task { await ask() } } label: {
                HStack(spacing: 8) {
                    Text("Allow access")
                    Image(systemName: "hourglass")
                }
            }
            .buttonStyle(CutOutButtonStyle())
            .disabled(asking)
            if failed {
                HelpText("Screen Time didn’t let Instead in. Check Screen Time is on in Settings, then try again.")
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }

    private func ask() async {
        asking = true
        defer { asking = false }
        do {
            try await screenTime.requestAuthorization(for: .individual)
        } catch {
            failed = true
            return
        }
        failed = false
        onAllowed()
    }
}
#endif
