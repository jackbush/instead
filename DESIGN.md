---
name: Instead
description: Fun, free and fulfilling activities to do instead of falling into a screen.
colors:
  # Every colour is computed at runtime from one primary hue (random per load).
  # Values below are the light reference sample at hue 249; the derivation is normative.
  primary: "#b4d9ff"
  secondary: "#ffc2cb"
  ink: "#050b00"
  plain: "#ffffff"
  paper: "#f1f2f3"
typography:
  display:
    fontFamily: "Gloock, Georgia, serif"
    fontSize: "clamp(3rem, 8.4vw, 8.5rem)"
    fontWeight: 400
    lineHeight: 1.04
    letterSpacing: "-0.02em"
  display-suggestion:
    fontFamily: "Gloock, Georgia, serif"
    fontSize: "clamp(min(2.75rem, 14vw), min(9.9vw, (80dvh - 14.5rem - var(--bar, 0rem)) / 3.12), 9rem)"
    fontWeight: 400
    lineHeight: 1.04
    letterSpacing: "-0.02em"
  headline:
    fontFamily: "Gloock, Georgia, serif"
    fontSize: "clamp(2.5rem, 6vw, 5.5rem)"
    fontWeight: 400
    lineHeight: 1.04
    letterSpacing: "-0.02em"
  page-title:
    fontFamily: "Gloock, Georgia, serif"
    fontSize: "clamp(min(3.15rem, 17vw), 9.9vw, 6.5rem)"
    fontWeight: 400
    lineHeight: 1.04
    letterSpacing: "-0.02em"
  title:
    fontFamily: "Gloock, Georgia, serif"
    fontSize: "clamp(1.75rem, 3.2vw, 2.75rem)"
    fontWeight: 400
    lineHeight: 1.04
    letterSpacing: "-0.02em"
  title-small:
    fontFamily: "Gloock, Georgia, serif"
    fontSize: "clamp(1.9rem, 4vw, 2.5rem)"
    fontWeight: 400
    lineHeight: 1.04
    letterSpacing: "-0.02em"
  body:
    fontFamily: "Hanken Grotesk, system-ui, sans-serif"
    fontSize: "1.125rem"
    fontWeight: 500
    lineHeight: 1.6
  body-compact:
    fontFamily: "Hanken Grotesk, system-ui, sans-serif"
    fontSize: "1rem"
    fontWeight: 500
    lineHeight: 1.5
  label:
    fontFamily: "Hanken Grotesk, system-ui, sans-serif"
    fontSize: "clamp(1rem, 1.6vw, 1.25rem)"
    fontWeight: 600
    lineHeight: 1.2
  strong:
    fontFamily: "Hanken Grotesk, system-ui, sans-serif"
    fontWeight: 800
rounded:
  check: "0.45rem"
  shot: "clamp(10px, 1.2vw, 16px)"
  field: "1.1rem"
  pill: "999px"
spacing:
  page: "clamp(1.5rem, 6vw, 6rem)"
  stack: "clamp(2rem, 5vw, 3.5rem)"
  field-section: "clamp(2.25rem, 5vw, 3.25rem)"
  section: "clamp(5rem, 12vw, 10rem)"
components:
  button-cut-out:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.primary}"
    typography: "{typography.label}"
    rounded: "{rounded.pill}"
    padding: "0.7em 1.5em"
  button-outline:
    textColor: "{colors.ink}"
    typography: "{typography.label}"
    rounded: "{rounded.pill}"
    padding: "0.7em 1.5em"
  button-link:
    textColor: "{colors.ink}"
    typography: "{typography.label}"
  text-field:
    backgroundColor: "rgb(255 255 255 / 0.4)"
    textColor: "{colors.ink}"
    typography: "{typography.body-compact}"
    rounded: "{rounded.field}"
    padding: "0.85rem 1.1rem"
  checkbox:
    backgroundColor: "rgb(255 255 255 / 0.4)"
    rounded: "{rounded.check}"
    size: "1.5rem"
  checkbox-checked:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.primary}"
  status-pill:
    backgroundColor: "{colors.ink}"
    textColor: "{colors.primary}"
    rounded: "{rounded.pill}"
    padding: "0.5rem 1rem"
---

# Design System: Instead

## Overview

**Creative North Star: "A New Sky Each Time"**

Instead speaks in one large sentence on a soft gradient whose colour you have never quite seen before. Every load picks a new primary hue, every new suggestion turns it at least 30° round the wheel, and on the marketing site the hue turns a full circle between the top of the page and the bottom. Nothing in the palette is fixed: the ground, the second gradient stop and the ink are all derived from that one hue, so the system is a set of relationships rather than a set of swatches.

Against that moving ground the type and controls stay deliberately few. A tall, high-contrast serif (Gloock) carries anything meant to be read from across the room; a warm grotesque (Hanken Grotesk) carries everything else. Controls are pills. The primary action is ink, with its label and icon cut out on the pages, so the gradient shows through the letters; the secondary is the same pill in glass, or a 1.5px ink outline on the website; a rare tertiary action is a bare text link. Density is low: one idea per viewport, generous page padding, no cards, no chrome.

The same system runs on the marketing site, the suggestion page the extension opens, settings and the privacy page. They differ only in density (settings tightens body to 16px and adds glass fields), never in palette, type or form.

**Key Characteristics:**
- One random hue per load drives every colour; chroma capped at 0.07 so all hues feel equally soft.
- Full-viewport WebGL arc gradient mixed in OKLCH, dithered, behind everything.
- Near-black ink tinted from the hue, used for all text, outlines and filled controls.
- Gloock display at jumbo scale, line-height 1.04, -0.02em tracking.
- Ink pills for the primary action; glass ones for the rest, outlined on the website; a bare text link for a tertiary way out.
- Flat: depth only from soft ink-tinted shadows on screenshots and the save status.

## Colors

A soft, low-chroma two-stop gradient and a near-black ink, all spun from one hue that is different every time. In dark mode the gradient is near-black and the ink is pale.

### Light and Dark
Appearance, the last section in settings, is Auto (the device's), Light or Dark, and starts on Auto. The extension's pages and the app follow it. The Home Screen widgets always follow the device, and the website is always light. Dark changes four of the params (`DARK` in `params.js`) and keeps the hue, the offsets and the cap:

| | Light | Dark |
| --- | --- | --- |
| Ground saturation, lightness | 100, 85 | 60, 15 |
| Ink saturation, lightness | 100, 5 | 50, 90 |

White fills on settings turn black, and the drawn glass drops from 40% white to 12%. The colours below are given for light.

### Primary
- **Ground** (`primary`; OKHSL hue h, saturation 100, lightness 85, chroma capped): the lower stop of the arc gradient and the fallback fill of the canvas when WebGL is unavailable. Also the colour of text set on ink (selection, the save status, the tick in a checked box, the warning icon in the error status).

### Secondary
- **Upper Ground** (`secondary`; hue h + 120°, same saturation and lightness, same cap): the upper stop of the arc gradient. It never appears as a flat fill on its own.

### Neutral
- **Ink** (`ink`; hue h − 120°, saturation 100, lightness 5, capped): all text, link underlines, outlines, filled pills, focus rings. In light it is also the page's own background colour behind the canvas, and is written to `theme-color`, so browser bars match the text.
- **Plain White** (`plain`): on settings, the banner's button and the status while it saves, and in the app the ticks and the chosen segment's label; black in dark. Not derived from the hue.
- **Paper** (`paper`): the marketing home page only. Below its opening the gradient fades to this cool off-white, so the screenshots and product colours above it stand out. On the home, connect and suggestion pages the browser's bars take the colour at each edge of the window instead (the gradient there, mixed on the home page with as much of the paper's fade as covers it), carried by thin fixed strips over the canvas, the root background and `theme-color`. It is not derived from the hue.

Translucent ink tints (via `color-mix` in OKLab) do the remaining work: 10–12% for outline-button hover, 25% for the footer rule, 70% for placeholders, 40% for screenshot shadows, 60% for the status shadow.

### Named Rules
**The One Hue Rule.** Every colour except Plain White, the glass, Paper and the black and white widget is computed from the primary hue by fixed offsets (secondary +120°, ink −120°). Never hard-code a brand hex; a surface that wants colour reads `--primary` and `--ink`.

**The Chroma Cap Rule.** OKLab chroma is capped at 0.07 for every derived colour, so a yellow-green and a blue land at the same softness. At lightness 85 every hue reaches at least 0.063. Raising the cap makes some hues loud and others not.

**The Ink Behind Rule.** The page background is the darker of ink and ground (`--behind`): ink in light, ground in dark. The canvas sits fixed above it with a primary fallback. Overscroll and browser bars show the same colour, never white. The home page is the exception: below its opening they follow Paper.

## Typography

**Display Font:** Gloock (with Georgia, serif), weight 400 only.
**Body Font:** Hanken Grotesk (with system-ui, sans-serif), variable 500–800.

**Character:** A sharp, high-contrast display serif set tight and huge, paired with a friendly grotesque at a slightly heavy regular (500). The serif makes the suggestion feel like a sentence worth reading; the grotesque keeps everything around it quiet.

Both are self-hosted (`src/shared/fonts/fonts.css`), Latin subset. Gloock loads with `font-display: block` so the display never flashes in Georgia; Hanken uses `swap`.

### Hierarchy
- **Display** (400, clamp(3rem, 8.4vw, 8.5rem), 1.04): the marketing hero sentence, max 15ch, balanced wrap.
- **Display Suggestion** (400, clamp(min(2.75rem, 14vw), min(9.9vw, (80dvh - 14.5rem - var(--bar, 0rem)) / 3.12), 9rem), 1.04): the suggestion page, max 14ch, `text-wrap: pretty`; the last two words are glued on wide screens so no word sits alone, unglued below 600px.
- **Page Title** (400, clamp(min(3.15rem, 17vw), 9.9vw, 6.5rem), 1.04): the H1 of settings. Privacy's and the suggestion list's are the same without the 17vw.
- **Headline** (400, clamp(2.5rem, 6vw, 5.5rem), 1.04): marketing section headings.
- **Title** (400, clamp(1.75rem, 3.2vw, 2.75rem), 1.04): marketing step headings.
- **Title Small** (400, clamp(1.9rem, 4vw, 2.5rem), 1.04): section headings on settings and privacy.
- **Subsection** (400, 1.5rem, 1.04): a heading inside a settings section, such as "Exceptions" under the sites.
- **Body** (500, 1.125rem, 1.6): marketing and privacy copy, held to 34–38rem. Ledes step up (1.375rem/1.45 on privacy).
- **Body Compact** (500, 1rem, 1.5): settings.
- **Label** (600, clamp(1rem, 1.6vw, 1.25rem), 1.2): buttons, nav links, status.
- **Strong** (800): every bold run in body copy. The marketing hero's site name uses it too.

In the app, text grows with the device's text size up to iOS's third accessibility size, a little over twice the usual. Gloock is big to begin with, so it stops at the largest ordinary size, about 1.2 times. When home doesn't fit on the screen, it scrolls. The suggestion page in Safari ignores the device's text size, but grows with Safari's Page Zoom.

Links inherit ink, underline at 0.08em thickness with 0.2em offset (0.06em / 0.1em inside display text).

### Named Rules
**The Two Voices Rule.** Gloock at 400 for anything display-sized and for the wordmark, Hanken Grotesk for everything else. No third family, no Gloock body text, no Hanken headlines.

**The Tight Display Rule.** Every Gloock size sets at line-height 1.04 and −0.02em tracking. 1.04 is the smallest leading that keeps a descender from touching the ascender below (Gloock's extents span 1.012em).

## Layout

One column, left-aligned, held off the edges by a single fluid page padding (clamp(1.5rem, 6vw, 6rem)). Text measures are capped in `ch` for display (14–18ch) and `rem` for body (34–44rem). Pages never centre their content.

- **Suggestion page:** the hand and "Instead" over the suggestion, or "Instead of …" with the name of the site it came from, then the button row, 20dvh from the bottom. The suggestion's space is as tall as the longest one, so shuffling never moves its top or the buttons. "I'll do this" (cut-out) and "Shuffle" (glass) sit side by side, and the "Allow for 10 minutes" link appears out of flow at the right edge of the row. Under 600px the buttons are stacked at the bottom of the page, as on the app's sheets, and the link fades in over them, in space kept for it when there'll be one, so nothing moves. There the suggestion starts a quarter of the way down, or higher if the longest one needs it. The app's home has the same layout, and names a blocked app. A row at the top has the settings button on the right, which opens the settings in another tab. In Safari it opens the app, and there's a patterns button too. They sit as they do on the app's home: side by side on the right, then in opposite corners once patterns has a number.
- **Marketing:** a full-viewport hero aligned to the bottom (18svh bottom padding), then sections separated by clamp(5rem, 12vw, 10rem). Two-column text/image splits collapse to one column at 720px, where the install pills go full width. Screenshots run in a horizontal scroll-snap strip that bleeds to the viewport edges.
- **Settings and privacy:** a single text column (44rem / 38rem), sections spaced clamp(2.25rem, 5vw, 3.25rem). A subsection sits 1.75rem below the controls above it, on the same left edge, and is always shown.

## Elevation & Depth

Flat. The only depth is the gradient itself; surfaces do not stack. Two places carry a soft shadow tinted from the ink, which is black in dark, where the ink would glow.

### Shadow Vocabulary
- **Screenshot lift** (`box-shadow: 0 1.5rem 3rem -1.5rem` ink at 40%): a single soft shadow with no outline, on product screenshots on the marketing site.
- **Status lift** (`box-shadow: 0 6px 20px -8px` ink at 60%, black in dark; 40% plus the 1.5px inset ring when saving): the fixed save status on settings.

### Named Rules
**The Flat Ground Rule.** Controls, fields and text never cast shadows. A shadow belongs only to something that floats over the ground (a screenshot, the status).

## Shapes

Round where you touch, square nowhere. Buttons and the status are full pills (999px). Fields are generously rounded (1.1rem), checkboxes softly (0.45rem), screenshots a fluid 10–16px. Every outline is 1.5px of ink, except on glass buttons, the segmented bar, checkboxes and fields, which only have the glass's own thin edge. On pills the outline is an inset box-shadow rather than a border, so an outlined pill is exactly the size of a cut-out one at any pixel ratio. The extension's invalid fields switch to a dashed 1.5px ink border.

The logo mark is the Phosphor hand-palm (fill) in black with a white outline; it is the one fixed-colour element and does not take the hue, except on the Home Screen widgets and over the suggestion, where its outline is ink.

## Components

### Buttons
Two pills of the same size, one cut out and one drawn, and a link. All are defined once, in `brand.css`, which every page loads.
- **Shape:** full pill (999px), at least 2.75rem tall, 0.6em × 1.4em padding, label then a Phosphor bold icon at 1.1em, 0.4em apart. In the app, a long label drops its icon when the two don't fit on one line.
- **Cut-out (primary, on the pages):** an ink pill with the label and icon masked out, so the live gradient shows through the letters (`cutout.js` draws an SVG mask over the real, invisible label, which keeps the accessible name and size). One per group: the visitor's own browser's install link, "I'll do this", the settings page's "Done".
- **Tinted (primary, in the app):** the system's glass tinted with ink, with the label in the primary colour.
- **Glass (secondary):** the same pill in plain glass with an ink label. The app uses the system's, and the extension's pages draw it. "Shuffle", "I’ve done this", "Reset to defaults".
- **Outline (secondary, on the website):** transparent, 1.5px inset ink ring, ink label. The other browser.
- **Glass list (the app only):** a slightly taller glass pill, for actions with no order of importance. "Connect Safari", and everything under Manage data.
- **Round glass:** a 2.75rem circle of glass with a 1.375rem icon, or a pill when it has words, for patterns and settings. The app uses the system's glass. The suggestion page in Safari draws it, like the segmented bar.
- **Link (tertiary):** no pill or padding, just the label then its icon. Hover underlines the label at 0.08em with 0.2em offset. "Allow for 10 minutes".
- **Hover (mouse and trackpad only):** the outline and drawn glass get a 12% ink tint; the cut-out darkens its pill (`brightness(0.7)`).
- **Focus:** 2px ink outline, 4px offset.
- **Disabled:** 40% opacity.
- **Motion:** the "Allow for 10 minutes" link fades in over 400ms ease-out five seconds after load; no transition under reduced motion.

### Inputs / Fields
- **Style:** the same glass as the segmented bar, with the same thin edge, 1.1rem radius, 0.85rem × 1.1rem padding, body type at 1.6 leading, auto-growing with no resize handle.
- **Placeholder:** ink at 70%, which keeps 4.5:1 on the drawn glass at every hue, in light and dark.
- **Focus:** 2px ink outline, 4px offset.
- **Error / Disabled:** dashed 1.5px ink border when invalid, with a note list beneath, each note led by a Phosphor warning-circle (fill) icon in ink; 60% opacity when disabled.

### Checkbox
A drawn 1.5rem box in the same glass as the segmented bar, with the same thin edge and a 0.45rem radius. Checked, it fills with ink and shows a Phosphor bold check in the ground colour. The real input sits invisibly over the box.

### Segmented Bar
One choice of a few, such as Auto, Light and Dark under Appearance. A full-width glass pill with a 1px line of ink at 25% between its segments, and centred 600 labels. The chosen segment fills with ink. The app uses the system's glass. The extension draws it: white at 40% with a thin white edge, 12% in dark, and a real radio button sits invisibly over each segment.

### Big Number
The first card on the app's Patterns screen: how many impulses didn't turn into a visit, in Gloock at 120pt, with a 17pt Hanken line under it for the last seven days. The digits roll when the number changes, and it shrinks to stay on one line.

### Charts
Under it, each in a glass card, with its key across from the title, or under it when they don't both fit on one line. Impulses are ink at 30% and visits are full ink over them, never stacked, since every visit is also an impulse. Both charts are bars: Averages shows them by hour or weekday, and History shows each day of this week or this month, or over all time each day for the first three weeks, then a daily average for each week, then for each month once there's more than a year of data. All time is never fewer than three bars wide, so the first day sits in the right-hand third. Grid lines are ink at 20%, at whole numbers only. Time without data is blank, and nought is drawn as nought. Before there's any data at all, the grid has no numbers and says "No data yet" in the middle, in ink at 60%.

### Navigation
Marketing only: brand (hand mark plus "Instead" in Gloock 1.75rem) on the left, a Hanken 600 "Donate" link on the right, underlined, at every width.

In the app, settings and every sheet have a 56pt Gloock title at the top of the page, which scrolls with it. On home, the patterns button sits beside the cog until the first diversion, then moves to the top left corner with the number of them in its label. While nothing is set up or a permission is missing, the settings button has the words instead ("Finish setting up" or "Missing permissions", before the cog, with the dot), and the patterns button is just its icon, top left. Settings has a back button in the top left corner, and a sheet has its close button in the top right. Text blurs as it scrolls under either. On the Mac the title bar only has the window’s name, over the gradient, and the buttons sit in a row under it. There, settings and patterns slide in over home from the right edge, or fade with Reduce Motion on, and a pill with a house and “Home” takes the place of the back button. A window wider than the column keeps it in the middle.

### Save Status
A fixed ink pill in the bottom-right corner, ground-coloured 600 text, with Status lift. While saving it inverts to Plain White with an ink ring.

### Cycling Text
The marketing hero swaps its "You were about to open …" line and its suggestion every 4.2s with one transition: blur to 6px and fade out over 280ms ease-out, replace, then reverse. On phones the sentence keeps room for four lines and sits at the bottom of it, so the description and buttons below never move as it changes length. The hero section has a fixed accessible name, so the cycling text never renames it. Under reduced motion the hero shows one sentence that never cycles, and smooth scrolling is off.

### Home Screen Widget
iPhone, iPad and Mac (on the desktop and in Notification Centre), small, medium and large. The hand, "Instead" in Gloock and a round shuffle button across the top, and the suggestion in Gloock at the bottom left, over the gradient. Shuffling changes the suggestion and the hue, and so do a new day and the night pack starting and ending. It follows the device's light and dark mode. The button is drawn to look like glass (white at 40%, or 15% in dark, with a thin white edge), because the system's glass doesn't draw in widgets. On clear and tinted Home Screens and in StandBy, iOS takes the gradient away and the text is white.

A second widget shows the same suggestion in black and white: black on white in light mode and white on black in dark, with no gradient and no hue. Shuffling either one changes both.

On both widgets the hand's outline is the colour of the word "Instead" beside it and its fill is the opposite: white inside dark text's ink, black inside white.

## Do's and Don'ts

### Do:
- **Do** derive every colour from `--primary` and `--ink`, set by `applyColours()` from the current hue.
- **Do** keep chroma at or under 0.07 for any new derived colour.
- **Do** set the page background to `--behind` and give the canvas a primary fallback.
- **Do** set display text in Gloock 400 at line-height 1.04 and −0.02em tracking.
- **Do** make exactly one action per group the ink pill; the others are glass pills of the same size (outlined on the website), or a tertiary text link.
- **Do** draw pill outlines as an inset box-shadow so outlined and cut-out pills match exactly.
- **Do** use Phosphor bold icons, inlined as SVG, coloured with `currentColor`. In the app they're in `Icons.xcassets`, and only the (i) button is Apple's own.
- **Do** limit motion to the 280ms blur-and-fade swap and the 400ms fade, and drop both under reduced motion.

### Don't:
- **Don't** hard-code a hue, a brand hex or a grey for text or ground.
- **Don't** put text on the gradient in any colour but ink.
- **Don't** cast shadows from controls, fields or text.
- **Don't** introduce a third typeface, or set body, labels or UI in Gloock.
- **Don't** use square corners on anything interactive.
- **Don't** use text characters or emoji as icons.
