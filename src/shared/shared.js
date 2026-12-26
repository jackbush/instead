// Small helpers the website, the suggestion page and the settings share. A
// module so Node can test it; the pages load it with import().

// Fisher–Yates, in place.
export function shuffle(list) {
  for (let i = list.length - 1; i > 0; i--) {
    const j = Math.floor(Math.random() * (i + 1));
    [list[i], list[j]] = [list[j], list[i]];
  }
  return list;
}

// The non-blank lines of a text file, trimmed.
export const parseLines = (text) => text.split("\n").map((l) => l.trim()).filter(Boolean);

// suggestions.txt as [{ name, label, items }]: each pack starts with a
// "# Name: Label" line and holds the lines under it. The name is what settings
// save, so changing it turns the pack back on for anyone who turned it off; the
// label is what's shown, or the name if there isn't one. Lines before the first
// heading belong to no pack.
export function parsePacks(text) {
  const packs = [];
  for (const line of parseLines(text)) {
    const heading = /^#\s+([^:]+)(?::\s*(.+))?$/.exec(line);
    if (heading) packs.push({ name: heading[1], label: heading[2] ?? heading[1], items: [] });
    else packs.at(-1)?.items.push(line);
  }
  return packs;
}

// The pack that's only suggested at night, and gives the first two suggestions
// then.
// The hours are the device's own, from `from` until `to` the next morning.
const from = 21, to = 5;
export const NIGHT = {
  pack: "Sleep", from, to,
  note: `When this is on, the first suggestion will come from here between ${from - 12}pm and ${to}am.`,
};
const isNight = (date) => date.getHours() >= NIGHT.from || date.getHours() < NIGHT.to;

// The suggestions to show: the packs that aren't turned off, then the user's
// own if they're on. With nothing left, every pack. The night pack is only
// among them at night.
export function suggestionsFor(packs, { packsOff = [], customOn = false, custom = [] } = {}, now = new Date()) {
  const current = packs.filter((p) => p.name !== NIGHT.pack || isNight(now));
  const list = [...current.filter((p) => !packsOff.includes(p.name)).flatMap((p) => p.items), ...(customOn ? custom : [])];
  return list.length ? list : current.flatMap((p) => p.items);
}

// The ones the first two suggestions come from: the night pack's, at night and if
// it's on. Otherwise none, and any suggestion can come first.
export function openersFor(packs, { packsOff = [] } = {}, now = new Date()) {
  if (!isNight(now) || packsOff.includes(NIGHT.pack)) return [];
  return packs.find((p) => p.name === NIGHT.pack)?.items ?? [];
}

// [text](url). As in Markdown, the url may hold balanced parentheses, like
// Wikipedia's, but no spaces. The text holds no brackets, so
// "[a [b](url)" links "b".
const LINK = /\[([^\[\]]+)\]\(((?:[^()\s]|\([^()\s]*\))+)\)/g;

// A line as an array of plain strings and { text, href } links. A link only
// counts when its url is http or https; otherwise it stays as its text.
export function parseLinks(line) {
  const segments = [];
  const add = (part) => {
    if (typeof part === "string" && typeof segments.at(-1) === "string") segments[segments.length - 1] += part;
    else if (part !== "") segments.push(part);
  };
  let from = 0;
  for (const m of line.matchAll(LINK)) {
    add(line.slice(from, m.index));
    add(/^https?:\/\//i.test(m[2]) ? { text: m[1], href: m[2] } : m[1]);
    from = m.index + m[0].length;
  }
  add(line.slice(from));
  return segments;
}

// The line with each link as its text.
export const plainText = (line) => parseLinks(line).map((s) => s.text ?? s).join("");
