import SafariServices
import SwiftUI
#if os(iOS)
import ManagedSettings
#endif

/// The settings and what the app knows about the extension in Safari.
@Observable
final class AppModel {
    let data = AppData.bundled

    /// The saved settings, or the defaults. The defaults aren't saved until
    /// the user changes something, so settings already made in Safari can
    /// still be adopted (SafariWebExtensionHandler).
    private(set) var lists: Lists
    /// Whether Instead is turned on in Safari; nil until Safari says.
    private(set) var enabled: Bool?
    /// What the extension last reported about its access.
    private(set) var report: Report?
    /// Whether Safari has been asked yet, so the app doesn't show Install for
    /// a moment before settings.
    private(set) var checked = false

    init() {
        lists = Shared.lists ?? AppData.bundled.defaultLists
        // Settings saved on another device arrive while the app is open.
        NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: Shared.cloud, queue: .main) { _ in
            Task { @MainActor in self.syncLists() }
        }
    }

    #if os(iOS)
    /// The app or group whose block screen's "Open Instead" brought the user
    /// here, while its suggestion is showing.
    var blocked: ScreenTime.Request?

    /// Shows the suggestion for an app or group whose block screen sent the user here
    /// in the last five minutes, whether they came by its notification or
    /// opened Instead themselves.
    func checkBlocked() {
        Countdown.endFinished()
        guard let request = ScreenTime.request else { return }
        ScreenTime.request = nil
        if request.at > .now.addingTimeInterval(-5 * 60) { blocked = request }
    }
    #endif

    /// Instead is on and can redirect on every website.
    var ready: Bool { enabled == true && report?.allSites == true }

    func refresh() async {
        syncLists()
        await checkSafari()
    }

    /// Asks Safari whether Instead is on, and reads what the extension last
    /// reported about its access.
    func checkSafari() async {
        report = Shared.report
        #if os(macOS)
        enabled = try? await SFSafariExtensionManager.stateOfSafariExtension(withIdentifier: Shared.safariExtension).isEnabled
        #else
        enabled = try? await SFSafariExtensionManager.stateOfExtension(withIdentifier: Shared.safariExtension).isEnabled
        #endif
        checked = true
    }

    private func syncLists() {
        Shared.sync()
        lists = Shared.lists ?? data.defaultLists
    }

    /// Opens Instead's page in Safari's settings, where it's turned on and
    /// given access.
    func openSafariSettings() {
        Task {
            #if os(macOS)
            try? await SFSafariApplication.showPreferencesForExtension(withIdentifier: Shared.safariExtension)
            #else
            do { try await SFSafariSettings.openExtensionsSettings(forIdentifiers: [Shared.safariExtension]) }
            catch {
                // Instead's own page in Settings is the next nearest place.
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    await UIApplication.shared.open(url)
                }
            }
            #endif
        }
    }

    /// A binding to one setting that saves as it changes.
    func binding<Value>(_ key: WritableKeyPath<Lists, Value>) -> Binding<Value> {
        Binding(get: { self.lists[keyPath: key] }, set: { value in
            self.lists[keyPath: key] = value
            Shared.save(self.lists)
        })
    }

    /// A preset is ticked when all its sites are on the list.
    func presetBinding(_ preset: AppData.Preset) -> Binding<Bool> {
        Binding(get: { preset.sites.allSatisfy(self.lists.sites.contains) }, set: { on in
            var sites = self.lists.sites.filter { !preset.sites.contains($0) }
            if on { sites += preset.sites }
            self.binding(\.sites).wrappedValue = sites
        })
    }

    /// The sites the ticked presets cover, as presetSites() in settings.js.
    private var covered: Set<String> {
        Set(data.presets.filter { $0.sites.allSatisfy(lists.sites.contains) }.flatMap(\.sites))
    }

    /// The sites the ticked presets don't cover, which the Custom field holds.
    var otherSitesBinding: Binding<[String]> {
        Binding(get: { self.lists.sites.filter { !self.covered.contains($0) } }, set: { others in
            let covered = self.covered
            self.binding(\.sites).wrappedValue = self.lists.sites.filter(covered.contains) + others
        })
    }

    /// A pack is ticked unless it's in packsOff.
    func packBinding(_ pack: AppData.Pack) -> Binding<Bool> {
        Binding(get: { !self.lists.packsOff.contains(pack.name) }, set: { on in
            var off = self.lists.packsOff.filter { $0 != pack.name }
            if !on { off.append(pack.name) }
            self.binding(\.packsOff).wrappedValue = off
        })
    }
}
