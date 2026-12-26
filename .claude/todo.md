# Todo

1.2.0 is live on Chrome and Firefox. The next release is 1.3.0 for every store, Apple included, with the new gradients, the Home Screen widgets and Patterns. The iPhone app is on TestFlight.

- [ ] **Jack: the copy that quotes “Take me to …”** in `website/index.html` (two places, and a screenshot's description), `website/privacy.html` (two), `store/description.txt` and `store/app-store.md`. The link says “Allow for 10 minutes” from 1.3.0. The screenshots with it need taking again (`npm run images`).
- [ ] **Jack: the copy that quotes “I’m on it”** in `website/index.html` (once, and in a screenshot's description), `store/description.txt` and `store/app-store.md`. The button says “I’ll do this” from 1.3.0, and the README's cover shows the old one.
- [ ] **Jack: the new app icon**, with its own dark and tinted versions, in `/design/icons` (`npm run dev`). AGENTS.md says where its JSON goes. Alternates 1 to 5 can be pinned there, but the app needs a setting before it can use them.
- [ ] **Regenerate `.impeccable/design.json`**, which is older than DESIGN.md.

## iOS Safari version

Built and tested in the iPhone 17 simulator (iOS 26.3): redirect, exceptions, leaving an exception page by in-page navigation, "Allow" in its own tab only, "I'll do this" closing the tab, the first-run welcome, settings from Safari's page menu, and the Allow prompt for site access.

- [ ] **Check the 10-minute let-through expiry** on Safari (`alarms`, `storage.session`). Not waited out in the simulator.

### App Store listing

The record is made in App Store Connect as "Instead: Do Something Real" (bundle ID `io.github.jackbush.instead`). The steps, in order:

- [x] **1. Apple Account.** Two-factor authentication on for the account you'll use.
- [x] **2. Individual or organisation.** Individual is quicker and shows your own name as the seller; an organisation shows a company name but needs a D-U-N-S number and a legal entity.
- [x] **3. Enrol** through the Apple Developer app on the iPhone (the ID check is quicker there) or at developer.apple.com/programs/enroll. $99 a year (£79 in the UK).
- [x] **4. Wait for approval.** Usually a day or two.
- [x] **5. Add the account to Xcode:** Xcode → Settings → Accounts.
- [x] **6. Set the team:** in `apple/Instead.xcodeproj`, Signing & Capabilities, pick the team for both the Instead and Instead Extension targets, with automatic signing on.
- [x] **7. Run it on the iPhone.** Plug it in by cable, trust the Mac, turn on Developer Mode (Settings → Privacy & Security), pick the phone as the run destination and press Run.
- [x] **8. Register the App ID** (`io.github.jackbush.instead`) in the developer account.
- [x] **9. Create the app record** in App Store Connect with the name, bundle ID and an SKU. "Instead" was taken, so it's "Instead: Do Something Real".

- [x] **10. Agreements.** The paid-apps agreement, with banking and tax.
- [x] **11. App Privacy.** Answer "Data Not Collected". Privacy policy URL: the site's `privacy.html`.
- [ ] **12. Listing.** Category, age rating, free pricing and availability, subtitle (30 characters), keywords (100, comma-separated with no spaces, none of "instead", "do", "something", "real", no other apps' names), description, and the support URL. Claude's drafts of the text are in `store/app-store.md`. Jack's copy, in his voice: run it past `jack-voice` and the messaging framework's don't-say list.
- [x] **13. Decide on iPad.** Jack kept it on 2026-12-17: iPhone and iPad (`TARGETED_DEVICE_FAMILY` `1,2`), so the listing needs iPad 13" screenshots too. Tested on the iPad Pro 13-inch simulator: install, settings and the redirect work.
- [x] **14. Encryption and icon.** Add `ITSAppUsesNonExemptEncryption = NO` to the app's Info.plist so uploads stop asking. Flatten `AppIcon.appiconset/universal-icon-1024@1x.png` onto a solid background: it's RGBA, and the App Store rejects icons with alpha.
- [x] **15. Upload.** Product → Archive in Xcode, then Distribute App → App Store Connect.
- [x] **16. Test.** Installed from TestFlight on Jack's iPhone. The specific iPhone checks still open are under The iOS app.
- [ ] **17. Submit for review.** The review notes should say how to turn the extension on, since reviewers sometimes miss that step (drafted in `store/app-store.md`).

### Marketing assets for iOS and Mac

- [ ] **App Store screenshots:** iPhone 6.9" (1320 × 2868) and iPad 13" (2064 × 2752). The suggestion page and settings from 1.2.2 are in `store/apple/`, enough to submit with. The price one (once, no subscription) goes second and is still to make, in Jack's words.
- [ ] **Mac App Store screenshots** (2880 × 1800 or 1440 × 900).
- [ ] **Merge `apple-launch` into main** the day the app is live, since main deploys the site. It has the "Add to Safari" button, the Smart App Banner, and the FAQ copy. The privacy copy is already on main and newer there, so `privacy.html` will conflict: keep main's. Test with `npm run serve`; the store link and banner only work once the app is live.
- [ ] **Store icon and any App Store preview video** (optional), in the brand's colours.

### The iOS app

Decided with Jack on 2026-12-04: a native SwiftUI app; iOS 26.5 minimum; iPhone and iPad; the app owns the settings on iPhone; Screen Time app blocking on iPhone and iPad (Apple granted Family Controls (Distribution) on 2026-12-04, and it ships in Release with the rest); Claude drafts the copy and Jack rewrites it.

- [x] **One source for the brand values.** The gradient's colour offsets, chroma cap and the site presets live in one file in `src/shared`, which the pages and the extension read directly. The build writes the same values, plus the suggestion packs, to a JSON file the app reads.
- [x] **App icon:** format A (the logo, black hand with a white outline) at 80% of the height, on the brand gradient at hue 300, built as an Icon Composer `.icon` so iOS makes the dark, tinted and clear versions. It replaces the PNG with alpha (item 14 above). Later: 20 hues, Jack picks 5 and a default, then a setting for alternate icons.
- [x] **SwiftUI app in the brand:** the arc gradient in OKLab from a random hue (drawn with Canvas, not Metal: the Metal Toolchain isn't installed), Hanken Grotesk and Gloock, ink pills. Light and dark.
- [x] **Connect Safari:** a sheet from settings with two steps, each ticked as Safari reports it, with the live state (`SFSafariExtensionManager`) and a button that opens Instead's page in Settings (`SFSafariSettings.openExtensionsSettings`). In the iOS 27.2 simulators it opens Instead's page on iPhone, but only the General page of Settings on iPad. Site access is reported by the extension, so it shows the last known state. The extension reports when its worker starts, when its access changes, and when the website's connect page opens, which "I’ve done this" does. The page then goes back to the app. It has to be live on the website before the app is released. The app opens on settings until Safari or an app is set up, then on home. If access is lost later, a black button in settings takes the place of that section's controls and opens its setup sheet, and home's settings button gets a black dot.
- [ ] **Connect Safari on iPad:** check on a real iPad whether "Open Settings" opens Instead's page. If it doesn't, the steps need to say Apps → Safari → Extensions → Instead, in the app and in the review notes.
- [x] **"All Websites" is called "Other Websites"** in Settings, because Safari lists `jackbush.github.io` by itself for the connect page. Allowing Other Websites allows both.
- [x] **Settings in the app:** sites, always allowed, suggestions, and apps (iPhone and iPad). They're kept in an App Group. The extension fetches them through its native handler whenever it wakes and copies them into `storage.sync`, so the rest of the extension doesn't change.
- [ ] **Safari's settings page on iOS** shows the access banner and Allow button and links to the app for everything else. Built, not yet seen in Safari.
- [ ] **Screen Time:** Connect Screen Time, which explains the Screen Time prompt before the first apps are chosen (check it on the iPhone: the simulator run stopped at the passcode prompt), the Family Controls picker for apps, a dark iOS-style block screen with the hand, and 10 minutes let through by "Open Instead". The block screen probably can't save the app's name on an iPhone, so without one home has Screen Time draw the name. Built, and in Release builds on iPhone and iPad (the Mac never embeds it). Jack is testing it on his iPhone for at least a week before release. Check there: an app or a group is blocked again when its 10 minutes end, not 15 (Device Activity has a 15-minute minimum, so it's the warning five minutes before the end that blocks it). Up to there, a group works in the simulator.
- [ ] **Turn Screen Time access off and on again on the iPhone:** settings should show "Missing permissions", and the chosen apps should be blocked again once it's back.
- [ ] **Check on the iPhone:** "Open Instead" opens the app straight from the block screen, and a single app's icon fills its box in settings. The simulator lists no single apps.
- [ ] **Look at home from a real block screen on the iPhone:** "Instead of <app>" over the suggestion, with the name in line with the words before it and as heavy, and the countdown after "Allow for 10 minutes", which starts a sixth of the way down. Tapping the Dynamic Island goes back to the countdown, which home shows however it's opened until the time is up, and "I’m finished" ends it and blocks the app again. Allowing a second app blocks the first one again, and so does "I’ll do this" on the second one's suggestion. Leaving a suggestion without tapping anything drops the "Allow" link, and goes back to the countdown if there is one. Checked in the simulator with a made-up app, except for the name Screen Time draws.
- [ ] **Check the widgets on the iPhone:** the first build has to add the App Group and iCloud to the Countdown App ID (automatic signing should). Then StandBy, a new suggestion each morning, and a pack turned off in settings. Built, and works in the simulator (iOS 26.3 and 27.2).
- [ ] **Check the widgets on the Mac:** the first signed build has to add macOS to the Countdown App ID's profile (automatic signing should). Then add both from the desktop's Edit Widgets, try Shuffle, which should change both, turn a pack off in settings, and look at them faded behind a window. Built, and both draw in the Mac's WidgetKit Simulator in light and dark, which doesn't run the button.
- [ ] **"I'll do this" uses `suspend`**, which isn't public API, to go to the Home Screen. If App Review rejects it, take the button off home (`leave()` in `HomeView.swift`).
- [ ] **Look at the new settings screen** on the Mac: the blur under the bar on scroll and "Every suggestion". Checked with very large text on iPhone and iPad, apart from the list of chosen apps.
- [ ] **Larger Text in App Store Connect:** ready to tick for iPhone and iPad once the list of chosen apps has been looked at on the iPhone with the text size right up. The app passes at the largest size, and the extension's pages at 200% Page Zoom, in the iOS 27.2 simulator.
- [ ] **"Allow" on the extension's page** said "Access wasn’t granted" without Safari asking, twice, in the iOS 27.2 simulator (iPhone SE). Check it on the iPhone. If it does the same there, the banner has to send people to Settings.
- [x] **Sleep better:** a pack that's only suggested between 9pm and 5am, when the first two suggestions always come from it. On for everyone. Checked on the web pages and in the iOS 27.2 simulator, by night and by day.
- [ ] **Check the widgets at night** on the iPhone: they should change to a "Sleep better" suggestion around 9pm and to another kind around 5am. Built, not seen.
- [x] **Dark mode:** Appearance at the bottom of settings (Auto, Light, Dark; Auto to start with), in the app and the extension. It syncs with the other settings, and the suggestion page follows it. Both widgets follow the device. Checked in the iOS 27.2 simulator and the preview pages.
- [ ] **Check dark mode** in the real extension in Chrome, Firefox and Safari, and on the "Instead is off" countdown on the iPhone. With Dark chosen on a light iPhone, iOS still shows a white launch screen first.
- [x] **Family Controls (Distribution):** granted on 2026-12-04 and ticked on all four App IDs. The `SCREEN_TIME` flag is gone; Screen Time is built for iOS only, by platform.
- [ ] **Jack rewrites the app's new copy.** Every new string is listed in `apple/COPY.md`.

### Patterns

Called Trends in the code (see AGENTS.md). Decided with Jack on 2026-12-23. Off until the user turns it on. Each interruption and allow is one event in a log, with its time, site or app, and device, so a chart by site or app can come later. The extensions leave events in the App Group's inbox (`Trends.record`), the app collects them and swaps them with the user's private CloudKit database (`TrendLog`), and `TrendStats` does the sums. Whether it's on, and which log is current, is in iCloud key-value storage with the settings.

- [x] The screen, the permission sheet, both charts, export, reset, stop and the (i) sheet. Checked in the iPhone 18 Pro simulator (iOS 27.2) in light and dark, with made-up data.
- [x] Diversions, the big number at the top.
- [ ] **Safari:** open a site on the list, reload the page, then use "Allow for 10 minutes". That should be one interruption and one allow. The worker's side is tested against a stub; it hasn't been run in Safari.
- [ ] **Block screen, on the iPhone:** check it can save the interruption, that closing and reopening a blocked app counts each time, and that an app blocked through a group is saved under its own name. If the block screen can't save, count its buttons in `ShieldActionExtension` instead.
- [ ] **iCloud, on two devices:** events from one show on the other, a reset or stop on one clears the other, and one that was offline during a reset doesn't bring old events back.
- [ ] **Deploy the CloudKit schema** to production in the CloudKit console. TestFlight builds use the live database, so until then their events stay on the device and the app tries again. A debug build has to have saved an event first, so the `TrendEvent` type exists. Live fields can be added to but not renamed or removed.
- [x] **privacy.html** describes Patterns.
- [x] **Look at Patterns** on the Mac. Checked with made-up data on 2026-12-24, with the number on the home button.

### Mac version and iCloud settings sync

Decided by Jack in another session on 2026-12-04. Comes before App Store steps 12–17, which now cover the Mac too (screenshots, listing fields, archive upload).

- The app owns the settings on the Mac too. Safari's settings page shows the access banner and links to the app.
- Ships with iOS 1.0. macOS 26 minimum, same bundle IDs, one universal purchase under "Instead: Do Something Real".
- Safari only on the Mac. Screen Time and the apps section stay iOS-only.
- The iPhone screens in one fixed-width window. The app quits when the window closes.
- Sync through iCloud key-value storage, always on, no setting. Newest save wins. A device joining for the first time takes iCloud's settings.

Signing the Mac build needs this Mac registered as a device in the developer account. Until then it only builds unsigned, without the App Group or iCloud.

Mac
- [x] Add macOS (26.0, no Catalyst) to the app and extension targets. Leave the Screen Time extensions out with platform filters.
- [ ] App Sandbox and the App Group for both (done). Check `group.io.github.jackbush.instead` works on macOS with a provisioning profile.
- [ ] `Shared.swift` imports Foundation, not UIKit (done, and it builds for macOS). Check `Brand.swift` and the gradient on macOS by eye.
- [x] `openSafariSettings` uses `SFSafariApplication.showPreferencesForExtension` on macOS. Mac setup steps and copy, added to `apple/COPY.md`.
- [x] One fixed-width window (a `Window`, so a link reuses it), quit on last window closed, no `AppsSection`. `instead://settings` opens it, checked 2026-12-04. macOS won't open links to an app in a temporary folder, so test builds go in Xcode's usual DerivedData.
- [x] Safari's settings page shows the in-app view on the Mac, checked by Jack 2026-12-04.
- [ ] `LSApplicationCategoryType` in the Mac Info.plist: Productivity for now, Jack picks it in step 12. Check the `.icon` renders on macOS.
- [x] Site access: Safari only grants host permissions the manifest requires (an optional request resolves true and grants nothing), so the Safari build requires every website (`build.sh`). Safari keeps the permission list from when the extension was turned on; after the manifest changed, Instead had to be turned off and on again. Checked 2026-12-04: the extension then reports every website, including sites off the list.
- [ ] Check what a Safari user on 1.2.0 sees after updating to a build that requires every website, on iPhone and Mac. If they have to turn Instead off and on, say so in the release notes.
- [ ] Test on this Mac: test redirect, exceptions, the settings link and site access.
- [ ] The patterns and settings buttons on the suggestion page, in Safari on the Mac: each should open the app on its screen and leave the tab as it was. Checked in the iOS 27.2 simulator.

iCloud sync
- [x] iCloud key-value storage for the app and the extension, with `com.apple.developer.ubiquity-kvstore-identifier` set to `$(TeamIdentifierPrefix)io.github.jackbush.instead`.
- [x] Store `{ lists, savedAt }` under one iCloud key, with `savedAt` beside the lists in the App Group. Each save writes both.
- [x] Reading: a device that has never synced (a "joined" flag in the App Group) takes iCloud's settings. After that the newer `savedAt` wins. Defaults still aren't saved until the user changes something. The extension adopts its own `storage.sync` only when the App Group and iCloud are both empty.
- [ ] The app refreshes on `didChangeExternallyNotification`. `SafariWebExtensionHandler` checks iCloud on each sync, so a change on the iPhone reaches Mac Safari without opening the Mac app (both built). Check early that an extension can read `NSUbiquitousKeyValueStore`; if it can't, stop and ask Jack.
- [x] privacy.html says settings go to the user's own iCloud. Live since 2026-12-23.
- [ ] Test with the Mac build and an iPhone simulator on the same iCloud account: a change each way, a first join replacing a device's settings, and two offline edits where the newer wins.
