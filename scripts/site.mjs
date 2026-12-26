// The website's files, for the build and the dev server: src/shared, src/page
// and website/ in one flat folder, and the extension's own pages under
// design/preview/, running as plain web pages with a stand-in for the extension
// API. Each screen at /design shows one of them in a frame.
// Usage: node scripts/site.mjs <out>
import { mkdirSync, readFileSync, readdirSync, writeFileSync } from "node:fs";
import { dirname, join, relative } from "node:path";
import { fileURLToPath } from "node:url";
import { SCREENS } from "../website/design/screens.js";

const ROOT = fileURLToPath(new URL("..", import.meta.url));
const FAKE = "fake-extension.js";
const EXTENSION_ONLY = ["manifest.json", "worker.js", "content.js", "report.js"];
// The extension's pages, by their address under design/preview/.
const PREVIEWS = { "suggestion.html": "home", "options.html": "settings", "welcome.html": "welcome" };

// Each file in these folders, later ones overriding earlier ones.
function layer(...dirs) {
  const files = new Map();
  for (const dir of dirs) {
    for (const entry of readdirSync(join(ROOT, dir), { recursive: true, withFileTypes: true })) {
      if (!entry.isFile() || entry.name === ".DS_Store") continue;
      const file = join(entry.parentPath, entry.name);
      files.set(relative(join(ROOT, dir), file), file);
    }
  }
  return files;
}

// The stand-in loads before any of the page's own scripts.
function previewPage(file) {
  let html = readFileSync(file, "utf8").replace('<meta charset="utf-8">', `$&
  <meta name="robots" content="noindex">
  <script src="${FAKE}"></script>`);
  for (const [page, address] of Object.entries(PREVIEWS)) html = html.replaceAll(`href="${page}`, `href="${address}`);
  return html;
}

// A framed copy of the home page turns off everything that acts on its tab.
// The preview is in a frame, and has to work as if it weren't.
function previewScript(file) {
  const check = "const framed = top !== self;";
  const script = readFileSync(file, "utf8");
  if (!script.includes(check)) throw new Error(`app.js no longer has "${check}"`);
  return script.replace(check, "const framed = false;");
}

// A map from each path on the website to a function that reads it.
export function siteFiles() {
  const site = new Map();
  for (const [path, file] of layer("src/shared", "src/page", "website")) site.set(path, () => readFileSync(file));
  for (const [path, file] of layer("src/shared", "src/page", "src/extension")) {
    if (EXTENSION_ONLY.includes(path)) continue;
    if (PREVIEWS[path]) site.set(`design/preview/${PREVIEWS[path]}.html`, () => previewPage(file));
    else site.set(`design/preview/${path}`, () => (path === "app.js" ? previewScript(file) : readFileSync(file)));
  }
  site.set(`design/preview/${FAKE}`, () => readFileSync(join(ROOT, "scripts", FAKE)));
  // Kept with the images it describes.
  site.set("design/screenshots.json", () => readFileSync(join(ROOT, "store/apple/screenshots.json")));
  const screen = site.get("design/screen.html");
  site.delete("design/screen.html");
  for (const slug of Object.keys(SCREENS)) site.set(`design/${slug}.html`, screen);
  return site;
}

if (process.argv[1] === fileURLToPath(import.meta.url)) {
  const out = process.argv[2];
  if (!out) throw new Error("usage: node scripts/site.mjs <out>");
  for (const [path, read] of siteFiles()) {
    mkdirSync(dirname(join(out, path)), { recursive: true });
    writeFileSync(join(out, path), read());
  }
}
