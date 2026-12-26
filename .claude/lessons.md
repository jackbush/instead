# Lessons

## Browser chrome tinting (Safari 26, iOS)
- Check bar tinting in iOS Simulator Safari, not Chrome. Headless Chrome can prove the colours are right but says nothing about what Safari's bars read. A probe page with loud colours (red/blue strips, yellow root, magenta theme-color) shows which source each bar uses.
- What Safari reads, as measured: the topmost fixed element at each edge with a solid `background-color`, at least ~8px tall and fully on screen. Elements behind the canvas or content, thinner ones, part off-screen ones and ones with a `background-image` are skipped, and it falls back to the root background for both bars. It ignores `theme-color`.
- It reads that colour once, when the element is added. Changing its colour or height does nothing, so a new colour needs a new element (`replaceWith` a clone).

## Site presets
- A new site in `PRESETS` starts unticked, always: no `default: true`, and nothing added to `host_permissions`. New host access makes Chrome turn the extension off for existing users until they accept it.
- Check who already has the site on their list with Custom off. Making it a preset would start redirecting it, so an update has to take it off (`keepNewPresetsOff`).
- Every list of checkboxes in settings is two columns at most. The sites have Custom last and on the left, so keep the number of sites even.

## Spelling
- UK spelling everywhere people read: suggestions, pack labels, the app, the website, store text and docs. Jack tried US spelling and hated it, so don't suggest it. "Practise" is the verb and "practice" the noun.

## Safari's address for the extension
- Safari gives the extension a new address (`safari-web-extension://…`) each time it launches, so nothing saved can hold it. Saved redirect rules do, and `worker.js` rewrites them at launch. `extensionPath` in a rule avoids the address but escapes the `?`, so it can't carry the link.
- Test blocked links with Safari closed as well as open: `xcrun simctl terminate <device> com.apple.mobilesafari`, then `openurl`.

## Hover on touch screens
- iOS keeps a tapped button in its `:hover` style until the next tap somewhere else, which shows when someone comes back from the app. Every `:hover` style goes inside `@media (hover: hover)`. Test a button that leaves the page by coming back to it.

## App icon
- Jack is happy with Default and Dark as they are: a white hand on one and a black hand on the other, their colours, and a gradient angle each. Don't suggest making them match. Clear/Tint is the one he's still changing.

## Copy that's gone out of date
- When a line of copy is wrong because the product changed (a price, a button name, a feature), fix it and say so. Don't hand it to Jack as something to check.
