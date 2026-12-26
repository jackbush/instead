import SafariServices
import SwiftUI
#if os(iOS)
import Combine
import FamilyControls
import ManagedSettings
#endif

/// The settings and what the app knows about the extension in Safari.
@Observable
final class AppModel {
    static let website = URL(string: "https://jackbush.github.io/instead/")!

    let data = AppData.bundled
    let trends = TrendStore()

    /// The saved settings, or the defaults. The defaults aren't saved until
    /// the user changes something, so settings already made in Safari can
    /// still be adopted (SafariWebExtensionHandler).
    private(set) var lists: Lists
    /// Whether Instead is turned on in Safari; nil until Safari says.
    private(set) var enabled: Bool?
    /// What the extension last reported about its access.
    private(set) var report: Report?
    private var safariConnected = Stage.current != nil || Shared.safariConnected
    /// Whether Safari has been asked yet. Until then the app can't tell if it
    /// should open on home or on settings, unless something is set up.
    private(set) var checked = false

    init() {
        lists = Stage.current?.lists ?? Shared.lists ?? AppData.bundled.defaultLists
        if let stage = Stage.current {
            report = Report(allSites: true, at: .now)
            path = stage.path
            #if os(iOS)
            blocked = stage.blocked
            #endif
            return
        }
        // Settings saved on another device arrive while the app is open.
        NotificationCenter.default.addObserver(forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: Shared.cloud, queue: .main) { _ in
            Task { @MainActor in
                self.syncLists()
                self.trends.refresh()
            }
        }
        #if os(iOS)
        Task {
            for await _ in AuthorizationCenter.shared.$authorizationStatus.values { await checkScreenTime() }
        }
        #endif
    }

    /// The names are also the links that open them, like instead://settings.
    enum Screen: String { case settings, trends }

    /// The screens open on top of home.
    var path: [Screen] = []
    /// Whether home is offering to turn Trends on.
    var turningOnTrends = false

    /// Opens a screen over home. Trends has nothing to show until it's on, so
    /// before that this offers to turn it on.
    func open(_ screen: Screen) {
        turningOnTrends = screen == .trends && trends.tracking == nil
        path = turningOnTrends ? [] : [screen]
    }

    #if os(iOS)
    /// The app or group whose block screen's "Open Instead" brought the user
    /// here, while home can let it through.
    private(set) var blocked: ScreenTime.Request?
    /// What's let through for now, which home counts down.
    private(set) var letThrough = ScreenTime.currentLetThrough

    /// The apps and groups to block.
    var apps = ScreenTime.selection {
        didSet { ScreenTime.selection = apps }
    }
    private var screenTimeOff = false

    /// The first read of the status can say Screen Time was never asked for,
    /// even when it's allowed, so anything but allowed is read again.
    private func checkScreenTime() async {
        let center = AuthorizationCenter.shared
        if center.authorizationStatus != .approved { try? await Task.sleep(for: .seconds(1)) }
        screenTimeOff = center.authorizationStatus != .approved
        // Blocks the apps again if access has just come back.
        if !screenTimeOff { ScreenTime.apply() }
    }

    /// Shows home for an app or group whose block screen sent the user here in
    /// the last five minutes.
    func checkBlocked() {
        checkLetThrough()
        guard let request = ScreenTime.request else { return }
        ScreenTime.request = nil
        if request.at > .now.addingTimeInterval(-5 * 60) {
            blocked = request
            path = []
        }
    }

    /// Takes the countdown down once its time is up.
    func checkLetThrough() {
        Countdown.endFinished()
        letThrough = ScreenTime.currentLetThrough
    }

    /// Home counts down what's just been let through.
    func allowed(_ letThrough: ScreenTime.LetThrough) {
        self.letThrough = letThrough
        closeBlocked()
    }

    /// Shows the countdown, if there's still time on it.
    func openCountdown() {
        checkLetThrough()
        turningOnTrends = false
        closeBlocked()
    }

    /// Blocks what's let through again before its time is up.
    func endCountdown() {
        if let letThrough { ScreenTime.endLetThrough(letThrough.activity) }
        Countdown.endAll()
        letThrough = nil
    }

    /// Leaves home showing, even if settings were open before.
    func closeBlocked() {
        blocked = nil
        path = []
    }
    #endif

    enum Safari { case notSetUp, connected, turnedOff, noAccess }

    /// Whether Instead can redirect in Safari, and if not, why. When Safari
    /// doesn't answer this goes by what the extension last reported.
    var safari: Safari {
        guard safariConnected else { return .notSetUp }
        if enabled == false { return .turnedOff }
        return report?.allSites == true ? .connected : .noAccess
    }

    /// Apps are chosen but iOS isn't blocking them.
    var appsUnblocked: Bool {
        #if os(iOS)
        hasApps && screenTimeOff
        #else
        false
        #endif
    }

    var hasApps: Bool {
        #if os(iOS)
        !apps.applicationTokens.isEmpty || !apps.categoryTokens.isEmpty
        #else
        false
        #endif
    }

    /// Safari or an app has been set up, whether or not it still works. Until
    /// then the app opens on settings.
    var setUp: Bool { safariConnected || hasApps }

    /// Nothing is set up, or something that was has stopped working.
    var broken: Bool { !setUp || safari == .turnedOff || safari == .noAccess || appsUnblocked }

    func refresh() async {
        guard Stage.current == nil else { return }
        syncLists()
        trends.refresh()
        #if os(iOS)
        Task { await checkScreenTime() }
        #endif
        await checkSafari()
    }

    /// Asks Safari whether Instead is on, and reads what the extension last
    /// reported about its access. Safari's answer never comes if its service
    /// isn't running, so after three seconds this gives up and keeps the last
    /// one, and the next check asks again.
    func checkSafari() async {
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
        // Read once Safari has answered, so the two change together.
        report = Shared.report
        if enabled == true, report?.allSites == true, !safariConnected {
            safariConnected = true
            Shared.safariConnected = true
        }
        if !checked {
            // A link may have opened a screen while Safari was being asked.
            if !setUp, path.isEmpty, !turningOnTrends { path = [.settings] }
            checked = true
        }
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
