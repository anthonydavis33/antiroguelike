// Quests tab: quest pitches (raw/quest-pitches/*.md) as a form. The boxes match the wiki
// quest page (giver, type, places, people, prerequisites, rewards, step estimate), so an
// ingest copies them; everything else is the pitch's sections. Format: quest_format.py.
// Uses h(), $, api(), slug(), eField() and the pickers in picks.js.
"use strict";

const Q = { cat: null, file: null, doc: null, mtime: null, dirty: false, isNew: false, loaded: false };

async function questsShown() {
  await picksLoad().catch(() => null);
  if (!Q.loaded) { await qLoadCatalog(); Q.loaded = true; }
  if (Q.doc) qRender();
  qStatus();
}

function qStatus() {
  const st = $("q-status");
  if (!Q.doc) { st.textContent = ""; return; }
  st.textContent = (Q.file || "(not saved yet)") + (Q.dirty ? " • unsaved changes" : " • saved");
  st.className = "status" + (Q.dirty ? " dirty" : "");
}

async function qLoadCatalog() {
  Q.cat = await api("/api/quests");
  $("q-file").replaceChildren(h("option", { value: "" }, Q.cat.quests.length ? "— open a quest —" : "— no quest pitches yet —"),
    ...Q.cat.quests.map((q) => h("option", { value: q.file, selected: q.file === Q.file }, `${q.name}  (${q.file})`)));
}

const qConfirmLeave = () => !Q.dirty || confirm("You have unsaved changes to this quest. Leave them?");

async function qOpen(file) {
  if (!file || !qConfirmLeave()) { $("q-file").value = Q.file || ""; return; }
  const r = await api("/api/quest?file=" + encodeURIComponent(file));
  Object.assign(Q, { file: r.file, doc: r.doc, mtime: r.mtime, dirty: false, isNew: false });
  $("q-file").value = r.file;
  qRender();
  $("q-preview").textContent = r.markdown;
  qWarnings(r.warnings);
  qStatus();
}

function qWarnings(list) {
  pickWarnings($("q-warnings"), list, Q.doc, () => qChanged(true));
}

let qTimer = null;
function qChanged(rerender) {
  Q.dirty = true;
  qStatus();
  if (rerender) qRender();
  clearTimeout(qTimer);
  qTimer = setTimeout(async () => {
    const r = await api("/api/quest/render", { doc: Q.doc });
    $("q-preview").textContent = r.markdown;
    qWarnings(r.warnings);
  }, 250);
}

function qRender() {
  const main = $("q-editor");
  const scroll = main.scrollTop;
  main.innerHTML = "";
  if (!Q.doc) { main.append(h("p", { class: "empty" }, "Open a quest, or press New.")); return; }
  const d = Q.doc;
  const set = (k) => (v) => { d[k] = v; qChanged(true); };
  // The boxes, then each section's text (the box sits in the section it's written under).
  const boxes = {
    "The hook": [eField("Giver", pickLink("characters", d.giver, set("giver"), { none: "— who gives it? —" }), "Who the player gets it from.")],
    "Main, side, or tutorial?": [eField("Type", pickWord(Q.cat.types, d.type, set("type"), { allowNew: false }))],
    "Who and where": [
      eField("Places", pickLinks("locations", d.places, set("places"), { add: "＋ add a place…" }), "Every place the player goes for it."),
      eField("People", pickLinks("characters", d.people, set("people"), { add: "＋ add someone…" }), "Everyone involved, the giver too.")],
    "Requirements": [eField("Needs", pickLinks("quests", d.needs, set("needs"), { add: "＋ a quest done first…" }), "Quests that must be done first. Other conditions (loop 2+, an item) go in the text.")],
    "Rewards": [eField("Reward items", pickItems(d.reward_items, set("reward_items")), "Items from the game (make new ones in the Items tab). Knowledge and story go in the text.")],
    "Fitting it into one loop": [eField("Steps to finish", h("input", { value: d.steps || "", placeholder: "150 or under 150", class: "num",
      oninput: (e) => { d.steps = e.target.value; qChanged(false); } }), "Rough steps on a good run (the day has a limit).")],
  };
  main.append(h("div", { class: "item-card" },
    eField("Name", h("input", { value: d.name, class: "e-name", oninput: (e) => { d.name = e.target.value; qChanged(false); } })),
    h("p", { class: "hint" }, "Saved to raw/quest-pitches. Ask Claude to ingest it for its wiki page. Pick people and places from the lists so links match the wiki.")));
  const hints = Q.cat.template.hints || {};
  for (const s of d.sections) {
    const ta = h("textarea", { rows: Math.max(3, (s.text || "").split("\n").length + 1), placeholder: hints[s.heading] || "",
      oninput: (e) => { s.text = e.target.value; qChanged(false); } });
    ta.value = s.text || "";
    main.append(h("div", { class: "item-card" }, h("h3", {}, s.heading), ...(boxes[s.heading] || []), ta));
  }
  main.scrollTop = scroll;
}

async function qNew() {
  if (!qConfirmLeave()) return;
  const name = prompt("What's the quest called? (e.g. The Lost Dog)");
  if (!name) return;
  const file = slug(name) + ".md";
  if (Q.cat.quests.some((q) => q.file === file)) { alert(file + " already exists. Open it from the list."); return; }
  const r = await api("/api/quest/new", { name });
  Object.assign(Q, { file, doc: r.doc, mtime: null, dirty: true, isNew: true });
  qRender();
  qChanged(false);
}

async function qSave(force) {
  if (!Q.doc) return;
  try {
    const r = await api("/api/quest/save", { file: Q.file, doc: Q.doc, mtime: Q.isNew ? null : Q.mtime, force: !!force });
    Object.assign(Q, { mtime: r.mtime, dirty: false, isNew: false });
    await qLoadCatalog();
    await picksLoad(true).catch(() => null);
    qStatus();
  } catch (e) {
    if (e.data && e.data.conflict) {
      if (confirm(e.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk (you can then reopen it).")) qSave(true);
    } else alert(e.message);
  }
}

$("q-file").addEventListener("change", (e) => qOpen(e.target.value));
$("q-new").addEventListener("click", qNew);
$("q-save").addEventListener("click", () => qSave(false));
document.addEventListener("keydown", (e) => {
  if ((e.ctrlKey || e.metaKey) && e.key === "s" && activeTab() === "quests") { e.preventDefault(); qSave(false); }
});
window.addEventListener("beforeunload", (e) => { if (Q.dirty) { e.preventDefault(); e.returnValue = ""; } });
