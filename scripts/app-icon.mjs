// Writes the icons pinned in website/design/icons.json, which is the JSON that
// /design/icons copies out:
//   App default, dark, tinted   apple/Instead/AppIcon.icon, for Icon Composer
//   Website touch icon          src/shared/icons/apple-touch-icon.png (needs a Mac)
// Alternates stay in the JSON until the app has a setting for them.
// Usage: node scripts/app-icon.mjs
import { execFile } from "node:child_process";
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { tmpdir } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";
import { promisify } from "node:util";
import { colour } from "./brand.mjs";
import { LOOKS, cleanIcon, cleanIcons, flatSvg, iconDocument } from "../website/design/icon.js";

const run = promisify(execFile);
const ROOT = fileURLToPath(new URL("..", import.meta.url));
const RENDERER = "/Applications/Xcode.app/Contents/Applications/Icon Composer.app/Contents/Executables/ictool";

function writeDocument(out, looks) {
  rmSync(out, { recursive: true, force: true });
  for (const [path, content] of Object.entries(iconDocument(colour, looks))) {
    mkdirSync(dirname(join(out, path)), { recursive: true });
    writeFileSync(join(out, path), content);
  }
}

// Icon Composer's drawing of each look on iOS, as data URLs, for the dev server.
// `data` is the icon for each look, and the tint from 0 to 1.
export async function renderIcon(data) {
  const looks = Object.fromEntries(LOOKS.filter((look) => data[look]).map((look) => [look, cleanIcon(data[look])]));
  if (!looks.default) throw new Error("There’s no default icon to render.");
  const tint = Number.isFinite(data.tint) ? Math.min(1, Math.max(0, data.tint)) : 0.75;
  const dir = mkdtempSync(join(tmpdir(), "instead-icon-"));
  try {
    const icon = join(dir, "AppIcon.icon");
    writeDocument(icon, looks);
    const names = { Default: "Default", Dark: "Dark", ClearLight: "Clear, light", ClearDark: "Clear, dark", TintedLight: "Tinted, light", TintedDark: "Tinted, dark" };
    return Object.fromEntries(await Promise.all(Object.entries(names).map(async ([rendition, name]) => {
      const file = join(dir, `${rendition}.png`);
      await run(RENDERER, [icon, "--export-image", "--output-file", file, "--platform", "iOS", "--rendition", rendition, "--width", "256", "--height", "256", "--scale", "2",
        "--tint-color", String(tint), "--tint-strength", "0.5"]);
      return [name, `data:image/png;base64,${readFileSync(file).toString("base64")}`];
    })));
  } finally {
    rmSync(dir, { recursive: true, force: true });
  }
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const icons = cleanIcons(JSON.parse(readFileSync(join(ROOT, "website/design/icons.json"), "utf8")).icons);
  const pinned = (pin) => icons.find((icon) => icon.pin === pin);
  if (!pinned("default")) throw new Error("No icon is pinned as the app default.");
  writeDocument(join(ROOT, "apple/Instead/AppIcon.icon"), Object.fromEntries(LOOKS.map((look) => [look, pinned(look)])));
  console.log("Wrote apple/Instead/AppIcon.icon");

  if (pinned("touch")) {
    const dir = mkdtempSync(join(tmpdir(), "instead-icon-"));
    writeFileSync(join(dir, "icon.svg"), flatSvg(colour, pinned("touch")));
    await run("sips", ["-s", "format", "png", "-z", "180", "180", join(dir, "icon.svg"), "--out", join(ROOT, "src/shared/icons/apple-touch-icon.png")]);
    rmSync(dir, { recursive: true });
    console.log("Wrote src/shared/icons/apple-touch-icon.png");
  }
}
