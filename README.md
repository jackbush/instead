![“Draw something that makes you feel joy” in large serif type on a soft lilac-to-cyan gradient, above “I’ll do this” and “Shuffle” buttons.](.github/cover.jpg)

# Instead

Fun, free and fulfilling activities to do instead of falling into a screen.

A free browser extension that swaps time-hole websites for one thing to do instead. It isn't a blocker, just a few seconds to consider something that might make you feel better. If you still want the site, wait five seconds and it lets you through for 10 minutes.

Get it for [Chrome](https://chromewebstore.google.com/detail/pjlabllieiaoigjcolbkjafijbgomeoh) or [Firefox](https://addons.mozilla.org/firefox/addon/instead-do-this/), or try it on the [website](https://jackbush.github.io/instead/). I'm working on an iPhone, iPad and Mac app, which is in `apple/`.

There's no account and no analytics, and [nothing is sent anywhere](https://jackbush.github.io/instead/privacy.html).

## Suggestions

They're all in [suggestions.txt](src/shared/suggestions.txt), one per line. [SUGGESTIONS.md](SUGGESTIONS.md) is how to write a good one.

## Running it

You need Node 22 or later and `zip`. There's nothing to install.

| `npm run` | What it does |
| --- | --- |
| `dev` | Serves the website and everything below at [localhost:8000](http://localhost:8000), and reloads the page when you edit a file. Needs a Mac or Windows |
| `check` | Runs `test`, `lint` and `e2e` |
| `build` | Builds the extension and website into `dist/` |
| `icon` | Writes the app icon and the website's touch icon from `website/design/icons.json` |
| `icon:paste` | Does the same with the JSON on your clipboard, and saves it to `icons.json` |
| `test` | Runs the unit tests |
| `lint` | Checks the Firefox build |
| `e2e` | Tests the extension in [Chrome for Testing](https://developer.chrome.com/blog/chrome-for-testing/), with its path in `CHROME_FOR_TESTING` |
| `screenshots` | Takes the App Store screenshots in `store/apple/`, using Xcode's simulators and ffmpeg |
| `images` | Re-renders the website, store and README images, using Chrome and ffmpeg |

These pages are on the website too, but nothing links to them:

- `/design` links to the ones below.
- `/design/welcome`, `/design/home`, `/design/settings` and `/design/interruption` are the extension's screens, without redirecting anything. The interruption is home after a redirect.
- `/design/screenshots` is for composing the App Store screenshots. Render takes them all and saves them in `store/apple/`, and only works with `npm run dev`.
- `/design/icons` and `/design/gradients` are for designing the app icon and the gradient. Changes stay in your browser until you copy them out as JSON. For the icons, press Copy JSON and run `npm run icon:paste`. The gradient's numbers go in `src/shared/params.js`.

To try your own build:

- **Chrome:** open `chrome://extensions`, turn on Developer mode, choose Load unpacked and pick `dist/chrome`.
- **Firefox:** open `about:debugging#/runtime/this-firefox`, choose Load Temporary Add-on and pick `dist/firefox/manifest.json`.
- **Safari:** open `apple/Instead.xcodeproj` in Xcode and run the Instead scheme.

Every push to main publishes the website. To have the images re-render when a commit changes the version, run this once:

```bash
git config core.hooksPath .githooks
```

## Where things are

- `src/page/`: the suggestion page, used by the extension and the website
- `src/extension/`: redirects and settings
- `src/shared/`: suggestions, colours, fonts and icons
- `website/`: the website
- `apple/`: the iPhone, iPad and Mac app

## Licence

[MIT](LICENSE.md), so fork it and make your own. The fonts are under the [SIL Open Font License](src/shared/fonts/README.md).
