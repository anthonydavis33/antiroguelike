// Shared dropdowns: pick a character, place, faction, quest, event, item, role or map tile
// from what the project already has (picklists.py: wiki pages, pitches not ingested yet,
// the game's items and world map), instead of typing it. Links are written as [[id]], the
// id the wiki page has (or will get), so they never point nowhere.
// Uses h(), api() from app.js.
"use strict";

const PK = { data: null, at: 0 };

async function picksLoad(force) {
  if (!force && PK.data && Date.now() - PK.at < 5000) return PK.data;
  PK.data = await api("/api/picks");
  PK.at = Date.now();
  return PK.data;
}
const linkId = (v) => String(v || "").trim().replace(/^\[\[|\]\]$/g, "").split("|")[0].trim();
const pickSlug = (s) => String(s).toLowerCase().replace(/'/g, "").replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, "");

// A <select> of [[links]] to [kind] (characters, locations, factions, quests, events).
// value / onChange use "[[id]]" ("" for none). opts: {none: "— nobody —", allowNew: true}
function pickLink(kind, value, onChange, opts = {}) {
  const list = (PK.data && PK.data[kind]) || [];
  const cur = linkId(value);
  const label = (e) => !e.name ? e.id : pickSlug(e.name) === e.id ? e.name : `${e.name} (${e.id})`;
  const wiki = list.filter((e) => e.wiki), pitched = list.filter((e) => !e.wiki);
  const sel = h("select", { class: "pick" + (cur && !list.some((e) => e.id === cur) ? " unknown" : "") },
    h("option", { value: "" }, opts.none || "— pick —"),
    cur && !list.some((e) => e.id === cur) ? h("option", { value: cur }, `⚠ [[${cur}]] (not a page or pitch)`) : null,
    ...(kind === "characters"
      ? [["In the wiki: people", wiki.filter((e) => !["enemy", "boss"].includes(e.role))], ["In the wiki: enemies", wiki.filter((e) => ["enemy", "boss"].includes(e.role))]]
      : [["In the wiki", wiki]]).map(([g, l]) => l.length ? h("optgroup", { label: g }, l.map((e) => h("option", { value: e.id }, label(e)))) : null),
    pitched.length ? h("optgroup", { label: "Pitched, not in the wiki yet" }, pitched.map((e) => h("option", { value: e.id }, "📝 " + label(e)))) : null,
    opts.allowNew !== false ? h("option", { value: "__new" }, "＋ Something new…") : null);
  sel.value = cur;
  sel.addEventListener("change", () => {
    let v = sel.value;
    if (v === "__new") {
      const name = prompt(`Its name? (It gets the link [[its-name]]; ${kind === "factions" ? "Claude makes its wiki page on the next ingest" : "pitch it too, so it gets a wiki page"}.)`);
      if (!name || !pickSlug(name)) { sel.value = cur; return; }
      v = pickSlug(name);
      if (PK.data && !PK.data[kind].some((e) => e.id === v)) PK.data[kind].push({ id: v, name, wiki: false, pitch: "" });
    }
    onChange(v ? `[[${v}]]` : "");
  });
  return sel;
}

// Several links, written "[[a]], [[b]]": chips you can remove, and a dropdown to add one.
function pickLinks(kind, value, onChange, opts = {}) {
  const ids = String(value || "").split(",").map(linkId).filter(Boolean);
  const write = (list) => onChange(list.map((i) => `[[${i}]]`).join(", "));
  const known = new Set(((PK.data && PK.data[kind]) || []).map((e) => e.id));
  const add = pickLink(kind, "", (v) => { const i = linkId(v); if (i && !ids.includes(i)) write([...ids, i]); }, { none: opts.add || "＋ add…" });
  return h("div", { class: "pick-chips" },
    ids.map((i, n) => h("span", { class: "chip" + (known.has(i) ? "" : " unknown"), title: known.has(i) ? "" : "Not a wiki page or pitch yet" },
      (known.has(i) ? "" : "⚠ ") + i, h("button", { class: "x", title: "Remove", onclick: () => write(ids.filter((_, m) => m !== n)) }, "×"))),
    add);
}

// A <select> of plain words (roles, quest types, location kinds), with "other…" to add one.
function pickWord(list, value, onChange, opts = {}) {
  const cur = String(value || "").trim();
  const sel = h("select", { class: "pick" },
    h("option", { value: "" }, opts.none || "— pick —"),
    cur && !list.includes(cur) ? h("option", { value: cur }, cur + " (new)") : null,
    list.map((w) => h("option", { value: w }, w)),
    opts.allowNew === false ? null : h("option", { value: "__new" }, "＋ Other…"));
  sel.value = cur;
  sel.addEventListener("change", () => {
    let v = sel.value;
    if (v === "__new") { v = (prompt("What is it?") || "").trim(); if (!v) { sel.value = cur; return; } }
    onChange(v);
  });
  return sel;
}

// Game items, written as ids "a, b".
function pickItems(value, onChange) {
  const items = (PK.data && PK.data.items) || [];
  const ids = String(value || "").split(",").map((s) => s.trim()).filter(Boolean);
  const write = (list) => onChange(list.join(", "));
  const name = (i) => (items.find((x) => x.id === i) || {}).name || i;
  const add = h("select", { class: "pick" }, h("option", { value: "" }, "＋ add an item…"), items.map((i) => h("option", { value: i.id }, `${i.name} (${i.id})`)));
  add.addEventListener("change", () => { if (add.value && !ids.includes(add.value)) write([...ids, add.value]); });
  return h("div", { class: "pick-chips" },
    ids.map((i, n) => h("span", { class: "chip" + (items.some((x) => x.id === i) ? "" : " unknown") }, name(i),
      h("button", { class: "x", title: "Remove", onclick: () => write(ids.filter((_, m) => m !== n)) }, "×"))),
    add);
}

// A world-map tile "x, y", listed with its terrain and what's there.
function pickTile(value, onChange) {
  const tiles = (PK.data && PK.data.tiles) || [];
  const m = String(value || "").match(/(-?\d+)\s*,\s*(-?\d+)/);
  const cur = m ? `${m[1]}, ${m[2]}` : "";
  const sel = h("select", { class: "pick" },
    h("option", { value: "" }, "— not on the map yet —"),
    cur && !tiles.some((t) => `${t.x}, ${t.y}` === cur) ? h("option", { value: cur }, `⚠ ${cur} (not painted on the map)`) : null,
    tiles.map((t) => h("option", { value: `${t.x}, ${t.y}` }, `${t.x}, ${t.y} · ${t.terrain}${t.place ? " · 📍 " + t.place : ""}`)));
  sel.value = cur;
  sel.addEventListener("change", () => onChange(sel.value));
  return sel;
}

// [[Pitch-Trina]] -> [[trina]]: a link to a pitch's file name becomes its wiki id, in
// every string of obj (a document). Returns how many links changed.
function pickFixLinks(obj) {
  const byStem = {};
  for (const k of ["characters", "locations", "factions", "quests", "events"]) {
    for (const e of (PK.data && PK.data[k]) || []) {
      if (e.pitch) byStem[e.pitch.split("/").pop().replace(/\.md$/i, "").toLowerCase()] = e.id;
    }
  }
  let n = 0;
  const fix = (s) => s.replace(/\[\[([^\]|#]+)((?:[#|][^\]]*)?)\]\]/g, (m, t, rest) => {
    const id = byStem[t.trim().toLowerCase()];
    if (!id || id === t.trim()) return m;
    n++;
    return `[[${id}${rest}]]`;
  });
  const walk = (o) => {
    for (const k of Object.keys(o)) {
      if (typeof o[k] === "string") o[k] = fix(o[k]);
      else if (o[k] && typeof o[k] === "object") walk(o[k]);
    }
  };
  walk(obj);
  return n;
}

// The warnings list, with a fix button when links point at pitch file names.
function pickWarnings(el, list, doc, onFixed) {
  const fixable = list.some((w) => w.includes("pitch's file name"));
  el.replaceChildren(...[list.length ? null : h("div", { class: "ok" }, "No problems found."),
    fixable ? h("button", { class: "small primary", onclick: () => { const n = pickFixLinks(doc); if (n) onFixed(n); } }, "🔧 Fix pitch links") : null,
    ...list.map((x) => h("div", { class: "w" }, x))].filter(Boolean));
}
