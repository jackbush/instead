// Writes what the iOS app shares with the pages to one JSON file:
//   params   the background's numeric params (params.js), by key
//   hues     for each hue the primary param allows, the brand's colours: OKLab
//            for the gradient, which mixes in OKLab, and sRGB for flat fills
//   presets  the site presets (params.js)
//   packs    the suggestion packs (suggestions.txt)
// Usage: node scripts/app-data.mjs <out.json>
import { readFileSync, writeFileSync } from "node:fs";
import { colour, values } from "./brand.mjs";
import { parsePacks } from "../src/shared/shared.js";

const params = Object.fromEntries(globalThis.PARAMS.filter((p) => typeof p.value === "number").map((p) => [p.key, p]));
const round = (list) => list.map((x) => Math.round(x * 1e5) / 1e5);

const hues = [];
for (let h = params.h.min; h <= params.h.max; h++) {
  const c = colour.brandColours({ ...values, h });
  hues.push({
    primary: round(c.primary), secondary: round(c.secondary),
    primaryRGB: round(colour.oklabSrgb(c.primary)), inkRGB: round(colour.oklabSrgb(c.text)),
  });
}

const packs = parsePacks(readFileSync(new URL("../src/shared/suggestions.txt", import.meta.url), "utf8"));
writeFileSync(process.argv[2], JSON.stringify({ params, hues, presets: globalThis.PRESETS, packs }) + "\n");
