// The App Store screenshots, a row for each with every device it's taken on. A
// shot is a sketch in its colours until the dev server has rendered it.
import { buildPanel, controls, element } from "./studio.js";
import { DEVICES, SCENES, cleanShots, fileName, shotParams } from "./shots.js";
import { parsePacks, plainText } from "../shared.js";

const suggestions = parsePacks(await (await fetch("../suggestions.txt")).text()).flatMap(({ items }) => items.map(plainText));
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);
const readSaved = async () => cleanShots((await (await fetch("screenshots.json", { cache: "no-store" })).json()).shots);

let saved = await readSaved(); // what the images in the repo show
let rendered = Date.now(); // in their addresses, so new ones aren't taken from the cache
let shots;
let selected = 0;

const list = document.getElementById("shots");
const { form, save, start } = buildPanel({
  name: "screenshots",
  read: () => ({ shots }),
  load(data) {
    shots = cleanShots(data ? data.shots : saved);
    selected = Math.min(selected, shots.length - 1);
    refresh();
  },
});

function change(edit) {
  edit();
  save();
  refresh();
}

function refresh() {
  const shot = shots[selected];
  const button = (textContent, onclick, disabled = false) => element("button", { type: "button", textContent, disabled, onclick: () => change(onclick) });
  const move = (by) => () => {
    [shots[selected], shots[selected + by]] = [shots[selected + by], shots[selected]];
    selected += by;
  };
  form.replaceChildren(
    element("div", { className: "actions" },
      button("Add", () => { shots.splice(++selected, 0, { ...shot }); }, shots.length === 10),
      button("Remove", () => { shots.splice(selected, 1); selected = Math.min(selected, shots.length - 1); }, shots.length === 1),
      button("Move up", move(-1), selected === 0),
      button("Move down", move(1), selected === shots.length - 1)),
    ...controls(shotParams(shot, suggestions), shot, (key, value) => {
      shot[key] = value;
      save();
      if (key !== "scene") return draw();
      refresh(); // which has other controls
      form.elements.scene.focus();
    }, saved[selected]),
  );
  draw();
}

function draw() {
  list.replaceChildren(...shots.map((shot, i) => element("li", {},
    element("button", {
      type: "button", ariaPressed: i === selected, ariaLabel: `${i + 1}, ${SCENES[shot.scene].label}, ${SCENES[shot.scene].title(shot)}`,
      onclick: () => { selected = i; refresh(); list.children[i].firstChild.focus(); },
    }, ...Object.entries(DEVICES).map(([id, device]) => picture(id, device, shot, i))))));
}

function picture(id, { label, width, height }, shot, i) {
  const sketch = element("span", { className: "sketch" }, element("span", {}, SCENES[shot.scene].title(shot)));
  const c = brandColours({ ...values, ...(shot.dark ? DARK : {}), h: shot.hue });
  const css = (lab) => `rgb(${oklabSrgb(lab).map((x) => Math.round(x * 255)).join(" ")})`;
  sketch.style.background = `linear-gradient(${css(c.secondary)}, ${css(c.primary)})`;
  sketch.style.color = css(c.text);
  const frame = element("span", { className: "shot" }, sketch);
  frame.style.aspectRatio = `${width} / ${height}`;
  frame.style.flexGrow = width / height;
  if (canRender && same(shot, saved[i])) {
    const image = element("img", { alt: "", src: `renders/${fileName(id, i, shot)}?${rendered}` });
    image.addEventListener("error", () => image.remove());
    frame.append(image);
  }
  frame.title = label;
  return frame;
}

const values = Object.fromEntries(PARAMS.filter(({ key }) => key).map(({ key, value }) => [key, value]));

// Only the dev server can render, since it takes this Mac's simulators.
const canRender = ["localhost", "127.0.0.1"].includes(location.hostname);
const render = document.getElementById("render");
const status = document.getElementById("render-status");
render.disabled = !canRender;
if (!canRender) status.textContent = "Run npm run dev on a Mac to render these.";

render.addEventListener("click", async () => {
  render.disabled = true;
  status.textContent = "Starting";
  try {
    const response = await fetch("render-screenshots", { method: "POST", headers: { "content-type": "application/json" }, body: JSON.stringify({ shots }) });
    if (!response.ok) throw new Error(await response.text());
    // One line for each step. The last one is {"error"} if it failed.
    let text = "";
    let ended;
    const reader = response.body.pipeThrough(new TextDecoderStream()).getReader();
    for (;;) {
      const { done, value } = await reader.read();
      if (done) break;
      text += value;
      const lines = text.split("\n");
      text = lines.pop();
      for (const line of lines) {
        ended = JSON.parse(line);
        if (ended.step) status.textContent = ended.step;
      }
    }
    if (!ended?.saved) throw new Error(ended?.error ?? "The dev server stopped before it finished.");
    saved = await readSaved();
    rendered = Date.now();
    refresh();
  } catch (error) {
    status.textContent = error.message;
  }
  render.disabled = false;
});

start();
