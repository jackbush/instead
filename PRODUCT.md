# Product

<!-- impeccable:product-schema 1 -->

## Platform

web

## Users

People who reflexively open social feeds (Facebook, Instagram, Reddit, TikTok) on a computer, iPhone or iPad and want a gentler nudge than a blocker.

## Product Purpose

Instead is an extension for Chrome and Firefox, and an iPhone, iPad and Mac app that does the same in Safari. Opening a site on the user's list lands them on a page with one large suggestion of something fun, free and fulfilling to do instead. "I'll do this" closes the tab, another suggestion is a click away, and after five seconds an "Allow for 10 minutes" link lets that tab through for 10 minutes. On iPhone and iPad the app also blocks the apps the user chooses, with a screen whose "Open Instead" button leads to a suggestion. Success is the user choosing the suggestion more often than the feed.

## Positioning

Blockers say no. Instead suggests something better and leaves the choice with you. The extensions are free, it's all open source, and no data is collected.

## Operating Context

- The suggestion page (`suggestion.html`) is shared by the extension and the website, where `/design/gradients` shows it in a frame and `/design/home` runs it as the extension does.
- The toolbar button opens a suggestion, or the settings when the extension still needs access to a site.
- Settings open from the cog on the suggestion page, in the same tab, with a back button: sites to redirect (one-click presets, plus Custom for any others), always-allowed pages (direct messages, plus specific pages), and suggestions (packs, plus Custom for the user's own), each extra field behind its own checkbox, saved as you go. The first install opens a welcome page with the same choices and a Done button.
- The app opens on a suggestion, with Patterns and settings at the top, or on settings until Safari or an app is set up. Safari shows the same suggestion page as Chrome and Firefox.
- A blocked app shows Apple's block screen first, since only the app can show a suggestion. One app is let through at a time, with a countdown in the Dynamic Island and in Instead.
- Patterns charts how often Instead got in the way and how often the user went anyway. It's in the app only, and off until it's turned on.
- Widgets for the Home Screen and the Mac's desktop have a new suggestion each day, in colour or black and white.
- The website is a static GitHub Pages site at jackbush.github.io/instead/.

## Capabilities and Constraints

- Redirects happen inside the browser before the site loads. Chrome and Firefox only ask for access to the listed sites; Safari has to ask for every website, but Instead only acts on the listed ones.
- Blocking apps is iPhone and iPad only, through Apple's Screen Time. Apple's picker gives the app a token for each one, which it can't read, and the choice stays on that device.
- The app needs iOS or iPadOS 26.5, or macOS 26.
- No server, no analytics, no data collected. The extensions keep settings in browser storage, which syncs only through the browser's own sync. The app keeps settings and Patterns on the device and in the user's own iCloud.
- Store listings: Firefox Add-ons (addons.mozilla.org/en-GB/firefox/addon/instead-do-this/) and Chrome Web Store (ID pjlabllieiaoigjcolbkjafijbgomeoh), both live. The app is on TestFlight, and its App Store name is "Instead: Do Something Better".
- MIT licensed; source on GitHub at jackbush/instead.

## Brand Commitments

- Name: Instead. Tagline: "Fun, free and fulfilling activities to do instead of falling into a screen."
- Suggestions follow [SUGGESTIONS.md](SUGGESTIONS.md): a short, free, finite thing to do now, starting with a verb ("Find a leaf and draw it").
- Every load and every new suggestion brings a new hue; the change of colour is part of the product.
- Logo: Phosphor hand-palm, black with a white outline. The app icon is the same hand on a gradient, with its own light, dark, clear and tinted versions in `website/design/icons.json`.

## Evidence on Hand

- The product itself, live (`suggestion.html`), its renders from `scripts/capture-images.mjs`, and the app's screens in `store/apple/`, from `scripts/screenshots.mjs`. The numbers in the app's screenshots are made up.
- No user counts, reviews, testimonials or research results exist; none may be invented.

## Product Principles

- Offer, don't forbid: the way through is always one click away.
- One thing at a time: one suggestion, large, nothing else competing.
- Nothing goes to anyone else: what Instead saves stays on the user's devices and in their own browser sync or iCloud.
- Change is the point: no two visits look the same.
