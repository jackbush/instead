import { SCREENS } from "./screens.js";
import { element } from "./studio.js";

document.getElementById("screens").append(...Object.entries(SCREENS).map(([slug, { name }]) =>
  element("li", {}, element("a", { className: "btn glass", href: slug, textContent: name }))));

// Always dark.
Object.assign(params, DARK);
paintBackground(document.getElementById("bg"));
