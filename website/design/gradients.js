// The gradient's params, light and dark, on the real suggestion page in a frame.
import { buildPanel, control, controls, element } from "./studio.js";
import { cleaned } from "./icon.js";

const EDITED = PARAMS.filter((p) => p.key);
// The hue is random on every visit and the guide line is only for looking at,
// so dark mode can't have its own.
const SHARED = ["h", "guide"];
const frame = document.getElementById("page");
let light, dark; // every param, and the ones dark mode changes
let mode = "light";

const SAVED = Object.fromEntries(EDITED.map((p) => [p.key, p.value]));
const values = () => (mode === "dark" ? { ...light, ...dark } : light);
const paint = () => frame.contentWindow.studio.set(values(), mode === "dark");

const { form, save, start } = buildPanel({
  name: "gradients",
  read: () => ({ params: light, dark }),
  load(data) {
    light = cleaned(EDITED, data?.params ?? {}, SAVED);
    const own = data?.dark ?? DARK;
    dark = cleaned(EDITED.filter((p) => p.key in own && !SHARED.includes(p.key)), own, light);
    build();
    paint();
  },
});

function change(key, value) {
  (mode === "dark" && !SHARED.includes(key) ? dark : light)[key] = value;
  paint();
  save();
}

function build() {
  const appearance = { key: "mode", label: "Appearance", type: "select", options: [["light", "Light"], ["dark", "Dark"]] };
  form.replaceChildren(
    control(appearance, mode, (value) => { mode = value; build(); paint(); form.elements.mode.focus(); }),
    ...controls(PARAMS, values(), change, mode === "dark" ? { ...SAVED, ...DARK } : SAVED),
  );
  form.elements.guide.closest("label").after(element("button", {
    type: "button", textContent: "New curve", onclick: () => frame.contentWindow.studio.newCurve(),
  }));
}

// Shuffle changes the hue on the page.
addEventListener("hue", ({ detail }) => {
  form.elements.h.value = detail;
  form.elements.h.dispatchEvent(new Event("input"));
});

frame.addEventListener("load", () => {
  const script = frame.contentDocument.createElement("script");
  script.src = "design/gradients-frame.js";
  script.addEventListener("load", start, { once: true });
  frame.contentDocument.head.append(script);
});
frame.src = "../suggestion.html";
