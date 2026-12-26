// Background: keeps the redirect rules and the URL watcher in step with the
// lists, and lets a tab through when the page's "Allow" link is clicked.
// Chrome runs this as a service worker and Firefox as an event page; both
// can stop it at any time, so all state lives in storage and DNR rules.

import {
  ext, DEFAULT_SITES, loadPacks, getLists, redirectedSites, allowedPages, missingOrigins, hasApp, keepFormerNewsPreset, keepNewPresetsOff,
  originFor, siteFor, isException, exceptionFilter, siteRegex, sitesWithAccess, syncFromApp, recordInApp,
} from "./settings.js";

const PAGE = ext.runtime.getURL("suggestion.html");
const BYPASS_MS = LET_THROUGH_MINUTES * 60 * 1000;
const WATCHER = "watch-url";

// Rule priorities: a let-through tab beats an exception beats the redirect.
const REDIRECT = 1;
const EXCEPTION = 2;
const BYPASS = 3;

// The page's address for an original URL. The original goes in unencoded
// because a DNR substitution can't encode it; app.js reads everything after
// "?from=" (and the fragment, which the browser carries over on a redirect).
const pageFor = (url) => `${PAGE}?from=${url}`;

// Rebuilds and expiries read-modify-write storage and rules, so run them one
// at a time.
let last = Promise.resolve();
function serial(task) {
  const run = last.then(task);
  last = run.catch((e) => console.error(e));
  return run;
}

// Redirect rules (one per site), exception rules and the URL watcher, for the
// sites the extension has host access to.
async function rebuild() {
  const lists = await getLists();
  const allowed = await sitesWithAccess(redirectedSites(lists));

  const rules = [
    ...allowedPages(lists).map((e) => ({
      priority: EXCEPTION,
      action: { type: "allow" },
      condition: { urlFilter: exceptionFilter(e), resourceTypes: ["main_frame"] },
    })),
    ...allowed.map((site) => ({
      priority: REDIRECT,
      action: { type: "redirect", redirect: { regexSubstitution: pageFor("\\0") } },
      condition: { regexFilter: siteRegex(site), requestDomains: [site], resourceTypes: ["main_frame"] },
    })),
  ].map((rule, i) => ({ id: i + 1, ...rule }));
  const old = await ext.declarativeNetRequest.getDynamicRules();
  await ext.declarativeNetRequest.updateDynamicRules({
    removeRuleIds: old.map((r) => r.id),
    addRules: rules,
  });

  // Single-page apps change URL without a request DNR could see.
  const registered = await ext.scripting.getRegisteredContentScripts({ ids: [WATCHER] });
  if (registered.length) await ext.scripting.unregisterContentScripts({ ids: [WATCHER] });
  if (allowed.length) {
    await ext.scripting.registerContentScripts([{
      id: WATCHER,
      js: ["content.js"],
      matches: allowed.map(originFor),
      runAt: "document_start",
      allFrames: false,
    }]);
  }
}

// Let-through tabs: storage.session `bypasses` maps each session rule id to
// { tabId, site, expires }.
async function getBypasses() {
  return (await ext.storage.session.get("bypasses")).bypasses ?? {};
}

async function bypass(tabId, url) {
  const site = siteFor(url, redirectedSites(await getLists()));
  if (!site) return;
  const bypasses = await getBypasses();
  const ids = Object.keys(bypasses).map(Number);
  const id = ids.find((i) => bypasses[i].tabId === tabId && bypasses[i].site === site)
    ?? Math.max(0, ...ids) + 1;
  await ext.declarativeNetRequest.updateSessionRules({
    removeRuleIds: [id],
    addRules: [{
      id,
      priority: BYPASS,
      action: { type: "allow" },
      condition: { tabIds: [tabId], urlFilter: `||${site}^`, requestDomains: [site], resourceTypes: ["main_frame"] },
    }],
  });
  bypasses[id] = { tabId, site, expires: Date.now() + BYPASS_MS };
  await ext.storage.session.set({ bypasses });
  await armAlarm(bypasses);
  await ext.tabs.update(tabId, { url });
  await record("allow", url, tabId);
}

// Leaves private windows out of Trends.
async function record(kind, url, tabId) {
  const site = siteFor(url, redirectedSites(await getLists()));
  if (!site || (await ext.tabs.get(tabId)).incognito) return;
  await recordInApp(kind, site);
}

// Drops let-throughs that have expired or whose tab closed, along with any
// session rule that has no live let-through, then sets the alarm for the next.
async function expire(closedTabId) {
  const bypasses = await getBypasses();
  const rules = await ext.declarativeNetRequest.getSessionRules();
  // Nothing to expire or clean up: most tab closes.
  if (!Object.keys(bypasses).length && !rules.length) return;
  const now = Date.now();
  for (const [id, b] of Object.entries(bypasses)) {
    if (b.expires <= now || b.tabId === closedTabId) delete bypasses[id];
  }
  await ext.declarativeNetRequest.updateSessionRules({
    removeRuleIds: rules.map((r) => r.id).filter((id) => !(id in bypasses)),
  });
  await ext.storage.session.set({ bypasses });
  await armAlarm(bypasses);
}

async function armAlarm(bypasses) {
  const times = Object.values(bypasses).map((b) => b.expires);
  if (times.length) await ext.alarms.create("expire", { when: Math.min(...times) });
  else await ext.alarms.clear("expire");
}

// The page to send a tab to, or null to leave it: for the URL watcher.
async function redirectFor(tabId, url) {
  const lists = await getLists();
  const site = siteFor(url, redirectedSites(lists));
  if (!site || isException(url, allowedPages(lists))) return null;
  if (!(await sitesWithAccess([site])).length) return null;
  const bypasses = Object.values(await getBypasses());
  const now = Date.now();
  if (bypasses.some((b) => b.tabId === tabId && b.site === site && b.expires > now)) return null;
  return pageFor(url);
}

const isHttp = (url) => typeof url === "string" && /^https?:\/\//i.test(url) && URL.canParse(url);

// Messages come from the page, content.js and report.js in a tab's top frame only: in
// Safari any website can put the page in an iframe, and a click there must not
// let a tab through.
ext.runtime.onMessage.addListener((message, sender, sendResponse) => {
  const tabId = sender.tab?.id;
  if (sender.id !== ext.runtime.id || tabId === undefined || sender.frameId !== 0) return;
  if (message?.type === "report") {
    // The worker may already be awake, so the sync it does on waking isn't enough.
    serial(syncFromApp).then(() => sendResponse(true), () => sendResponse(false));
    return true; // responds asynchronously
  }
  if (!isHttp(message?.url)) return;
  if (message.type === "bypass" && sender.url?.startsWith(PAGE)) {
    serial(() => bypass(tabId, message.url));
  } else if (message.type === "interruption" && sender.url?.startsWith(PAGE)) {
    record("interruption", message.url, tabId).catch((e) => console.error(e)).then(sendResponse);
    return true; // responds once it's counted
  } else if (message.type === "check") {
    redirectFor(tabId, message.url).then(sendResponse, () => sendResponse(null));
    return true; // responds asynchronously
  }
});

// A first install opens the welcome page, to choose the sites and packs. In
// Safari they're chosen in the app, which the settings page links to.
ext.runtime.onInstalled.addListener(({ reason, previousVersion }) => serial(async () => {
  const saved = await ext.storage.sync.get(["sites", "suggestions"]);
  if (!saved.sites) await ext.storage.sync.set({ sites: DEFAULT_SITES });
  // Settings from before the packs kept one list of suggestions: the lines
  // that aren't in a pack become the user's own.
  if (saved.suggestions) {
    const bundled = new Set((await loadPacks()).flatMap((p) => p.items));
    await ext.storage.sync.set({ custom: saved.suggestions.filter((s) => !bundled.has(s)) });
    await ext.storage.sync.remove("suggestions");
  }
  await keepFormerNewsPreset();
  if (reason === "update" && previousVersion) await keepNewPresetsOff(previousVersion);
  await rebuild();
  await expire();
  if (reason === "install") await ext.tabs.create({ url: ext.runtime.getURL(hasApp() ? "options.html" : "welcome.html") });
}));

ext.runtime.onStartup.addListener(() => serial(async () => {
  await rebuild();
  await expire();
}));

ext.storage.onChanged.addListener((changes, area) => {
  const keys = ["sites", "otherSitesOn", "exceptions", "exceptionsOn", "allowMessages"];
  if (area === "sync" && keys.some((k) => changes[k])) serial(rebuild);
});
// In Safari, access is changed in Safari's Settings, and the app shows
// whether it covers every site, so the change goes to the app too.
for (const event of [ext.permissions.onAdded, ext.permissions.onRemoved]) {
  event.addListener(() => serial(async () => { await rebuild(); await syncFromApp(); }));
}

ext.alarms.onAlarm.addListener((alarm) => {
  if (alarm.name === "expire") serial(() => expire());
});
ext.tabs.onRemoved.addListener((tabId) => serial(() => expire(tabId)));

// The extension's button opens the home page, or the settings when access is
// missing, since that's where it's asked for.
ext.action.onClicked.addListener(async () => {
  if ((await missingOrigins(await getLists(), hasApp())).length) await ext.runtime.openOptionsPage();
  else await ext.tabs.create({ url: PAGE });
});

// Safari gives the extension a new address each time it launches, but keeps the
// redirect rules with the old one in them, so a blocked link that opens Safari
// goes to a page that isn't there and leaves an empty tab. At launch this
// rewrites the rules, then sends those tabs on. Safari holds a tab's events
// until the worker wakes, and they include the link it was opened with.
if (PAGE.startsWith("safari-web-extension:")) {
  const opened = new Map();
  const note = (tabId, { url }) => { if (isHttp(url)) opened.set(tabId, url); };
  ext.tabs.onUpdated.addListener(note);
  serial(async () => {
    try {
      const rules = await ext.declarativeNetRequest.getDynamicRules();
      const page = rules.find((r) => r.action.redirect)?.action.redirect.regexSubstitution;
      if (!page || page.startsWith(PAGE)) return;
      await rebuild();
    } finally {
      ext.tabs.onUpdated.removeListener(note);
    }
    for (const [tabId, url] of opened) {
      const page = await redirectFor(tabId, url);
      if (page) await ext.tabs.update(tabId, { url: page });
    }
  });
}

// In Safari the settings live in the Instead app, which can't tell
// the extension when they change, so it asks each time the worker wakes.
// Saving them rebuilds the rules through storage.onChanged.
serial(syncFromApp);
