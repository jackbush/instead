// Writes the icons from website/design/icons.json, which is the JSON that
// /design/icons copies out. Needs a Mac:
//   apple/Instead/AppIcon.icon              every design, for Icon Composer
//   src/shared/icons/apple-touch-icon.png   the default one, for the website
// Usage: node scripts/app-icon.mjs [new.json]
// New JSON replaces icons.json first. `-` reads it from stdin, which is how
// `npm run icon:paste` takes what's on the clipboard.
import { execFile } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";
import { colour } from "./brand.mjs";
import { ICONS, TINTS, cleanDesigns, iconDocument, touchSvg } from "../website/design/icon.js";

const run = promisify(execFile);
const ROOT = fileURLToPath(new URL("..", import.meta.url));
const RENDERER = "/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool";

function writeDocument(out, designs) {
  rmSync(out, { recursive: true, force: true });
  for (const [path, content] of Object.entries(iconDocument(colour, designs))) {
    mkdirSync(dirname(join(out, path)), { recursive: true });
    writeFileSync(join(out, path), content);
  }
}

// Icon Composer's drawings of the icons made from the `edited` designs, on iOS, as
// data URLs by the icon's id, for the dev server. The tint is a place in TINTS,
// and its strength is out of 100.
export async function renderIcon({ icons, tint, strength, edited }) {
  const designs = cleanDesigns(icons);
  if (!TINTS[tint]) throw new Error("There’s no such tint.");
  if (!(strength >= 0 && strength <= 100)) throw new Error("The tint’s strength has to be from 0 to 100.");
  const dir = mkdtempSync(join(tmpdir(), "instead-icon-"));
  try {
    const icon = join(dir, "AppIcon.icon");
    writeDocument(icon, designs);
    return Object.fromEntries(await Promise.all(ICONS.filter(({ design }) => edited.includes(design)).map(async ({ id, rendition }) => {
      const file = join(dir, `${rendition}.png`);
      await run(RENDERER, [icon, "--export-image", "--output-file", file, "--platform", "iOS", "--rendition", rendition, "--width", "256", "--height", "256", "--scale", "2",
        "--tint-color", String(tint / TINTS.length), "--tint-strength", String(strength / 100)]);
      return [id, `data:image/png;base64,${readFileSync(file).toString("base64")}`];
    })));
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const saved = join(ROOT, "website/design/icons.json");
  const source = process.argv[2] ?? saved;
  const data = JSON.parse(readFileSync(source === "-" ? 0 : source, "utf8"));
  if (data?.design !== "icons") throw new Error("This isn’t JSON from /design/icons.");
  const designs = cleanDesigns(data.icons);
  if (source !== saved) {
    writeFileSync(saved, JSON.stringify({ design: "icons", icons: designs }, null, 2) + "\n");
    console.log("Wrote website/design/icons.json");
  }

  writeDocument(join(ROOT, "apple/Instead/AppIcon.icon"), designs);
  console.log("Wrote apple/Instead/AppIcon.icon");

  const dir = mkdtempSync(join(tmpdir(), "instead-icon-"));
  try {
    writeFileSync(join(dir, "icon.svg"), touchSvg(colour, designs));
    await run("sips", ["-s", "format", "png", "-z", "180", "180", join(dir, "icon.svg"), "--out", join(ROOT, "src/shared/icons/apple-touch-icon.png")]);
  } finally {
    rmSync(dir, { recursive: true });
  }
  console.log("Wrote src/shared/icons/apple-touch-icon.png");
}
