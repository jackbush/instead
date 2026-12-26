// The part the settings and welcome pages share: the sites, exceptions,
// suggestions and appearance, saved as they're changed, with the lines about
// privacy and coffee. A page has an empty #about and #choices for these to go
// in, a #access list for the banner and a #bg canvas, and calls load().

import {
  ext, PRESETS, DEFAULT_LISTS, loadPacks, getLists, saveLists, redirectedSites,
  normaliseSite, normaliseException, sitesWithAccess, requestAccess, missingOrigins,
} from "./settings.js";
import { parseLines, parseLinks, NIGHT } from "./shared.js";

// storage.sync allows about 8 KB per item: the key plus its JSON.
const QUOTA_BYTES_PER_ITEM = 8192;
// Typing saves once it pauses for this long.
const SAVE_DELAY_MS = 400;

const $ = (id) => document.getElementById(id);

$("about").innerHTML = `
  <p class="lede"><b>Instead</b> collects no data, ever. Settings only live in your browser, which may sync choices across your&nbsp;devices.</p>
  <p class="lede">Instead for <span id="browser">Chrome</span> is free, but you can <a href="https://ko-fi.com/jjjack" target="_blank" rel="noopener">buy me a coffee<span class="visually-hidden"> (opens in a new tab)</span></a>.</p>
`;
$("choices").innerHTML = `
  <div class="fields">
    <section>
      <h2 id="sites-h">Sites to use less</h2>
      <div id="presets" class="presets" role="group" aria-labelledby="sites-h"></div>
      <div id="sites-field" hidden>
        <p id="sites-help" class="help">Other sites, one per line.</p>
        <textarea id="sites" name="sites" rows="1" placeholder="example.com" aria-labelledby="sites-help" aria-describedby="sites-note access" spellcheck="false" autocorrect="off" autocapitalize="off" autocomplete="off" disabled></textarea>
        <ul id="sites-note" class="note" aria-live="polite"></ul>
      </div>

      <div class="subsection" role="group" aria-labelledby="exceptions-h">
        <h3 id="exceptions-h">Exceptions</h3>
        <label class="check">
          <input id="allow-messages" type="checkbox" disabled>
          <span class="box" aria-hidden="true"><svg viewBox="0 0 256 256"><path d="M232.49,80.49l-128,128a12,12,0,0,1-17,0l-56-56a12,12,0,1,1,17-17L96,183,215.51,63.51a12,12,0,0,1,17,17Z"/></svg></span>
          <span>Direct messages</span>
        </label>
        <label class="check">
          <input id="exceptions-on" type="checkbox" aria-controls="exceptions-field" disabled>
          <span class="box" aria-hidden="true"><svg viewBox="0 0 256 256"><path d="M232.49,80.49l-128,128a12,12,0,0,1-17,0l-56-56a12,12,0,1,1,17-17L96,183,215.51,63.51a12,12,0,0,1,17,17Z"/></svg></span>
          <span>Custom</span>
        </label>
        <div id="exceptions-field" hidden>
          <p id="exceptions-help" class="help">Sub-pages that are never redirected, one per line.</p>
          <textarea id="exceptions" name="exceptions" rows="1" placeholder="reddit.com/r/name" aria-labelledby="exceptions-h" aria-describedby="exceptions-help exceptions-note" spellcheck="false" autocorrect="off" autocapitalize="off" autocomplete="off" disabled></textarea>
          <ul id="exceptions-note" class="note" aria-live="polite"></ul>
        </div>
      </div>
    </section>

    <section>
      <h2 id="suggestions-h">Instead, I’d rather</h2>
      <p class="help"><button id="show-every" type="button" aria-haspopup="dialog" disabled>See what’s in each one</button></p>
      <div id="packs" class="presets" role="group" aria-labelledby="suggestions-h"></div>
      <div id="custom-field" hidden>
        <p id="custom-help" class="help">Add your own, one per line.</p>
        <textarea id="custom" name="custom" rows="1" placeholder="Water the plants" aria-labelledby="custom-help" spellcheck="true" disabled></textarea>
      </div>
      <ul id="custom-note" class="note" aria-live="polite"></ul>
    </section>

    <section>
      <h2 id="appearance-h">Appearance</h2>
      <div id="appearance" class="segments" role="radiogroup" aria-labelledby="appearance-h">
        <label class="segment"><input type="radio" name="appearance" value="auto" disabled><span>Auto</span></label>
        <label class="segment"><input type="radio" name="appearance" value="light" disabled><span>Light</span></label>
        <label class="segment"><input type="radio" name="appearance" value="dark" disabled><span>Dark</span></label>
      </div>
    </section>
  </div>

  <dialog id="every" aria-labelledby="every-h">
    <canvas id="every-bg" aria-hidden="true"></canvas>
    <button id="close-every" class="btn round" type="button" aria-label="Close"><svg class="icon" aria-hidden="true" viewBox="0 0 256 256"><path d="M208.49,191.51a12,12,0,0,1-17,17L128,145,64.49,208.49a12,12,0,0,1-17-17L111,128,47.51,64.49a12,12,0,0,1,17-17L128,111l63.51-63.52a12,12,0,0,1,17,17L145,128Z"/></svg></button>
    <div id="every-scroll" tabindex="0" role="group" aria-labelledby="every-h">
      <h2 id="every-h">Every suggestion</h2>
      <div id="every-packs"></div>
    </div>
  </dialog>

  <p id="status" class="status" role="status" aria-live="polite" hidden></p>
`;

const status = $("status"), access = $("access");
const allowMessages = $("allow-messages");
const appearances = [...$("appearance").querySelectorAll("input")];

// The Firefox build is the one with Gecko settings in its manifest.
if (ext.runtime.getManifest?.().browser_specific_settings?.gecko) $("browser").textContent = "Firefox";

// A checkbox like the direct-messages one, added to `group`.
function checkbox(group, name) {
  const label = Object.assign(document.createElement("label"), { className: "check" });
  const box = Object.assign(document.createElement("input"), { type: "checkbox", disabled: true });
  const text = Object.assign(document.createElement("span"), { textContent: name });
  label.append(box, allowMessages.nextElementSibling.cloneNode(true), text);
  group.append(label);
  return box;
}

// A ticked preset puts its sites on the list; the textarea holds the rest.
const presets = PRESETS.map((preset) => ({ preset, box: checkbox($("presets"), preset.name) }));

// A ticked pack's suggestions are shown; the ones unticked are saved as
// packsOff. The packs come from suggestions.txt as the page loads, and go
// before the Custom box.
let packs = [];
function addPacks(list) {
  packs = list.map((pack) => ({ pack, box: checkbox($("packs"), pack.label) }));
  for (const { box } of packs) box.addEventListener("change", () => settle("custom"));
  $("packs").append(fields.custom.toggle.closest("label"));
}

// Every bundled suggestion under its pack's label, in a sheet over the page.
const every = $("every"), everyScroll = $("every-scroll");
function listEvery(list) {
  const el = (tag, props) => Object.assign(document.createElement(tag), props);
  $("every-packs").replaceChildren(...list.map(({ name, label, items }) => {
    const section = el("section"), lines = el("ul");
    lines.append(...items.map((line) => {
      const li = el("li");
      li.append(...parseLinks(line).map((s) => {
        if (typeof s === "string") return s;
        const link = el("a", { href: s.href, target: "_blank", rel: "noopener", textContent: s.text });
        link.append(el("span", { className: "visually-hidden", textContent: " (opens in a new tab)" }));
        return link;
      }));
      return li;
    }));
    section.append(el("h3", { textContent: label }));
    if (name === NIGHT.pack) section.append(el("p", { textContent: NIGHT.note }));
    section.append(lines);
    return section;
  }));
}
$("show-every").addEventListener("click", () => {
  every.showModal();
  paintEvery();
  everyScroll.scrollTop = 0;
});
$("close-every").addEventListener("click", () => every.close());
// The sheet's contents cover it, so a click on the dialog itself is on the shroud.
every.addEventListener("click", (e) => { if (e.target === every) every.close(); });
everyScroll.addEventListener("scroll", () => setFade(every, everyScroll.scrollTop));

const packsOff = () => packs.filter(({ box }) => !box.checked).map(({ pack }) => pack.name);

// Ticks each preset whose sites are all on the list. Returns the sites
// the ticked presets cover, which the textarea leaves out.
function tickPresets(sites) {
  const covered = new Set();
  for (const { preset, box } of presets) {
    box.checked = preset.sites.every((s) => sites.includes(s));
    if (box.checked) preset.sites.forEach((s) => covered.add(s));
  }
  return covered;
}

// One entry per textarea. `normalise` gives the saved form of a line, or null
// if it isn't valid. Each sits in `wrap` behind the checkbox `toggle`, saved
// as `on`: ticked shows the field and turns its lines on; unticked hides it
// and keeps the lines, turned off.
const toggled = (toggle, on, wrap) => {
  toggle.setAttribute("aria-controls", wrap);
  return { toggle, on, wrap: $(wrap) };
};
const fields = {
  sites: {
    el: $("sites"), note: $("sites-note"), normalise: normaliseSite, what: "a site",
    ...toggled(checkbox($("presets"), "Custom"), "otherSitesOn", "sites-field"),
  },
  exceptions: {
    el: $("exceptions"), note: $("exceptions-note"), normalise: normaliseException, what: "a web address",
    ...toggled($("exceptions-on"), "exceptionsOn", "exceptions-field"),
  },
  custom: {
    el: $("custom"), note: $("custom-note"), normalise: (line) => line, extraLine: true,
    ...toggled(checkbox($("packs"), "Custom"), "customOn", "custom-field"),
  },
};

function showField(field) {
  field.wrap.hidden = !field.toggle.checked;
  fit(field);
}

let saved = {};            // what's in storage
let granted = new Set();   // saved sites the extension has host access to
let saveTimer = 0;         // set while typing hasn't been saved yet
let failure = "";         // why the last save didn't go through, if it didn't
let clearStatus = 0;

const background = paintBackground($("bg"));

// Copies the page's gradient, or this much of it from the top, to another
// canvas. WebGL clears its canvas after each frame, so it's drawn again first.
export function copyBackground(canvas, share = 1) {
  if (!background) return;
  const page = $("bg");
  background.draw();
  canvas.width = page.width;
  canvas.height = Math.round(page.height * share);
  canvas.getContext("2d").drawImage(page, 0, 0);
}

// The sheet has the whole gradient, stretched to fit it by the stylesheet.
const paintEvery = () => { if (every.open) copyBackground($("every-bg")); };
addEventListener("resize", paintEvery);
addEventListener("appearance", paintEvery);

// A fade comes in with the first scroll, so it isn't over the title.
export const setFade = (el, scrolled) => el.style.setProperty("--fade", Math.min(1, Math.max(0, scrolled / 24)));

addEventListener("resize", () => fitAll());

// Size a textarea to its text; the user's own suggestions get one extra line.
function fit({ el, extraLine }) {
  el.style.height = "auto";
  const frame = el.offsetHeight - el.clientHeight;
  const line = extraLine ? parseFloat(getComputedStyle(el).lineHeight) : 0;
  el.style.height = `${el.scrollHeight + frame + line}px`;
}
const fitAll = () => Object.values(fields).forEach(fit);

const bytes = (key, list) => new TextEncoder().encode(key + JSON.stringify(list)).length;

// A line's saved form; invalid lines are kept as typed. Duplicates collapse.
function tidy(key, text) {
  const seen = new Set();
  const out = [], invalid = [];
  for (const line of parseLines(text)) {
    const clean = fields[key].normalise(line);
    if (clean === null) { out.push(line); invalid.push(line); }
    else if (!seen.has(clean)) { seen.add(clean); out.push(clean); }
  }
  return { text: out.join("\n"), valid: [...seen], invalid };
}

// Fills a note list. The lists are live regions, so a change is announced
// without moving focus; one that says the same thing as before is left alone
// rather than read out again. `problems` marks the field invalid; the notice
// that an empty list means the defaults is not a problem.
function fillNote(note, messages) {
  const items = messages.map((m) => {
    const li = document.createElement("li");
    li.append(...m);
    return li;
  });
  const same = items.length === note.children.length && items.every((li, i) => li.isEqualNode(note.children[i]));
  if (!same) note.replaceChildren(...items);
}

function setNotes(key, messages, { problems = true } = {}) {
  const { el, note } = fields[key];
  fillNote(note, messages);
  el.setAttribute("aria-invalid", problems && messages.length ? "true" : "false");
}

// With every pack off and none of their own, the page shows every pack
// (suggestionsFor), so say so.
const noSuggestions = (custom) => packsOff().length === packs.length && !(fields.custom.toggle.checked && custom.length)
  ? [["With every kind turned off and none of your own, you’ll get all of them."]] : [];

const code = (text) => Object.assign(document.createElement("code"), { textContent: text });

// The pill in the corner says whether everything is saved: "saving",
// "saved" or "error" (until the next save goes through). A "message" shows
// for a few seconds, then the pill goes back to the save state.
function setStatus(state, message) {
  clearTimeout(clearStatus);
  status.textContent = { saving: "Saving…", saved: "Saved" }[state] ?? message;
  status.dataset.state = state;
  status.hidden = false;
  if (state === "message") {
    clearStatus = setTimeout(() => (failure ? setStatus("error", failure) : setStatus("saved")), 4000);
  }
}

function setFailure(message) {
  failure = message;
  setStatus("error", message);
}

function render(lists) {
  saved = lists;
  const covered = tickPresets(lists.sites);
  for (const { pack, box } of packs) box.checked = !lists.packsOff.includes(pack.name);
  for (const [key, field] of Object.entries(fields)) {
    field.toggle.checked = lists[field.on];
    field.wrap.hidden = !lists[field.on];
    field.el.value = lists[key].filter((line) => key !== "sites" || !covered.has(line)).join("\n");
    setNotes(key, key === "custom" ? noSuggestions(lists[key]) : [], { problems: false });
  }
  allowMessages.checked = lists.allowMessages;
  for (const radio of appearances) radio.checked = radio.value === lists.appearance;
  setAppearance(lists.appearance);
  fitAll();
}

// Whether the Instead app keeps the settings (Safari).
let appOwnsSettings = false;
// The origins the banner's Allow asks for.
let needed = [];

// A banner at the top, only when the extension lacks access it needs.
async function refreshAccess() {
  granted = new Set(await sitesWithAccess(redirectedSites(saved)));
  needed = await missingOrigins(saved, appOwnsSettings);
  if (!needed.length) return access.replaceChildren();
  if (access.children.length) return;
  const button = document.createElement("button");
  button.type = "button";
  button.className = "btn";
  button.textContent = "Allow";
  const li = document.createElement("li");
  li.append("Instead needs your permission to work", button);
  access.replaceChildren(li);
}

// The request comes first: Firefox only shows the prompt before the first await.
access.addEventListener("click", async (e) => {
  if (!e.target.closest("button")) return;
  const request = ext.permissions.request({ origins: needed });
  try {
    if (!(await request)) setStatus("message", "Access wasn’t granted");
  } catch (error) {
    setStatus("message", `Couldn’t ask for access: ${error.message}`);
  }
  await refreshAccess();
});

// Saves every field as it stands. The storage write starts before the first
// await, so a save started while the page closes still reaches the browser.
async function save() {
  clearTimeout(saveTimer);
  saveTimer = 0;
  const result = Object.fromEntries(Object.keys(fields).map((k) => [k, tidy(k, fields[k].el.value)]));
  const lists = Object.fromEntries(Object.entries(result).map(([k, r]) => [k, r.valid]));
  const ticked = presets.filter(({ box }) => box.checked).flatMap(({ preset }) => preset.sites);
  lists.sites = [...new Set([...ticked, ...lists.sites])];
  lists.allowMessages = allowMessages.checked;
  lists.appearance = appearances.find((radio) => radio.checked).value;
  lists.packsOff = packsOff();
  for (const field of Object.values(fields)) lists[field.on] = field.toggle.checked;

  const tooLong = Object.keys(fields).find((k) => bytes(k, lists[k]) > QUOTA_BYTES_PER_ITEM);
  if (tooLong) return fail(tooLong);
  try {
    await saveLists(lists);
  } catch (error) {
    if (/quota/i.test(error.message)) return fail(Object.keys(fields).sort((a, b) => bytes(b, lists[b]) - bytes(a, lists[a]))[0]);
    return setFailure(`Not saved: ${error.message}`);
  }
  saved = lists;
  failure = "";
  if (!saveTimer) setStatus("saved");
  return result;
}

function fail(key) {
  setNotes(key, [[`This list is too long to sync: browsers allow about ${QUOTA_BYTES_PER_ITEM / 1024} KB per list. Remove some lines to save it.`]]);
  setFailure("Not saved: a list is too long");
}

// Leaving a field (or a checkbox changing) saves at once and tidies what
// was typed: lines are cleaned up, invalid ones flagged. Typing all of a
// preset's sites ticks it, and they leave the textarea.
async function settle(key) {
  const result = await save();
  if (!result) return;
  if (key) {
    const { el } = fields[key];
    const covered = key === "sites" ? tickPresets(saved.sites) : new Set();
    const text = result[key].text.split("\n").filter((line) => !covered.has(line)).join("\n");
    if (el.value !== text) { el.value = text; fit(fields[key]); }
    if (key === "custom") setNotes(key, noSuggestions(result[key].valid), { problems: false });
    else setNotes(key, result[key].invalid.map((line) => [code(line), ` isn’t ${fields[key].what}, so it’s left out.`]));
  }
  await refreshAccess();
}

for (const [key, field] of Object.entries(fields)) {
  field.el.addEventListener("input", () => {
    fit(field);
    setNotes(key, []);
    setStatus("saving");
    clearTimeout(saveTimer);
    saveTimer = setTimeout(save, SAVE_DELAY_MS);
  });
  field.el.addEventListener("change", () => settle(key));
  // Ticking Custom under the sites asks for access to them at once (Firefox
  // only shows the prompt before the first await).
  field.toggle.addEventListener("change", () => {
    if (key === "sites" && field.toggle.checked) {
      const missing = saved.sites.filter((s) => !granted.has(s));
      if (missing.length) requestAccess(missing).catch(() => {});
    }
    showField(field);
    if (field.toggle.checked && !field.el.value) field.el.focus();
    settle(key);
  });
}
allowMessages.addEventListener("change", () => settle());
for (const radio of appearances) {
  radio.addEventListener("change", () => {
    setAppearance(radio.value);
    settle();
  });
}

// Ticking a preset asks for access to its sites at once (Firefox only shows
// the prompt before the first await). Without it they're saved anyway, and
// the access note offers to ask again.
for (const { preset, box } of presets) {
  box.addEventListener("change", async () => {
    const missing = box.checked ? preset.sites.filter((s) => !granted.has(s)) : [];
    if (missing.length) requestAccess(missing).catch(() => {});
    await settle("sites");
  });
}

export async function reset() {
  if (!confirm("Reset the sites, always-allowed pages, suggestions and appearance to their defaults? Your own suggestions will be deleted.")) return;
  try {
    render(await saveLists(DEFAULT_LISTS));
    failure = "";
    await refreshAccess();
    setStatus("message", "Reset to defaults");
  } catch (error) {
    setStatus("message", `Couldn’t reset: ${error.message}`);
  }
}

// Typing that hasn't paused yet is saved as the page hides or closes. The
// browser only asks before leaving when a change couldn't be saved.
addEventListener("visibilitychange", () => { if (document.hidden && saveTimer) save(); });
addEventListener("beforeunload", (e) => {
  if (saveTimer) save();
  if (failure) e.preventDefault();
});

ext.permissions.onAdded?.addListener(() => refreshAccess());
ext.permissions.onRemoved?.addListener(() => refreshAccess());

// Fills in the choices and turns them on. Resolves to whether it could.
export async function load(app = false) {
  appOwnsSettings = app;
  try {
    const bundled = await loadPacks();
    addPacks(bundled);
    listEvery(bundled);
    $("show-every").disabled = false;
    render(await getLists());
    for (const { el, toggle } of Object.values(fields)) el.disabled = toggle.disabled = false;
    allowMessages.disabled = false;
    for (const box of [...[...presets, ...packs].map(({ box }) => box), ...appearances]) box.disabled = false;
    document.fonts.ready.then(fitAll);
    await refreshAccess();
    return true;
  } catch (error) {
    setStatus("error", `Couldn’t load your settings: ${error.message}`);
    return false;
  }
}
