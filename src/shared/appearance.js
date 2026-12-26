// Light or dark, from the extension's Appearance setting. Loaded in the head
// after background.js, whose params it changes. The website has no settings,
// so its copies of these pages stay light.
//
// setAppearance(value) takes "auto", "light" or "dark". The window gets an
// "appearance" event when the page has to be recoloured.

const setAppearance = (() => {
  const KEY = "appearance";
  const DEFAULT = "auto";
  const LIGHT = Object.fromEntries(Object.keys(DARK).map((key) => [key, params[key]]));
  const deviceDark = matchMedia("(prefers-color-scheme: dark)");
  const root = document.documentElement;
  let appearance = DEFAULT;

  function apply() {
    const dark = appearance === "dark" || (appearance === "auto" && deviceDark.matches);
    if (dark === root.classList.contains("dark")) return;
    root.classList.toggle("dark", dark);
    Object.assign(params, dark ? DARK : LIGHT);
    dispatchEvent(new Event("appearance"));
  }

  function set(value) {
    appearance = value;
    // Private windows and frames can refuse localStorage.
    try { localStorage.setItem(KEY, value); } catch {}
    apply();
  }

  const ext = [globalThis.browser, globalThis.chrome].find((api) => api?.runtime?.id);
  if (ext) {
    // The extension's storage only answers after the first paint, which would
    // flash the wrong colours, so the page starts from the last value it saw.
    try { appearance = localStorage.getItem(KEY) ?? DEFAULT; } catch {}
    apply();
    deviceDark.addEventListener("change", apply);
    ext.storage.sync.get(KEY).then((saved) => set(saved[KEY] ?? DEFAULT), () => {});
    ext.storage.onChanged?.addListener((changes, area) => {
      if (area === "sync" && changes[KEY]) set(changes[KEY].newValue ?? DEFAULT);
    });
  }
  return set;
})();
