// Writes the iOS app icon as an Icon Composer document: the logo's hand (black
// with a white outline) at 80% of the height, on the brand gradient for one
// hue, with the secondary colour at the top and the primary at the bottom like
// the pages. Usage: node scripts/app-icon.mjs <hue> <out.icon>
import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { colour, values } from "./brand.mjs";

const [hue, out] = [Number(process.argv[2]), process.argv[3]];
if (!Number.isFinite(hue) || !out) throw new Error("usage: node scripts/app-icon.mjs <hue> <out.icon>");

const { primary, secondary } = colour.brandColours({ ...values, h: hue });
const srgb = (lab) => `srgb:${colour.oklabSrgb(lab).map((x) => x.toFixed(5)).join(",")},1.00000`;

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

const icon = {
  fill: {
    "linear-gradient": [srgb(secondary), srgb(primary)],
    orientation: { start: { x: 0.5, y: 0 }, stop: { x: 0.5, y: 1 } },
  },
  groups: [{ layers: [{ "image-name": "hand.svg", name: "hand" }] }],
  "supported-platforms": { squares: "shared" },
};

mkdirSync(`${out}/Assets`, { recursive: true });
writeFileSync(`${out}/Assets/hand.svg`, svg);
writeFileSync(`${out}/icon.json`, JSON.stringify(icon, null, 2) + "\n");
