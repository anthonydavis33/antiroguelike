// Timeline tab: every NPC's route, every conversation's step window and every quest's
// beats on the steps of the day. Dragging edits the files (timeline.py does the
// writing): a conversation's or line's "step from–to", a route note's step, the
// length of a wait on a route. Data comes from /api/timeline.
"use strict";

const T = {
  data: null,
  pps: 6,               // pixels per step
  area: "",             // only lanes in this area ("" = all)
  anyTime: true,        // show conversations without a step window
  selected: null,       // key of the selected thing
  hoverStep: null,
  drag: null,
  rows: [],
  loaded: false,
};
const TL = { label: 190, ruler: 34, row: 24, routeRow: 26, head: 22, pad: 40 };
const SVGNS = "http://www.w3.org/2000/svg";

function timelineShown() {
  if (!T.loaded) loadTimeline();
  tStatus("");
}

async function loadTimeline(data) {
  try {
    T.data = data || await api("/api/timeline");
    T.loaded = true;
    tFillAreas();
    tRender();
  } catch (e) {
    tStatus("Couldn't load the timeline: " + e.message, true);
  }
}

function tStatus(text, bad) {
  const s = $("t-status");
  s.textContent = text || "";
  s.classList.toggle("dirty", !!bad);
  const u = $("t-undo");
  u.disabled = !(T.data && T.data.undo);
  u.title = T.data && T.data.undo ? "Undo: " + T.data.undo + " (Ctrl+Z)" : "Nothing to undo";
}

function tEnd() {
  const d = T.data;
  let end = d.budget;
  for (const a of d.areas) if (a.overrun_at) end = Math.max(end, a.overrun_at);
  for (const e of d.events || []) end = Math.max(end, (e.end_step || e.step || 0) + Math.ceil(end * 0.05));
  return end + 10;
}
const xOf = (step) => TL.label + step * T.pps;
const stepOf = (x) => Math.round((x - TL.label) / T.pps);

function tFillAreas() {
  const sel = $("t-area");
  const keep = sel.value;
  sel.innerHTML = "";
  sel.append(h("option", { value: "" }, "All areas"));
  for (const a of T.data.areas) sel.append(h("option", { value: a.id }, a.name));
  sel.value = keep;
}

// ---- layout: one row per route and conversation, grouped by area ----------------------
function tLayout() {
  const d = T.data;
  const rows = [];
  let y = TL.ruler;
  const add = (r, hgt) => { r.y = y; r.h = hgt; rows.push(r); y += hgt; };
  let lastArea = null;
  const evs = (d.events || []).filter((e) => !T.area || !e.area || e.area === T.area);
  if (evs.length) {
    add({ type: "section", name: "World events", icon: "⚡" }, TL.head + 6);
    for (const e of evs) add({ type: "event", event: e }, TL.row);
  }
  for (const lane of d.lanes) {
    const area = lane.areas[0] || "";
    if (T.area && !lane.areas.includes(T.area)) continue;
    const convos = lane.convos.filter((c) => T.anyTime || c.window || c.lines.length);
    if (!lane.routes.length && !convos.length) continue;
    if (area !== lastArea) {
      const a = d.areas.find((x) => x.id === area);
      add({ type: "area", name: a ? a.name : (area || "No route (anywhere)"), area: a }, TL.head);
      lastArea = area;
    }
    add({ type: "lane", lane }, TL.head - 4);
    for (const r of lane.routes) add({ type: "route", lane, route: r }, TL.routeRow);
    for (const c of convos) add({ type: "convo", lane, convo: c }, TL.row);
  }
  const quests = T.data.quests.filter((q) => !T.area || q.beats.some((b) => tLaneOf(b.owner)?.areas.includes(T.area)));
  if (quests.length) {
    add({ type: "section", name: "Quests" }, TL.head + 6);
    for (const q of quests) {
      add({ type: "quest", quest: q }, TL.head);
      for (const b of q.beats) add({ type: "beat", quest: q, beat: b }, TL.row);
    }
  }
  T.rows = rows;
  return y + TL.pad;
}
const tLaneOf = (npc) => T.data.lanes.find((l) => l.npc === npc);
const tConvo = (id) => { for (const l of T.data.lanes) for (const c of l.convos) if (c.id === id) return c; return null; };

// ---- drawing ------------------------------------------------------------------------
function el(tag, attrs, text) {
  const e = document.createElementNS(SVGNS, tag);
  for (const [k, v] of Object.entries(attrs || {})) if (v !== undefined && v !== null) e.setAttribute(k, v);
  if (text !== undefined) e.textContent = text;
  return e;
}

function tRender() {
  if (!T.data) return;
  const end = tEnd();
  T.hit = [];
  const height = tLayout();
  const width = xOf(end) + TL.pad;
  const svg = $("t-svg");
  svg.innerHTML = "";
  svg.setAttribute("width", width);
  svg.setAttribute("height", height);
  const body = el("g", { class: "t-body" });
  const fixed = el("g", { class: "t-labels" });
  const ruler = el("g", { class: "t-ruler" });
  svg.append(body, fixed, ruler);
  const budget = T.data.budget;

  // After the catastrophe: shaded.
  body.append(el("rect", { x: xOf(budget), y: TL.ruler, width: (end - budget) * T.pps, height: height, class: "t-after" }));
  // Grid lines.
  const tick = tTick();
  for (let s = 0; s <= end; s += tick) body.append(el("line", { x1: xOf(s), x2: xOf(s), y1: TL.ruler, y2: height, class: s % (tick * 5) === 0 ? "t-grid major" : "t-grid" }));

  for (const r of T.rows) {
    if (r.type === "area") {
      body.append(el("rect", { x: 0, y: r.y, width, height: r.h, class: "t-area-band" }));
      fixed.append(el("text", { x: 8, y: r.y + 15, class: "t-area-name" }, "📍 " + r.name));
      if (r.area && r.area.demons_at) {
        body.append(el("line", { x1: xOf(r.area.demons_at), x2: xOf(r.area.demons_at), y1: r.y, y2: r.y + r.h, class: "t-demons" }));
        body.append(el("text", { x: xOf(r.area.demons_at) + 4, y: r.y + 15, class: "t-demons-text" }, `demons arrive (${r.area.demons_at}), overrun ${r.area.overrun_at}`));
      }
    } else if (r.type === "lane") {
      fixed.append(el("text", { x: 14, y: r.y + 14, class: "t-lane-name" }, tFit(r.lane.name, TL.label - 20)));
    } else if (r.type === "route") {
      tDrawRoute(body, fixed, r);
    } else if (r.type === "convo") {
      tDrawConvo(body, fixed, r);
    } else if (r.type === "section") {
      body.append(el("rect", { x: 0, y: r.y, width, height: r.h, class: "t-area-band" }));
      fixed.append(el("text", { x: 8, y: r.y + 18, class: "t-area-name" }, (r.icon || "📜") + " " + r.name));
    } else if (r.type === "quest") {
      fixed.append(el("text", { x: 14, y: r.y + 15, class: "t-lane-name" }, tFit(r.quest.name, TL.label - 20)));
      if (r.quest.step_estimate) body.append(el("text", { x: xOf(0) + 4, y: r.y + 15, class: "t-dim" }, r.quest.name + " — takes " + r.quest.step_estimate + " steps (wiki estimate)"));
    } else if (r.type === "beat") {
      tDrawBeat(body, fixed, r);
    } else if (r.type === "event") {
      tDrawEvent(body, fixed, r);
    }
  }
  // Quest arrows between beats that have a window.
  tDrawQuestLinks(body);
  // Handles and notes on top of everything, so a neighbour never covers them.
  body.append(...body.querySelectorAll(".t-handle, .t-note"));

  // Ruler on top (kept in view while scrolling down).
  ruler.append(el("rect", { x: 0, y: 0, width, height: TL.ruler, class: "t-ruler-bg" }));
  for (let s = 0; s <= end; s += tick) {
    ruler.append(el("line", { x1: xOf(s), x2: xOf(s), y1: TL.ruler - (s % (tick * 5) === 0 ? 10 : 5), y2: TL.ruler, class: "t-tick" }));
    if (s % (tick * 5) === 0 || T.pps * tick >= 40) ruler.append(el("text", { x: xOf(s) + 2, y: TL.ruler - 12, class: "t-tick-text" }, s));
  }
  ruler.append(el("line", { x1: xOf(budget), x2: xOf(budget), y1: 0, y2: TL.ruler, class: "t-catastrophe" }));
  ruler.append(el("text", { x: xOf(budget) + 4, y: 12, class: "t-catastrophe-text" }, `⚠ catastrophe (step ${budget})`));
  body.append(el("line", { x1: xOf(budget), x2: xOf(budget), y1: TL.ruler, y2: height, class: "t-catastrophe" }));
  for (const e of T.data.events || []) {
    if (e.step == null) continue;
    body.append(el("line", { x1: xOf(e.step), x2: xOf(e.step), y1: TL.ruler, y2: height, class: "t-event-line" }));
    ruler.append(el("line", { x1: xOf(e.step), x2: xOf(e.step), y1: 14, y2: TL.ruler, class: "t-event-line" }));
    ruler.append(el("text", { x: xOf(e.step) + 4, y: 24, class: "t-event-text" }, `⚡ ${e.name} (${e.step})`));
  }
  const cursor = el("line", { x1: 0, x2: 0, y1: 0, y2: height, class: "t-cursor", id: "t-cursor", visibility: "hidden" });
  svg.append(cursor);
  tStick();
  tSide();
  tStatus($("t-status").textContent);
}

function tTick() {
  const want = 60 / T.pps;  // a line about every 60px
  for (const t of [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000]) if (t >= want) return t;
  return 2000;
}

function tKey(o) { return JSON.stringify(o); }

function tDrawRoute(body, fixed, r) {
  const route = r.route;
  const hw = route.here || {};
  const win = (hw.from || (hw.until ?? -1) >= 0) ? ` steps ${hw.from}–${hw.until >= 0 ? hw.until : "end"}` : "";
  fixed.append(el("text", { x: 24, y: r.y + 16, class: "t-sub" }, tFit(`route (${route.loop})${win}${hw.requires ? " · if " + hw.requires : ""}`, TL.label - 30)));
  if (hw.requires) body.append(el("text", { x: xOf(hw.from || 0) + 2, y: r.y + 2 + 8, class: "t-dim" }, "only if " + hw.requires));
  const y = r.y + 4, hh = r.h - 8;
  for (const seg of route.segments) {
    const x = xOf(seg.start), w = (seg.end - seg.start) * T.pps;
    if (seg.kind === "walk") {
      body.append(el("line", { x1: x, x2: x + w, y1: y + hh / 2, y2: y + hh / 2, class: "t-walk" }));
      continue;
    }
    const where = seg.place || `(${seg.cell[0]}, ${seg.cell[1]})`;
    const key = tKey({ wait: route.file, start: seg.start });
    const g = el("g", { class: "t-wait" + (T.selected === key ? " sel" : ""), "data-key": key });
    g.append(el("rect", { x, y, width: Math.max(w, 2), height: hh, rx: 4 }));
    if (w > 30) g.append(el("text", { x: x + 4, y: y + hh / 2 + 4, class: "t-bar-text" }, tFit(where, w - 8)));
    g.append(el("title", {}, `${r.lane.name} waits at ${where}, steps ${seg.start}–${seg.end - 1}` + (seg.open_end ? " (until the end of the day)" : "\nDrag the right edge to wait longer or shorter; the rest of the route moves along.")));
    body.append(g);
    T.hit.push({ key, kind: "wait", x, y, w, h: hh, seg, route, lane: r.lane });
    if (!seg.open_end) {
      const handle = el("rect", { x: x + w - 4, y, width: 8, height: hh, class: "t-handle", "data-drag": tKey({ kind: "wait", file: route.file, index: seg.last_index, mtime: route.mtime, start: seg.start, end: seg.end }) });
      body.append(handle);
    }
  }
  for (const n of route.notes) {
    const x = xOf(n.step);
    const g = el("g", { class: "t-note", "data-drag": tKey({ kind: "note", file: route.file, index: n.index, mtime: route.mtime, step: n.step }) });
    g.append(el("path", { d: `M${x},${y - 3} l0,${hh + 6} M${x},${y - 3} l9,4 l-9,4 z` }));
    g.append(el("title", {}, `Note at step ${n.step}: "${n.text}"\nDrag to move it along the route.`));
    body.append(g);
    if (T.pps >= 3) body.append(el("text", { x: x + 11, y: y + 3, class: "t-note-text" }, tFit(n.text, 160)));
  }
}

function tFit(text, w) {
  const n = Math.floor(w / 6.4);
  if (n <= 1) return "";
  return text.length > n ? text.slice(0, n - 1) + "…" : text;
}

function tWindowBar(body, r, w, opts) {
  // w: [from, to] or null (any time). opts: {label, key, edit, cls, sub, ev}
  // ev: {event, how}: the window comes from a world event, so it moves with the event.
  const budget = T.data.budget;
  const any = !w;
  const from = any ? 0 : w[0], to = any ? budget - 1 : (opts.ev && opts.ev.how === "after" ? Math.max(w[1], tEnd()) : w[1]);
  if (opts.ev) {
    const ev = (T.data.events || []).find((e) => e.id === opts.ev.event);
    const evName = ev ? ev.name : opts.ev.event;
    const x = xOf(from), wid = (to - from + 1) * T.pps;
    const y = r.y + (opts.sub ? r.h - 8 : 3), hh = opts.sub ? 5 : r.h - (opts.hasSub ? 12 : 6);
    const g = el("g", { class: `t-bar ${opts.cls || ""} from-event${T.selected === opts.key ? " sel" : ""}`, "data-key": opts.key });
    g.append(el("rect", { x, y, width: Math.max(wid, 3), height: hh, rx: opts.sub ? 2 : 5 }));
    if (!opts.sub && wid > 24) g.append(el("text", { x: x + 6, y: y + hh / 2 + 4, class: "t-bar-text" }, tFit(`${opts.ev.how} ⚡ ${evName} · ` + opts.label, wid - 10)));
    g.append(el("title", {}, `${opts.tip || opts.label}\nOnly ${opts.ev.how} ${evName}. Drag the event to move it.`));
    body.append(g);
    T.hit.push({ key: opts.key, kind: "bar", x, y, w: wid, h: hh, ...opts.info });
    return;
  }
  const x = xOf(from), wid = (to - from + 1) * T.pps;
  const y = r.y + (opts.sub ? r.h - 8 : 3), hh = opts.sub ? 5 : r.h - (opts.hasSub ? 12 : 6);
  const g = el("g", { class: `t-bar ${opts.cls || ""}${any ? " any" : ""}${T.selected === opts.key ? " sel" : ""}`, "data-key": opts.key });
  g.append(el("rect", { x, y, width: Math.max(wid, 3), height: hh, rx: opts.sub ? 2 : 5, "data-drag": any ? null : tKey({ ...opts.edit, mode: "move", from, to }) }));
  if (!opts.sub && wid > 24) g.append(el("text", { x: x + 6, y: y + hh / 2 + 4, class: "t-bar-text" }, tFit((any ? "any time · " : `${from}–${to} · `) + opts.label, wid - 10)));
  g.append(el("title", {}, (opts.tip || opts.label) + "\n" + (any ? "Any time of day. Drag an end to give it a step window." : `Steps ${from}–${to}. Drag to move it, or drag an end to change it.`)));
  body.append(g);
  // Ends: resize (or, on an any-time bar, give it a window).
  for (const side of ["left", "right"]) {
    const hx = side === "left" ? x - 3 : x + wid - 5;
    body.append(el("rect", { x: hx, y, width: 8, height: hh, class: "t-handle", "data-drag": tKey({ ...opts.edit, mode: side, from, to, any }) }));
  }
  T.hit.push({ key: opts.key, kind: "bar", x, y, w: wid, h: hh, ...opts.info });
}

function tDrawConvo(body, fixed, r) {
  const c = r.convo;
  fixed.append(el("text", { x: 24, y: r.y + 16, class: "t-sub" + (c.placeholder ? " placeholder" : "") }, tFit("💬 " + c.title, TL.label - 30)));
  const edit = { kind: "window", path: c.path, line: "", mtime: c.mtime };
  const label = c.title + (c.conditions.length ? " — " + c.conditions.join("; ") : "");
  tWindowBar(body, r, c.window, { label, key: tKey({ convo: c.id }), edit, cls: c.placeholder ? "convo placeholder" : "convo",
    hasSub: c.lines.length > 0, ev: c.window ? c.from_event : null, info: { convo: c }, tip: `${c.title}${c.placeholder ? " (placeholder)" : ""}\n${c.conditions.join("\n")}` });
  for (const l of c.lines) {
    tWindowBar(body, r, l.window, { sub: true, label: "line " + l.line, key: tKey({ convo: c.id, line: l.line }),
      edit: { ...edit, line: l.line }, cls: "line", ev: l.window ? l.from_event : null, info: { convo: c, line: l.line }, tip: `${c.title}, line "${l.line}"` });
  }
}

function tDrawBeat(body, fixed, r) {
  const b = r.beat;
  const owner = tLaneOf(b.owner);
  const icon = b.what.startsWith("starts") ? "▶" : b.what.startsWith("ends") ? "■" : b.what.startsWith("needs") ? "…" : "◆";
  fixed.append(el("text", { x: 24, y: r.y + 16, class: "t-sub" }, tFit(`${icon} ${b.what}`, TL.label - 30)));
  const c = tConvo(b.convo);
  if (!c) return;
  const ownWindow = c.lines.find((l) => l.line === b.line && l.window);
  const edit = { kind: "window", path: c.path, line: ownWindow ? b.line : "", mtime: c.mtime };
  tWindowBar(body, r, b.window, { label: `${owner ? owner.name : "?"}: ${c.title}` + (b.line ? ` (line "${b.line}")` : ""),
    key: tKey({ convo: c.id, beat: b.what + b.line }), edit, cls: "beat " + b.what.split(" ")[0], info: { convo: c, beat: b }, tip: `${b.what} in ${c.title}, line "${b.line}"` });
  r.barX = b.window ? xOf(b.window[0]) : xOf(0);
}

function tDrawEvent(body, fixed, r) {
  const e = r.event;
  fixed.append(el("text", { x: 24, y: r.y + 16, class: "t-sub" + (e.pitch_only ? " placeholder" : "") }, tFit("⚡ " + e.name, TL.label - 30)));
  const key = tKey({ event: e.id });
  if (e.step == null) {
    body.append(el("text", { x: xOf(0) + 4, y: r.y + 16, class: "t-warn-text" }, `${e.name}: no step yet (set **Step:** in its pitch, or step: on its page)`));
    return;
  }
  const g = el("g", { class: `t-event${T.selected === key ? " sel" : ""}`, "data-key": key });
  const x = xOf(e.step), y = r.y + r.h / 2;
  if (e.end_step && e.end_step > e.step) g.append(el("rect", { x, y: r.y + 6, width: (e.end_step - e.step) * T.pps, height: r.h - 12, rx: 3, class: "t-event-span" }));
  g.append(el("path", { d: `M ${x} ${y - 8} L ${x + 8} ${y} L ${x} ${y + 8} L ${x - 8} ${y} Z`, class: "t-event-mark",
    "data-drag": tKey({ kind: "event", id: e.id, step: e.step, files: e.files.map((f) => ({ path: f.path, mtime: f.mtime })) }) }));
  g.append(el("text", { x: x + 12, y: y + 4, class: "t-bar-text" }, `${e.name}, step ${e.step}` + (e.summary ? " — " + e.summary : "") + (e.pitch_only ? " (pitch, no wiki page yet)" : "")));
  g.append(el("title", {}, `${e.name}: step ${e.step}${e.end_step ? "–" + e.end_step : ""}\n${e.summary || ""}\nDrag the ◆ to move it. Conversations tied to it with before/after event move with it.`));
  body.append(g);
  T.hit.push({ key, kind: "event", x: x - 8, y: r.y, w: 16, h: r.h, event: e });
}

function tDrawQuestLinks(body) {
  // A faint arrow from each beat to the next in its quest, where both have windows.
  let prev = null;
  for (const r of T.rows) {
    if (r.type === "quest") { prev = null; continue; }
    if (r.type !== "beat") continue;
    if (prev && prev.beat.window && r.beat.window && r.beat.window[1] < prev.beat.window[0]) {
      body.append(el("text", { x: xOf(r.beat.window[1]) + 6, y: r.y + 16, class: "t-warn-text" }, "⚠ ends before the beat above can start"));
    }
    prev = r;
  }
}

// Labels and the ruler stay put while the view scrolls.
function tStick() {
  const sc = $("t-scroll");
  const fixed = document.querySelector("#t-svg .t-labels");
  const ruler = document.querySelector("#t-svg .t-ruler");
  if (!fixed) return;
  fixed.setAttribute("transform", `translate(${sc.scrollLeft},0)`);
  ruler.setAttribute("transform", `translate(0,${sc.scrollTop})`);
  const bg = fixed.querySelector(".t-label-bg") || fixed.insertBefore(el("rect", { class: "t-label-bg", x: 0, y: 0, width: TL.label - 4 }), fixed.firstChild);
  bg.setAttribute("height", $("t-svg").getAttribute("height"));
}

// ---- side panel: where everyone is at the hovered step, and the selected thing ----------
function tAt(step) {
  const out = [];
  for (const lane of T.data.lanes) {
    if (T.area && !lane.areas.includes(T.area)) continue;
    for (const r of lane.routes) {
      const seg = r.segments.find((s) => s.start <= step && step < s.end);
      if (!seg) continue;
      const area = (T.data.areas.find((a) => a.id === r.area) || {}).name || r.area;
      const where = seg.place || `(${seg.cell[0]}, ${seg.cell[1]})`;
      out.push(h("div", { class: "t-at" }, h("b", {}, lane.name), ` ${seg.kind === "wait" ? "waits at " + where : "walking, " + where}`, h("span", { class: "t-dim" }, " · " + area)));
    }
    for (const c of lane.convos) {
      if (c.window && c.window[0] <= step && step <= c.window[1]) out.push(h("div", { class: "t-at convo" }, "💬 ", h("b", {}, c.title), " can happen now"));
    }
  }
  for (const e of T.data.events || []) if (e.step != null && step >= e.step) out.push(h("div", { class: "t-at event" }, `⚡ ${e.name} has happened` + (e.end_step && step < e.end_step ? " (still going)" : "")));
  for (const a of T.data.areas) if (a.demons_at && step >= a.demons_at) out.push(h("div", { class: "t-at bad" }, `👹 demons in ${a.name}` + (step >= a.overrun_at ? " (overrun)" : "")));
  return out;
}

function tSide() {
  const side = $("t-side");
  side.innerHTML = "";
  const step = T.hoverStep;
  side.append(h("h3", {}, step === null ? "Point at the timeline" : `At step ${step}` + (step >= T.data.budget ? " (after the catastrophe)" : "")));
  if (step !== null) side.append(...tAt(step));
  const sel = T.selected ? JSON.parse(T.selected) : null;
  if (sel && sel.convo) {
    const c = tConvo(sel.convo);
    if (c) side.append(tConvoCard(c, sel.line));
  }
  if (sel && sel.event) {
    const e = (T.data.events || []).find((x) => x.id === sel.event);
    if (e) side.append(tEventCard(e));
  }
  if (T.data.warnings.length) {
    side.append(h("h4", {}, "Check"));
    for (const w of T.data.warnings) side.append(h("div", { class: "w" }, w));
  }
  side.append(h("p", { class: "hint" }, "Drag a bar to move its step window, or its ends to resize it. Drag an end of an “any time” bar to give it a window. Drag the right edge of a wait on a route to change how long they wait, a ⚑ note along the route, and a ⚡ world event's ◆. Ctrl+scroll zooms."));
}

function tConvoCard(c, lineId) {
  const w = lineId ? (c.lines.find((l) => l.line === lineId) || {}).window : c.window;
  const card = h("div", { class: "item-card" });
  card.append(h("h3", {}, c.title + (lineId ? ` — line "${lineId}"` : "")));
  if (c.placeholder) card.append(h("div", { class: "hint" }, "Placeholder written by Claude (in the game's data/dialogue/placeholders)."));
  card.append(h("div", { class: "meta" }, c.path.replace(/^.*?(Wiki[\\/]|Game[\\/])/, "$1")));
  const from = h("input", { type: "number", min: 0, value: w ? w[0] : "", placeholder: "from", class: "num" });
  const to = h("input", { type: "number", min: 0, value: w ? w[1] : "", placeholder: "to", class: "num" });
  card.append(h("div", { class: "t-win" }, "Steps ", from, " – ", to, " ",
    h("button", { class: "small primary", onclick: () => tEdit({ kind: "window", path: c.path, line: lineId || "", mtime: c.mtime, window: [Number(from.value), Number(to.value)] }) }, "Set"),
    w ? h("button", { class: "small", onclick: () => tEdit({ kind: "window", path: c.path, line: lineId || "", mtime: c.mtime, window: null }) }, "Any time") : null));
  for (const s of c.conditions) card.append(h("div", { class: "t-cond" }, s));
  for (const b of c.quests) card.append(h("div", { class: "t-cond quest" }, `📜 ${b.quest}: ${b.what}` + (b.line ? ` (line "${b.line}")` : "")));
  if (!c.placeholder) {
    const name = c.path.split(/[\\/]/).pop();
    card.append(h("p", {}, h("button", { class: "small", onclick: () => { showTab("dialogue"); openFile(name); } }, "Open in the Dialogue tab")));
  }
  return card;
}

function tEventCard(e) {
  const card = h("div", { class: "item-card" });
  card.append(h("h3", {}, "⚡ " + e.name));
  if (e.summary) card.append(h("div", {}, e.summary));
  if (e.pitch_only) card.append(h("div", { class: "hint" }, "Only a pitch so far: ask Claude to ingest it for a wiki page."));
  for (const f of e.files) card.append(h("div", { class: "meta" }, f.path.replace(/^.*?(Wiki[\\/]|Game[\\/])/, "$1")));
  const step = h("input", { type: "number", min: 0, value: e.step ?? "", class: "num" });
  if (e.step != null) card.append(h("div", { class: "t-win" }, "Step ", step, " ",
    h("button", { class: "small primary", onclick: () => tEdit({ kind: "event", id: e.id, step: Number(step.value), files: e.files }) }, "Set")));
  const tied = [];
  for (const l of T.data.lanes) for (const c of l.convos) {
    if (c.from_event && c.from_event.event === e.id) tied.push(`💬 ${c.title}: only ${c.from_event.how} it`);
    for (const ln of c.lines) if (ln.from_event && ln.from_event.event === e.id) tied.push(`💬 ${c.title}, line "${ln.line}": only ${ln.from_event.how} it`);
  }
  card.append(h("h4", {}, "Tied to it"));
  card.append(...(tied.length ? tied.map((t) => h("div", { class: "t-cond" }, t))
    : [h("div", { class: "hint" }, `Nothing yet. In the Dialogue tab, give a conversation the requirement “before event [[${e.id}]]” (or “after event”) and it follows this event.`)]));
  return card;
}

// ---- editing ---------------------------------------------------------------------------
async function tEdit(body) {
  tStatus("Saving…");
  try {
    const r = await api("/api/timeline/edit", body);
    T.data = r.timeline;
    tRender();
    tStatus(r.message);
  } catch (e) {
    if (e.data && e.data.timeline) { T.data = e.data.timeline; tRender(); }
    tStatus(e.message, true);
  }
}

async function tUndo() {
  try {
    const r = await api("/api/timeline/undo", {});
    T.data = r.timeline;
    tRender();
    tStatus(r.message);
  } catch (e) {
    if (e.data && e.data.timeline) { T.data = e.data.timeline; tRender(); }
    tStatus(e.message, true);
  }
}

function tSvgX(ev) {
  const rect = $("t-svg").getBoundingClientRect();
  return ev.clientX - rect.left;
}

function tPointerDown(ev) {
  const target = ev.target.closest("[data-drag]");
  const keyed = ev.target.closest("[data-key]");
  if (keyed) { T.selected = keyed.dataset.key; tSide(); for (const e of document.querySelectorAll("#t-svg .sel")) e.classList.remove("sel"); keyed.classList.add("sel"); }
  if (!target || ev.button !== 0) return;
  const d = JSON.parse(target.dataset.drag);
  T.drag = { d, x0: tSvgX(ev), ghost: null, delta: 0 };
  $("t-svg").setPointerCapture(ev.pointerId);
  ev.preventDefault();
}

function tPointerMove(ev) {
  const x = tSvgX(ev);
  const step = Math.max(0, stepOf(x));
  if (x > $("t-scroll").scrollLeft + TL.label) {
    T.hoverStep = Math.min(step, tEnd());
    const c = $("t-cursor");
    if (c) { c.setAttribute("x1", xOf(T.hoverStep)); c.setAttribute("x2", xOf(T.hoverStep)); c.setAttribute("visibility", "visible"); }
    if (!T.drag) tSideThrottled();
  }
  if (!T.drag) return;
  const dr = T.drag;
  dr.delta = Math.round((x - dr.x0) / T.pps);
  const p = tDragResult(dr);
  if (!dr.ghost) { dr.ghost = el("g", { class: "t-ghost" }); $("t-svg").append(dr.ghost); }
  dr.ghost.innerHTML = "";
  if (p.window) {
    dr.ghost.append(el("rect", { x: xOf(p.window[0]), y: 0, width: (p.window[1] - p.window[0] + 1) * T.pps, height: $("t-svg").getAttribute("height") }));
    dr.ghost.append(el("text", { x: xOf(p.window[0]) + 4, y: TL.ruler + $("t-scroll").scrollTop + 14 }, `steps ${p.window[0]}–${p.window[1]}`));
  } else if (p.text) {
    dr.ghost.append(el("line", { x1: xOf(p.at), x2: xOf(p.at), y1: 0, y2: $("t-svg").getAttribute("height") }));
    dr.ghost.append(el("text", { x: xOf(p.at) + 4, y: TL.ruler + $("t-scroll").scrollTop + 14 }, p.text));
  }
}

function tDragResult(dr) {
  const d = dr.d, n = dr.delta, budget = T.data.budget;
  if (d.kind === "window") {
    let a = d.from, b = d.to;
    if (d.mode === "move") { a += n; b += n; if (a < 0) { b -= a; a = 0; } }
    else if (d.mode === "left") a = Math.min(Math.max(0, a + n), b);
    else b = Math.max(a, b + n);
    if (d.any && n === 0) return {};
    return { window: [a, b], body: { kind: "window", path: d.path, line: d.line, mtime: d.mtime, window: [a, b] } };
  }
  if (d.kind === "wait") {
    const delta = Math.max(n, -(d.end - d.start - 1));
    return { at: d.end + delta, text: `wait ${delta >= 0 ? "+" : ""}${delta} (until step ${d.end + delta - 1})`, body: { kind: "wait", file: d.file, index: d.index, delta, mtime: d.mtime }, delta };
  }
  if (d.kind === "event") {
    const s = Math.max(0, d.step + n);
    return { at: s, text: `event at step ${s}`, body: { kind: "event", id: d.id, step: s, files: d.files }, delta: n };
  }
  if (d.kind === "note") {
    const s = Math.max(0, d.step + n);
    return { at: s, text: `note at step ${s}`, body: { kind: "note", file: d.file, index: d.index, step: s, mtime: d.mtime }, delta: n };
  }
  return {};
}

function tPointerUp(ev) {
  const dr = T.drag;
  T.drag = null;
  if (!dr) return;
  if (dr.ghost) dr.ghost.remove();
  const p = tDragResult(dr);
  if (!p.body || dr.delta === 0) return;
  tEdit(p.body);
}

let tSideTimer = null;
function tSideThrottled() {
  if (tSideTimer) return;
  tSideTimer = setTimeout(() => { tSideTimer = null; tSide(); }, 60);
}

function tZoom(factor, anchorClientX) {
  const sc = $("t-scroll");
  const rect = sc.getBoundingClientRect();
  const ax = (anchorClientX ?? rect.left + rect.width / 2) - rect.left;
  const stepAt = (sc.scrollLeft + ax - TL.label) / T.pps;
  T.pps = Math.min(40, Math.max(0.05, T.pps * factor));
  tRender();
  sc.scrollLeft = Math.max(0, TL.label + stepAt * T.pps - ax);
  tStick();
}

function tFitDay() {
  if (!T.data) return;
  const sc = $("t-scroll");
  T.pps = Math.max(0.05, (sc.clientWidth - TL.label - TL.pad) / tEnd());
  tRender();
}

// ---- wiring ------------------------------------------------------------------------
(function () {
  const svg = $("t-svg");
  svg.addEventListener("pointerdown", tPointerDown);
  svg.addEventListener("pointermove", tPointerMove);
  svg.addEventListener("pointerup", tPointerUp);
  svg.addEventListener("pointerleave", () => { if (!T.drag) { T.hoverStep = null; const c = $("t-cursor"); if (c) c.setAttribute("visibility", "hidden"); tSide(); } });
  $("t-scroll").addEventListener("scroll", tStick);
  $("t-scroll").addEventListener("wheel", (ev) => {
    if (!ev.ctrlKey) return;
    ev.preventDefault();
    tZoom(ev.deltaY < 0 ? 1.25 : 0.8, ev.clientX);
  }, { passive: false });
  $("t-zoom-in").addEventListener("click", () => tZoom(1.5));
  $("t-zoom-out").addEventListener("click", () => tZoom(1 / 1.5));
  $("t-fit").addEventListener("click", tFitDay);
  $("t-reload").addEventListener("click", async () => { await loadTimeline(); tStatus("Reloaded from the files."); });
  $("t-undo").addEventListener("click", tUndo);
  $("t-area").addEventListener("change", () => { T.area = $("t-area").value; tRender(); });
  $("t-anytime").addEventListener("change", () => { T.anyTime = $("t-anytime").checked; tRender(); });
  document.addEventListener("keydown", (ev) => {
    if (activeTab() === "timeline" && (ev.ctrlKey || ev.metaKey) && ev.key.toLowerCase() === "z" && !ev.target.closest("input")) {
      ev.preventDefault();
      tUndo();
    }
  });
})();
