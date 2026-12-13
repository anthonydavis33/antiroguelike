// Dialogue Editor front end. The document model is described in dialogue_format.py.
// Structural edits (adding or removing things) call render(); typing just updates the
// model and refreshes the markdown preview.
"use strict";

const S = {
  cat: null,        // tags, enums, options, files, npcs, quests, links, speakers, suggest
  name: null,       // file name being edited, e.g. trina-lost-dog-dialogue.md
  doc: null,
  mtime: null,      // file time when opened, to catch someone else's change
  dirty: false,
  isNew: false,
};

// ---- small DOM helper -------------------------------------------------------------
function h(tag, attrs, ...kids) {
  const el = document.createElement(tag);
  for (const [k, v] of Object.entries(attrs || {})) {
    if (v === undefined || v === null || v === false) continue;
    if (k.startsWith("on")) el.addEventListener(k.slice(2), v);
    else if (k === "class") el.className = v;
    else if (k === "value") el.value = v;
    else el.setAttribute(k, v === true ? "" : v);
  }
  for (const kid of kids.flat()) {
    if (kid === null || kid === undefined || kid === false) continue;
    el.append(kid instanceof Node ? kid : document.createTextNode(String(kid)));
  }
  return el;
}
const $ = (id) => document.getElementById(id);
// Which tab is showing (tabs.js switches them).
const activeTab = () => document.body.dataset.tab || "dialogue";

async function api(path, body) {
  const r = await fetch(path, body === undefined ? {} : {
    method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify(body),
  });
  const data = await r.json().catch(() => ({}));
  if (!r.ok) throw Object.assign(new Error(data.error || r.statusText), { status: r.status, data });
  return data;
}

// ---- catalog helpers --------------------------------------------------------------
const tagsOf = (kind) => S.cat.tags.filter((t) => t.kind === kind);
const tagById = (id) => S.cat.tags.find((t) => t.id === id);
const optionDef = (key) => S.cat.options.find((o) => o.key === key) || { key, type: "text", help: "" };
const stem = () => (S.name || "").replace(/\.md$/, "");
const unlink = (v) => (v || "").replace(/^\[\[/, "").replace(/\]\]$/, "");

function blankTerm(kind) {
  return { tag: "", not: false, values: {} };  // "" = not picked yet
}
function defaultValues(tag) {
  const v = {};
  for (const p of tag.parts) {
    if (!p.field) continue;
    const e = S.cat.enums[p.type];
    if (e && p.type !== "mood") v[p.field] = e[0];
    else v[p.field] = "";
  }
  if (tag.id === "loop") Object.assign(v, { cmp: ">=", n: "2" });
  return v;
}
function blankOption(key) {
  const def = optionDef(key);
  const val = {
    req: { terms: [blankTerm("req")], ops: [] },
    effects: [blankTerm("effect")],
    starts: [blankTerm("start")],
    variants: [{ when: "1", text: "" }, { when: "2+", text: "" }],
    check: { stat: "strength", n: "1", fail: "" },
    yes: "yes", yesever: "yes", number: "1", steps: "1", mood: "", text: "",
  }[def.type];
  return { key, value: val === undefined ? "" : structuredClone(val) };
}

// ---- state changes ------------------------------------------------------------------
let previewTimer = null;
function changed(structural) {
  S.dirty = true;
  updateStatus();
  if (structural) render();
  clearTimeout(previewTimer);
  previewTimer = setTimeout(refreshPreview, 300);
}
function updateStatus() {
  const st = $("status");
  if (!S.doc) { st.textContent = ""; return; }
  st.textContent = (S.name || "(not saved yet)") + (S.dirty ? " • unsaved changes" : " • saved");
  st.className = S.dirty ? "dirty" : "";
  if (activeTab() === "dialogue") document.title = (S.dirty ? "• " : "") + (S.doc.title || "Design Editor");
}
async function refreshPreview() {
  if (!S.doc) return;
  try {
    const r = await api("/api/render", { doc: S.doc });
    $("preview").textContent = r.markdown;
    const w = $("warnings");
    w.replaceChildren(r.warnings.length ? "" : h("div", { class: "ok" }, "No problems found."),
      ...r.warnings.map((x) => h("div", { class: "w" }, x)));
  } catch (e) { $("preview").textContent = "Preview failed: " + e.message; }
}

// ---- files ----------------------------------------------------------------------------
async function loadCatalog() {
  S.cat = await api("/api/catalog");
  buildDatalists();
  const sel = $("file-select");
  const files = Object.keys(S.cat.files).sort();
  sel.replaceChildren(h("option", { value: "" }, files.length ? "Open a conversation…" : "No conversations yet: press New"),
    ...files.map((f) => h("option", { value: f + ".md" }, `${S.cat.files[f].title || f}  (${f})`)));
  if (S.name) sel.value = S.name;
  const f = S.cat.folder;
  $("folder-name").textContent = f.dialogue.split(/[\\/]/).slice(-2).join("/") + ` (${f.count})`;
  $("folder-btn").title = "Dialogue folder: " + f.dialogue + " (click to choose another)";
  if (!S.doc) showEmpty();
}
function showEmpty() {
  const f = S.cat.folder;
  $("editor").replaceChildren(
    f.exists
      ? h("p", { class: "empty" }, f.count ? `Pick a conversation from the list (${f.count} in this folder), or press New.` : "No conversations in this folder yet. Press New to start one, or choose another folder.")
      : h("p", { class: "empty" }, "This folder doesn't exist yet. It will be made when you save, or choose another folder."),
    h("p", { class: "hint" }, "Folder: " + f.dialogue),
    h("button", { type: "button", onclick: chooseFolder }, "📁 Choose folder…"));
}
async function useFolder(body) {
  const r = await api("/api/folder", body);
  if (r.cancelled) return null;
  Object.assign(S, { name: null, doc: null, mtime: null, dirty: false, isNew: false });
  await loadCatalog();
  render(); updateStatus(); $("preview").textContent = ""; $("warnings").replaceChildren();
  return r;
}
async function chooseFolder() {
  if (S.dirty && !confirm("You have unsaved changes. Switch folders anyway?")) return;
  const dlg = $("folder-dialog");
  const f = S.cat.folder;
  $("folder-path").value = f.dialogue;
  $("folder-error").textContent = "";
  $("folder-suggested").replaceChildren(
    f.suggested.length ? h("p", { class: "hint" }, "Folders in this project:") : null,
    ...f.suggested.map((p) => h("button", { type: "button", onclick: () => { $("folder-path").value = p; } }, p)));
  $("folder-browse").onclick = async () => {
    $("folder-error").textContent = "A folder picker opened (it may be behind this window)…";
    try {
      const r = await useFolder({ browse: true });
      if (r) { dlg.close("cancel"); } else $("folder-error").textContent = "";
    } catch (e) { $("folder-error").textContent = e.message; }
  };
  $("folder-ok").onclick = async (e) => {
    e.preventDefault();
    try { await useFolder({ path: $("folder-path").value.trim() }); dlg.close("cancel"); }
    catch (err) { $("folder-error").textContent = err.message; }
  };
  dlg.showModal();
}
function buildDatalists() {
  const dl = (id, values) => h("datalist", { id }, values.map((v) => h("option", { value: v })));
  const s = S.cat.suggest;
  $("datalists").replaceChildren(
    dl("dl-npc-ids", S.cat.npcs.map((n) => n.id)),
    dl("dl-quests", S.cat.quests.map((n) => n.id)),
    dl("dl-links", S.cat.links.map((n) => n.id)),
    dl("dl-speakers", S.cat.speakers),
    dl("dl-fact", s.fact), dl("dl-flag", s.flag), dl("dl-item", s.item),
    dl("dl-mood", s.mood), dl("dl-place", s.place),
  );
}
async function openFile(name) {
  if (!name) return;
  if (S.dirty && !confirm("You have unsaved changes. Open another conversation anyway?")) {
    $("file-select").value = S.name || ""; return;
  }
  const r = await api("/api/file?name=" + encodeURIComponent(name));
  Object.assign(S, { name: r.name, doc: r.doc, mtime: r.mtime, dirty: false, isNew: false });
  render(); updateStatus(); refreshPreview();
}
async function save(force) {
  if (!S.doc) return;
  try {
    const r = await api("/api/save", { name: S.name, doc: S.doc, mtime: S.isNew ? null : S.mtime, force: !!force });
    Object.assign(S, { mtime: r.mtime, dirty: false, isNew: false });
    updateStatus();
    await loadCatalog();
    render(); refreshPreview();
    if (r.exported) $("status").textContent += " • " + r.exported;
  } catch (e) {
    if (e.data && e.data.conflict) {
      if (confirm(e.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk (you can then reopen it).")) save(true);
    } else alert(e.message);
  }
}
function slug(s) { return s.toLowerCase().replace(/[^a-z0-9]+/g, "-").replace(/^-|-$/g, ""); }
function newFileName() { return `${slug($("new-npc").value)}-${slug($("new-subject").value)}-dialogue.md`; }
async function newConversation() {
  if (S.dirty && !confirm("You have unsaved changes. Start a new conversation anyway?")) return;
  const dlg = $("new-dialog");
  $("new-npc").value = ""; $("new-subject").value = ""; $("new-file").value = "";
  dlg.showModal();
  dlg.onclose = async () => {
    if (dlg.returnValue !== "ok") return;
    let name = $("new-file").value.trim() || newFileName();
    if (!name.endsWith(".md")) name += ".md";
    if (S.cat.files[name.replace(/\.md$/, "")]) { alert(name + " already exists. Open it from the list."); return; }
    const npc = $("new-npc").value.trim(), subject = $("new-subject").value.trim();
    const title = npc.charAt(0).toUpperCase() + npc.slice(1) + ", " + subject;
    const r = await api("/api/new", { title });
    const who = S.cat.npcs.find((n) => n.id === slug(npc));
    r.doc.lines[0].speakers[0].name = who ? who.name : title.split(",")[0];
    Object.assign(S, { name, doc: r.doc, mtime: null, dirty: true, isNew: true });
    render(); updateStatus(); refreshPreview();
  };
}

// ---- generic inputs -----------------------------------------------------------------
function input(value, onInput, attrs = {}) {
  return h("input", { value: value ?? "", ...attrs, oninput: (e) => { onInput(e.target.value); changed(); } });
}
function area(value, onInput, attrs = {}) {
  const t = h("textarea", { ...attrs, rows: attrs.rows || 1, oninput: (e) => { onInput(e.target.value); autosize(e.target); changed(); } });
  t.value = value ?? "";
  requestAnimationFrame(() => autosize(t));
  return t;
}
function autosize(t) { t.style.height = "auto"; t.style.height = (t.scrollHeight + 2) + "px"; }
function select(options, value, onChange, attrs = {}) {
  const el = h("select", { ...attrs, onchange: (e) => onChange(e.target.value) },
    options.map((o) => typeof o === "string" ? h("option", { value: o }, o) : h("option", { value: o.value, title: o.title }, o.label)));
  el.value = value ?? "";
  return el;
}
function addMenu(label, items, cls) {
  // items: [{label, hint, onpick}]
  const wrap = h("span", { class: "addmenu" });
  const btn = h("button", { class: cls, type: "button", onclick: (e) => {
    e.stopPropagation();
    const open = wrap.querySelector(".menu");
    document.querySelectorAll(".addmenu .menu").forEach((m) => m.remove());
    if (open) return;
    wrap.append(h("div", { class: "menu" }, items.map((it) =>
      h("button", { type: "button", onclick: () => { wrap.querySelector(".menu")?.remove(); it.onpick(); } },
        it.label, it.hint ? h("small", {}, it.hint) : null))));
  } }, label);
  wrap.append(btn);
  return wrap;
}
document.addEventListener("click", () => document.querySelectorAll(".addmenu .menu").forEach((m) => m.remove()));

// ---- fields inside a tag ------------------------------------------------------------
function lineChoices(file, id) {
  if (file === stem()) {
    const l = S.doc.lines.find((x) => x.id === id);
    return l ? l.choices.map((c) => c.text) : [];
  }
  return S.cat.files[file]?.lines[id]?.choices || [];
}
function linesOf(file) {
  if (file === stem()) {
    return S.doc.lines.map((l) => ({ id: l.id, speaker: l.speakers[0]?.name || "", text: l.speakers[0]?.text || "" }));
  }
  return Object.entries(S.cat.files[file]?.lines || {}).map(([id, l]) => ({ id, ...l }));
}
function short(s, n = 50) { s = s || ""; return s.length > n ? s.slice(0, n - 1) + "…" : s; }

function lineRefField(value, set) {
  const m = /^\[\[([^#\]]+)(?:#([^\]]+))?\]\]$/.exec(value || "") || [];
  let file = m[1] || "", id = m[2] || "";
  const files = Object.keys(S.cat.files).sort();
  if (stem() && !files.includes(stem())) files.unshift(stem());
  const lineSel = h("select", {});
  const fill = () => {
    const lines = linesOf(file);
    lineSel.replaceChildren(h("option", { value: "" }, "(whole conversation)"),
      ...lines.map((l) => h("option", { value: l.id, title: l.text }, `${l.id} — ${l.speaker ? l.speaker + ": " : ""}${short(l.text, 40)}`)));
    lineSel.value = id;
  };
  const write = () => set(file ? `[[${file}${id ? "#" + id : ""}]]` : "");
  const fileSel = select([{ value: "", label: "pick a conversation…" },
    ...files.map((f) => ({ value: f, label: f === stem() ? `${f} (this one)` : f }))], file,
  (v) => { file = v; id = ""; fill(); write(); changed(true); }, { title: "Which conversation" });
  lineSel.onchange = () => { id = lineSel.value; write(); changed(true); };
  fill();
  return [fileSel, lineSel];
}

function field(part, term, siblings) {
  const v = term.values[part.field] ?? "";
  const set = (x) => { term.values[part.field] = x; };
  const t = part.type;
  if (t === "lineref") return lineRefField(v, set);
  if (t === "choice") {
    const m = /^\[\[([^#\]]+)#([^\]]+)\]\]$/.exec(siblings.ref || "");
    const choices = m ? lineChoices(m[1], m[2]) : [];
    const cur = v.replace(/^"|"$/g, "");
    if (choices.length) {
      return select([{ value: "", label: "pick the choice…" }, ...choices.map((c) => ({ value: c, label: short(c, 45) })),
        ...(cur && !choices.includes(cur) ? [{ value: cur, label: cur + " (not found)" }] : [])],
      cur, (x) => { set(`"${x}"`); changed(); });
    }
    return input(cur, (x) => set(`"${x}"`), { class: "txt", placeholder: "choice words" });
  }
  if (["npc", "quest", "link", "event"].includes(t)) return pagePicker(t, v, (x) => { set(`[[${x}]]`); changed(true); }, ALL_CHARACTER_TAGS.includes(term.tag));
  if (t === "mood") return moodPicker(v, (x) => { set(x); changed(true); });
  if (S.cat.enums[t]) return select(S.cat.enums[t], v, (x) => { set(x); changed(); });
  if (t === "number") return numberInput(v, set, false);
  if (t === "signed") return numberInput(v, set, true);
  if (["item", "fact", "flag"].includes(t)) {
    const ph = { item: "item-name", fact: "fact-name", flag: "flag-name" }[t];
    return nameInput(v, set, { list: "dl-" + t, placeholder: ph });
  }
  if (t === "place") return placePicker(v, (x) => { set(x); changed(true); }, term.tag === "start_reaches");
  return input(v, set, { class: "txt", placeholder: "words" });
}

// Places: named spots in the game's areas (PlaceMarker nodes) and, where it makes sense,
// notes on NPC routes. Picked, not typed, so the game can always find them.
// [param spotsOnly]: only PlaceMarkers ("when Seth reaches" needs cells to step on).
function placePicker(value, onPick, spotsOnly) {
  const spots = S.cat.markers || [];
  const notes = spotsOnly ? [] : (S.cat.route_notes || []);
  const norm = (s) => (s || "").toLowerCase().replace(/^the /, "").trim();
  const known = [...spots.flatMap((p) => [p.name, ...(p.aliases || [])]), ...notes.map((n) => n.name)].map(norm);
  const missing = value && !known.includes(norm(value));
  const el = h("select", { class: "page" + (missing ? " bad" : ""), title: "Spots are PlaceMarker nodes in the Godot scenes; a new one is added in Godot (or ask Claude).",
    onchange: (e) => onPick(e.target.value) },
    h("option", { value: "", disabled: true }, "pick a place…"),
    missing ? h("option", { value, class: "missing" }, `${value} (not in the game)`) : null,
    h("optgroup", { label: "Spots in the game" },
      spots.length ? spots.map((p) => h("option", { value: p.name }, `${p.name} (${p.where})`))
        : h("option", { disabled: true }, "no spots yet")),
    notes.length ? h("optgroup", { label: "Notes on routes" }, notes.map((n) => h("option", { value: n.name }, `${n.name} (${n.where})`))) : null);
  el.value = missing ? value : (spots.find((p) => [p.name, ...(p.aliases || [])].map(norm).includes(norm(value)))?.name
    || notes.find((n) => norm(n.name) === norm(value))?.name || "");
  return el;
}

// Wiki pages to pick from. There's no typing, so a link always matches a real page.
// Character menus list quest givers (quest_giver: true on their wiki page). These tags
// list every character, since enemies and animals count there (e.g. "skeleton dead").
const ALL_CHARACTER_TAGS = ["dead", "seen", "teaches_weakness", "teaches_immunity", "teaches_stats", "teaches_path"];
function pagePicker(kind, value, onPick, allCharacters) {
  const cur = unlink(value);
  const givers = S.cat.npcs.filter((n) => n.quest_giver || n.id === cur);
  const chars = allCharacters ? S.cat.npcs : givers;
  const charLabel = allCharacters ? "Characters" : "Quest givers";
  const groups = kind === "npc" ? [[charLabel, chars]]
    : kind === "quest" ? [["Quests", S.cat.quests]]
    : kind === "event" ? [["World events", S.cat.events || []]]
    : [[charLabel, chars], ["Places", S.cat.locations], ["Quests", S.cat.quests]];
  const ids = groups.flatMap(([, ps]) => ps.map((p) => p.id));
  const missing = cur && !ids.includes(cur);
  const el = h("select", { class: "page" + (missing ? " bad" : ""), title: "Pages in the wiki. A new character, quest or place needs its wiki page first.", onchange: (e) => { if (e.target.value !== "__all") onPick(e.target.value); } },
    h("option", { value: "", disabled: true }, { npc: "pick a character…", quest: "pick a quest…", event: "pick an event…" }[kind] || "pick a page…"),
    missing ? h("option", { value: cur, class: "missing" }, `${cur} (not in the wiki)`) : null,
    groups.map(([label, ps]) => h("optgroup", { label },
      ps.length ? ps.map((p) => h("option", { value: p.id }, p.name && p.name !== p.id ? `${p.name} (${p.id})` : p.id))
        : h("option", { disabled: true }, `no ${label.toLowerCase()} in the wiki yet`))),
    !allCharacters && !["quest", "event"].includes(kind) ? h("option", { value: "__all" }, "show every character…") : null);
  el.value = cur;
  el.addEventListener("change", () => {
    if (el.value !== "__all") return;
    const full = pagePicker(kind, value, onPick, true);
    el.replaceWith(full);
    full.focus();
    if (full.showPicker) try { full.showPicker(); } catch (e) { /* not allowed without a click */ }
  }, true);
  return el;
}

// Moods from the list (tags.py) and ones already used; a new one only on purpose.
function moodPicker(value, onPick) {
  const moods = [...new Set([...(S.cat.enums.mood || []), ...(S.cat.suggest.mood || [])])].sort();
  if (value && !moods.includes(value)) moods.push(value);
  const el = select([{ value: "", label: "pick a mood…" }, ...moods.map((m) => ({ value: m, label: m })), { value: "__new", label: "+ new mood…" }],
    value, (x) => {
      if (x === "__new") {
        const m = slug(prompt("New mood (one word):", "") || "");
        if (!m) { render(); return; }
        S.cat.suggest.mood = [...(S.cat.suggest.mood || []), m];
        onPick(m);
      } else onPick(x);
    });
  return el;
}

// Whole numbers only. Signed ones are written +2 / -1.
function numberInput(value, set, signed) {
  return h("input", { class: "num", type: "number", step: 1, value: String(value ?? "").replace(/^\+/, ""),
    oninput: (e) => {
      const n = e.target.value === "" ? "" : String(Math.trunc(Number(e.target.value)));
      set(signed && n !== "" && !n.startsWith("-") ? "+" + n : n);
      changed();
    } });
}

// Item, fact and flag names: lowercase-with-dashes, tidied when you leave the box,
// so "Trina's Dog" and "trinas-dog" can't end up as two different things.
function nameInput(value, set, attrs) {
  const el = h("input", { class: "txt", value: value ?? "", ...attrs,
    oninput: (e) => { set(e.target.value); changed(); },
    onchange: (e) => { const s = slug(e.target.value.replace(/'/g, "")); e.target.value = s; set(s); changed(); } });
  return el;
}

// Who says a line: wiki characters, people already used as speakers, or someone new on purpose.
function speakerPicker(sp) {
  const names = [...new Set([...S.cat.npcs.filter((n) => n.quest_giver).map((n) => n.name), "Seth", ...S.cat.speakers, ...S.doc.lines.flatMap((l) => l.speakers.map((x) => x.name))].filter(Boolean))].sort();
  if (sp.name && !names.includes(sp.name)) names.push(sp.name);
  return select([{ value: "", label: "who…" }, ...names.map((n) => ({ value: n, label: n })), { value: "__new", label: "+ someone else…" }],
    sp.name, (x) => {
      if (x === "__new") {
        const n = (prompt("Name of the speaker (e.g. Old man). For a main character, make their wiki page first.", "") || "").trim();
        if (n) sp.name = n;
      } else sp.name = x;
      changed(true);
    }, { title: "Wiki characters and speakers already used" });
}

function termEditor(term, kind, onRemove, withNot) {
  const box = h("div", { class: "term" });
  const draw = () => {
    box.replaceChildren();
    if (withNot) {
      box.append(h("label", { class: "not", title: "Turn it around: true when this is NOT the case" },
        h("input", { type: "checkbox", checked: term.not, onchange: (e) => { term.not = e.target.checked; changed(); } }), " not"));
    }
    const groups = {};
    for (const t of tagsOf(kind)) (groups[t.group] ||= []).push(t);
    const tagSel = h("select", { class: "tag", onchange: (e) => {
      const nt = tagById(e.target.value);
      if (!nt) { term.tag = null; term.text = term.text || ""; term.values = {}; }
      else { term.tag = nt.id; term.values = defaultValues(nt); delete term.text; }
      draw(); changed();
    } },
    h("option", { value: "", disabled: true }, kind === "effect" ? "pick an effect…" : kind === "start" ? "pick who starts it…" : "pick a condition…"),
    Object.entries(groups).map(([g, ts]) => h("optgroup", { label: g }, ts.map((t) => h("option", { value: t.id, title: t.help }, t.label)))),
    h("optgroup", { label: "Other" }, h("option", { value: "__custom" }, "Write it myself…")));
    tagSel.value = term.tag === "" ? "" : (term.tag || "__custom");
    box.append(tagSel);
    const tag = term.tag && tagById(term.tag);
    if (term.tag === "") {
      // nothing more until a tag is picked
    } else if (!tag) {
      box.append(input(term.text || "", (x) => { term.text = x; }, { class: "txt", style: "width:320px", placeholder: "in plain words" }));
    } else {
      for (const p of tag.parts) {
        if (p.lit !== undefined) { if (p.lit.trim()) box.append(h("span", { class: "lit" }, p.lit.trim())); }
        else box.append(...[field(p, term, term.values)].flat());
      }
    }
    box.append(h("button", { class: "ghost small", title: "Remove", type: "button", onclick: onRemove }, "✕"));
    if (tag) box.append(h("div", { class: "help" }, tag.help));
  };
  draw();
  return box;
}

// ---- options (requires, effects, mood, ...) ------------------------------------------
function exprEditor(expr) {
  const body = h("div", { class: "opt-body" });
  if (expr.raw !== undefined) {
    body.append(input(expr.raw, (x) => { expr.raw = x; }, { style: "width:100%" }),
      h("div", { class: "hint" }, "Written with brackets, so it's kept as plain text."));
    return body;
  }
  expr.terms.forEach((t, i) => {
    if (i > 0) {
      body.append(select(["and", "or"], expr.ops[i - 1] || "and", (v) => { expr.ops[i - 1] = v; changed(); }, { class: "op" }));
    }
    body.append(termEditor(t, "req", () => { expr.terms.splice(i, 1); expr.ops.splice(Math.max(0, i - 1), 1); changed(true); }, true));
  });
  body.append(h("div", { class: "addbar" },
    h("button", { class: "req", type: "button", onclick: () => { expr.terms.push(blankTerm("req")); if (expr.terms.length > 1) expr.ops.push("and"); changed(true); } }, "+ another condition")));
  return body;
}

function termList(list, kind, label, cls) {
  const body = h("div", { class: "opt-body" });
  list.forEach((t, i) => body.append(termEditor(t, kind, () => { list.splice(i, 1); changed(true); }, false)));
  body.append(h("div", { class: "addbar" }, h("button", { class: cls, type: "button", onclick: () => { list.push(blankTerm(kind)); changed(true); } }, label)));
  return body;
}

function targetSelect(value, onChange, extra = []) {
  const ids = S.doc.lines.map((l) => l.id);
  const opts = [...ids.map((i) => ({ value: i, label: "→ " + i })), { value: "back", label: "↩ back (keep talking)" }, { value: "end", label: "→ end" },
    { value: "__new", label: "+ new line…" }, ...extra];
  if (value && !ids.includes(value) && value !== "end" && value !== "back") opts.unshift({ value, label: "→ " + value + " (missing)" });
  return select(opts, value || "end", (v) => {
    if (v === "__new") {
      const id = prompt("Id for the new line (lowercase, dashes):", "");
      if (!id) { changed(true); return; }
      const clean = slug(id);
      if (!S.doc.lines.some((l) => l.id === clean)) {
        S.doc.lines.push({ id: clean, speakers: [{ name: S.doc.lines[0]?.speakers[0]?.name || "", text: "", quoted: true }], options: [], choices: [], notes: [] });
      }
      onChange(clean); changed(true);
    } else { onChange(v); changed(true); }
  });
}

function optionEditor(opt, list) {
  const def = optionDef(opt.key);
  const remove = () => { list.splice(list.indexOf(opt), 1); changed(true); };
  let body;
  switch (def.type) {
    case "req": body = exprEditor(opt.value); break;
    case "effects": body = termList(opt.value, "effect", "+ another effect", "eff"); break;
    case "starts": body = termList(opt.value, "start", "+ another", ""); break;
    case "yes": body = select(["yes", "no"], opt.value || "yes", (v) => { opt.value = v; changed(); }); break;
    case "yesever": body = select([{ value: "yes", label: "once per loop" }, { value: "ever", label: "once ever (all loops)" }], opt.value || "yes", (v) => { opt.value = v; changed(); }); break;
    case "mood": body = moodPicker(opt.value, (v) => { opt.value = v; changed(true); }); break;
    case "number": body = numberInput(opt.value, (v) => { opt.value = v; }, false); break;
    case "steps": {
      const free = opt.value === "free";
      body = h("div", { class: "term" },
        select([{ value: "n", label: "costs" }, { value: "free", label: "free (no steps)" }], free ? "free" : "n",
          (v) => { opt.value = v === "free" ? "free" : "1"; changed(true); }),
        free ? null : numberInput(opt.value, (v) => { opt.value = v; }, false),
        free ? null : h("span", { class: "lit" }, "steps"));
      break;
    }
    case "check": {
      if (typeof opt.value === "string") { body = input(opt.value, (v) => { opt.value = v; }, { style: "width:100%" }); break; }
      const c = opt.value;
      body = h("div", { class: "term" },
        select(S.cat.enums.stat, c.stat, (v) => { c.stat = v; changed(); }),
        numberInput(c.n, (v) => { c.n = v; }, false),
        h("span", { class: "lit" }, "passes → the choice's line; fails"),
        targetSelect(c.fail || "end", (v) => { c.fail = v === "end" ? "" : v; }),
        h("div", { class: "help" }, "Seth tries it. No dice: the same stats always give the same result."));
      break;
    }
    case "variants": {
      body = h("div", { class: "opt-body variants" },
        opt.value.map((v, i) => h("div", { class: "vrow" },
          input(v.when, (x) => { v.when = x; }, { placeholder: opt.key === "by loop" ? "1, 2, 3+" : "0–20" }),
          input(v.text, (x) => { v.text = x; }, { placeholder: "what's said" }),
          h("button", { class: "ghost small", type: "button", onclick: () => { opt.value.splice(i, 1); changed(true); } }, "✕"))),
        h("div", { class: "addbar" }, h("button", { type: "button", onclick: () => { opt.value.push({ when: "", text: "" }); changed(true); } }, "+ version")));
      break;
    }
    default: body = area(opt.value, (v) => { opt.value = v; }, { placeholder: def.help });
  }
  const cls = def.type === "req" ? "opt req" : def.type === "effects" ? "opt effects" : "opt";
  return h("div", { class: cls, title: def.help },
    h("div", { class: "opt-key" }, opt.key),
    body,
    h("button", { class: "ghost small", type: "button", title: "Remove " + opt.key, onclick: remove }, "✕"));
}

function optionsBlock(list, where) {
  const box = h("div", { class: "opts" }, list.map((o) => optionEditor(o, list)));
  const add = (key) => () => {
    const single = !["requires", "effects", "note"].includes(key);
    const found = single && list.find((o) => o.key === key);
    if (found) { changed(true); return; }
    list.push(blankOption(key)); changed(true);
  };
  const others = S.cat.options.filter((o) => o.where.includes(where) && !["requires", "effects", "starts"].includes(o.key));
  const bar = h("div", { class: "addbar" },
    h("button", { class: "req", type: "button", onclick: add("requires") }, "+ requirement"),
    where !== "convo" ? h("button", { class: "eff", type: "button", onclick: add("effects") }, "+ effect") : null,
    where === "convo" ? h("button", { type: "button", onclick: add("starts") }, "+ who starts it") : null,
    addMenu("+ option ▾", others.map((o) => ({ label: o.key, hint: o.help, onpick: add(o.key) }))));
  box.append(bar);
  return box;
}

// ---- lines and choices --------------------------------------------------------------
function renameLine(line, newId) {
  newId = slug(newId);
  const old = line.id;
  if (!newId || newId === old) return;
  if (S.doc.lines.some((l) => l.id === newId)) { alert("There's already a line called " + newId); render(); return; }
  line.id = newId;
  const me = stem();
  const fixRef = (t) => {
    const r = t.values?.ref;
    if (r === `[[${me}#${old}]]`) t.values.ref = `[[${me}#${newId}]]`;
  };
  for (const l of S.doc.lines) {
    for (const c of l.choices) {
      if (c.target === old) c.target = newId;
      for (const o of c.options) {
        if (o.key === "check" && o.value?.fail === old) o.value.fail = newId;
        (o.value?.terms || (Array.isArray(o.value) ? o.value : [])).forEach?.(fixRef);
      }
    }
    for (const o of l.options) (o.value?.terms || (Array.isArray(o.value) ? o.value : [])).forEach?.(fixRef);
  }
  changed(true);
}

function move(list, i, d) {
  const j = i + d;
  if (j < 0 || j >= list.length) return;
  [list[i], list[j]] = [list[j], list[i]];
  changed(true);
}

function choiceEditor(c, i, line) {
  return h("div", { class: "choice" },
    h("div", { class: "choice-row" },
      select([{ value: "say", label: "Seth says" }, { value: "action", label: "Seth does" }, { value: "other", label: "Other" }],
        c.kind, (v) => { c.kind = v; changed(); }, { title: "Says: \"words\". Does: *an action*. Other: written exactly as typed." }),
      input(c.text, (v) => { c.text = v; }, { placeholder: c.kind === "action" ? "Kiss her." : "What Seth says" }),
      h("span", { class: "arrow" }, "→"),
      targetSelect(c.target, (v) => { c.target = v; }),
      h("span", {},
        h("button", { class: "ghost small", type: "button", title: "Move up", onclick: () => move(line.choices, i, -1) }, "↑"),
        h("button", { class: "ghost small", type: "button", title: "Move down", onclick: () => move(line.choices, i, 1) }, "↓"),
        h("button", { class: "ghost small", type: "button", title: "Remove choice", onclick: () => { if (confirm("Remove this choice?")) { line.choices.splice(i, 1); changed(true); } } }, "✕"))),
    optionsBlock(c.options, "choice"),
    c.notes.length ? h("div", { class: "notes" }, c.notes.map((n, k) => h("div", { class: "speaker", style: "grid-template-columns:1fr auto" },
      area(n, (v) => { c.notes[k] = v; }), h("button", { class: "ghost small", type: "button", onclick: () => { c.notes.splice(k, 1); changed(true); } }, "✕")))) : null);
}

function incoming(id) {
  const from = [];
  for (const l of S.doc.lines) for (const c of l.choices) if (c.target === id) from.push(l.id);
  return [...new Set(from)];
}

function lineEditor(line, i) {
  const from = incoming(line.id);
  return h("section", { class: "card line-card" + (line.id === "start" ? " start" : ""), id: "line-" + line.id },
    h("div", { class: "line-head" },
      h("span", { class: "hash" }, "###"),
      h("input", { class: "id", value: line.id, title: "Line id. Other conversations link to it as [[" + stem() + "#" + line.id + "]]", onchange: (e) => renameLine(line, e.target.value) }),
      h("span", { class: "from" }, line.id === "start" ? "where it begins" : from.length ? "from: " + from.join(", ") : line.options.some((o) => o.key === "requires") ? "opens when its requirement is met" : "nothing leads here yet"),
      h("span", { class: "spacer", style: "flex:1" }),
      h("button", { class: "ghost small", type: "button", title: "Move up", onclick: () => move(S.doc.lines, i, -1) }, "↑"),
      h("button", { class: "ghost small", type: "button", title: "Move down", onclick: () => move(S.doc.lines, i, 1) }, "↓"),
      h("button", { class: "ghost small", type: "button", title: "Delete line", onclick: () => { if (confirm("Delete line " + line.id + "?")) { S.doc.lines.splice(i, 1); changed(true); } } }, "✕")),
    line.speakers.map((sp, k) => h("div", { class: "speaker" },
      speakerPicker(sp),
      area(sp.text, (v) => { sp.text = v; sp.quoted = true; }, { placeholder: "What they say" }),
      h("button", { class: "ghost small", type: "button", title: "Remove", onclick: () => { line.speakers.splice(k, 1); changed(true); } }, "✕"))),
    h("div", { class: "addbar" },
      h("button", { type: "button", onclick: () => { line.speakers.push({ name: "", text: "", quoted: true }); changed(true); } }, "+ speaker"),
      h("button", { type: "button", onclick: () => { line.notes.push(""); changed(true); } }, "+ note")),
    optionsBlock(line.options, "line"),
    h("div", { class: "choices" },
      line.choices.map((c, k) => choiceEditor(c, k, line)),
      h("div", { class: "addbar", style: "margin-left:18px" },
        h("button", { class: "primary small", type: "button", onclick: () => { line.choices.push({ text: "", kind: "say", target: "end", options: [], notes: [] }); changed(true); } }, "+ choice"))),
    line.notes.length ? h("div", { class: "notes field" }, h("label", {}, "Notes (not shown in the game)"),
      line.notes.map((n, k) => h("div", { class: "speaker", style: "grid-template-columns:1fr auto" },
        area(n, (v) => { line.notes[k] = v; }), h("button", { class: "ghost small", type: "button", onclick: () => { line.notes.splice(k, 1); changed(true); } }, "✕")))) : null);
}

// ---- the whole page -------------------------------------------------------------------
const SECTION_HINTS = {
  who: "Who speaks? Where does it take place?",
  how: "Anything else about how it starts, e.g. only while she's at the well.",
  reqs: "Anything else that must be true first, in plain words.",
  unlocks: "What finishing it, or a particular choice, changes.",
  carries: "What becomes knowledge for later loops, and what resets with the day.",
  steps: "How many steps talking costs. Can the NPC walk away mid-conversation?",
  wrong: "Can the player anger them, lock themselves out, or miss it this loop?",
  else: "",
};
function section(key) {
  let s = S.doc.sections.find((x) => x.key === key);
  if (!s) {
    const heading = { who: "Who and where", how: "How it starts", reqs: "Requirements to start it", unlocks: "What it unlocks", carries: "What carries over to the next loop", steps: "Steps", wrong: "If it goes wrong", else: "Anything else" }[key];
    s = { key, heading, text: "" };
    S.doc.sections.push(s);
  }
  return s;
}
function sectionField(key, label) {
  const s = section(key);
  return h("div", { class: "field" }, h("label", {}, label), area(s.text, (v) => { s.text = v; }, { placeholder: SECTION_HINTS[key], rows: 2 }));
}

function render() {
  const ed = $("editor");
  const scroll = ed.scrollTop;
  if (!S.doc) { showEmpty(); renderOutline(); return; }
  const d = S.doc;
  ed.replaceChildren(
    h("input", { class: "title-input", value: d.title, placeholder: "Title, e.g. Trina, lost dog", oninput: (e) => { d.title = e.target.value; changed(); } }),
    h("div", { class: "hint" }, S.name ? "File: " + S.cat.folder.dialogue.replace(/[\\/]+$/, "") + (S.cat.folder.dialogue.includes("\\") ? "\\" : "/") + S.name : ""),
    h("section", { class: "card" },
      h("h3", {}, "About this conversation"),
      sectionField("who", "Who and where"),
      h("div", { class: "field" }, h("label", {}, "How it starts, and what must be true first"),
        optionsBlock(d.convo.options, "convo")),
      sectionField("how", "How it starts (notes)"),
      sectionField("reqs", "Requirements (notes)"),
      h("details", {},
        h("summary", {}, "More: what it unlocks, what carries over, steps, if it goes wrong"),
        sectionField("unlocks", "What it unlocks"),
        sectionField("carries", "What carries over to the next loop"),
        sectionField("steps", "Steps"),
        sectionField("wrong", "If it goes wrong"),
        sectionField("else", "Anything else"),
        h("div", { class: "field" }, h("label", {}, "Note at the top of the file"), area(d.intro, (v) => { d.intro = v; }, { rows: 2 })),
        h("div", { class: "field" }, h("label", {}, "Note above the lines"), area(d.convo.intro, (v) => { d.convo.intro = v; }, { rows: 2 })))),
    ...d.lines.map((l, i) => lineEditor(l, i)),
    h("div", { class: "addbar" }, h("button", { class: "primary", type: "button", onclick: () => {
      const id = prompt("Id for the new line (lowercase, dashes):", "");
      if (!id) return;
      const clean = slug(id);
      if (d.lines.some((l) => l.id === clean)) { alert("There's already a line called " + clean); return; }
      d.lines.push({ id: clean, speakers: [{ name: d.lines[0]?.speakers[0]?.name || "", text: "", quoted: true }], options: [], choices: [], notes: [] });
      changed(true);
      requestAnimationFrame(() => $("line-" + clean)?.scrollIntoView({ behavior: "smooth" }));
    } }, "+ line")));
  ed.scrollTop = scroll;
  renderOutline();
}

function renderOutline() {
  const o = $("outline");
  if (!S.doc) { o.replaceChildren(); return; }
  o.replaceChildren(h("h4", {}, "Lines"),
    ...S.doc.lines.map((l) => h("a", { href: "#line-" + l.id, title: l.speakers[0]?.text || "" }, l.id)));
}

// ---- start -----------------------------------------------------------------------------
$("file-select").addEventListener("change", (e) => openFile(e.target.value));
$("save-btn").addEventListener("click", () => save());
$("new-btn").addEventListener("click", newConversation);
$("preview-toggle").addEventListener("change", (e) => $("layout").classList.toggle("no-preview", !e.target.checked));
for (const id of ["new-npc", "new-subject"]) $(id).addEventListener("input", () => { $("new-file").value = newFileName(); });
$("folder-btn").addEventListener("click", chooseFolder);
document.addEventListener("keydown", (e) => { if ((e.ctrlKey || e.metaKey) && e.key === "s" && activeTab() === "dialogue") { e.preventDefault(); save(); } });
window.addEventListener("beforeunload", (e) => { if (S.dirty) { e.preventDefault(); e.returnValue = ""; } });
loadCatalog().then(() => {
  const want = new URLSearchParams(location.search).get("open");
  if (want) openFile(want);
}).catch((e) => { $("editor").textContent = "Couldn't reach the editor's server: " + e.message; });
