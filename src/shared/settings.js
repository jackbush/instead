// Lists, defaults and host access, shared by the worker and the options page.
//
// storage.sync holds:
//   sites          domains to redirect, subdomains included ("reddit.com")
//   otherSitesOn   whether sites outside the presets are redirected
//   exceptions     always-allowed URL prefixes without the scheme ("reddit.com/r/name")
//   exceptionsOn   whether the exceptions are allowed
//   allowMessages  whether MESSAGE_PAGES are allowed
//   packsOff       names of the suggestion packs turned off
//   customOn       whether the user's own suggestions are shown
//   custom         the user's own suggestions, Markdown links allowed
//   appearance     "auto" (the device's), "light" or "dark"
//
// Turning a list off keeps its lines. A switch that was never saved is on
// when its list has lines in it.

import "./params.js";
import { parsePacks } from "./shared.js";

export const ext = globalThis.browser ?? globalThis.chrome;

// The site presets live in params.js, which the Apple app reads too.
export const PRESETS = globalThis.PRESETS;

export const DEFAULT_SITES = PRESETS.filter((p) => p.default).flatMap((p) => p.sites);

// Direct-message pages on sites people commonly redirect, in the same form as
// exceptions. They only matter for sites on the list. X's encrypted Chat lives
// under /i/chat; its address on the web is only documented for group invite links.
const MESSAGE_PAGES = [
  "facebook.com/messages",
  "instagram.com/direct",
  "chat.reddit.com",
  "reddit.com/chat",
  "tiktok.com/messages",
  "x.com/messages",
  "x.com/i/chat",
  "twitter.com/messages",
  "twitter.com/i/chat",
  "reddit.com/message",
  "linkedin.com/messaging",
  "threads.com/messages",
  "threads.net/messages",
  "snapchat.com/web",
  "web.snapchat.com",
  "bsky.app/messages",
];

// The sites covered by presets whose sites are all on the list.
export const presetSites = (sites) =>
  PRESETS.filter((p) => p.sites.every((s) => sites.includes(s))).flatMap((p) => p.sites);

// News sites was a preset; a list with all of its sites had it ticked. They
// stay on the list as other sites, which are only redirected with Custom on,
// so this turns Custom on for such a list. Resolves to whether it did.
const FORMER_NEWS_PRESET = [
  "bbc.co.uk", "bbc.com", "cnn.com", "foxnews.com", "nytimes.com", "washingtonpost.com",
  "theguardian.com", "dailymail.co.uk", "reuters.com", "apnews.com", "news.google.com", "news.yahoo.com",
];
export async function keepFormerNewsPreset() {
  const { sites, otherSitesOn } = await getLists();
  if (otherSitesOn || !FORMER_NEWS_PRESET.every((s) => sites.includes(s))) return false;
  await ext.storage.sync.set({ otherSitesOn: true });
  return true;
}

// Presets added in 1.2.1. Their sites could already be on a list as other sites
// with Custom off, which a preset would start redirecting, so they come off
// such a list when it's updated from an earlier version.
const NEW_PRESETS = ["Threads", "Pinterest", "Snapchat"];
export async function keepNewPresetsOff(previousVersion) {
  if (previousVersion.localeCompare("1.2.1", undefined, { numeric: true }) >= 0) return;
  const { sites, otherSitesOn } = await getLists();
  if (otherSitesOn) return;
  const added = PRESETS.filter((p) => NEW_PRESETS.includes(p.name)).flatMap((p) => p.sites);
  const kept = sites.filter((s) => !added.includes(s));
  if (kept.length < sites.length) await ext.storage.sync.set({ sites: kept });
}

// The sites that are redirected.
export const redirectedSites = ({ sites, otherSitesOn }) => otherSitesOn ? sites : presetSites(sites);

// The URL prefixes that are never redirected.
export const allowedPages = ({ exceptions, exceptionsOn, allowMessages }) =>
  [...new Set([...(exceptionsOn ? exceptions : []), ...(allowMessages ? MESSAGE_PAGES : [])])];

// The bundled suggestions.txt is the only copy of the suggestion packs.
export async function loadPacks() {
  const text = await (await fetch(ext.runtime.getURL("suggestions.txt"))).text();
  return parsePacks(text);
}

export const DEFAULT_LISTS = {
  sites: DEFAULT_SITES, otherSitesOn: false, exceptions: [], exceptionsOn: false, allowMessages: false,
  packsOff: [], customOn: false, custom: [], appearance: "auto",
};

// The saved settings, with the defaults for any that were never saved.
export async function getLists() {
  const saved = await ext.storage.sync.get(Object.keys(DEFAULT_LISTS));
  const lists = { ...DEFAULT_LISTS, ...saved };
  const covered = presetSites(lists.sites);
  lists.otherSitesOn = saved.otherSitesOn ?? lists.sites.some((s) => !covered.includes(s));
  lists.exceptionsOn = saved.exceptionsOn ?? lists.exceptions.length > 0;
  lists.customOn = saved.customOn ?? lists.custom.length > 0;
  return lists;
}

// Saves whichever of DEFAULT_LISTS's keys are given. List entries are
// normalised; invalid ones and duplicates are dropped. Resolves to what was saved.
export async function saveLists(lists) {
  const clean = cleanLists(lists);
  await ext.storage.sync.set(clean);
  return clean;
}

// Only Safari has the Instead app, and only its build has this permission.
export const hasApp = () => !!ext?.runtime.getManifest?.().permissions?.includes("nativeMessaging");

// Makes a link to the app (instead://settings) work from the extension's
// pages. Following one leaves Safari on the Mac with a blank tab, so the app's
// extension handler opens it there. On iPhone and iPad it can't, and the link
// opens it.
export function linkToApp(link) {
  link.addEventListener("click", async (e) => {
    e.preventDefault();
    const reply = await ext.runtime.sendNativeMessage("application.id", { type: "open", link: link.href }).catch(() => null);
    if (!reply?.opened) location.href = link.href;
  });
}

// In Safari the Instead app owns the settings. The app can't send
// the extension anything, so the extension asks its native handler
// (apple/Instead Extension), telling it what access it has and sending its
// own settings for the app to adopt if it has none yet. Resolves to whether the
// app answered with settings, which are saved here when they differ.
export async function syncFromApp() {
  if (!hasApp()) return false;
  const [lists, allSites] = await Promise.all([
    getLists(),
    ext.permissions.contains({ origins: [EVERY_SITE] }),
  ]);
  const reply = await ext.runtime.sendNativeMessage("application.id", { type: "sync", lists, allSites });
  if (!reply?.lists) return false;
  const clean = cleanLists(reply.lists);
  const current = await ext.storage.sync.get(Object.keys(clean));
  if (Object.keys(clean).some((k) => JSON.stringify(clean[k]) !== JSON.stringify(current[k]))) {
    await ext.storage.sync.set(clean);
  }
  return true;
}

// Tells the Instead app about an interruption or an allow, for Trends. The app
// drops it unless the user has turned Trends on.
export async function recordInApp(kind, site) {
  if (!hasApp()) return;
  await ext.runtime.sendNativeMessage("application.id", { type: "event", kind, site });
}

// What the app's patterns button says ("3 better things done"), or undefined
// until there's something to count.
export async function betterThings() {
  return (await ext.runtime.sendNativeMessage("application.id", { type: "betterThings" }))?.text;
}

function cleanLists(lists) {
  const clean = {};
  if (lists.sites) clean.sites = unique(lists.sites.map(normaliseSite));
  if (lists.exceptions) clean.exceptions = unique(lists.exceptions.map(normaliseException));
  for (const key of ["otherSitesOn", "exceptionsOn", "allowMessages", "customOn"]) {
    if (key in lists) clean[key] = Boolean(lists[key]);
  }
  if (lists.packsOff) clean.packsOff = unique(lists.packsOff);
  if (lists.custom) clean.custom = unique(lists.custom.map((a) => a.trim()));
  if (lists.appearance) {
    clean.appearance = ["auto", "light", "dark"].includes(lists.appearance) ? lists.appearance : DEFAULT_LISTS.appearance;
  }
  return clean;
}

const unique = (list) => [...new Set(list.filter(Boolean))];

// Splits "https://www.Reddit.com/r/Name/?x#y" into the parts a browser would
// send: lower-case punycode host without "www.", and the encoded path + query.
// Null unless the host has a dot and isn't a number: "123" and "0x7f.1" are
// IP addresses to a browser, so only a dotted quad typed in full is accepted.
function parse(input) {
  const text = input.trim().replace(/^[a-z][a-z0-9+.-]*:\/\//i, "").replace(/^\*\./, "");
  if (!text || /^[/?#]/.test(text)) return null;
  let url;
  try { url = new URL(`https://${text}`); } catch { return null; }
  if (url.username || url.password || !/^[a-z0-9.-]+$/.test(url.hostname)) return null;
  // One trailing dot goes; "www." goes repeatedly while a dot remains, so "www.com" stays.
  const host = url.hostname.replace(/\.$/, "").replace(/^(?:www\.)+(?=[^.]+\.)/, "");
  const labels = host.split(".");
  const quad = /^\d+\.\d+\.\d+\.\d+$/.test(host) && text.toLowerCase().startsWith(host);
  if (labels.length < 2 || labels.includes("") || (/^\d+$/.test(labels.at(-1)) && !quad)) return null;
  // Trailing slashes go, so "reddit.com/r/x/" also allows "reddit.com/r/x".
  const rest = url.search ? url.pathname + url.search : url.pathname.replace(/\/+$/, "");
  return { host, rest };
}

// "https://www.reddit.com/r/x" -> "reddit.com". Null if invalid.
export function normaliseSite(input) {
  return parse(input)?.host ?? null;
}

// "https://www.reddit.com/r/Name/" -> "reddit.com/r/Name". Null if invalid.
// The characters * ^ | mean something in a DNR urlFilter, so they aren't allowed.
// (Some URL parsers percent-encode ^ and | in a path and some don't, so either
// way none reaches the filter raw.)
export function normaliseException(input) {
  const parts = parse(input);
  if (!parts || /[*^|]/.test(parts.rest)) return null;
  return parts.host + parts.rest;
}

// The match pattern covering a site and its subdomains.
export const originFor = (site) => `*://*.${site}/*`;
// Every website: the manifest's optional host permission, and Safari's
// required one (build.sh).
export const EVERY_SITE = "*://*/*";

// The site in `sites` that a URL is on (subdomains included), or null.
export function siteFor(url, sites) {
  const host = hostOf(url);
  return host === null ? null : sites.find((s) => host === s || host.endsWith(`.${s}`)) ?? null;
}

// The host of a web URL. A trailing dot is kept: "reddit.com." is not
// "reddit.com" to a DNR filter ("." isn't a separator), so it matches nothing.
function hostOf(url) {
  try {
    const u = new URL(url);
    return /^https?:$/.test(u.protocol) ? u.hostname : null;
  } catch {
    return null;
  }
}

// Whether a URL starts with one of the exceptions. A prefix ends at a URL
// separator, so "reddit.com/r/name" allows /r/name and /r/name/comments but
// not /r/names. This is what the DNR filter `||<exception>^` matches, and
// exceptionFilter() builds exactly that: a path follows the host directly, so
// a URL with an explicit port never matches a path exception.
export function isException(url, exceptions) {
  let u;
  try { u = new URL(url); } catch { return false; }
  const host = hostOf(url);
  if (host === null) return false;
  const rest = (u.pathname + u.search).toLowerCase();
  return exceptions.some((e) => {
    const slash = e.search(/[/?]/);
    const eHost = slash < 0 ? e : e.slice(0, slash);
    const eRest = slash < 0 ? "" : e.slice(slash).toLowerCase();
    if (host !== eHost && !host.endsWith(`.${eHost}`)) return false;
    if (!eRest) return true;
    return !u.port && rest.startsWith(eRest) && !/[\w.%-]/.test(rest[eRest.length] ?? "/");
  });
}

export const exceptionFilter = (exception) => `||${exception}^`;

// A DNR regexFilter for a whole URL on a site or its subdomains. The site is
// in the pattern, not only in requestDomains, because Safari ignores
// requestDomains: with access to every website, a rule limited only by it
// redirects everything. No alternation, which Safari's rules don't support.
export const siteRegex = (site) =>
  `^https?://([^/?#]*\\.)?${site.replaceAll(".", "\\.")}(:[0-9]+)?([/?#].*)?$`;

// The sites the extension may redirect: the user granted it host access.
export async function sitesWithAccess(sites) {
  const granted = await Promise.all(
    sites.map((s) => ext.permissions.contains({ origins: [originFor(s)] })),
  );
  return sites.filter((_, i) => granted[i]);
}

// The origins the extension still needs access to. When the app keeps the
// settings that's every website, so sites added there later need no prompt of
// their own. Otherwise it's the redirected sites without access.
export async function missingOrigins(lists, appOwnsSettings) {
  if (appOwnsSettings) return await ext.permissions.contains({ origins: [EVERY_SITE] }) ? [] : [EVERY_SITE];
  const sites = redirectedSites(lists);
  const granted = await sitesWithAccess(sites);
  return sites.filter((s) => !granted.includes(s)).map(originFor);
}

// Asks for host access to the given sites. Browsers only show the prompt
// during a user gesture, and Firefox ends the gesture at the first await, so
// call this synchronously at the top of a click handler, before awaiting
// anything. Resolves to whether access was granted. The worker rebuilds the
// rules when permissions change.
export function requestAccess(sites) {
  return ext.permissions.request({ origins: sites.map(originFor) });
}
