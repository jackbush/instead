// What an icon is made of and how it's drawn, for the icons page and for the
// script that writes the app's icon (scripts/app-icon.mjs). `colour` is
// okhsl.js's functions: globals on the page, a sandbox in Node.

// The gradient's params come from params.js, so the ranges match the pages.
const isGradient = (p) => ["cap", "h", "s", "l", "dh", "ds", "dl"].includes(p.key);
const gradient = globalThis.PARAMS.filter((p, i, all) => isGradient(p) || (p.group && isGradient(all[i + 1] ?? {})));

const SIZE = { key: "size", label: "Size (% of height)", min: 30, max: 100, value: 80 };
const RAISE = { key: "raise", label: "Raise", min: -150, max: 150, value: 12 };
const OPACITY = { key: "opacity", label: "Opacity", min: 0, max: 100, value: 100 };
// Icon Composer's settings for the hand, starting on its own defaults.
const COMPOSER = [
  { group: "Icon Composer" },
  { key: "glass", label: "Liquid Glass", type: "checkbox", value: true },
  { key: "specular", label: "Specular highlight", type: "checkbox", value: true },
  { key: "shadow", label: "Shadow", type: "select", options: [["neutral", "Neutral"], ["layer-color", "Chromatic"], ["none", "None"]], value: "neutral" },
  { key: "shadowOpacity", label: "Shadow opacity", min: 0, max: 100, value: 50 },
  { key: "translucent", label: "Translucency", type: "checkbox", value: true },
  { key: "translucency", label: "Translucency amount", min: 0, max: 100, value: 30 },
  { key: "blur", label: "Blur", min: 0, max: 100, value: 0 },
];

export const KINDS = [["colour", "Colour"], ["tinted", "Tinted and clear"]];
// Each kind's params. iOS reads only how light each part of a tinted icon is,
// and turns black to white into dark to light in the user's own tint (or into
// clear glass), so a tinted icon has shades where the other has colours.
export const PARAMS_BY_KIND = {
  colour: [
    ...gradient,
    { group: "Hand" }, SIZE, RAISE,
    { key: "fill", label: "Fill", type: "select", options: [["black", "Black"], ["white", "White"]], value: "black" },
    OPACITY,
    { group: "Hand outline, offset from primary" },
    { key: "oh", label: "Hue", min: -180, max: 180, value: 0 },
    { key: "os", label: "Saturation", min: -100, max: 100, value: 0 },
    { key: "ol", label: "Lightness", min: -100, max: 100, value: 100 },
    ...COMPOSER,
  ],
  tinted: [
    { group: "Background, dark to light" },
    { key: "topShade", label: "Top", min: 0, max: 100, value: 20 },
    { key: "bottomShade", label: "Bottom", min: 0, max: 100, value: 5 },
    { group: "Hand, dark to light" },
    { key: "fillShade", label: "Fill", min: 0, max: 100, value: 100 },
    { key: "outlineShade", label: "Outline", min: 0, max: 100, value: 0 },
    { group: "Hand" }, SIZE, RAISE, OPACITY,
    ...COMPOSER,
  ],
};
const edited = (kind) => PARAMS_BY_KIND[kind].filter((p) => p.key);
const defaults = (params) => Object.fromEntries(params.map((p) => [p.key, p.value]));

// Where each kind of icon can be used. Apple's clear and tinted looks both
// come from "tinted".
const ALTERNATES = [1, 2, 3, 4, 5].map((n) => [`alternate-${n}`, `App alternate ${n}`]);
export const PINS = {
  colour: [["", "Not pinned"], ["default", "App default"], ["dark", "App dark"], ...ALTERNATES, ["touch", "Website touch icon"]],
  tinted: [["", "Not pinned"], ["tinted", "App tinted and clear"]],
};
export const LOOKS = ["default", "dark", "tinted"];

// Values for each param, from data that may be missing some or have others
// out of range.
export function cleaned(params, data, fallback) {
  return Object.fromEntries(params.map(({ key, type, min, max, options }) => {
    const value = data[key];
    const ok = type === "checkbox" ? typeof value === "boolean"
      : type === "select" ? options.some(([v]) => v === value) : Number.isFinite(value);
    if (!ok) return [key, fallback[key]];
    return [key, type ? value : Math.min(max, Math.max(min, value))];
  }));
}
export function cleanIcon(data) {
  const kind = data?.kind === "tinted" ? "tinted" : "colour";
  const params = edited(kind);
  return { kind, ...cleaned(params, data ?? {}, defaults(params)) };
}

// `id` is what matches an icon to its saved version when its name or pin changes.
export function cleanIcons(list) {
  if (!Array.isArray(list) || !list.length) throw new Error("There are no icons in this JSON.");
  const used = new Set();
  return list.map((data) => {
    const icon = cleanIcon(data);
    const pin = PINS[icon.kind].some(([p]) => p === data?.pin) && !used.has(data.pin) ? data.pin : "";
    if (pin) used.add(pin);
    return { id: String(data?.id ?? ""), name: String(data?.name ?? ""), pin, ...icon };
  });
}

// Phosphor hand-palm (fill), as in src/shared/icons/icon.svg. On its 256 grid
// the glyph spans y 16-240 and its outline adds 16 each side, so 256 units is
// the whole hand's height.
const HAND = "M216,104v48a88,88,0,0,1-176,0V64a16,16,0,0,1,32,0v56a8,8,0,0,0,16,0V32a16,16,0,0,1,32,0v80a8,8,0,0,0,16,0V48a16,16,0,0,1,32,0v80.67A48.08,48.08,0,0,0,128,176a8,8,0,0,0,16,0,32,32,0,0,1,32-32,8,8,0,0,0,8-8V104a16,16,0,0,1,32,0Z";
const place = ({ size, raise }) =>
  `transform="translate(512 ${512 - raise}) scale(${(size / 100) * 4}) translate(-128 -128)" d="${HAND}"`;

const hex = (rgb) => "#" + rgb.map((x) => Math.round(x * 255).toString(16).padStart(2, "0")).join("");
const svg = (content) => `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
${content}
</svg>
`;

const mix = (a, b, t) => a.map((x, i) => x + (b[i] - x) * t);
const grey = (shade) => [shade / 100, shade / 100, shade / 100];

// The colour of each part, in sRGB from 0 to 1. The gradient runs from the top.
function iconColours(colour, icon) {
  if (icon.kind === "tinted") {
    return {
      gradient: [grey(icon.topShade), grey(icon.bottomShade)],
      outline: grey(icon.outlineShade), fill: grey(icon.fillShade),
    };
  }
  const percent = (x) => Math.min(100, Math.max(0, x));
  const { primary, secondary, text } = colour.brandColours({
    ...icon, th: icon.oh, ts: percent(icon.s + icon.os), tl: percent(icon.l + icon.ol),
  });
  return {
    gradient: colour.gradientSrgb(secondary, primary),
    outline: colour.oklabSrgb(text), fill: icon.fill === "white" ? [1, 1, 1] : [0, 0, 0],
  };
}

// What black and white turn into in each of Apple's looks, measured from Icon
// Composer's renders. Clear glass is as it looks on black. A tinted look
// has a pair for each twelfth of the way along the tint slider.
export const TINTED_LOOKS = [["tinted-dark", "Tinted, dark"], ["tinted-light", "Tinted, light"], ["clear-dark", "Clear, dark"], ["clear-light", "Clear, light"]];
const CLEAR = { "clear-dark": ["2b2b2b", "ebebeb"], "clear-light": ["7d7d7d", "f8f8f8"] };
const TINTS = {
  "tinted-light": [
    ["c5605b", "fffaf9"], ["c9795d", "fffef9"], ["ca9360", "fffffa"], ["cea563", "fffffa"], ["cfb865", "fffffa"],
    ["a1b865", "fffffa"], ["70b665", "fbfffa"], ["578ba0", "f8ffff"], ["5757cd", "f9f9ff"], ["6e5bc9", "fcf9ff"],
    ["8c5ac4", "fff9ff"], ["a6658d", "fffbff"], ["c5605b", "fffaf9"],
  ],
  "tinted-dark": [
    "b05d51", "c58b68", "d4af7b", "dfc588", "eada94", "c7d58e", "9bcb86", "5993a4", "2325a5", "5e44af", "7b44ae", "9d678e", "b05d51",
  ].map((light) => ["1a1a1a", light]),
};
const rgb = (text) => [0, 2, 4].map((i) => parseInt(text.slice(i, i + 2), 16) / 255);

// `tint` is a place along the slider on the Home Screen, 0 to 1.
function lookEnds(look, tint) {
  if (CLEAR[look]) return CLEAR[look].map(rgb);
  const at = tint * 12, i = Math.min(11, Math.floor(at));
  const [a, b] = [TINTS[look][i], TINTS[look][i + 1]];
  return a.map((end, n) => mix(rgb(end), rgb(b[n]), at - i));
}

// Icon Composer ignores paint-order, so the outline is its own path underneath.
function handPaths(icon, colours) {
  const outline = hex(colours.outline);
  return `  <path fill="${outline}" stroke="${outline}" stroke-width="32" stroke-linejoin="round" ${place(icon)}/>
  <path fill="${hex(colours.fill)}" ${place(icon)}/>`;
}

function gradientRect({ gradient }) {
  const stops = gradient
    .map((rgb, i, all) => `<stop offset="${(i / (all.length - 1)).toFixed(4)}" stop-color="${hex(rgb)}"/>`);
  return `  <linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
    ${stops.join("\n    ")}
  </linearGradient>
  <rect width="1024" height="1024" fill="url(#g)"/>`;
}

// The whole icon as a square, without Apple's effects.
export function flatSvg(colour, icon) {
  const colours = iconColours(colour, icon);
  return svg(`${gradientRect(colours)}
  <g opacity="${icon.opacity / 100}">
${handPaths(icon, colours)}
  </g>`);
}

// The icon with its corners, and roughly what Apple's glass, highlight, shadow
// and translucency look like. Blur is left out, since a smooth gradient looks
// the same blurred.
// A tinted icon is drawn in one of Apple's looks: `view` is { look, tint }.
export function previewSvg(colour, icon, view) {
  let colours = iconColours(colour, icon);
  if (icon.kind === "tinted") {
    const [dark, light] = lookEnds(view.look, view.tint);
    const shown = ([shade]) => mix(dark, light, shade);
    colours = { gradient: colours.gradient.map(shown), outline: shown(colours.outline), fill: shown(colours.fill) };
  }
  const shadow = icon.shadow === "none" ? "" : `<feDropShadow dx="0" dy="14" stdDeviation="16" flood-color="${icon.shadow === "neutral" ? "#000" : hex(colours.outline)}" flood-opacity="${icon.shadowOpacity / 100}"/>`;
  const bottom = icon.glass && icon.translucent ? 1 - icon.translucency / 200 : 1;
  const edge = icon.glass && icon.specular
    ? `<path fill="none" stroke="url(#edge)" stroke-width="35" stroke-linejoin="round" ${place(icon)}/>` : "";
  return svg(`  <clipPath id="corners"><rect width="1024" height="1024" rx="230"/></clipPath>
  <linearGradient id="fade" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#fff"/><stop offset="1" stop-color="#fff" stop-opacity="${bottom}"/></linearGradient>
  <linearGradient id="edge" x1="0" y1="0" x2="0" y2="1"><stop stop-color="#fff" stop-opacity="0.9"/><stop offset="0.5" stop-color="#fff" stop-opacity="0.1"/><stop offset="1" stop-color="#fff" stop-opacity="0.6"/></linearGradient>
  <mask id="translucency"><rect width="1024" height="1024" fill="url(#fade)"/></mask>
  <filter id="shadow" x="-20%" y="-20%" width="140%" height="140%">${shadow || "<feOffset/>"}</filter>
  <g clip-path="url(#corners)">
${gradientRect(colours)}
  <g filter="url(#shadow)" opacity="${icon.opacity / 100}"><g mask="url(#translucency)">
${edge}
${handPaths(icon, colours)}
  </g></g>
  </g>`);
}

// An Icon Composer document's files, from the icons for the default, dark and
// tinted looks. Only the default is needed: iOS makes the others from it.
export function iconDocument(colour, looks) {
  const used = LOOKS.filter((look) => looks[look]);
  const files = {};
  const colours = Object.fromEntries(used.map((look) => [look, iconColours(colour, looks[look])]));
  const named = (name, look) => `${name}${look === "default" ? "" : `-${look}`}.svg`;
  for (const look of used) {
    files[`Assets/${named("hand", look)}`] = svg(handPaths(looks[look], colours[look]));
    files[`Assets/${named("gradient", look)}`] = svg(gradientRect(colours[look]));
  }

  // One setting for every look, or one each where they differ. A setting on
  // Icon Composer's own default is left out.
  const setting = (key, valueFor, standard) => {
    const values = used.map((look) => [look, valueFor(looks[look], look)]);
    const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
    if (values.every(([, v]) => same(v, values[0][1]))) return same(values[0][1], standard) ? {} : { [key]: values[0][1] };
    return { [`${key}-specializations`]: values.map(([look, value]) => (look === "default" ? { value } : { appearance: look, value })) };
  };

  // Icon Composer's own gradient fill takes only two colours and mixes them in
  // sRGB, so the OKLCH gradient is a layer behind the hand, flat, with
  // the fill as a backstop.
  const document = {
    ...setting("fill", (icon, look) => ({ solid: `srgb:${colours[look].gradient.at(-1).map((x) => x.toFixed(5)).join(",")},1.00000` })),
    groups: [
      {
        ...setting("blur-material", (icon) => icon.blur / 100, 0),
        layers: [{
          ...setting("glass", (icon) => icon.glass, true),
          ...setting("image-name", (icon, look) => named("hand", look)),
          name: "hand",
          ...setting("opacity", (icon) => icon.opacity / 100, 1),
        }],
        ...setting("shadow", (icon) => ({ kind: icon.shadow, opacity: icon.shadowOpacity / 100 }), { kind: "neutral", opacity: 0.5 }),
        ...setting("specular", (icon) => icon.specular, true),
        ...setting("translucency", (icon) => ({ enabled: icon.translucent, value: icon.translucency / 100 }), { enabled: true, value: 0.3 }),
      },
      {
        layers: [{ ...setting("image-name", (icon, look) => named("gradient", look)), name: "gradient" }],
        shadow: { kind: "none", opacity: 0 },
        specular: false,
      },
    ],
    "supported-platforms": { squares: "shared" },
  };
  files["icon.json"] = JSON.stringify(document, null, 2) + "\n";
  return files;
}
