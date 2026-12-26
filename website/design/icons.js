// The group of icons, the selected one enlarged, and its settings.
import { buildPanel, control, controls, element } from "./studio.js";
import { KINDS, LOOKS, PARAMS_BY_KIND, PINS, TINTED_LOOKS, cleanIcon, cleanIcons, previewSvg } from "./icon.js";

const group = document.getElementById("group");
const preview = document.querySelector("#preview img");
const saved = cleanIcons((await (await fetch("icons.json")).json()).icons);
let icons = [];
let selected = 0; // index into icons
// How tinted icons are shown. It isn't part of the icon: on an iPhone the look
// and the tint are the user's choice. 0.75 is Icon Composer's own tint.
const view = { look: "tinted-dark", tint: 0.75 };
const VIEW_PARAMS = [
  { group: "Preview only, the iPhone’s owner picks these" },
  { key: "look", label: "Look", type: "select", options: TINTED_LOOKS },
  { key: "tint", label: "Tint", min: 0, max: 1, step: 0.01 },
];

const drawn = (icon) => `data:image/svg+xml,${encodeURIComponent(previewSvg(globalThis, icon, view))}`;
const pinLabel = ({ kind, pin }) => PINS[kind].find(([p]) => p === pin)[1];

const { form, save, start } = buildPanel({
  name: "icons",
  read: () => ({ icons: cleanIcons(icons) }),
  load(data) {
    icons = cleanIcons(data ? data.icons : saved);
    selected = Math.max(0, icons.findIndex((icon) => icon.pin === "default"));
    refresh();
  },
});

function drawGroup() {
  const tiles = icons.map((icon, i) => {
    const tile = element("button", { type: "button", onclick: () => { selected = i; refresh(); group.children[i].focus(); } },
      element("img", { src: drawn(icon), alt: "" }), icon.name, element("small", { textContent: icon.pin && pinLabel(icon) }));
    tile.ariaPressed = i === selected;
    return tile;
  });
  group.replaceChildren(...tiles, element("button", { type: "button", onclick: add },
    element("span", { className: "add", textContent: "+", ariaHidden: true }), "Add"));
}

// Redraws what shows the selected icon, without touching the control being used.
function drawSelected() {
  drawGroup();
  preview.src = form.querySelector(".selected").src = drawn(icons[selected]);
  clearRenders();
}

function refresh() {
  const icon = icons[selected];
  const change = (key, value) => { icon[key] = value; drawSelected(); save(); };
  form.replaceChildren(
    element("img", { className: "selected", alt: "" }),
    control({ key: "name", label: "Name", type: "text" }, icon.name, (value) => change("name", value)),
    control({ key: "pin", label: "Pinned as", type: "select", options: PINS[icon.kind] }, icon.pin, (pin) => {
      // Each pin has one icon, so this takes it from the one that had it.
      if (pin) for (const other of icons) if (other.pin === pin) other.pin = "";
      change("pin", pin);
    }),
    control({ key: "kind", label: "Kind", type: "select", options: KINDS }, icon.kind, (kind) => {
      // The other kind's settings stay on the icon until the page is reloaded, in
      // case this is changed back.
      const next = { ...icon, ...cleanIcon({ ...icon, kind }) };
      if (!PINS[kind].some(([p]) => p === icon.pin)) next.pin = "";
      icons[selected] = next;
      refresh();
      save();
      form.elements.kind.focus();
    }),
    ...(icon.kind === "tinted" ? controls(VIEW_PARAMS, view, (key, value) => { view[key] = value; drawSelected(); }) : []),
    ...controls(PARAMS_BY_KIND[icon.kind], icon, change, saved.find(({ id }) => id === icon.id)),
    element("button", { type: "button", textContent: "Delete icon", disabled: icons.length === 1, onclick: remove }),
  );
  drawSelected();
}

// A new icon starts as a copy of the selected one.
function add() {
  icons.push({ id: crypto.randomUUID(), name: `Icon ${icons.length + 1}`, pin: "", ...cleanIcon(icons[selected]) });
  selected = icons.length - 1;
  refresh();
  save();
  form.elements.name.select();
}

function remove() {
  if (!confirm(`Delete ${icons[selected].name || "this icon"}?`)) return;
  icons.splice(selected, 1);
  selected = Math.min(selected, icons.length - 1);
  refresh();
  save();
}

// Apple's own drawing of the icon, which only the dev server can do.
const renders = document.getElementById("renders");
const status = document.getElementById("render-status");
let request = 0; // an edit makes any drawing on its way out of date
function clearRenders() {
  request += 1;
  renders.replaceChildren();
  status.textContent = "";
}

// The pinned looks, with a tinted icon in its place among them even if it isn't
// pinned. Any other unpinned icon is drawn as if it were the only one.
function looks() {
  const icon = icons[selected];
  if (icon.kind === "colour" && !LOOKS.includes(icon.pin)) return { default: icon };
  const pinned = Object.fromEntries(LOOKS.map((look) => [look, icons.find(({ pin }) => pin === look)]));
  if (icon.kind === "tinted") pinned.tinted = icon;
  return { ...pinned, default: pinned.default ?? icon };
}

document.getElementById("render").addEventListener("click", async () => {
  clearRenders();
  const mine = request;
  status.textContent = "Rendering…";
  let images, problem = "";
  try {
    const response = await fetch("render", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ ...looks(), tint: view.tint }) });
    if (!response.ok) throw new Error(await response.text());
    images = await response.json();
  } catch (error) {
    problem = error.message;
  }
  if (mine !== request) return;
  status.textContent = problem;
  if (images) renders.replaceChildren(...Object.entries(images).map(([name, src]) => element("figure", {}, element("img", { src, alt: "" }), name)));
});
document.getElementById("apple").hidden = !["localhost", "127.0.0.1"].includes(location.hostname);

start();
