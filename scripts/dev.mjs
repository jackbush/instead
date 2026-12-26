// Serves the website straight from the source files, so a reload shows an edit,
// with addresses that work without .html as they do on GitHub Pages. On a Mac
// with Xcode it also draws icons with Apple's renderer for /design/icons.
//
//   npm run dev
//
// PORT changes the port.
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
    const files = siteFiles();
    // A folder's page needs the slash for its links to work.
    if (files.has(`${path}/index.html`)) return res.writeHead(302, { location: `/${path}/` }).end();
    const found = [path, `${path}.html`, `${path}index.html`].find((p) => files.has(p));
    if (!found) return res.writeHead(404).end("Not found");
    res.writeHead(200, { "content-type": TYPES[extname(found)] ?? "application/octet-stream", "cache-control": "no-store" });
    res.end(files.get(found)());
  } catch (error) {
    console.error(error);
    if (!res.headersSent) res.writeHead(500, { "content-type": "text/plain" });
    res.end(error.message);
  }
}).listen(PORT, "127.0.0.1", () => {
  const pages = ["", "design", "design/icons", "design/gradients", ...Object.keys(SCREENS).map((slug) => `design/${slug}`)];
  console.log(pages.map((p) => `http://localhost:${PORT}/${p}`).join("\n"));
});
