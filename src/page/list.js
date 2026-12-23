// list.html: every bundled suggestion, under its pack's label.

import { parsePacks, parseLinks, NIGHT } from "./shared.js";

paintBackground(document.getElementById("bg"));

const el = (tag, props) => Object.assign(document.createElement(tag), props);

const text = await (await fetch("suggestions.txt")).text();
document.getElementById("packs").replaceChildren(...parsePacks(text).map(({ name, label, items }) => {
  const section = el("section");
  const list = el("ul");
  list.append(...items.map((line) => {
    const li = el("li");
    li.append(...parseLinks(line).map((s) => typeof s === "string" ? s : el("a", { href: s.href, textContent: s.text })));
    return li;
  }));
  section.append(el("h2", { textContent: label }));
  if (name === NIGHT.pack) section.append(el("p", { textContent: NIGHT.note }));
  section.append(list);
  return section;
}));
