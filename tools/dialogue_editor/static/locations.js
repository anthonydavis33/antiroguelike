// Locations tab: who is in each place, and when. Click a person to see their
// conversations and jump into one. Read-only: people are placed by their route files
// (the Route Editor), their wiki schedule, or only their wiki home. Data comes from
// /api/locations (timeline.locations_view). Uses h(), $ and api() from app.js.
"use strict";

const L = {
  data: null,
  place: null,     // place id
  person: null,    // npc id
  step: null,      // null = the whole day
  search: "",
  loaded: false,
  edit: null,      // a location pitch open in the form: {file, doc, mtime, dirty, isNew, warnings, markdown}
};

async function locationsShown() {
  if (!L.loaded) await lLoad();
  else lRender();
}

function lWindowText(sp) {
  const w = sp.to === null ? (sp.from ? `from step ${sp.from}` : "") : `steps ${sp.from}–${sp.to}`;
  return [w, sp.requires ? "only if " + sp.requires : ""].filter(Boolean).join(", ");
}

async function lLoad() {
  try {
    L.data = await api("/api/locations");
    L.loaded = true;
    if (!L.place || !L.data.places.some((p) => p.id === L.place)) L.place = L.data.places[0] ? L.data.places[0].id : null;
    $("l-step").max = $("l-step-n").max = Math.max(L.data.budget, ...L.data.events.map((e) => e.step || 0));
    lRender();
    $("l-status").textContent = "";
  } catch (e) { $("l-status").textContent = "Couldn't read the files: " + e.message; }
}

// ---- who is where at a step ---------------------------------------------------------------
function lSpanAt(sp, step) {
  return step === null || (sp.from <= step && (sp.to === null || step <= sp.to));
}
function lHere(p, step) { return p.spans.some((sp) => lSpanAt(sp, step)); }

function lDoing(p, step) {
  // A short line: what they're doing here (at the step, or over the day).
  const parts = [];
  for (const sp of p.spans) {
    if (sp.how === "route") {
      const win = lWindowText(sp);
      if (step === null) { parts.push(win ? `route, ${win}` : `route all day (${sp.loop})`); continue; }
      if (sp.requires) parts.push("only if " + sp.requires + ":");
      const seg = sp.segments.find((s) => s.start <= step && step < s.end);
      if (seg) parts.push(seg.kind === "wait" ? "waits at " + (seg.place || `(${seg.cell[0]}, ${seg.cell[1]})`) : "walking, " + (seg.place || `(${seg.cell[0]}, ${seg.cell[1]})`));
    } else if (sp.how === "schedule") {
      parts.push(sp.to === null ? `here from step ${sp.from} (wiki schedule)` : `here steps ${sp.from}–${sp.to} (wiki schedule)`);
    } else {
      parts.push("lives here (no route yet)");
    }
  }
  return parts.join("; ");
}

function lPlace() { return L.data.places.find((p) => p.id === L.place); }
function lPerson(npc) {
  for (const pl of L.data.places) for (const p of pl.people) if (p.npc === npc) return p;
  return null;
}
function lPlacesOf(npc) { return L.data.places.filter((pl) => pl.people.some((p) => p.npc === npc)); }

// ---- drawing --------------------------------------------------------------------------------
function lRender() {
  if (!L.data) return;
  lList();
  if (L.edit) { lPitchForm(); lPitchSide(); return; }
  lMain();
  lSide();
}

function lList() {
  const nav = $("l-places");
  nav.replaceChildren(h("h4", {}, "Places"), ...L.data.places.map((pl) => {
    const n = pl.people.filter((p) => lHere(p, L.step)).length;
    return h("a", { href: "#locations", class: pl.id === L.place && !L.search ? "active" : "", title: pl.id,
      onclick: (e) => { e.preventDefault(); if (!lLeaveEdit()) return; L.place = pl.id; L.search = ""; $("l-search").value = ""; lRender(); } },
      `📍 ${pl.name}`, !pl.wiki && pl.pitch ? h("span", { class: "l-pitchmark", title: "A pitch, no wiki page yet" }, " 📝") : null,
      h("span", { class: "l-count" }, String(n)));
  }));
}

function lCard(p, pl) {
  const here = lHere(p, L.step);
  const card = h("div", { class: "l-person" + (here ? "" : " away") + (p.npc === L.person ? " sel" : ""), tabindex: 0,
    title: "Click for their conversations",
    onclick: () => { L.person = p.npc; lRender(); } },
    p.picture ? h("img", { src: p.picture, alt: "" }) : h("div", { class: "l-nopic" }, (p.name[0] || "?").toUpperCase()),
    h("div", { class: "l-who" },
      h("b", {}, p.name),
      p.role ? h("div", { class: "l-role" }, p.role) : null,
      h("div", { class: "l-doing" }, here ? lDoing(p, L.step) : `not here at step ${L.step}`),
      pl ? h("div", { class: "l-role" }, "📍 " + pl.name) : null),
    h("span", { class: "l-badge" + (p.convos.length ? "" : " none"), title: "Conversations" }, `💬 ${p.convos.length}`));
  return card;
}

function lMain() {
  const main = $("l-main");
  main.innerHTML = "";
  if (L.search) {
    const q = L.search.toLowerCase();
    const hits = [];
    for (const pl of L.data.places) for (const p of pl.people) {
      const titles = p.convos.map((id) => (L.data.convos[id] || {}).title || id).join(" ").toLowerCase();
      if (p.name.toLowerCase().includes(q) || titles.includes(q)) hits.push([p, pl]);
    }
    main.append(h("h2", {}, `Search: “${L.search}”`),
      hits.length ? h("div", { class: "l-grid" }, hits.map(([p, pl]) => lCard(p, pl)))
        : h("p", { class: "empty" }, "Nobody by that name, or with a conversation by that title."));
    return;
  }
  const pl = lPlace();
  if (!pl) { main.append(h("p", { class: "empty" }, "No places yet: add location pages to the wiki, or areas in Godot.")); return; }
  main.append(h("h2", {}, pl.name, pl.kind ? h("span", { class: "l-kind" }, pl.kind) : null));
  main.append(h("p", { class: "l-btns" }, pl.pitch
    ? h("button", { class: "small primary", onclick: () => lOpenPitch(pl.pitch) }, "📝 Open its pitch (look, layout, who's here…)")
    : h("button", { class: "small", onclick: () => lNewPitch(pl.name) }, "📝 Write a pitch for it"),
    !pl.wiki ? h("span", { class: "hint" }, " Only a pitch so far: ask Claude to ingest it for a wiki page.") : null));
  const facts = [];
  if (!pl.wiki && !pl.area && !pl.pitch) facts.push(`⚠ no wiki page called ${pl.id} — something links to [[${pl.id}]]`);
  if (pl.area) facts.push(`Godot area: ${pl.area}`);
  if (pl.demons_at) facts.push(`👹 demons arrive at step ${pl.demons_at}`);
  if (facts.length) main.append(h("div", { class: "meta" }, facts.join(" · ")));
  for (const e of pl.events) {
    const done = L.step !== null && e.step !== null && L.step >= e.step;
    main.append(h("div", { class: "l-event" + (done ? " done" : "") }, `⚡ ${e.name} at step ${e.step ?? "?"}`,
      e.summary ? h("span", { class: "t-dim" }, " — " + e.summary) : null, done ? h("b", {}, " (has happened)") : null));
  }
  const here = pl.people.filter((p) => lHere(p, L.step));
  const away = pl.people.filter((p) => !lHere(p, L.step));
  main.append(h("h3", {}, L.step === null ? `People here during the day (${pl.people.length})` : `Here at step ${L.step} (${here.length})`));
  main.append(here.length ? h("div", { class: "l-grid" }, here.map((p) => lCard(p))) : h("p", { class: "empty" }, "Nobody."));
  if (away.length) {
    main.append(h("h3", { class: "t-dim" }, `Here at other times (${away.length})`));
    main.append(h("div", { class: "l-grid" }, away.map((p) => lCard(p))));
  }
}

function lConvoWhen(c) {
  if (c.from_event) {
    const e = L.data.events.find((x) => x.id === c.from_event.event);
    return `${c.from_event.how} ⚡ ${e ? e.name : c.from_event.event}` + (e && e.step != null ? ` (step ${e.step})` : "");
  }
  return c.window ? `steps ${c.window[0]}–${c.window[1]}` : "any time";
}

function lSide() {
  const side = $("l-side");
  side.innerHTML = "";
  const p = L.person ? lPerson(L.person) : null;
  if (!p) {
    side.append(h("h3", {}, "Click someone"), h("p", { class: "hint" },
      "Their conversations show here; open one to change it in the Dialogue tab. Can't remember where a line is? Search for the person (or a word in the conversation's title) above."));
    if (L.data.warnings.length) {
      side.append(h("h4", {}, "Check"));
      for (const w of L.data.warnings) side.append(h("div", { class: "w" }, w));
    }
    return;
  }
  side.append(h("div", { class: "l-head" }, p.picture ? h("img", { src: p.picture, alt: "" }) : null, h("div", {}, h("h3", {}, p.name), p.role ? h("div", { class: "l-role" }, p.role) : null)));
  const where = lPlacesOf(p.npc).map((pl) => {
    const me = pl.people.find((x) => x.npc === p.npc);
    return h("div", { class: "t-cond" }, h("a", { href: "#locations", onclick: (e) => { e.preventDefault(); L.place = pl.id; L.search = ""; $("l-search").value = ""; lRender(); } }, "📍 " + pl.name), " — " + lDoing(me, null));
  });
  side.append(h("h4", {}, "Where"), ...where);
  for (const pl of lPlacesOf(p.npc)) {
    const me = pl.people.find((x) => x.npc === p.npc);
    for (const sp of me.spans.filter((x) => x.how === "route")) side.append(lPresenceForm(pl, sp));
  }
  const btns = [];
  if (p.pitch) btns.push(h("button", { class: "small", onclick: async () => { showTab("characters"); await cOpen(p.pitch); } }, "Open their character pitch"));
  btns.push(h("button", { class: "small", onclick: () => { showTab("timeline"); T.area = ""; if (T.loaded) { const a = $("t-area"); a.value = ""; tRender(); } } }, "Show on the timeline"));
  side.append(h("p", { class: "l-btns" }, btns));
  side.append(h("h4", {}, `Conversations (${p.convos.length})`));
  if (!p.convos.length) side.append(h("p", { class: "hint" }, "None yet. Start one in the Dialogue tab with them as the first speaker."));
  for (const id of p.convos) {
    const c = L.data.convos[id];
    if (!c) continue;
    const name = c.path.split(/[\\/]/).pop();
    const open = c.placeholder ? null : () => { showTab("dialogue"); openFile(name); };
    const card = h("div", { class: "item-card l-convo" + (open ? " clickable" : ""), onclick: open, title: open ? "Open it in the Dialogue tab" : "" },
      h("b", {}, "💬 " + c.title),
      h("div", { class: "l-role" }, lConvoWhen(c)),
      c.placeholder ? h("div", { class: "hint" }, "Placeholder by Claude (in the game's data/dialogue/placeholders), not in the Dialogue tab.") : null,
      c.conditions.map((x) => h("div", { class: "t-cond" }, x)),
      c.quests.map((b) => h("div", { class: "t-cond quest" }, `📜 ${b.quest}: ${b.what}`)),
      open ? h("div", { class: "l-open" }, "Open in the Dialogue tab →") : null);
    side.append(card);
  }
}

// When someone's route applies: steps and/or a requirement (RouteData.here_*).
function lPresenceForm(pl, sp) {
  const from = h("input", { type: "number", min: 0, value: sp.from, class: "num" });
  const to = h("input", { type: "number", min: 0, value: sp.to ?? "", placeholder: "end", class: "num" });
  const req = h("input", { value: sp.requires || "", placeholder: "e.g. flag bandits-gone, or quest lost-dog-quest done", class: "l-req" });
  const save = async () => {
    try {
      const r = await api("/api/timeline/edit", { kind: "presence", file: sp.file, mtime: sp.mtime,
        from: Number(from.value || 0), until: to.value === "" ? -1 : Number(to.value), requires: req.value });
      $("l-status").textContent = r.message;
      T.loaded = false;
      await lLoad();
    } catch (e) { $("l-status").textContent = e.message; if (e.data && e.data.conflict) await lLoad(); }
  };
  return h("div", { class: "item-card l-presence" },
    h("b", {}, `In ${pl.name} (${sp.file})`),
    h("div", { class: "t-win" }, "Steps ", from, " – ", to),
    h("div", { class: "t-win" }, "Only if ", req),
    h("p", { class: "hint" }, "Someone who moves between towns has a route file in each, with the steps they're there (their route starts when they arrive). “Only if” is a dialogue requirement: they're only here while it's true."),
    h("button", { class: "small primary", onclick: save }, "Save"));
}

// ---- location pitches: the form ---------------------------------------------------------------
function lLeaveEdit() {
  if (L.edit && L.edit.dirty && !confirm("You have unsaved changes to this place. Leave them?")) return false;
  L.edit = null;
  return true;
}

async function lOpenPitch(file) {
  if (!lLeaveEdit()) return;
  const r = await api("/api/location?file=" + encodeURIComponent(file));
  L.edit = { file: r.file, doc: r.doc, mtime: r.mtime, dirty: false, isNew: false, warnings: r.warnings, markdown: r.markdown };
  lRender();
}

async function lNewPitch(name) {
  if (!lLeaveEdit()) return;
  name = name || prompt("What's the place called? (e.g. Northwatch)");
  if (!name) return;
  const file = slug(name) + ".md";
  const r = await api("/api/location/new", { name });
  L.edit = { file, doc: r.doc, mtime: null, dirty: true, isNew: true, warnings: [], markdown: "" };
  lRender();
  lPitchChanged();
}

let lTimer = null;
function lPitchChanged() {
  L.edit.dirty = true;
  $("l-status").textContent = L.edit.file + " • unsaved changes";
  clearTimeout(lTimer);
  lTimer = setTimeout(async () => {
    const r = await api("/api/location/render", { doc: L.edit.doc });
    Object.assign(L.edit, { markdown: r.markdown, warnings: r.warnings });
    lPitchSide();
  }, 250);
}

function lPitchForm() {
  const main = $("l-main");
  main.innerHTML = "";
  const d = L.edit.doc;
  const tmpl = L.data.pitch_template;
  const name = h("input", { value: d.name, class: "e-name", oninput: (e) => { d.name = e.target.value; lPitchChanged(); } });
  const kind = h("select", { onchange: (e) => { d.kind = e.target.value; lPitchChanged(); } },
    h("option", { value: "" }, "— kind —"), L.data.kinds.map((k) => h("option", { value: k }, k)),
    d.kind && !L.data.kinds.includes(d.kind) ? h("option", { value: d.kind }, d.kind) : null);
  kind.value = d.kind || "";
  const cur = (d.region || "").replace(/^\[\[|\]\]$/g, "");
  const region = h("select", { onchange: (e) => { d.region = e.target.value ? `[[${e.target.value}]]` : ""; lPitchChanged(); } },
    h("option", { value: "" }, "— none —"),
    cur && !L.data.wiki_places.some((p) => p.id === cur) ? h("option", { value: cur }, `${cur} (not in the wiki yet)`) : null,
    L.data.wiki_places.map((p) => h("option", { value: p.id }, p.name !== p.id ? `${p.name} (${p.id})` : p.id)));
  region.value = cur;
  const tile = h("input", { value: d.tile || "", placeholder: "x, y", class: "num", oninput: (e) => { d.tile = e.target.value; lPitchChanged(); } });
  main.append(h("p", {}, h("button", { class: "small", onclick: () => { if (lLeaveEdit()) lRender(); } }, "← Back to the people here")));
  main.append(h("div", { class: "item-card" },
    eField("Name", name),
    h("div", { class: "e-row" },
      eField("Kind", kind),
      eField("In which region", region, "A bigger place it's part of (the world map)."),
      eField("World-map tile", tile, "Where it sits on the world map, x, y. Hover a tile in Godot to see it."))));
  // Look and feel first: it's what the tileset is drawn from.
  const secs = [...d.sections].sort((a, b) => (b.heading.toLowerCase().startsWith("look") ? 1 : 0) - (a.heading.toLowerCase().startsWith("look") ? 1 : 0));
  for (const s of secs) {
    const look = s.heading.toLowerCase().startsWith("look");
    const ta = h("textarea", { rows: Math.max(look ? 5 : 3, (s.text || "").split("\n").length + 1), placeholder: tmpl.hints[s.heading] || "",
      oninput: (e) => { s.text = e.target.value; lPitchChanged(); } });
    ta.value = s.text || "";
    main.append(h("div", { class: "item-card" + (look ? " l-look" : "") }, h("h3", {}, (look ? "🎨 " : "") + s.heading), ta,
      s.heading.toLowerCase().startsWith("who is here") ? h("p", { class: "hint" }, "Notes for now; people show up here for real once they have a route in this place, or a schedule on their wiki page.") : null));
  }
}

function lPitchSide() {
  const side = $("l-side");
  side.innerHTML = "";
  const e = L.edit;
  side.append(h("h3", {}, "📝 " + (e.doc.name || "New place")),
    h("div", { class: "meta" }, "raw/Locations/" + e.file + (e.isNew ? " (new)" : "")),
    h("p", {}, h("button", { class: "primary", onclick: () => lSavePitch(false) }, "Save (Ctrl+S)")),
    h("div", { class: "warnings" }, e.warnings.length ? e.warnings.map((w) => h("div", { class: "w" }, w)) : h("div", { class: "ok" }, "No problems found.")),
    h("p", { class: "hint" }, "Saved to raw/Locations. Ask Claude to ingest it to make its wiki page (and a tileset from Look and feel)."),
    h("pre", { class: "preview" }, e.markdown));
}

async function lSavePitch(force) {
  const e = L.edit;
  if (!e) return;
  try {
    const r = await api("/api/location/save", { file: e.file, doc: e.doc, mtime: e.isNew ? null : e.mtime, force: !!force });
    Object.assign(e, { mtime: r.mtime, dirty: false, isNew: false });
    const keep = L.edit;
    await lLoad();
    L.edit = keep;
    const pl = L.data.places.find((p) => p.pitch === e.file);
    if (pl) L.place = pl.id;
    lRender();
    $("l-status").textContent = "Saved " + e.file;
  } catch (err) {
    if (err.data && err.data.conflict) {
      if (confirm(err.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk.")) lSavePitch(true);
    } else alert(err.message);
  }
}

// ---- controls -------------------------------------------------------------------------------
function lSetStep(v) {
  L.step = v === null || v === "" ? null : Math.max(0, Number(v));
  $("l-step").value = L.step ?? 0;
  $("l-step-n").value = L.step ?? "";
  $("l-day").classList.toggle("primary", L.step === null);
  lRender();
}
$("l-step").addEventListener("input", (e) => lSetStep(e.target.value));
$("l-step-n").addEventListener("change", (e) => lSetStep(e.target.value));
$("l-day").addEventListener("click", () => lSetStep(null));
$("l-reload").addEventListener("click", () => { if (lLeaveEdit()) lLoad(); });
$("l-new").addEventListener("click", () => lNewPitch());
document.addEventListener("keydown", (e) => {
  if ((e.ctrlKey || e.metaKey) && e.key === "s" && activeTab() === "locations" && L.edit) { e.preventDefault(); lSavePitch(false); }
});
window.addEventListener("beforeunload", (e) => { if (L.edit && L.edit.dirty) { e.preventDefault(); e.returnValue = ""; } });
$("l-search").addEventListener("input", (e) => { if (L.edit && !lLeaveEdit()) return; L.search = e.target.value.trim(); lRender(); });
