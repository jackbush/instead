![“Draw something that makes you feel joy” in large serif type on a soft lilac-to-cyan gradient, above “I’m on it” and “Suggest something else” buttons.](.github/cover.jpg)

# Instead

Fun, free and fulfilling activities to do instead of falling into a screen.

Instead is a browser extension. When you open a site on your list, you land on a page suggesting something better to do, like drawing something that makes you feel joy. If you still want the site, a link lets you through.

It's free for [Chrome](https://chromewebstore.google.com/detail/pjlabllieiaoigjcolbkjafijbgomeoh) and [Firefox](https://addons.mozilla.org/firefox/addon/instead-do-this/), and the [website](https://jackbush.github.io/instead/) has a live demo. An iPhone and Mac app, which also covers apps through Screen Time, is in progress in `apple/`.

There's no server. Your settings stay in your browser, which syncs them between your devices if you've turned syncing on, and nothing is collected. The [privacy page](https://jackbush.github.io/instead/privacy.html) has the details. The code is all here, under the MIT licence, so you're welcome to fork it and make your own version.

## How to use it

The settings open when you install it, and from the toolbar button after that.

- **Choose the sites to redirect.** Facebook, Instagram, Reddit, TikTok, YouTube, Twitter/X and LinkedIn are ticked to start with; Threads, Pinterest and Snapchat aren't. Add any others under Custom, one per line.
- **Set up exceptions.** Let direct messages through, or add pages that are always allowed, such as `reddit.com/r/name`.
- **Choose your suggestions.** Turn packs of suggestions on or off, or write your own under Custom.

On the suggestion page, "I'm on it" closes the tab and "Suggest something else" shows another. After five seconds a "Take me to …" link appears, which lets that tab onto the site for 15 minutes.

## Blocking apps

The iPhone and iPad app can block other apps too, with Screen Time.

1. Tap Choose apps and tick the ones to block, or a whole group like Social. The first time, iOS asks if Instead can use Screen Time and send notifications.
2. Open a blocked app and a screen says it's blocked. "Close the app" closes it.
3. If you still want the app, tap "Open Instead", then tap the notification. Instead gives you a suggestion, and after five seconds an "Allow …" link appears, which unblocks the app for 15 minutes. If it was blocked as part of a group, the whole group is unblocked.
4. Go back to the app from the Home Screen. A countdown shows when it'll be blocked again.

To stop blocking an app or group, tap the cross next to it in settings.

What it can't do:

- The block screen can't open Instead by itself, because Apple doesn't allow it. That's what the notification is for. With notifications off, open Instead yourself within five minutes.
- 15 minutes is the shortest time Apple allows.
- Apps are blocked all day, every day.
- Blocking an app doesn't block its website, which has its own tick in settings.
- The list of apps stays on that device, and Instead can't read which ones you chose. When a blocked app opens, its name or its group's is kept on the device until the next one, to show in "Allow …".

## Suggestions

They're in `src/shared/suggestions.txt`, one per line, grouped into packs by a `# Name: Label` line. A line can have Markdown links: `Listen to [Dharmapunx](https://www.dharmapunxnyc.com/)`. [SUGGESTIONS.md](SUGGESTIONS.md) is the guide to writing them. The extension and the website both read this file, so a change reaches everyone with the next version.

## Running it

You need Node 22 or later and `zip`. There are no dependencies to install.

| `npm run` | What it does |
| --- | --- |
| `build` | Builds everything into `dist/` |
| `serve` | Builds and serves the website at [localhost:8000](http://localhost:8000) |
| `preview` | Serves the settings and suggestion pages straight from `src/` with a fake extension API, at [localhost:8001/options.html](http://localhost:8001/options.html?welcome). Reload to see an edit. Nothing is redirected |
| `test` | Runs the unit tests |
| `lint` | Builds and checks the Firefox build with Mozilla's `web-ext` (crashes on Node 24) |
| `e2e` | Tests the real extension in Chrome for Testing, offline |
| `images` | Re-renders the website, store and README images |

The end-to-end test needs openssl and [Chrome for Testing](https://developer.chrome.com/blog/chrome-for-testing/), since branded Chrome won't load an unpacked extension from a script:

```bash
npx @puppeteer/browsers install chrome@stable --path ~/.cache/chrome-for-testing
```

```bash
CHROME_FOR_TESTING="<the path it prints>" npm run e2e
```

On the website, press `\` to show the colour settings. Each load and each new suggestion picks a random hue, and every other colour comes from it. The defaults are at the top of `src/shared/background.js`.

## Builds

`npm run build` makes a folder for each browser (`dist/chrome/`, `dist/firefox/`, `dist/safari/`) and one for the website (`dist/site/`). `dist/instead-chrome.zip` and `dist/instead-firefox.zip` are what go to the stores. The website is published from `dist/site/` by `.github/workflows/pages.yml` on every push to main.

To install your own build:

- **Chrome:** open `chrome://extensions`, turn on Developer mode, choose Load unpacked and pick `dist/chrome`.
- **Firefox:** open `about:debugging#/runtime/this-firefox`, choose Load Temporary Add-on and pick `dist/firefox/manifest.json`. It's gone when Firefox restarts.
- **Safari:** open `apple/Instead.xcodeproj` in Xcode and run the Instead scheme. Xcode runs the web build itself and copies in `dist/safari`. To run it on a phone, set a development team under Signing & Capabilities.

After a change, rebuild and reload the extension from `chrome://extensions` or `about:debugging`.

## Images

The cover above, the link preview, the store images and the website's screenshots are all rendered from the built extension in headless Chrome by `npm run images`. It needs ffmpeg and Chrome, and only replaces an image when the new one looks different. `npm run images -- --all` renders every image regardless. It also renders the cover video for [jackbush.github.io](https://jackbush.github.io) when that repo sits next to this one (or `HOMEPAGE` says where it is), and skips it otherwise.

A pre-commit hook re-renders them whenever a commit bumps the version in `version.xcconfig`, and adds the ones that changed to the commit. Turn it on once per clone:

```bash
git config core.hooksPath .githooks
```

## Where things live

- `src/page/`: the suggestion page, which the extension opens and the website shows as its demo
- `src/extension/`: the manifest, redirect rules, in-page watcher, settings page, and the script that reports Safari's access to the app
- `src/shared/`: what both use, including the suggestions, colour maths, fonts and icons
- `website/`: the website, its privacy page, and the page the app opens to check Safari is connected
- `apple/`: the Xcode project for the iPhone and Mac app
- `scripts/`: the build, image renders and end-to-end test
- `test/`: unit tests

Each build copies its folders into one flat folder, so pages load files by bare name (`brand.css`, `./shared.js`).

## Licence

MIT; see [LICENSE.md](LICENSE.md). The bundled fonts are under the SIL Open Font License (see [src/shared/fonts/README.md](src/shared/fonts/README.md)).
