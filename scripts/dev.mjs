// Serves the website straight from the source files, with addresses that work
// without .html as they do on GitHub Pages. On a Mac with Xcode it also draws
// icons with Apple's renderer for /design/icons.
//
//   npm run dev
//
// PORT changes the port. `npm run dev` has Node restart this on any change to
// scripts/, src/ or website/, so its own code is never out of date, and
// live-reload.js reloads the page when the new one is up.
import { readFileSync } from "node:fs";
import { createServer } from "node:http";
import { extname } from "node:path";
import { siteFiles } from "./site.mjs";
import { renderIcon } from "./app-icon.mjs";
import { SCREENS } from "../website/design/screens.js";

const PORT = Number(process.env.PORT ?? 8000);
const TYPES = {
  ".html": "text/html", ".js": "text/javascript", ".css": "text/css", ".json": "application/json", ".txt": "text/plain",
  ".png": "image/png", ".jpg": "image/jpeg", ".svg": "image/svg+xml", ".woff2": "font/woff2",
};

const SERVER = String(Date.now());
const RELOADER = readFileSync(new URL("live-reload.js", import.meta.url));

// A page with the reloader, which has to be allowed to connect to this server.
function withReloader(html) {
  const page = html.replace("</head>", `  <script src="/dev/live-reload.js" data-server="${SERVER}"></script>\n</head>`);
  return page.includes("connect-src") ? page : page.replace("default-src 'none';", "$& connect-src 'self';");
}

// Only JSON is taken, since another website can't send that here without this
// server agreeing first.
async function render(req, res) {
  if (req.method !== "POST" || req.headers["content-type"] !== "application/json") return res.writeHead(405).end();
  let body = "";
  for await (const chunk of req) body += chunk;
  const images = await renderIcon(JSON.parse(body));
  res.writeHead(200, { "content-type": TYPES[".json"] }).end(JSON.stringify(images));
}

createServer(async (req, res) => {
  try {
    const path = decodeURIComponent(new URL(req.url, "http://localhost").pathname).slice(1);
    if (path === "design/render") return await render(req, res);
    if (path === "dev/live-reload.js") return res.writeHead(200, { "content-type": TYPES[".js"], "cache-control": "no-store" }).end(RELOADER);
    // Left open, so the page can tell when this server stops.
    if (path === "dev/server") return res.writeHead(200, { "content-type": "text/event-stream", "cache-control": "no-store" }).write(`data: ${SERVER}\n\n`);
    const files = siteFiles();
    // A folder's page needs the slash for its links to work.
    if (files.has(`${path}/index.html`)) return res.writeHead(302, { location: `/${path}/` }).end();
    const found = [path, `${path}.html`, `${path}index.html`].find((p) => files.has(p));
    if (!found) return res.writeHead(404).end("Not found");
    res.writeHead(200, { "content-type": TYPES[extname(found)] ?? "application/octet-stream", "cache-control": "no-store" });
    const content = files.get(found)();
    res.end(extname(found) === ".html" ? withReloader(String(content)) : content);
  } catch (error) {
    console.error(error);
    if (!res.headersSent) res.writeHead(500, { "content-type": "text/plain" });
    res.end(error.message);
  }
}).listen(PORT, "127.0.0.1", () => {
  const pages = ["", "design", "design/icons", "design/gradients", ...Object.keys(SCREENS).map((slug) => `design/${slug}`)];
  console.log(pages.map((p) => `http://localhost:${PORT}/${p}`).join("\n"));
});
