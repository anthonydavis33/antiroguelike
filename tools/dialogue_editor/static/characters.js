// Characters tab: character pitches (raw/character-pitches/**.md) as a form.
// The document model is described in pitch_format.py. Uses h(), $, api() and slug()
// from app.js.
"use strict";

const C = {
  cat: null,     // files, folders, template, damage_types, items
  path: null,    // e.g. "Enemies/Pitch-Warrior-Skeleton.md"
  doc: null,
  mtime: null,
  dirty: false,
  isNew: false,
  loaded: false,
};

const SLOT_IDEAS = ["Head", "Shoulders", "Chest", "Arms", "Hands", "Legs", "Feet", "Weapon", "Shield", "Hair", "Bone colour", "Skin colour", "Cloth colour"];

// ---- status, preview -------------------------------------------------------------------
function cStatus() {
  const st = $("c-status");
  if (!C.doc) { st.textContent = ""; return; }
  st.textContent = (C.path || "(not saved yet)") + (C.dirty ? " • unsaved changes" : " • saved");
  st.className = "status" + (C.dirty ? " dirty" : "");
  if (activeTab() === "characters") document.title = (C.dirty ? "• " : "") + (C.doc.name || "Character") + " — Design Editor";
}
let cTimer = null;
function cChanged(structural) {
  C.dirty = true;
  cStatus();
  if (structural) cRender();
  clearTimeout(cTimer);
  cTimer = setTimeout(cPreview, 250);
}
async function cPreview() {
  if (!C.doc) return;
  try {
    const r = await api("/api/char/render", { doc: C.doc });
    $("c-preview").textContent = r.markdown;
    cWarnings(r.warnings);
  } catch (e) { $("c-preview").textContent = "Preview failed: " + e.message; }
}
function cWarnings(list) {
  pickWarnings($("c-warnings"), list, C.doc, () => cChanged(true));
}

// ---- files -------------------------------------------------------------------------------
async function cLoadCatalog() {
  C.cat = await api("/api/chars");
  const sel = $("c-file");
  const groups = {};
  for (const f of C.cat.files) (groups[f.folder] = groups[f.folder] || []).push(f);
  sel.replaceChildren(h("option", { value: "" }, C.cat.files.length ? "— open a character —" : "— no pitches yet —"),
    ...Object.keys(groups).sort().map((g) => {
      const opts = groups[g].map((f) => h("option", { value: f.path, selected: f.path === C.path }, f.name + "  (" + f.path + ")"));
      return g ? h("optgroup", { label: g }, ...opts) : opts;
    }).flat());
  // Pickers for the numbers box.
  let dl = $("c-datalists");
  if (!dl) { dl = h("div", { id: "c-datalists" }); document.body.append(dl); }
  dl.replaceChildren(
    h("datalist", { id: "c-dl-damage" }, ...C.cat.damage_types.map((d) => h("option", { value: d }))),
    h("datalist", { id: "c-dl-items" }, ...C.cat.items.map((d) => h("option", { value: d }))),
    h("datalist", { id: "c-dl-slots" }, ...SLOT_IDEAS.map((d) => h("option", { value: d }))));
  C.loaded = true;
}
function cConfirmLeave() {
  return !C.dirty || confirm("You have unsaved changes to " + (C.doc.name || "this character") + ". Throw them away?");
}
async function cOpen(path) {
  if (!path) return;
  if (!cConfirmLeave()) { $("c-file").value = C.path || ""; return; }
  try {
    const r = await api("/api/char?path=" + encodeURIComponent(path));
    Object.assign(C, { path: r.path, doc: r.doc, mtime: r.mtime, dirty: false, isNew: false });
    $("c-preview").textContent = r.markdown;
    cWarnings(r.warnings);
    cRender();
    cStatus();
    $("c-file").value = path;
  } catch (e) { alert(e.message); }
}
async function cSave(force) {
  if (!C.doc) return;
  try {
    const r = await api("/api/char/save", { path: C.path, doc: C.doc, mtime: C.isNew ? null : C.mtime, force: !!force });
    Object.assign(C, { mtime: r.mtime, dirty: false, isNew: false });
    await cLoadCatalog();
    cStatus();
    cRender();
    cPreview();
    $("c-status").textContent += " • Claude turns it into a wiki page when you ask for an ingest.";
  } catch (e) {
    if (e.data && e.data.conflict) {
      if (confirm(e.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk (you can then reopen it).")) cSave(true);
    } else alert(e.message);
  }
}
function cFileName() {
  const n = $("c-new-name").value.trim().replace(/[^A-Za-z0-9]+/g, "-").replace(/^-|-$/g, "");
  return n ? "Pitch-" + n + ".md" : "";
}
async function cNew() {
  if (!cConfirmLeave()) return;
  const folders = C.cat.folders;
  $("c-new-folder").replaceChildren(...folders.map((f) => h("option", { value: f }, f ? f + "/" : "(top folder)")));
  $("c-new-name").value = "";
  $("c-new-file").value = "";
  const dlg = $("c-new-dialog");
  dlg.returnValue = "";
  dlg.showModal();
  dlg.addEventListener("close", async function once() {
    dlg.removeEventListener("close", once);
    if (dlg.returnValue !== "ok") return;
    const folder = $("c-new-folder").value;
    let file = $("c-new-file").value.trim();
    if (!file.endsWith(".md")) file += ".md";
    const path = folder ? folder + "/" + file : file;
    if (C.cat.files.some((f) => f.path.toLowerCase() === path.toLowerCase())) { alert(path + " already exists. Open it from the list instead."); return; }
    const r = await api("/api/char/new", { name: $("c-new-name").value.trim() });
    Object.assign(C, { path, doc: r.doc, mtime: null, dirty: true, isNew: true });
    cRender(); cStatus(); cPreview();
    $("c-file").value = "";
  });
}

// ---- the form ------------------------------------------------------------------------------
function grow(el) {
  el.style.height = "auto";
  el.style.height = Math.max(34, el.scrollHeight + 2) + "px";
}
function cArea(value, placeholder, onChange, rows) {
  const el = h("textarea", { value: value || "", placeholder: placeholder || "", rows: rows || 2,
    oninput: (e) => { onChange(e.target.value); grow(e.target); } });
  requestAnimationFrame(() => grow(el));
  return el;
}
function cSecCard(sec) {
  const empty = sec.key === "look" ? !(sec.description || sec.base || sec.never || (sec.parts || []).length)
    : sec.key === "combat" ? !(sec.text || Object.values(sec.numbers || {}).some((v) => v))
    : !(sec.text || Object.values(sec.fields || {}).some((v) => v) || (sec.rows || []).length);
  const hint = (C.cat.template.sections.find((t) => t.key === sec.key) || {}).hint;
  const touch = () => { sec.present = true; cChanged(false); };
  const card = h("section", { class: "card sec-card" + (!sec.present && empty ? " unused" : ""), id: "c-sec-" + sec.key },
    h("h3", {}, sec.heading),
    hint && sec.key !== "look" ? h("p", { class: "hint" }, hint) : null);
  if (sec.key === "look") {
    card.append(
      h("div", { class: "sub" }, h("label", {}, "Base"),
        h("p", { class: "hint" }, "What every one of them has. This becomes the art prompt, so be concrete: build, clothing, colours, a signature item."),
        cArea(sec.base, "off-white bones, empty eye sockets, a rusty two-handed sword", (v) => { sec.base = v; touch(); })),
      h("div", { class: "sub" }, h("label", {}, "Parts that can vary"),
        h("p", { class: "hint" }, "Optional. Each slot lists its options; the first is the default. Every one placed in the game gets its own mix, picked by hand, so it looks the same every loop. Parts are for looks only: if a part changes how it fights, it's a different kind with its own pitch. If a part adds a number (+1 armour) or drops as loot, say so in its note."),
        ...(sec.parts || []).map((p, i) => cPart(sec, p, i)),
        h("button", { class: "small", onclick: () => { (sec.parts = sec.parts || []).push({ slot: "", options: [{ name: "", note: "" }, { name: "", note: "" }] }); sec.present = true; cChanged(true); } }, "+ part")),
      h("div", { class: "sub" }, h("label", {}, "Never"),
        h("p", { class: "hint" }, "Optional. What would make it a different kind (e.g. capes, a bow)."),
        h("input", { value: sec.never || "", style: "width:100%", placeholder: "capes", oninput: (e) => { sec.never = e.target.value; touch(); } })),
      h("div", { class: "sub" }, h("label", {}, "Anything else about how they look"),
        cArea(sec.description, "Free notes, mood, references…", (v) => { sec.description = v; touch(); })));
  } else if (sec.key === "combat") {
    const nums = sec.numbers = sec.numbers || {};
    card.append(cArea(sec.text, "Melee, ranged or magic? Tough or weak? What makes them dangerous?", (v) => { sec.text = v; touch(); }),
      h("div", { class: "sub" }, h("label", {}, "Numbers"),
        h("p", { class: "hint" }, "Optional, rough is fine. Leave blank what you don't know; Claude asks about gaps."),
        h("div", { class: "numbers" }, ...C.cat.template.numbers.map((n) => h("label", {}, n.label,
          h("input", { value: nums[n.key] || "", placeholder: "e.g. " + n.hint,
            list: ["damage_type", "weak", "immune"].includes(n.key) ? "c-dl-damage" : n.key === "drops" ? "c-dl-items" : null,
            oninput: (e) => { nums[n.key] = e.target.value; touch(); } }))))));
  } else {
    const f = sec.fields;
    const set = (k) => (v) => { f[k] = v; touch(); cPreview(); };
    if (sec.key === "who-are-they") {
      card.append(h("div", { class: "c-fields" }, eField("Role", pickWord(PK.data.roles, f.role, set("role")), "Becomes the wiki page's role.")));
    } else if (sec.key === "where-do-they-live-and-who-do-they-belong-to") {
      card.append(h("div", { class: "c-fields" },
        eField("Home", pickLink("locations", f.home, set("home"), { none: "— nowhere yet —" }), "Their home location (wiki home_location)."),
        eField("Faction", pickLink("factions", f.faction, set("faction"), { none: "— none —" }), "No factions yet? ＋ Something new… makes the link; Claude makes the page.")));
    } else if (sec.key === "their-day-the-loop") {
      const rows = sec.rows;
      card.append(h("div", { class: "c-rows" },
        h("p", { class: "hint" }, "Where they are as the day goes on (becomes the wiki schedule). The real route is drawn in Godot; this is the plan."),
        rows.map((r, i) => h("div", { class: "c-row" },
          h("span", {}, "Step"), h("input", { type: "number", min: 0, value: r.step, class: "num", onchange: (e) => { r.step = e.target.value; touch(); cPreview(); } }),
          pickLink("locations", r.place, (v) => { r.place = v; touch(); cPreview(); }, { none: "— where? —" }),
          h("input", { value: r.doing || "", placeholder: "what they do (opens the shop)", class: "grow", oninput: (e) => { r.doing = e.target.value; touch(); } }),
          h("button", { class: "small ghost", title: "Remove", onclick: () => { rows.splice(i, 1); cChanged(true); } }, "✕"))),
        h("button", { class: "small", onclick: () => {
          const last = rows[rows.length - 1];
          rows.push({ step: last ? String(Number(last.step || 0) + 50) : "0", place: last ? last.place : "", doing: "" }); sec.present = true; cChanged(true);
        } }, "+ where they are next")));
    } else if (sec.key === "relationships") {
      const rows = sec.rows;
      card.append(h("div", { class: "c-rows" },
        rows.map((r, i) => h("div", { class: "c-row" },
          pickLink("characters", r.who, (v) => { r.who = v; touch(); cPreview(); }, { none: "— who? —" }),
          h("input", { value: r.how || "", placeholder: "how (her uncle; owes him money)", class: "grow", oninput: (e) => { r.how = e.target.value; touch(); } }),
          h("button", { class: "small ghost", title: "Remove", onclick: () => { rows.splice(i, 1); cChanged(true); } }, "✕"))),
        h("button", { class: "small", onclick: () => { rows.push({ who: "", how: "" }); sec.present = true; cChanged(true); } }, "+ someone")));
    }
    card.append(cArea(sec.text, sec.fields || sec.rows ? "More notes…" : "", (v) => { sec.text = v; touch(); }, sec.key === "anything-else" ? 2 : 3));
  }
  return card;
}
function cPart(sec, part, i) {
  const opts = part.options = part.options || [];
  return h("div", { class: "part" },
    h("div", { class: "part-head" },
      h("input", { value: part.slot || "", placeholder: "Slot, e.g. Legs", list: "c-dl-slots", oninput: (e) => { part.slot = e.target.value; cChanged(false); } }),
      h("span", { class: "hint" }, opts.length + " option" + (opts.length === 1 ? "" : "s")),
      h("span", { class: "spacer" }),
      i > 0 ? h("button", { class: "small", title: "Move up", onclick: () => { sec.parts.splice(i - 1, 0, sec.parts.splice(i, 1)[0]); cChanged(true); } }, "↑") : null,
      h("button", { class: "small ghost", title: "Remove this part", onclick: () => { if (confirm("Remove the part \"" + (part.slot || "unnamed") + "\"?")) { sec.parts.splice(i, 1); cChanged(true); } } }, "✕")),
    h("div", { class: "part-opts" },
      ...opts.map((o, j) => h("div", { class: "popt" + (j === 0 ? " default" : "") },
        h("div", { class: "row" },
          h("span", { class: "tag" + (j ? " alt" : "") }, j === 0 ? "default" : "option " + (j + 1)),
          h("span", { class: "spacer" }),
          j > 0 ? h("button", { class: "small", title: "Make this the default", onclick: () => { opts.unshift(opts.splice(j, 1)[0]); cChanged(true); } }, "★") : null,
          h("button", { class: "small ghost", title: "Remove this option", onclick: () => { opts.splice(j, 1); cChanged(true); } }, "✕")),
        h("input", { class: "oname", value: o.name || "", placeholder: j === 0 ? "bare bones" : "ragged pants", oninput: (e) => { o.name = e.target.value; cChanged(false); } }),
        h("input", { class: "onote", value: o.note || "", placeholder: "note: drops, +1 armour", oninput: (e) => { o.note = e.target.value; cChanged(false); } }))),
      h("button", { class: "small", onclick: () => { opts.push({ name: "", note: "" }); cChanged(true); } }, "+ option")));
}
function cRender() {
  const ed = $("c-editor");
  if (!C.doc) { ed.replaceChildren(h("p", { class: "empty" }, "Open a character, or press ", h("b", {}, "New"), ".")); $("c-outline").replaceChildren(); return; }
  const scroll = ed.scrollTop;
  ed.replaceChildren(
    h("input", { class: "title-input", value: C.doc.name || "", placeholder: "Name", oninput: (e) => { C.doc.name = e.target.value; cChanged(false); } }),
    h("p", { class: "hint" }, "Skip anything you don't know yet; rough notes are fine. Saved as ", h("code", {}, "raw/character-pitches/" + (C.path || "")), ". Claude turns it into a wiki page when you ask for an ingest."),
    ...C.doc.sections.map(cSecCard));
  ed.scrollTop = scroll;
  $("c-outline").replaceChildren(h("h4", {}, "Sections"),
    ...C.doc.sections.map((s) => h("a", { href: "#c-sec-" + s.key, onclick: (e) => { e.preventDefault(); $("c-sec-" + s.key)?.scrollIntoView({ behavior: "smooth" }); } }, s.heading)));
}

// ---- start -------------------------------------------------------------------------------
$("c-file").addEventListener("change", (e) => cOpen(e.target.value));
$("c-save").addEventListener("click", () => cSave());
$("c-new").addEventListener("click", cNew);
$("c-new-name").addEventListener("input", () => { $("c-new-file").value = cFileName(); });
$("c-preview-toggle").addEventListener("change", (e) => $("c-layout").classList.toggle("no-preview", !e.target.checked));
document.addEventListener("keydown", (e) => { if ((e.ctrlKey || e.metaKey) && e.key === "s" && activeTab() === "characters") { e.preventDefault(); cSave(); } });
window.addEventListener("beforeunload", (e) => { if (C.dirty) { e.preventDefault(); e.returnValue = ""; } });
// tabs.js calls this the first time the tab is shown.
async function charactersShown() {
  try { await picksLoad(); } catch (e) { /* dropdowns fall back to empty lists */ }
  if (C.loaded) { cStatus(); if (C.doc) cRender(); return; }
  try { await cLoadCatalog(); } catch (e) { $("c-editor").textContent = "Couldn't reach the editor's server: " + e.message; }
}
