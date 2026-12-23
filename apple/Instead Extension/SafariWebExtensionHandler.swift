import SafariServices
#if os(macOS)
import AppKit
#endif

// The extension's worker sends { type: "sync", lists, allSites } each time it
// wakes, each time its access changes and each time the website's connect page
// opens (src/extension/worker.js). The
// handler records the access the extension has, picks up settings saved on
// other devices, and answers with the settings the app keeps. Until there are
// any here or in iCloud, it adopts the extension's own, so settings made in
// Safari before the app owned them aren't lost.
//
// It also sends { type: "event", kind, site } for each interruption and allow,
// which Trends keeps if it's on, and { type: "betterThings" } for what the
// patterns button says.
class SafariWebExtensionHandler: NSObject, NSExtensionRequestHandling {

    func beginRequest(with context: NSExtensionContext) {
        let item = context.inputItems.first as? NSExtensionItem
        let message = item?.userInfo?[SFExtensionMessageKey] as? [String: Any]

        var reply: [String: Any] = [:]
        #if os(macOS)
        // On the Mac the pages' links open the app through here, as following
        // them would leave Safari with a blank tab.
        if message?["type"] as? String == "open",
           let link = (message?["link"] as? String).flatMap(URL.init), link.scheme == "instead" {
            reply["opened"] = NSWorkspace.shared.open(link)
        }
        #endif
        if message?["type"] as? String == "sync" {
            if let allSites = message?["allSites"] as? Bool {
                Shared.report = Report(allSites: allSites, at: .now)
            }
            Shared.sync()
            if Shared.lists == nil, let theirs = message?["lists"].flatMap(Self.decode) {
                Shared.save(theirs)
            }
            if let lists = Shared.lists, let object = Self.encode(lists) {
                reply["lists"] = object
            }
        }

        if message?["type"] as? String == "event",
           let kind = (message?["kind"] as? String).flatMap(TrendEvent.Kind.init) {
            Trends.record(kind, .site, name: message?["site"] as? String)
        }

        if message?["type"] as? String == "betterThings" {
            reply["text"] = Trends.events.flatMap { Diversions($0).betterThings }
        }

        let response = NSExtensionItem()
        response.userInfo = [SFExtensionMessageKey: reply]
        context.completeRequest(returningItems: [response], completionHandler: nil)
    }

    private static func decode(_ object: Any) -> Lists? {
        guard let data = try? JSONSerialization.data(withJSONObject: object) else { return nil }
        return try? JSONDecoder().decode(Lists.self, from: data)
    }

    private static func encode(_ lists: Lists) -> Any? {
        guard let data = try? JSONEncoder().encode(lists) else { return nil }
        return try? JSONSerialization.jsonObject(with: data)
    }
}
