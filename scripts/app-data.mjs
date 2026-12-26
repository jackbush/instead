// Writes what the iOS app shares with the pages to one JSON file:
//   params   the background's numeric params (params.js), by key
//   hues     for each hue the primary param allows, the brand's light and dark
//            colours in sRGB: the gradient as stops mixed in OKLCH, and the
//            flat fills
//   presets  the site presets (params.js)
//   packs    the suggestion packs (suggestions.txt)
//   night    which pack is for the night, and its hours (shared.js)
// Usage: node scripts/app-data.mjs <out.json>
import { readFileSync, writeFileSync } from "node:fs";
import { colour, values, darkValues } from "./brand.mjs";
import { parsePacks, NIGHT } from "../src/shared/shared.js";

const params = Object.fromEntries(globalThis.PARAMS.filter((p) => typeof p.value === "number").map((p) => [p.key, p]));
const round = (list, places = 5) => list.map((x) => Math.round(x * 10 ** places) / 10 ** places);

function colours(set) {
  const c = colour.brandColours(set);
  return {
    // Three places is finer than 8-bit colour, and keeps the file small.
    gradient: colour.gradientSrgb(c.secondary, c.primary).map((rgb) => round(rgb, 3)),
    primaryRGB: round(colour.oklabSrgb(c.primary)), inkRGB: round(colour.oklabSrgb(c.text)),
  };
}

const hues = [];
for (let h = params.h.min; h <= params.h.max; h++) {
  hues.push({ light: colours({ ...values, h }), dark: colours({ ...darkValues, h }) });
}

const packs = parsePacks(readFileSync(new URL("../src/shared/suggestions.txt", import.meta.url), "utf8"));
writeFileSync(process.argv[2], JSON.stringify({ params, hues, presets: globalThis.PRESETS, packs, night: NIGHT }) + "\n");
