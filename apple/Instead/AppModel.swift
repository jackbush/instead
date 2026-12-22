import SafariServices
import SwiftUI
#if os(iOS)
import ManagedSettings
#endif

/// The settings and what the app knows about the extension in Safari.
@Observable
final class AppModel {
    static let website = URL(string: "https://jackbush.github.io/instead/")!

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

    enum Screen { case settings }

    /// The screens open on top of home.
    var path: [Screen] = []

    #if os(iOS)
    /// The app or group whose block screen's "Open Instead" brought the user
    /// here, while home can let it through.
    var blocked: ScreenTime.Request?

    /// Shows home for an app or group whose block screen sent the user here in
    /// the last five minutes, whether the block screen or its notification
    /// opened Instead, or they did.
    func checkBlocked() {
        Countdown.endFinished()
        guard let request = ScreenTime.request else { return }
        ScreenTime.request = nil
        if request.at > .now.addingTimeInterval(-5 * 60) {
            blocked = request
            path = []
        }
    }

    /// Leaves home showing, even if settings were open before.
    func closeBlocked() {
        blocked = nil
        path = []
    }
    #endif

    /// Instead is on and can redirect on every website.
    var ready: Bool { enabled == true && report?.allSites == true }

    /// Home shows once Instead is ready, and Connect Safari until then. A
    /// blocked app opens home either way, since Screen Time doesn't need Safari.
    var showsHome: Bool {
        #if os(iOS)
        ready || blocked != nil
        #else
        ready
        #endif
    }

    func refresh() async {
        syncLists()
        await checkSafari()
    }

    /// Asks Safari whether Instead is on, and reads what the extension last
    /// reported about its access. Safari's answer never comes if its service
    /// isn't running, so after three seconds this gives up and keeps the last
    /// one, and the next check asks again.
    func checkSafari() async {
        report = Shared.report
        let answers = AsyncStream<Bool?> { answer in
            Task {
                answer.yield(await Self.askSafari())
                answer.finish()
            }
            Task {
                try? await Task.sleep(for: .seconds(3))
                answer.finish()
            }
        }
        for await answer in answers { enabled = answer }
        checked = true
    }

    private static func askSafari() async -> Bool? {
        #if os(macOS)
        try? await SFSafariExtensionManager.stateOfSafariExtension(withIdentifier: Shared.safariExtension).isEnabled
        #else
        try? await SFSafariExtensionManager.stateOfExtension(withIdentifier: Shared.safariExtension).isEnabled
        #endif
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

    /// Opens the website's connect page in Safari, where the extension runs and
    /// reports its access, since the app can't ask it to. The page then comes
    /// back to the app (website/connect.js). It has to open in Safari even when
    /// another browser is the default.
    func askExtensionToReport() {
        let page = Self.website.appending(path: "connect")
        #if os(macOS)
        guard let safari = NSWorkspace.shared.urlForApplication(withBundleIdentifier: "com.apple.Safari") else { return }
        NSWorkspace.shared.open([page], withApplicationAt: safari, configuration: NSWorkspace.OpenConfiguration())
        #else
        let inSafari = URL(string: "x-safari-\(page.absoluteString)")!
        UIApplication.shared.open(inSafari) { opened in
            if !opened { UIApplication.shared.open(page) }
        }
        #endif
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
