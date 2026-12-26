// The numbers the brand is drawn from and the site presets, in one place for
// the pages, the extension and the Apple app. A classic script that sets
// globals, so pages load it with a <script> tag and modules import it; the
// build writes the same values to JSON for the app (scripts/app-data.mjs).

// The background's params: each one's range and starting value. The
// website's /design/gradients edits them, and copies them out as JSON.
globalThis.PARAMS = [
  { group: "All colours" },
  { key: "cap", label: "Max chroma", min: 0, max: 0.32, step: 0.01, value: 0.07 },
  { group: "Primary (bottom)" },
  { key: "h", label: "Hue", min: 0, max: 359, value: 249 },
  { key: "s", label: "Saturation", min: 0, max: 100, value: 100 },
  { key: "l", label: "Lightness", min: 0, max: 100, value: 85 },
  { group: "Secondary (top), offset from primary" },
  { key: "dh", label: "Hue", min: -180, max: 180, value: 120 },
  { key: "ds", label: "Saturation", min: -100, max: 100, value: 0 },
  { key: "dl", label: "Lightness", min: -100, max: 100, value: 0 },
  { group: "Gradient" },
  { key: "width", label: "Width (% of height)", min: 10, max: 400, value: 150 },
  { key: "guide", label: "Show guide line", type: "checkbox", value: false },
  { group: "Text and button" },
  { key: "th", label: "Hue offset", min: -180, max: 180, value: -120 },
  { key: "ts", label: "Saturation", min: 0, max: 100, value: 100 },
  { key: "tl", label: "Lightness", min: 0, max: 100, value: 5 },
];

// The params that change in dark mode; the rest are the same in both.
globalThis.DARK = { s: 60, l: 15, ts: 50, tl: 90 };

// How long the page's "Allow" link lets a tab through for.
globalThis.LET_THROUGH_MINUTES = 10;

// One-click groups of sites for the settings page. The default ones are on
// the list from install, and manifest.json grants host access to their sites
// up front; the others ask for access when they're ticked. A site added after
// 1.0 is never a default: new host access in the manifest makes Chrome turn the
// extension off until the user accepts it. Safari asks for every website up
// front instead (build.sh).
globalThis.PRESETS = [
  { name: "Facebook", sites: ["facebook.com"], default: true },
  { name: "Instagram", sites: ["instagram.com"], default: true },
  { name: "Reddit", sites: ["reddit.com"], default: true },
  { name: "TikTok", sites: ["tiktok.com"], default: true },
  { name: "YouTube", sites: ["youtube.com"], default: true },
  { name: "Twitter/X", sites: ["x.com", "twitter.com"], default: true },
  { name: "LinkedIn", sites: ["linkedin.com"], default: true },
  { name: "Threads", sites: ["threads.com", "threads.net"] },
  { name: "Pinterest", sites: ["pinterest.com"] },
  { name: "Snapchat", sites: ["snapchat.com"] },
];
