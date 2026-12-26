// One of the extension's screens, under a bar with its name.
import { SCREENS } from "./screens.js";

const frame = document.getElementById("page");
const heading = document.querySelector("h1");

function name(slug) {
  heading.textContent = frame.title = SCREENS[slug].name;
  document.title = `${SCREENS[slug].name} | Instead`;
}

const slug = location.pathname.split("/").pop().replace(/\.html$/, "");
name(slug);
frame.src = SCREENS[slug].page;

// The screens link to each other, so the name and the address follow. Only
// ?from= makes a page a different screen.
frame.addEventListener("load", () => {
  const { pathname, search } = frame.contentWindow.location;
  const page = pathname + (search.startsWith("?from=") ? search : "");
  const now = Object.keys(SCREENS).find((s) => {
    const url = new URL(SCREENS[s].page, location.href);
    return url.pathname + url.search === page;
  });
  if (!now) return;
  name(now);
  history.replaceState(null, "", now);
});
