// options.html: the settings. The choices themselves are in choices.js.

import { ext, syncFromApp, linkToApp } from "./settings.js";
import { load, reset, copyBackground, setFade } from "./choices.js";

const $ = (id) => document.getElementById(id);
const resetButton = $("reset"), topFade = $("top-fade");

// Settings save as they go, so Back only leaves. It's a link to the home page,
// but from there (?home) it goes back in the history, since the address may
// have the site the user was sent from. A tab the settings were opened in has
// nothing to go back to.
$("back").addEventListener("click", (e) => {
  if (!new URLSearchParams(location.search).has("home") || history.length < 2) return;
  e.preventDefault();
  history.back();
});
// Safari's page closes its tab, through the API because pages can only close
// tabs a script opened.
$("close").addEventListener("click", async () => ext.tabs.remove((await ext.tabs.getCurrent()).id));
cutOut($("open-app"));
linkToApp($("open-app"));

// The strip over the top of the page has the part of the gradient it covers, so
// the text seems to fade out as it scrolls under.
function paintFade() {
  if (topFade.clientHeight) copyBackground(topFade, topFade.clientHeight / innerHeight);
}
const fadeTop = () => setFade(topFade, scrollY);
paintFade();
fadeTop();
addEventListener("resize", paintFade);
addEventListener("appearance", paintFade);
addEventListener("scroll", fadeTop);

resetButton.addEventListener("click", reset);

// In Safari the settings are in the Instead app, so the page keeps only the
// access banner, since access has to be granted here in Safari, and a link to
// the app. The app is paid for, so it doesn't ask for a coffee either.
const inApp = await syncFromApp().catch(() => false);
if (inApp) {
  for (const el of [$("in-app"), $("app-actions")]) el.hidden = false;
  for (const el of [$("about"), $("back"), topFade, resetButton, document.querySelector(".fields")]) el.hidden = true;
}
resetButton.disabled = !(await load(inApp));
