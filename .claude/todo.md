# Todo

The store listings are in review: do not change manifest permissions or the version until that ends.

- [ ] **Turn on the Pages workflow.** Settings → Pages → Source: "GitHub Actions", after `.github/workflows/pages.yml` is on main.
- [ ] **Block framing in the manifest once the store review ends.** `frame-ancestors 'none'` in `content_security_policy.extension_pages` was tested in Chrome 157 and Firefox 160: it blocks framed copies and the redirect still works. `use_dynamic_url` breaks the redirect as the rules are built today, so leave it off.
- [ ] **Regenerate `.impeccable/design.json`**, which is older than DESIGN.md.

## iOS Safari version

Built and tested in the iPhone 17 simulator (iOS 26.3): redirect, exceptions, leaving an exception page by in-page navigation, "Take me to" in its own tab only, "I'm on it" closing the tab, the first-run welcome, settings from Safari's page menu, and the Allow prompt for site access.

- [ ] **Check the 15-minute let-through expiry** on Safari (`alarms`, `storage.session`). Not waited out in the simulator.
- [ ] **Run it on a real iPhone.** Needs a development team under Signing & Capabilities in `apple/Instead.xcodeproj`.
- [ ] **App Store listing**, screenshots and the $99 developer account.
- [ ] **Keep `MARKETING_VERSION` in the Xcode project in step with `manifest.json`** until something derives one from the other.
