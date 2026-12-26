// The App Store screenshots: the scenes the app can show, the devices they're
// taken on, and what each shot can change. /design/screenshots composes them
// and scripts/screenshots.mjs takes them.

export const SCENES = {
  interruption: { label: "Interruption", title: ({ suggestion }) => suggestion },
  home: { label: "Home", title: ({ suggestion }) => suggestion },
  patterns: { label: "Patterns", title: () => "Patterns" },
  settings: { label: "Settings", title: () => "Settings" },
};

// The sizes App Store Connect asks for, in pixels.
export const DEVICES = {
  iphone: { label: "iPhone 6.9″", width: 1320, height: 2868, simulator: "com.apple.CoreSimulator.SimDeviceType.iPhone-18-Pro-Max" },
  ipad: { label: "iPad 13″", width: 2064, height: 2752, simulator: "com.apple.CoreSimulator.SimDeviceType.iPad-Pro-13-inch-M5-12GB" },
  mac: { label: "Mac", width: 2880, height: 1800 },
};

const COLOURS = [
  { group: "Colours" },
  { key: "hue", label: "Hue", min: 0, max: 359 },
  { key: "curve", label: "Gradient curve", min: 1, max: 100 },
  { key: "dark", label: "Dark mode", type: "checkbox" },
];

// The controls for a shot. The Mac has no app blocking, so there an
// interruption is home.
export function shotParams({ scene }, suggestions) {
  const says = scene === "interruption" || scene === "home";
  return [
    { key: "scene", label: "Scene", type: "select", options: Object.entries(SCENES).map(([value, { label }]) => [value, label]) },
    ...(says ? [{ key: "suggestion", label: "Suggestion", type: "select", options: suggestions.map((s) => [s, s]) }] : []),
    ...(scene === "interruption" ? [{ key: "app", label: "Instead of", type: "select", options: APPS.map((a) => [a, a]) }] : []),
    ...COLOURS,
  ];
}

const APPS = ["Reddit", "Instagram", "TikTok", "YouTube", "Facebook"];

// Shots from JSON, with only what's known and in range. App Store Connect takes
// ten for each device.
export function cleanShots(shots) {
  if (!Array.isArray(shots) || !shots.length || shots.length > 10) throw new Error("There have to be between 1 and 10 screenshots.");
  return shots.map(({ scene, suggestion, app, hue, curve, dark }) => {
    if (!Object.hasOwn(SCENES, scene)) throw new Error(`There’s no scene called ${scene}.`);
    if (typeof suggestion !== "string" || !suggestion) throw new Error("Every screenshot needs a suggestion.");
    for (const { key, min, max } of COLOURS.filter(({ min }) => min !== undefined)) {
      const value = { hue, curve }[key];
      if (!Number.isInteger(value) || value < min || value > max) throw new Error(`${key} has to be from ${min} to ${max}.`);
    }
    return { scene, suggestion, app: APPS.includes(app) ? app : APPS[0], hue, curve, dark: Boolean(dark) };
  });
}

export const fileName = (device, i, { scene }) => `${device}-${i + 1}-${scene}.png`;

// The arc a curve number stands for, as randomArc() in background.js would
// make one.
export function arcOf(curve) {
  let s = curve * 7919;
  const random = () => (s = (s * 16807) % 2147483647) / 2147483647;
  random();
  return { left: random(), right: random(), bend: 1 + random() * 2, side: random() < 0.5 ? 1 : -1 };
}
