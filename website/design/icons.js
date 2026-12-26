// The icons made from the selected design, its settings, and Icon Composer's drawing of all six.
import { buildPanel, control, controls, element } from "./studio.js";
import { DESIGNS, ICONS, TINTS, cleanDesigns, previewSvg } from "./icon.js";

const preview = document.getElementById("preview");
const saved = cleanDesigns((await (await fetch("icons.json")).json()).icons);
let designs;
let selected = "default"; // one of DESIGNS
// These aren't part of the design: on an iPhone the tint is the user's choice, and
// a new one starts at full strength.
const view = { tint: 0, strength: 100 };
const VIEW = [
  { key: "tint", label: "Tint (preview only)", min: 0, max: TINTS.length - 1, names: TINTS.map(({ label }) => label) },
  { key: "strength", label: "Tint strength (preview only)", min: 0, max: 100 },
];

const { form, save, start } = buildPanel({
  name: "icons",
  read: () => ({ icons: designs }),
  load(data) {
    if (data && !data.icons) throw new Error("There are no icons in this JSON.");
    let icons = data?.icons;
    // A browser can still hold what this page used to save: a list, with where
    // each icon was used as its `pin`, and outlines with every value an offset.
    if (Array.isArray(icons)) icons = Object.fromEntries(icons.map((icon) => [icon.pin, icon]));
    icons = Object.fromEntries(Object.entries(icons ?? {}).map(([design, icon]) =>
      [design, "os" in icon ? { ...icon, th: icon.oh, ts: icon.s + icon.os, tl: icon.l + icon.ol } : icon]));
    designs = cleanDesigns({ ...saved, ...icons });
    refresh();
    changed(Object.keys(DESIGNS));
    render();
  },
});

const shown = () => ICONS.filter(({ design }) => design === selected);

function drawSelected() {
  shown().forEach((icon, i) => {
    preview.children[i].src = `data:image/svg+xml,${encodeURIComponent(previewSvg(globalThis, icon, designs, view))}`;
  });
}

function changed(names = [selected]) {
  drawSelected();
  names.forEach((name) => edited.add(name));
  fade(names);
}

// Fades Apple's drawings of these designs while they're out of date.
function fade(names) {
  ICONS.forEach(({ design }, i) => {
    if (names.includes(design)) buttons[i].classList.toggle("stale", edited.has(design));
  });
}

function select(design) {
  selected = design;
  refresh();
}

function refresh() {
  const shared = shown().length > 1;
  form.replaceChildren(
    control({ key: "icon", label: "Icon", type: "select", options: Object.entries(DESIGNS).map(([design, { label }]) => [design, label]) }, selected, (value) => {
      select(value);
      form.elements.icon.focus();
    }),
    ...(shared ? [element("p", { textContent: "The clear and tinted icons share these settings, because iOS makes all four from one design." }),
      ...controls(VIEW, view, (key, value) => { view[key] = value; changed(); })] : []),
    ...controls(DESIGNS[selected].params, designs[selected], (key, value) => { designs[selected][key] = value; changed(); save(); }, saved[selected]),
  );
  preview.classList.toggle("shared", shared);
  preview.replaceChildren(...shown().map(({ label }) => element("img", { alt: label })));
  ICONS.forEach(({ design }, i) => { buttons[i].ariaPressed = design === selected; });
  drawSelected();
}

// Apple's own drawings, which only the dev server can do. They wait for
// a slider to be let go, because each drawing takes a moment.
const canRender = ["localhost", "127.0.0.1"].includes(location.hostname);
const renders = document.getElementById("renders");
const status = document.getElementById("render-status");
const images = Object.fromEntries(ICONS.map(({ id }) => [id, element("img", { alt: "" })]));
const buttons = ICONS.map(({ id, label, design }) =>
  element("button", { type: "button", onclick: () => select(design) }, images[id], element("span", {}, label)));
renders.append(...buttons);
document.getElementById("apple").hidden = !canRender;
const edited = new Set(); // the designs that have changed since they were drawn
let rendering = false;
let waiting = false; // for a rendering to finish, to start another

async function render() {
  if (!canRender || !edited.size) return;
  if (rendering) {
    waiting = true;
    return;
  }
  rendering = true;
  const names = [...edited];
  edited.clear();
  try {
    const response = await fetch("render", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ icons: designs, ...view, edited: names }) });
    if (!response.ok) throw new Error(await response.text());
    for (const [id, src] of Object.entries(await response.json())) images[id].src = src;
    fade(names);
    status.textContent = "";
  } catch (error) {
    names.forEach((name) => edited.add(name));
    status.textContent = error.message;
  }
  rendering = false;
  if (waiting) {
    waiting = false;
    render();
  }
}
form.addEventListener("change", render);
// A slider let go where it started has no change event.
document.addEventListener("pointerup", render);

start();
