// What an icon is made of and how it's drawn, for the icons page and for the
// script that writes the app's icon (scripts/app-icon.mjs). `colour` is
// okhsl.js's functions: globals on the page, a sandbox in Node.

// The gradient's params come from params.js, so the ranges match the pages.
const gradient = (...keys) => keys.map((key) => globalThis.PARAMS.find((p) => p.key === key));

const POSITION = [
  { group: "Position" },
  // Clockwise from the first colour at the top.
  { key: "angle", label: "Gradient angle", min: -90, max: 90, value: 0 },
  { key: "size", label: "Hand size (% of height)", min: 30, max: 100, value: 80 },
  { key: "raise", label: "Hand y-offset", min: -50, max: 50, value: 8 },
  { key: "opacity", label: "Hand opacity", min: 0, max: 100, value: 100 },
];
// Icon Composer's settings for the hand, starting on its own defaults.
const COMPOSER = [
  { group: "Composer" },
  { key: "glass", label: "Liquid Glass", type: "checkbox", value: true },
  { key: "specular", label: "Specular highlight", type: "checkbox", value: true },
  { key: "shadow", label: "Shadow", type: "select", options: [["neutral", "Neutral"], ["layer-color", "Chromatic"], ["none", "None"]], value: "neutral" },
  { key: "shadowOpacity", label: "Shadow opacity", min: 0, max: 100, value: 50 },
  { key: "translucent", label: "Translucency", type: "checkbox", value: true },
  { key: "translucency", label: "Translucency amount", min: 0, max: 100, value: 30 },
  { key: "blur", label: "Blur", min: 0, max: 100, value: 0 },
];

// iOS reads only how light each part of a tinted icon is, and turns black to
// white into dark to light in the user's own tint (or into clear glass), so the
// tinted design has shades where the others have colours.
const COLOUR = [
  { group: "Colours" },
  ...gradient("cap"),
  { subgroup: "Gradient bottom (primary)" },
  ...gradient("h", "s", "l"),
  { subgroup: "Gradient top" },
  ...gradient("dh", "ds", "dl"),
  { subgroup: "Hand fill" },
  { key: "fill", label: "Colour", type: "select", options: [["black", "Black"], ["white", "White"]], value: "black" },
  { subgroup: "Hand stroke" },
  { key: "th", label: "Hue offset", min: -180, max: 180, value: 0 },
  { key: "ts", label: "Saturation", min: 0, max: 100, value: 100 },
  { key: "tl", label: "Lightness", min: 0, max: 100, value: 100 },
  ...POSITION,
  ...COMPOSER,
];
const TINTED = [
  { group: "Colours, dark to light" },
  { key: "bottomShade", label: "Gradient bottom", min: 0, max: 100, value: 5 },
  { key: "topShade", label: "Gradient top", min: 0, max: 100, value: 20 },
  { key: "fillShade", label: "Hand fill", min: 0, max: 100, value: 100 },
  { key: "outlineShade", label: "Hand stroke", min: 0, max: 100, value: 0 },
  ...POSITION,
  ...COMPOSER,
];

// The designs an Icon Composer document can hold, and each one's params.
export const DESIGNS = {
  default: { label: "Default", params: COLOUR },
  dark: { label: "Dark", params: COLOUR },
  tinted: { label: "Clear/Tint", params: TINTED },
};

// The six icons iOS shows, in Icon Composer's order and by its names for them
// (`rendition`), and the design each is made from. Apple draws both clear and
// both tinted icons from the one design, so they can't have their own.
export const ICONS = [
  { id: "default", label: "Default", design: "default", rendition: "Default" },
  { id: "dark", label: "Dark", design: "dark", rendition: "Dark" },
  { id: "clear-light", label: "Clear, light", design: "tinted", rendition: "ClearLight" },
  { id: "clear-dark", label: "Clear, dark", design: "tinted", rendition: "ClearDark" },
  { id: "tinted-light", label: "Tinted, light", design: "tinted", rendition: "TintedLight" },
  { id: "tinted-dark", label: "Tinted, dark", design: "tinted", rendition: "TintedDark" },
];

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

// Every design, from data that has them by name.
export function cleanDesigns(data) {
  return Object.fromEntries(Object.entries(DESIGNS).map(([design, { params }]) => {
    if (!data?.[design]) throw new Error(`There’s no ${design} icon in this JSON.`);
    const edited = params.filter((p) => p.key);
    return [design, cleaned(edited, data[design], Object.fromEntries(edited.map((p) => [p.key, p.value])))];
  }));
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

// The colour of each part, in sRGB from 0 to 1. The gradient starts at the top.
function iconColours(colour, design, icon) {
  if (design === "tinted") {
    return {
      gradient: [grey(icon.topShade), grey(icon.bottomShade)],
      outline: grey(icon.outlineShade), fill: grey(icon.fillShade),
    };
  }
  const { primary, secondary, text } = colour.brandColours(icon);
  return {
    gradient: colour.gradientSrgb(secondary, primary),
    outline: colour.oklabSrgb(text), fill: icon.fill === "white" ? [1, 1, 1] : [0, 0, 0],
  };
}

// What black and white turn into in each of Apple's looks, measured from Icon
// Composer's renders. Clear glass is as it looks on black.
const CLEAR = { "clear-dark": ["2b2b2b", "ebebeb"], "clear-light": ["7d7d7d", "f8f8f8"] };
// The six colours that Icon Composer's tint slider blends between, evenly spaced
// from red and back round to it. Each look has its black and white at no strength
// and at full strength, and Icon Composer blends evenly from one to the other.
export const TINTS = [
  { label: "Red", "tinted-light": [["a87271", "fef4f3"], ["f62c28", "ffe6e5"]], "tinted-dark": [["1a1a1a", "835d59"], ["1a1a1a", "e04838"]] },
  { label: "Orange", "tinted-light": [["a88772", "fef8f4"], ["f69928", "fffce5"]], "tinted-dark": [["1a1a1a", "b9a791"], ["1a1a1a", "e6a14a"]] },
  { label: "Yellow", "tinted-light": [["a79871", "fefbf4"], ["f6cd29", "ffffe6"]], "tinted-dark": [["1a1a1a", "d5cdaf"], ["1a1a1a", "ebcf57"]] },
  { label: "Green", "tinted-light": [["729973", "f3fbf4"], ["27d135", "e6ffe8"]], "tinted-dark": [["1a1a1a", "9eb799"], ["1a1a1a", "6ccd56"]] },
  { label: "Blue", "tinted-light": [["7271a8", "f4f3fe"], ["282af6", "e5e5ff"]], "tinted-dark": [["1a1a1a", "27285a"], ["1a1a1a", "1b1fe9"]] },
  { label: "Purple", "tinted-light": [["8872a3", "f8f4fd"], ["9f28eb", "fce5ff"]], "tinted-dark": [["1a1a1a", "624974"], ["1a1a1a", "9731df"]] },
];
const rgb = (text) => [0, 2, 4].map((i) => parseInt(text.slice(i, i + 2), 16) / 255);

// Icon Composer ignores paint-order, so the outline is its own path underneath.
function handPaths(icon, colours) {
  const outline = hex(colours.outline);
  return `  <path fill="${outline}" stroke="${outline}" stroke-width="32" stroke-linejoin="round" ${place(icon)}/>
  <path fill="${hex(colours.fill)}" ${place(icon)}/>`;
}

// The gradient's ends are far enough apart to put its first and last colours in
// opposite corners at any angle.
function gradientRect({ gradient }, { angle }) {
  const turn = (angle * Math.PI) / 180;
  const [x, y] = [-Math.sin(turn), Math.cos(turn)];
  const half = (Math.abs(x) + Math.abs(y)) / 2;
  const at = (direction) => (0.5 + direction * half).toFixed(4);
  const stops = gradient
    .map((rgb, i, all) => `<stop offset="${(i / (all.length - 1)).toFixed(4)}" stop-color="${hex(rgb)}"/>`);
  return `  <linearGradient id="g" x1="${at(-x)}" y1="${at(-y)}" x2="${at(x)}" y2="${at(y)}">
    ${stops.join("\n    ")}
  </linearGradient>
  <rect width="1024" height="1024" fill="url(#g)"/>`;
}

// The default icon as a plain square, for iOS to round the corners of when
// someone adds the website to their Home Screen.
export function touchSvg(colour, designs) {
  const icon = designs.default;
  const colours = iconColours(colour, "default", icon);
  return svg(`${gradientRect(colours, icon)}
  <g opacity="${icon.opacity / 100}">
${handPaths(icon, colours)}
  </g>`);
}

// One of ICONS with its corners, and roughly what Apple's glass, highlight, shadow
// and translucency look like. `tint` is one of TINTS, by its place in the list,
// and `strength` is out of 100. Blur is left out, since a smooth gradient looks the
// same blurred.
export function previewSvg(colour, { id, design }, designs, { tint, strength }) {
  const icon = designs[design];
  let colours = iconColours(colour, design, icon);
  if (design === "tinted") {
    const [none, full] = CLEAR[id] ? [CLEAR[id], CLEAR[id]] : TINTS[tint][id];
    const [dark, light] = none.map((end, i) => mix(rgb(end), rgb(full[i]), strength / 100));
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
${gradientRect(colours, icon)}
  <g filter="url(#shadow)" opacity="${icon.opacity / 100}"><g mask="url(#translucency)">
${edge}
${handPaths(icon, colours)}
  </g></g>
  </g>`);
}

// An Icon Composer document's files, from every design.
export function iconDocument(colour, designs) {
  const names = Object.keys(DESIGNS);
  const files = {};
  const colours = Object.fromEntries(names.map((design) => [design, iconColours(colour, design, designs[design])]));
  const file = (layer, design) => `${layer}${design === "default" ? "" : `-${design}`}.svg`;
  for (const design of names) {
    files[`Assets/${file("hand", design)}`] = svg(handPaths(designs[design], colours[design]));
    files[`Assets/${file("gradient", design)}`] = svg(gradientRect(colours[design], designs[design]));
  }

  // One setting for every design, or one each where they differ. A setting on
  // Icon Composer's own default is left out.
  const setting = (key, valueFor, standard) => {
    const values = names.map((design) => [design, valueFor(designs[design], design)]);
    const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
    if (values.every(([, v]) => same(v, values[0][1]))) return same(values[0][1], standard) ? {} : { [key]: values[0][1] };
    return { [`${key}-specializations`]: values.map(([design, value]) => (design === "default" ? { value } : { appearance: design, value })) };
  };

  // Icon Composer's own gradient fill takes only two colours and mixes them in
  // sRGB, so the OKLCH gradient is a layer behind the hand, flat, with
  // the fill as a backstop.
  const document = {
    ...setting("fill", (icon, design) => ({ solid: `srgb:${colours[design].gradient.at(-1).map((x) => x.toFixed(5)).join(",")},1.00000` })),
    groups: [
      {
        ...setting("blur-material", (icon) => icon.blur / 100, 0),
        layers: [{
          ...setting("glass", (icon) => icon.glass, true),
          ...setting("image-name", (icon, design) => file("hand", design)),
          name: "hand",
          ...setting("opacity", (icon) => icon.opacity / 100, 1),
        }],
        ...setting("shadow", (icon) => ({ kind: icon.shadow, opacity: icon.shadowOpacity / 100 }), { kind: "neutral", opacity: 0.5 }),
        ...setting("specular", (icon) => icon.specular, true),
        ...setting("translucency", (icon) => ({ enabled: icon.translucent, value: icon.translucency / 100 }), { enabled: true, value: 0.3 }),
      },
      {
        layers: [{ ...setting("image-name", (icon, design) => file("gradient", design)), name: "gradient" }],
        shadow: { kind: "none", opacity: 0 },
        specular: false,
      },
    ],
    "supported-platforms": { squares: "shared" },
  };
  files["icon.json"] = JSON.stringify(document, null, 2) + "\n";
  return files;
}
