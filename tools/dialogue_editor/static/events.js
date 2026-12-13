// Events tab: world event pitches (raw/event-pitches/*.md) as a form. Things that happen
// at a fixed step every loop (bandits take the town at step 3000). The file format is in
// event_format.py. Uses h(), $, api() and slug() from app.js.
"use strict";

const E = {
  cat: null,
  file: null,      // e.g. "bandit-raid.md"
  doc: null,
  mtime: null,
  dirty: false,
  isNew: false,
  loaded: false,
  tied: [],        // conversations tied to this event (from the timeline)
};

async function eventsShown() {
  if (!E.loaded) { await eLoadCatalog(); E.loaded = true; }
  eStatus();
}

function eStatus() {
  const st = $("e-status");
  if (!E.doc) { st.textContent = ""; return; }
  st.textContent = (E.file || "(not saved yet)") + (E.dirty ? " • unsaved changes" : " • saved");
  st.className = "status" + (E.dirty ? " dirty" : "");
}

async function eLoadCatalog() {
  E.cat = await api("/api/events");
  const sel = $("e-file");
  const pitches = E.cat.events.filter((e) => e.file);
  const pagesOnly = E.cat.events.filter((e) => !e.file);
  sel.replaceChildren(h("option", { value: "" }, pitches.length ? "— open an event —" : "— no event pitches yet —"),
    ...pitches.map((e) => h("option", { value: e.file, selected: e.file === E.file }, `${e.step ?? "?"} · ${e.name}  (${e.file})`)),
    pagesOnly.length ? h("optgroup", { label: "Wiki pages with no pitch here (edit the page)" },
      pagesOnly.map((e) => h("option", { value: "", disabled: true }, `${e.step ?? "?"} · ${e.name}`))) : null);
}

function eConfirmLeave() {
  return !E.dirty || confirm("You have unsaved changes to this event. Leave them?");
}

async function eOpen(file) {
  if (!file || !eConfirmLeave()) { $("e-file").value = E.file || ""; return; }
  const r = await api("/api/event?file=" + encodeURIComponent(file));
  Object.assign(E, { file: r.file, doc: r.doc, mtime: r.mtime, dirty: false, isNew: false });
  $("e-file").value = r.file;
  await eTied();
  eRender();
  $("e-preview").textContent = r.markdown;
  eWarnings(r.warnings);
  eStatus();
}

async function eTied() {
  // Conversations that say "before/after event [[this]]", from the timeline's data.
  E.tied = [];
  if (!E.file) return;
  try {
    const t = await api("/api/timeline");
    const id = slug(E.file.replace(/\.md$/, "").replace(/^pitch-|-pitch$/i, ""));
    for (const l of t.lanes) for (const c of l.convos) {
      if (c.from_event && c.from_event.event === id) E.tied.push({ c, text: `${l.name}: ${c.title} — only ${c.from_event.how} it` });
      for (const ln of c.lines) if (ln.from_event && ln.from_event.event === id) E.tied.push({ c, text: `${l.name}: ${c.title}, line “${ln.line}” — only ${ln.from_event.how} it` });
    }
  } catch (e) { /* the form still works */ }
}

function eWarnings(list) {
  $("e-warnings").replaceChildren(list.length ? "" : h("div", { class: "ok" }, "No problems found."),
    ...list.map((x) => h("div", { class: "w" }, x)));
}

let eTimer = null;
function eChanged() {
  E.dirty = true;
  eStatus();
  clearTimeout(eTimer);
  eTimer = setTimeout(async () => {
    const r = await api("/api/event/render", { doc: E.doc });
    $("e-preview").textContent = r.markdown;
    eWarnings(r.warnings);
  }, 250);
}

function eField(label, input, help) {
  return h("label", { class: "e-field" }, h("span", {}, label), input, help ? h("small", { class: "hint" }, help) : null);
}

function eRender() {
  const main = $("e-editor");
  main.innerHTML = "";
  if (!E.doc) { main.append(h("p", { class: "empty" }, "Open an event, or press New. An event is something that happens at a set step every loop, whatever the player does: bandits take the town, a bridge falls, a ship leaves.")); return; }
  const d = E.doc;
  const name = h("input", { value: d.name, class: "e-name", oninput: (e) => { d.name = e.target.value; eChanged(); } });
  const step = h("input", { type: "number", min: 0, value: d.step, class: "num", oninput: (e) => { d.step = e.target.value; eChanged(); } });
  const cur = (d.where || "").replace(/^\[\[|\]\]$/g, "");
  const places = E.cat.places;
  const where = h("select", { onchange: (e) => { d.where = e.target.value ? `[[${e.target.value}]]` : ""; eChanged(); } },
    h("option", { value: "" }, "— somewhere —"),
    cur && !places.some((p) => p.id === cur) ? h("option", { value: cur }, `${cur} (not in the wiki yet)`) : null,
    places.map((p) => h("option", { value: p.id }, p.name !== p.id ? `${p.name} (${p.id})` : p.id)));
  where.value = cur;
  main.append(h("div", { class: "item-card" },
    eField("Name", name),
    h("div", { class: "e-row" },
      eField("Step", step, "The step of the day it happens on, every loop."),
      eField("Where", where, "A wiki location page. A new place needs its page first.")),
    E.file ? h("p", {}, h("button", { class: "small", onclick: () => showTab("timeline") }, "Show on the timeline")) : null));
  if (E.file) {
    main.append(h("div", { class: "item-card" }, h("h3", {}, "Conversations tied to it"),
      E.tied.length ? E.tied.map((t) => h("div", { class: "t-cond" + (t.c.placeholder ? "" : " clickable"),
        onclick: t.c.placeholder ? null : () => { showTab("dialogue"); openFile(t.c.path.split(/[\\/]/).pop()); } }, "💬 " + t.text))
        : h("p", { class: "hint" }, `None yet. In the Dialogue tab, give a conversation the requirement “Before a world event” (before event [[${slug(E.file.replace(/\.md$/, ""))}]]) to lose it when this happens, or “After a world event” for what replaces it.`)));
  }
  const hints = E.cat.template.hints || {};
  for (const s of d.sections) {
    const ta = h("textarea", { rows: Math.max(3, (s.text || "").split("\n").length + 1), placeholder: hints[s.heading] || "",
      oninput: (e) => { s.text = e.target.value; eChanged(); } });
    ta.value = s.text || "";
    main.append(h("div", { class: "item-card" }, h("h3", {}, s.heading), ta));
  }
}

async function eNew() {
  if (!eConfirmLeave()) return;
  const name = prompt("What's the event called? (e.g. Bandit raid)");
  if (!name) return;
  const file = slug(name) + ".md";
  if (E.cat.events.some((e) => e.file === file)) { alert(file + " already exists. Open it from the list."); return; }
  const r = await api("/api/event/new", { name });
  Object.assign(E, { file, doc: r.doc, mtime: null, dirty: true, isNew: true, tied: [] });
  eRender();
  eChanged();
}

async function eSave(force) {
  if (!E.doc) return;
  try {
    const r = await api("/api/event/save", { file: E.file, doc: E.doc, mtime: E.isNew ? null : E.mtime, force: !!force });
    Object.assign(E, { mtime: r.mtime, dirty: false, isNew: false });
    await eLoadCatalog();
    await eTied();
    eRender();
    eStatus();
    $("e-status").textContent += (r.note ? " •" + r.note : "");
    T.loaded = false; L.loaded = false;  // timeline and places read it again
  } catch (e) {
    if (e.data && e.data.conflict) {
      if (confirm(e.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk (you can then reopen it).")) eSave(true);
    } else alert(e.message);
  }
}

$("e-file").addEventListener("change", (e) => eOpen(e.target.value));
$("e-new").addEventListener("click", eNew);
$("e-save").addEventListener("click", () => eSave(false));
document.addEventListener("keydown", (e) => {
  if ((e.ctrlKey || e.metaKey) && e.key === "s" && activeTab() === "events") { e.preventDefault(); eSave(false); }
});
window.addEventListener("beforeunload", (e) => { if (E.dirty) { e.preventDefault(); e.returnValue = ""; } });
