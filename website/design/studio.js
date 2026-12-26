// The settings panel both design tools use: its controls, copying the design
// out and pasting it in as JSON, and keeping it in this browser.

export const element = (tag, props = {}, ...children) => {
  const e = Object.assign(document.createElement(tag), props);
  e.append(...children);
  return e;
};

// One control for a param from params.js or icon.js. A value that isn't the
// `saved` one gets a dot, and a slider a mark where the saved one is. Without
// a saved value there's nothing to compare. A slider with `names` shows the name
// of each step instead of its number.
export function control(param, value, onInput, saved) {
  const { key, label, min, max, step = 1, type = "range", options, names } = param;
  const row = element("label", { className: type });
  const dot = element("span", { className: "dot", title: "Changed" });
  const compare = (now) => row.classList.toggle("changed", saved !== undefined && now !== saved);
  const listen = (input, read) => {
    input.addEventListener("input", () => { compare(read()); onInput(read()); });
    compare(value);
  };
  if (type === "select") {
    const select = element("select", { name: key }, ...options.map(([v, text]) => new Option(text, v)));
    select.value = value;
    listen(select, () => select.value);
    row.append(element("span", {}, label), dot, select);
    return row;
  }
  if (type === "checkbox") {
    const input = element("input", { type, name: key, checked: value });
    listen(input, () => input.checked);
    row.append(input, element("span", {}, label), dot);
    return row;
  }
  // The label holds the number too, so the slider has a name of its own.
  const input = element("input", { type, name: key, ariaLabel: label });
  // The value goes last, because the others limit it.
  Object.assign(input, { min, max, step, value });
  const number = element("output");
  const show = () => {
    number.textContent = names?.[input.value] ?? input.value;
    if (names) input.ariaValueText = number.textContent;
  };
  input.addEventListener("input", show);
  show();
  listen(input, () => Number(input.value));
  const mark = element("span", { className: "mark" });
  mark.style.setProperty("--at", (saved - min) / (max - min));
  row.append(element("span", {}, label), dot, number, element("span", { className: "track" }, input, mark));
  return row;
}

export const controls = (params, values, onInput, saved = {}) => params.map((p) => {
  if (p.group) return element("h2", { textContent: p.group });
  if (p.subgroup) return element("h3", { textContent: p.subgroup });
  return control(p, values[p.key], (value) => onInput(p.key, value), saved[p.key]);
});

// The panel: a form to fill, over the buttons. `read` returns the design as
// plain data, and `load` takes the same data back or throws if it's wrong.
// `load(null)` goes back to the design in the repo.
export function buildPanel({ name, read, load }) {
  const KEY = `instead-design-${name}`;
  const form = element("form");
  form.addEventListener("submit", (e) => e.preventDefault());
  const status = element("p", { role: "status" });
  const button = (textContent, onclick) => element("button", { type: "button", textContent, onclick });
  const json = () => JSON.stringify({ design: name, ...read() }, null, 2);
  // Private windows can refuse localStorage.
  const save = () => {
    status.textContent = "";
    try { localStorage.setItem(KEY, json()); } catch {}
  };
  const parse = (text) => {
    const data = JSON.parse(text);
    if (data?.design !== name) throw new Error(`This isn’t JSON from the ${name} page.`);
    load(data);
  };

  const text = element("textarea", { spellcheck: false });
  const problem = element("p", { role: "alert" });
  const dialog = element("dialog", {}, element("label", {}, "JSON", text), problem, element("div", {},
    button("Use this", () => {
      try { parse(text.value); } catch (error) { problem.textContent = error.message; return; }
      save();
      dialog.close();
    }),
    button("Cancel", () => dialog.close())));
  document.body.append(dialog);

  const open = (value) => { text.value = value; problem.textContent = ""; dialog.showModal(); text.select(); };
  document.getElementById("panel").append(element("nav", {}, element("a", { href: "./", textContent: "Back" })), form, element("footer", {},
    button("Copy JSON", async () => {
      try {
        await navigator.clipboard.writeText(json());
        status.textContent = "Copied";
      } catch {
        open(json()); // to copy by hand
      }
    }),
    button("Paste JSON", () => open("")),
    button("Reset", () => {
      if (!confirm("Lose your changes and go back to the saved design?")) return;
      load(null);
      save();
    }),
    status));

  return {
    form,
    save,
    // Starts from what this browser has, or from the repo's design.
    start() {
      try { parse(localStorage.getItem(KEY)); } catch { load(null); }
    },
  };
}
