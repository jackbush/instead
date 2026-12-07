// Writes the iOS app icon as an Icon Composer document: the logo's hand (black
// with a white outline) at 80% of the height, on the brand gradient for one
// hue, with the secondary colour at the top and the primary at the bottom like
// the pages. Lightness and max chroma default to the brand's.
// Usage: node scripts/app-icon.mjs <hue> <out.icon> [lightness] [max chroma]
// The icon now: node scripts/app-icon.mjs 300 apple/Instead/AppIcon.icon 78 0.31
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { colour, values } from "./brand.mjs";

const [hue, out] = [Number(process.argv[2]), process.argv[3]];
if (!Number.isFinite(hue) || !out) throw new Error("usage: node scripts/app-icon.mjs <hue> <out.icon> [lightness] [max chroma]");
const l = Number(process.argv[4] ?? values.l), cap = Number(process.argv[5] ?? values.cap);

const { primary, secondary } = colour.brandColours({ ...values, h: hue, l, cap });
const hex = (rgb) => "#" + rgb.map((x) => Math.round(x * 255).toString(16).padStart(2, "0")).join("");

// Phosphor hand-palm (fill), as in src/shared/icons/icon.svg. On its 256 grid
// the glyph spans y 16-240 and its outline adds 16 each side, so 256 units
// make 80% of 1024. Lifted slightly for optical centring, as in the logo.
const HAND = /\bd="([^"]+)"/.exec(readFileSync(new URL("../src/shared/icons/icon.svg", import.meta.url), "utf8"))[1];
const scale = (0.8 * 1024) / 256;
// Icon Composer ignores paint-order, so the outline is its own path underneath.
const place = `transform="translate(512 500) scale(${scale}) translate(-128 -128)" d="${HAND}"`;
const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <path fill="#fff" stroke="#fff" stroke-width="32" stroke-linejoin="round" ${place}/>
  <path fill="#000" ${place}/>
</svg>
`;

// Icon Composer's own gradient fill takes only two colours and mixes them in
// sRGB, so the OKLCH gradient is drawn as a layer behind the hand, flat (no
// glass highlight or shadow), with the fill as a backstop.
const stops = colour.gradientSrgb(secondary, primary)
  .map((rgb, i, all) => `<stop offset="${(i / (all.length - 1)).toFixed(4)}" stop-color="${hex(rgb)}"/>`);
const gradient = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024" width="1024" height="1024">
  <linearGradient id="g" x1="0" y1="0" x2="0" y2="1">
    ${stops.join("\n    ")}
  </linearGradient>
  <rect width="1024" height="1024" fill="url(#g)"/>
</svg>
`;

const icon = {
  fill: { solid: `srgb:${colour.oklabSrgb(primary).map((x) => x.toFixed(5)).join(",")},1.00000` },
  groups: [
    { layers: [{ "image-name": "hand.svg", name: "hand" }] },
    { layers: [{ "image-name": "gradient.svg", name: "gradient" }], shadow: { kind: "none", opacity: 0 }, specular: false },
  ],
  "supported-platforms": { squares: "shared" },
};

mkdirSync(`${out}/Assets`, { recursive: true });
writeFileSync(`${out}/Assets/hand.svg`, svg);
writeFileSync(`${out}/Assets/gradient.svg`, gradient);
writeFileSync(`${out}/icon.json`, JSON.stringify(icon, null, 2) + "\n");
