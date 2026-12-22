#if os(iOS)
import FamilyControls
import SwiftUI
import UserNotifications

/// Shown before the first apps are chosen, to say why iOS is about to ask for
/// Screen Time, and for notifications where "Open Instead" needs them.
struct AppsAccessView: View {
    @Environment(\.dismiss) private var dismiss
    /// Called once Screen Time is allowed and any notifications have been
    /// asked for. Blocking works without them, so refusing them is fine.
    let onAllowed: () -> Void
    @ObservedObject private var screenTime = AuthorizationCenter.shared
    @State private var notifications = false
    @State private var asking = false
    @State private var failed = false

    /// Whether there's anything left to ask for. iOS only asks about
    /// notifications once, so a refusal counts as asked.
    static func isNeeded() async -> Bool {
        guard AuthorizationCenter.shared.authorizationStatus == .approved else { return true }
        guard ScreenTime.needsNotifications else { return false }
        return await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .notDetermined
    }

    var body: some View {
        NavigationStack {
            Interstitial(
                title: "Connect Screen Time",
                intro: ScreenTime.needsNotifications
                    ? "To block apps, Instead needs access to Screen Time and notifications."
                    : "To block apps, Instead needs access to Screen Time.",
                steps: [
                    .init(done: screenTime.authorizationStatus == .approved, text: "Allow Screen Time, so Instead can block apps."),
                ] + (ScreenTime.needsNotifications ? [
                    .init(done: notifications, text: "Allow notifications, so you can unblock an app for \(ScreenTime.letThroughMinutes) minutes."),
                ] : []),
                top: 24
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
            .background { GradientBackground() }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
            }
        }
        // As InfoSheet: the background is light whatever the device's appearance.
        .preferredColorScheme(.light)
        .task {
            notifications = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus == .authorized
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
        if ScreenTime.needsNotifications {
            // The block screen's "Open Instead" leaves a notification to tap.
            notifications = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert])) ?? false
        }
        onAllowed()
    }
}
#endif
