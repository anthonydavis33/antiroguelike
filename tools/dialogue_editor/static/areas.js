// Areas tab: inside one area scene (a town, the cave, a forest tile). Paint its terrain,
// place / move / remove props (trees, rocks, furniture), and set its doorways; saves
// straight into the .tscn (area_format.py). The ground's edge tiles are drawn here the
// way GroundAutotiler draws them in Godot (it rebuilds them from the paint on load).
// Uses h(), $, api(), eField() and activeTab() from the other scripts.
"use strict";

const A = {
  list: null, props: [], area: null, scene: "",
  terrain: new Map(),       // "x,y" (32px paint cells) -> terrain id
  placed: [],               // own props {node?, scene, x, y}
  exits: [],                // own doorways
  blocked: [], sight: [],   // terrain ids you can't walk on / see past
  buildings: new Map(),     // "x,y" (64px cells) -> 0 floor, 1 door
  houseBrush: 0,            // 0 floor, 1 door, -1 erase
  tool: "terrain",          // terrain | house | prop | select | erase | door
  brushT: 0, brushSize: 2, propPick: "",
  selected: null,           // {kind: prop|exit|other|baseprop, ref}
  zoom: 0.75, hover: null, drag: null, history: [], dirty: false,
  show: { props: true, people: true, doors: true, grid: true },
  imgs: {}, lookup: null, groundCache: null,
};
const AK = (x, y) => x + "," + y;

function aImg(path) {
  if (!A.imgs[path]) {
    const im = new Image();
    im.onload = () => { A.groundCache = null; aDraw(); };
    im.src = "/game/" + path.replace("res://", "");
    A.imgs[path] = im;
  }
  return A.imgs[path];
}

async function areasShown(scene) {
  if (!A.list) {
    A.list = await api("/api/areas");
    A.props = A.list.props;
    const sel = $("a-area");
    sel.innerHTML = "";
    sel.append(h("option", { value: "" }, "Open an area…"),
      ...A.list.areas.map((a) => h("option", { value: a.scene }, `${a.name} (${a.file.replace("scenes/areas/", "")})${a.base ? " · from " + a.base.split("/").pop() : ""}`)));
  }
  if (scene && scene !== A.scene) {
    if (A.dirty && !confirm("Throw away your unsaved changes to this area?")) return;
    await aOpen(scene);
  } else aDraw();
}

async function aOpen(scene, data) {
  try {
    const d = data || await api("/api/area?scene=" + encodeURIComponent(scene));
    A.area = d; A.scene = d.scene;
    $("a-area").value = d.scene;
    A.terrain = new Map(d.terrain.map((c) => [AK(c.x, c.y), c.t]));
    A.placed = d.props.filter((p) => !p.base).map((p) => ({ ...p }));
    A.exits = d.exits.filter((e) => !e.base).map((e) => JSON.parse(JSON.stringify(e)));
    A.blocked = [...d.blocked]; A.sight = [...d.sight];
    A.buildings = new Map(d.buildings.map((c) => [AK(c.x, c.y), c.t]));
    if (A.tool === "house" && !d.has_buildings) A.tool = "terrain";
    A.lookup = {};
    for (const t of d.ground) (A.lookup[t.key] = A.lookup[t.key] || []).push(t);
    A.groundCache = null; A.history = []; A.dirty = false; A.selected = null;
    if (!d.terrains.some((t) => t.id === A.brushT)) A.brushT = 0;
    if (!A.propPick && A.props.length) A.propPick = A.props.find((p) => p.name === "Pine tree")?.scene || A.props[0].scene;
    aPalette();
    aDraw();
    aStatus(data && data.message ? data.message : "");
  } catch (e) { aStatus("Couldn't open the area: " + e.message, true); }
}

function aStatus(text, bad) {
  const s = $("a-status");
  s.textContent = (A.dirty ? "• unsaved changes  " : "") + (text || "");
  s.classList.toggle("dirty", !!bad || A.dirty);
}

// ---- terrain and its edge tiles (GroundAutotiler, ported) ----------------------------------
const aTerrainAt = (x, y) => { const t = A.terrain.get(AK(x, y)); return t === undefined ? -1 : t; };

function aMostCommon(vals) {
  let best = -1, n = 0;
  for (const v of vals) { const c = vals.filter((x) => x === v).length; if (c > n) { best = v; n = c; } }
  return best;
}
function aPick(corners, x, y) {
  const painted = corners.filter((t) => t >= 0);
  if (!painted.length) return null;
  const fill = aMostCommon(painted);
  corners = corners.map((t) => (t >= 0 ? t : fill));
  const fb = A.area.fallback;
  for (let i = 0; i < 4; i++) {
    const opts = A.lookup[corners.join(",")];
    if (opts) return opts[Math.abs((x * 73856093) ^ (y * 19349663)) % opts.length];
    let rare = fb, rn = 99;
    for (const v of corners) { if (v === fb) continue; const c = corners.filter((x2) => x2 === v).length; if (c < rn) { rare = v; rn = c; } }
    corners = corners.map((t) => (t === rare ? fb : t));
  }
  return null;
}

function aBounds() {
  // In paint cells (32px), with a margin of two movement cells to paint into.
  let x0 = 0, y0 = 0, x1 = 35, y1 = 23, any = false;
  for (const k of A.terrain.keys()) {
    const [x, y] = k.split(",").map(Number);
    if (!any) { x0 = x1 = x; y0 = y1 = y; any = true; }
    x0 = Math.min(x0, x); y0 = Math.min(y0, y); x1 = Math.max(x1, x); y1 = Math.max(y1, y);
  }
  x0 = Math.floor(x0 / 2) * 2 - 4; y0 = Math.floor(y0 / 2) * 2 - 4;
  x1 = Math.floor(x1 / 2) * 2 + 5; y1 = Math.floor(y1 / 2) * 2 + 5;
  return { x0, y0, x1, y1 };
}

function aGround(b) {
  // Ground drawn once per terrain change, at 1:1, then scaled on the main canvas.
  const key = b.x0 + "," + b.y0 + "," + b.x1 + "," + b.y1;
  if (A.groundCache && A.groundCache.key === key) return A.groundCache.cv;
  const cv = document.createElement("canvas");
  cv.width = (b.x1 - b.x0 + 1) * 32; cv.height = (b.y1 - b.y0 + 1) * 32;
  const ctx = cv.getContext("2d");
  ctx.imageSmoothingEnabled = false;
  const todo = new Set();
  for (const k of A.terrain.keys()) {
    const [x, y] = k.split(",").map(Number);
    todo.add(AK(x, y)); todo.add(AK(x + 1, y)); todo.add(AK(x, y + 1)); todo.add(AK(x + 1, y + 1));
  }
  const cols = Object.fromEntries(A.area.terrains.map((t) => [t.id, t.color]));
  for (const k of todo) {
    const [x, y] = k.split(",").map(Number);
    const tile = aPick([aTerrainAt(x - 1, y - 1), aTerrainAt(x, y - 1), aTerrainAt(x - 1, y), aTerrainAt(x, y)], x, y);
    const px = (x - b.x0) * 32 - 16, py = (y - b.y0) * 32 - 16;
    const im = tile && aImg(tile.tex);
    if (tile && im.complete && im.naturalWidth) ctx.drawImage(im, tile.x * 32, tile.y * 32, 32, 32, px, py, 32, 32);
    else { ctx.fillStyle = cols[aTerrainAt(x, y)] || "#333"; ctx.fillRect(px + 16, py + 16, 32, 32); }
  }
  A.groundCache = { key, cv };
  return cv;
}

// ---- drawing -----------------------------------------------------------------------------
function aDraw() {
  if (!A.area) { aSide(); return; }
  const cv = $("a-canvas"), ctx = cv.getContext("2d"), b = aBounds(), z = A.zoom;
  cv.width = Math.round((b.x1 - b.x0 + 1) * 32 * z); cv.height = Math.round((b.y1 - b.y0 + 1) * 32 * z);
  ctx.imageSmoothingEnabled = false;
  ctx.fillStyle = "#15151a"; ctx.fillRect(0, 0, cv.width, cv.height);
  ctx.drawImage(aGround(b), 0, 0, cv.width, cv.height);
  const X = (px) => (px - b.x0 * 32) * z, Y = (py) => (py - b.y0 * 32) * z;
  if (A.show.grid) {
    ctx.strokeStyle = "rgba(0,0,0,.18)";
    for (let x = Math.ceil(b.x0 / 2) * 2; x <= b.x1 + 1; x += 2) { ctx.beginPath(); ctx.moveTo(X(x * 32), 0); ctx.lineTo(X(x * 32), cv.height); ctx.stroke(); }
    for (let y = Math.ceil(b.y0 / 2) * 2; y <= b.y1 + 1; y += 2) { ctx.beginPath(); ctx.moveTo(0, Y(y * 32)); ctx.lineTo(cv.width, Y(y * 32)); ctx.stroke(); }
  }
  // Houses: Godot builds walls, doors and a roof on these (BuildingBuilder); here, footprints.
  if (A.buildings.size) {
    const has = (x, y) => A.buildings.has(AK(x, y));
    for (const [k, t] of A.buildings) {
      const [x, y] = k.split(",").map(Number);
      ctx.fillStyle = "rgba(150,80,60,.82)";
      ctx.fillRect(X(x * 64), Y(y * 64), 64 * z, 64 * z);
      ctx.strokeStyle = "#3a1d14"; ctx.lineWidth = Math.max(2, 5 * z);
      const edge = (x0, y0, x1, y1) => { ctx.beginPath(); ctx.moveTo(X(x0), Y(y0)); ctx.lineTo(X(x1), Y(y1)); ctx.stroke(); };
      if (!has(x, y - 1)) edge(x * 64, y * 64, x * 64 + 64, y * 64);
      if (!has(x, y + 1)) edge(x * 64, y * 64 + 64, x * 64 + 64, y * 64 + 64);
      if (!has(x - 1, y)) edge(x * 64, y * 64, x * 64, y * 64 + 64);
      if (!has(x + 1, y)) edge(x * 64 + 64, y * 64, x * 64 + 64, y * 64 + 64);
      ctx.lineWidth = 1;
      if (t === 1) {
        // The door goes in an outside wall: south first, then west, east, north (as in Godot).
        const side = [["S", 0, 1], ["W", -1, 0], ["E", 1, 0], ["N", 0, -1]].find(([, dx, dy]) => !has(x + dx, y + dy));
        if (side) {
          const [, dx, dy] = side, cx = x * 64 + 32 + dx * 30, cy = y * 64 + 32 + dy * 30;
          ctx.fillStyle = "#f0d080";
          ctx.fillRect(X(cx - (dy ? 14 : 4)), Y(cy - (dx ? 14 : 4)), (dy ? 28 : 8) * z, (dx ? 28 : 8) * z);
        }
      }
    }
  }
  // Props and people, back to front.
  const things = [];
  if (A.show.props) {
    for (const p of A.area.props.filter((p) => p.base)) things.push({ kind: "baseprop", p, y: p.y });
    for (const p of A.placed) things.push({ kind: "prop", p, y: p.y });
  }
  if (A.show.people) for (const o of A.area.others) things.push({ kind: "other", p: o, y: o.y });
  things.sort((a, c) => a.y - c.y);
  for (const t of things) {
    const sel = A.selected && A.selected.ref === t.p;
    if (t.kind === "other") {
      ctx.fillStyle = { seth: "#6aa0ff", person: "#f0b429", thing: "#c08aff", other: "#aaa" }[t.p.kind];
      ctx.beginPath(); ctx.arc(X(t.p.x), Y(t.p.y - 16), 10 * z + 3, 0, 7); ctx.fill();
      ctx.font = `${Math.max(10, 12 * z)}px sans-serif`; ctx.textAlign = "center";
      ctx.fillStyle = "#000c"; const w = ctx.measureText(t.p.label).width + 6;
      ctx.fillRect(X(t.p.x) - w / 2, Y(t.p.y) - 2, w, 15); ctx.fillStyle = "#fff"; ctx.fillText(t.p.label, X(t.p.x), Y(t.p.y) + 9);
      if (sel) { ctx.strokeStyle = "#fff"; ctx.lineWidth = 2; ctx.stroke(); ctx.lineWidth = 1; }
      continue;
    }
    const info = A.props.find((c) => c.scene === t.p.scene);
    const im = info && aImg(info.texture);
    ctx.globalAlpha = t.kind === "baseprop" ? 0.85 : 1;
    if (im && im.complete && im.naturalWidth) {
      const w = im.naturalWidth, hh = im.naturalHeight;
      const left = t.p.x + info.offset[0] - (info.centered ? w / 2 : 0), top = t.p.y + info.offset[1] - (info.centered ? hh / 2 : 0);
      ctx.drawImage(im, X(left), Y(top), w * z, hh * z);
    } else { ctx.fillStyle = "#6a6"; ctx.fillRect(X(t.p.x - 12), Y(t.p.y - 24), 24 * z, 24 * z); }
    ctx.globalAlpha = 1;
    if (sel) { ctx.strokeStyle = "#6aa0ff"; ctx.lineWidth = 3; ctx.strokeRect(X(t.p.x - 32) + 1, Y(t.p.y - 48) + 1, 64 * z - 2, 64 * z - 2); ctx.lineWidth = 1; }
  }
  // Doorways.
  if (A.show.doors) {
    for (const e of [...A.area.exits.filter((x) => x.base), ...A.exits]) {
      const [cx, cy, cw, ch] = e.cells;
      const sel = A.selected && A.selected.ref === e;
      ctx.fillStyle = sel ? "rgba(240,180,41,.45)" : "rgba(240,180,41,.25)";
      ctx.fillRect(X(cx * 64), Y(cy * 64), cw * 64 * z, ch * 64 * z);
      ctx.strokeStyle = "#f0b429"; ctx.lineWidth = sel ? 3 : 1.5;
      ctx.strokeRect(X(cx * 64) + 1, Y(cy * 64) + 1, cw * 64 * z - 2, ch * 64 * z - 2); ctx.lineWidth = 1;
      ctx.fillStyle = "#f0b429"; ctx.beginPath();
      ctx.arc(X(e.arrive[0] * 64 + 32), Y(e.arrive[1] * 64 + 32), 4 + 3 * z, 0, 7); ctx.fill();
      const arrow = { "0,1": "▼", "0,-1": "▲", "1,0": "▶", "-1,0": "◀" }[e.direction.join(",")] || "•";
      ctx.font = `bold ${Math.max(11, 14 * z)}px sans-serif`; ctx.textAlign = "center"; ctx.fillStyle = "#000";
      ctx.fillText(`${arrow} ${e.id}${e.base ? "" : ""}`, X((cx + cw / 2) * 64) + 1, Y(cy * 64 + 20) + 1);
      ctx.fillStyle = "#fff"; ctx.fillText(`${arrow} ${e.id}`, X((cx + cw / 2) * 64), Y(cy * 64 + 20));
    }
  }
  // Brush / hover.
  if (A.hover) {
    ctx.strokeStyle = "rgba(255,255,255,.85)";
    if (A.tool === "terrain") {
      const [px, py] = aBrushOrigin(A.hover);
      ctx.strokeRect(X(px * 32) + 0.5, Y(py * 32) + 0.5, A.brushSize * 32 * z, A.brushSize * 32 * z);
    } else {
      const [cx, cy] = A.hover.cell;
      ctx.strokeRect(X(cx * 64) + 0.5, Y(cy * 64) + 0.5, 64 * z, 64 * z);
    }
  }
  if (A.drag && A.drag.kind === "door") {
    const r = aRect(A.drag.from, A.hover ? A.hover.cell : A.drag.from);
    ctx.strokeStyle = "#f0b429"; ctx.setLineDash([5, 4]); ctx.strokeRect(X(r[0] * 64), Y(r[1] * 64), r[2] * 64 * z, r[3] * 64 * z); ctx.setLineDash([]);
  }
  aSide();
}

function aAt(ev) {
  const cv = $("a-canvas"), r = cv.getBoundingClientRect(), b = aBounds();
  const px = (ev.clientX - r.left) * (cv.width / r.width) / A.zoom + b.x0 * 32;
  const py = (ev.clientY - r.top) * (cv.height / r.height) / A.zoom + b.y0 * 32;
  return { px, py, paint: [Math.floor(px / 32), Math.floor(py / 32)], cell: [Math.floor(px / 64), Math.floor(py / 64)] };
}
function aBrushOrigin(at) {
  // A 2x2 brush snaps to a movement cell, so paths line up with the grid you walk on.
  if (A.brushSize === 1) return at.paint;
  const s = A.brushSize;
  return [Math.floor(at.paint[0] / 2) * 2 - (s > 2 ? s / 2 - 1 : 0), Math.floor(at.paint[1] / 2) * 2 - (s > 2 ? s / 2 - 1 : 0)];
}
const aRect = (a, c) => [Math.min(a[0], c[0]), Math.min(a[1], c[1]), Math.abs(a[0] - c[0]) + 1, Math.abs(a[1] - c[1]) + 1];
const aCellOf = (p) => [Math.floor(p.x / 64), Math.floor((p.y - 1) / 64)];

// ---- editing -------------------------------------------------------------------------------
function aSnapshot() {
  A.history.push({ terrain: new Map(A.terrain), placed: JSON.parse(JSON.stringify(A.placed)), exits: JSON.parse(JSON.stringify(A.exits)), blocked: [...A.blocked], sight: [...A.sight], buildings: new Map(A.buildings) });
  if (A.history.length > 100) A.history.shift();
}
function aChanged(groundToo) { A.dirty = true; if (groundToo) A.groundCache = null; aStatus(""); }

function aPaint(at) {
  const [ox, oy] = aBrushOrigin(at);
  let changed = false;
  for (let dx = 0; dx < A.brushSize; dx++) for (let dy = 0; dy < A.brushSize; dy++) {
    const k = AK(ox + dx, oy + dy);
    if (A.terrain.get(k) !== A.brushT) { A.terrain.set(k, A.brushT); changed = true; }
  }
  return changed;
}

function aPropAtCell(cell, own) {
  const list = own ? A.placed : [...A.placed, ...A.area.props.filter((p) => p.base)];
  return list.filter((p) => { const c = aCellOf(p); return c[0] === cell[0] && c[1] === cell[1]; }).pop();
}
function aExitAt(cell) {
  return [...A.exits, ...A.area.exits.filter((e) => e.base)].find((e) =>
    cell[0] >= e.cells[0] && cell[0] < e.cells[0] + e.cells[2] && cell[1] >= e.cells[1] && cell[1] < e.cells[1] + e.cells[3]);
}
function aOtherAt(at) {
  return A.area.others.find((o) => Math.abs(o.x - at.px) < 24 && Math.abs(o.y - 16 - at.py) < 28);
}

function aDown(ev) {
  if (!A.area || ev.button !== 0) return;
  const at = aAt(ev);
  if (A.tool === "terrain") {
    aSnapshot(); A.drag = { kind: "paint" };
    if (aPaint(at)) aChanged(true); else A.history.pop();
  } else if (A.tool === "house") {
    aSnapshot(); A.drag = { kind: "house" };
    if (aHouse(at.cell)) aChanged(); else A.history.pop();
  } else if (A.tool === "prop") {
    const pick = A.props.find((p) => p.scene === A.propPick);
    if (!pick) return;
    if (aPropAtCell(at.cell, true)) { A.selected = { kind: "prop", ref: aPropAtCell(at.cell, true) }; aDraw(); return; }
    aSnapshot();
    const p = { scene: pick.scene, x: at.cell[0] * 64 + 32, y: at.cell[1] * 64 + 48 };
    A.placed.push(p); A.selected = { kind: "prop", ref: p };
    A.drag = { kind: "stamp" };
    aChanged();
  } else if (A.tool === "erase") {
    aSnapshot(); A.drag = { kind: "erase" };
    if (!aErase(at.cell)) A.history.pop();
  } else if (A.tool === "door") {
    A.drag = { kind: "door", from: at.cell };
  } else {
    const other = A.show.people && aOtherAt(at);
    const own = A.show.props && aPropAtCell(at.cell, true);
    const ex = A.show.doors && aExitAt(at.cell);
    const base = A.show.props && aPropAtCell(at.cell, false);
    if (other) A.selected = { kind: "other", ref: other };
    else if (own) { A.selected = { kind: "prop", ref: own }; aSnapshot(); A.drag = { kind: "move", ref: own, moved: false }; }
    else if (ex) A.selected = { kind: "exit", ref: ex };
    else if (base) A.selected = { kind: "baseprop", ref: base };
    else A.selected = null;
  }
  aDraw();
}

function aHouse(cell) {
  const k = AK(cell[0], cell[1]);
  if (A.houseBrush < 0) { if (!A.buildings.has(k)) return false; A.buildings.delete(k); return true; }
  if (A.buildings.get(k) === A.houseBrush) return false;
  A.buildings.set(k, A.houseBrush);
  return true;
}

function aErase(cell) {
  const p = aPropAtCell(cell, true);
  if (!p) return false;
  A.placed = A.placed.filter((x) => x !== p);
  if (A.selected && A.selected.ref === p) A.selected = null;
  aChanged();
  return true;
}

function aMove(ev) {
  if (!A.area) return;
  const at = aAt(ev);
  const changedCell = !A.hover || A.hover.paint[0] !== at.paint[0] || A.hover.paint[1] !== at.paint[1];
  A.hover = at;
  if (!changedCell) return;
  if (A.drag) {
    if (A.drag.kind === "paint" && aPaint(at)) aChanged(true);
    if (A.drag.kind === "erase") aErase(at.cell);
    if (A.drag.kind === "house" && aHouse(at.cell)) aChanged();
    if (A.drag.kind === "stamp" && !aPropAtCell(at.cell, true)) {
      const p = { scene: A.propPick, x: at.cell[0] * 64 + 32, y: at.cell[1] * 64 + 48 };
      A.placed.push(p); A.selected = { kind: "prop", ref: p }; aChanged();
    }
    if (A.drag.kind === "move") {
      const nx = at.cell[0] * 64 + 32, ny = at.cell[1] * 64 + (A.drag.ref.y - Math.floor((A.drag.ref.y - 1) / 64) * 64);
      if (nx !== A.drag.ref.x || ny !== A.drag.ref.y) { A.drag.ref.x = nx; A.drag.ref.y = ny; A.drag.moved = true; aChanged(); }
    }
  }
  aDraw();
}

function aUp() {
  if (!A.drag) return;
  if (A.drag.kind === "move" && !A.drag.moved) A.history.pop();
  if (A.drag.kind === "door" && A.hover) {
    const r = aRect(A.drag.from, A.hover.cell);
    aSnapshot();
    const n = A.exits.length + A.area.exits.length;
    const e = { id: n ? "door_" + (n + 1) : "world_map", cells: r, direction: [0, 1], arrive: [r[0], r[1]],
      target_scene: "res://scenes/areas/world_map.tscn", target_arrival: "", description: "" };
    A.exits.push(e); A.selected = { kind: "exit", ref: e };
    A.tool = "select"; aPalette(); aChanged();
  }
  A.drag = null;
  aDraw();
}

function aUndo() {
  const last = A.history.pop();
  if (!last) { aStatus("Nothing to undo."); return; }
  A.terrain = last.terrain; A.placed = last.placed; A.exits = last.exits; A.blocked = last.blocked; A.sight = last.sight; A.buildings = last.buildings;
  A.selected = null; A.groundCache = null; A.dirty = true;
  aDraw(); aStatus("Undone.");
}

function aDeleteSelected() {
  if (!A.selected) return;
  aSnapshot();
  if (A.selected.kind === "prop") A.placed = A.placed.filter((p) => p !== A.selected.ref);
  else if (A.selected.kind === "exit" && !A.selected.ref.base) A.exits = A.exits.filter((e) => e !== A.selected.ref);
  else { A.history.pop(); return; }
  A.selected = null; aChanged(); aDraw();
}

// ---- palette -------------------------------------------------------------------------------
function aPalette() {
  const pal = $("a-palette");
  pal.innerHTML = "";
  if (!A.area) return;
  const tool = (id, label, tip) => h("button", { class: "small" + (A.tool === id ? " primary" : ""), title: tip,
    onclick: () => { A.tool = id; aPalette(); aDraw(); } }, label);
  pal.append(tool("select", "👆 Select", "Click to see what's there; drag your props to move them; Delete removes"),
    tool("terrain", "🖌 Terrain", "Paint the ground"),
    A.area.has_buildings ? tool("house", "🏠 Houses", "Paint a house's floor; Godot builds its walls and roof") : null, tool("prop", "🌲 Props", "Click (or drag) to place the prop picked below"),
    tool("erase", "⌫ Erase props", "Click or drag over props to remove them"),
    tool("door", "🚪 Doorway", "Drag over the cells to make a new doorway"));
  const row = h("div", { class: "a-row" });
  if (A.tool === "terrain") {
    for (const t of A.area.terrains) {
      row.append(h("button", { class: "a-terrain" + (A.brushT === t.id ? " on" : ""), onclick: () => { A.brushT = t.id; aPalette(); } },
        h("span", { class: "a-chip", style: `background:${t.color}` }), t.name + (A.blocked.includes(t.id) ? " 🚫" : "")));
    }
    const size = h("select", { onchange: (e) => { A.brushSize = Number(e.target.value); aDraw(); } },
      [[1, "Small (½ cell)"], [2, "1 cell"], [4, "2×2 cells"], [8, "4×4 cells"]].map(([v, l]) => h("option", { value: v }, l)));
    size.value = A.brushSize;
    row.append(h("label", { class: "meta" }, " Brush ", size));
  } else if (A.tool === "prop") {
    for (const p of A.props) {
      row.append(h("button", { class: "a-prop" + (A.propPick === p.scene ? " on" : ""), title: `${p.name}${p.solid ? " · solid" : ""}${p.blocks_sight ? " · blocks sight" : ""}`,
        onclick: () => { A.propPick = p.scene; aPalette(); } }, h("img", { src: "/game/" + p.texture.replace("res://", "") }), h("span", {}, p.name)));
    }
  } else if (A.tool === "house") {
    for (const [v, label] of [[0, "Floor (inside)"], [1, "Floor with a door"], [-1, "Erase"]]) {
      row.append(h("button", { class: "a-terrain" + (A.houseBrush === v ? " on" : ""), onclick: () => { A.houseBrush = v; aPalette(); } }, label));
    }
    row.append(h("span", { class: "hint" }, " Each patch of floor is one house: Godot puts stone walls round it, the door in the outside wall (south first) and a roof on top."));
  } else if (A.tool === "door") {
    row.append(h("span", { class: "hint" }, "Drag over the cells Seth steps on to leave. Then set where it goes on the right."));
  }
  pal.append(row);
}

// ---- side panel ------------------------------------------------------------------------------
function aSide() {
  const side = $("a-side");
  side.innerHTML = "";
  if (!A.area) {
    side.append(h("h3", {}, "Areas"), h("p", { class: "hint" }, "Open an area above (or from a place in the World tab) to paint its ground, place trees, rocks and furniture, and set its doorways. Saving writes the area's .tscn."));
    return;
  }
  const a = A.area;
  side.append(h("h3", {}, a.name), h("div", { class: "meta" }, a.scene.replace("res://", "")));
  if (a.place) side.append(h("div", {}, `📍 On the world map: ${a.place.name} (${a.place.cell.join(", ")})`));
  if (a.location) side.append(h("div", { class: "meta" }, `Wiki location: ${a.location}`));
  if (a.base) side.append(h("p", { class: "l-event" }, `Made from ${a.base.replace("res://scenes/areas/", "")}: its props and doorways (lighter) belong to the base, so change them there. What you add here is this area's own; painting the ground here changes it only here.`));
  const s = A.selected;
  if (s) side.append(aSelCard(s));
  else side.append(h("p", { class: "hint" }, "👆 Select something to see it. People are placed by their routes (Route Editor in Godot) and Seth by the scene; they show here so you can build around them."));
  // Which terrains block, in this area (GroundAutotiler's blocked / sight-blocking terrains).
  const toggle = (list, id, on) => { aSnapshot(); const s2 = new Set(A[list]); if (on) s2.add(id); else s2.delete(id); A[list] = [...s2].sort(); aChanged(); aPalette(); aDraw(); };
  side.append(h("h4", {}, "Ground in this area"), h("table", { class: "a-blocks" },
    h("tr", {}, h("th", {}, ""), h("th", {}, "can't walk on"), h("th", {}, "can't see past")),
    a.terrains.map((t) => h("tr", {}, h("td", {}, h("span", { class: "a-chip", style: `background:${t.color}` }), " ", t.name),
      h("td", {}, h("input", { type: "checkbox", checked: A.blocked.includes(t.id), onchange: (e) => toggle("blocked", t.id, e.target.checked) })),
      h("td", {}, h("input", { type: "checkbox", checked: A.sight.includes(t.id), onchange: (e) => toggle("sight", t.id, e.target.checked) }))))));
  const own = A.placed.length, base = a.props.filter((p) => p.base).length;
  side.append(h("h4", {}, "In this area"),
    h("div", { class: "meta" }, `${A.terrain.size} ground cells${A.buildings.size ? ` · ${A.buildings.size} house cells` : ""} · ${own} props${base ? ` (+${base} from the base)` : ""} · ${A.exits.length + a.exits.filter((e) => e.base).length} doorways · ${a.others.length} people & things`));
  const show = (k, label) => h("label", { class: "a-show" }, h("input", { type: "checkbox", checked: A.show[k], onchange: (e) => { A.show[k] = e.target.checked; aDraw(); } }), label);
  side.append(h("div", {}, show("props", "props"), show("people", "people"), show("doors", "doorways"), show("grid", "grid")));
}

function aSelCard(s) {
  const card = h("div", { class: "item-card" });
  if (s.kind === "other") {
    card.append(h("h4", {}, s.ref.label), h("div", { class: "meta" }, `${s.ref.kind} · node ${s.ref.node} · cell ${Math.floor(s.ref.x / 64)}, ${Math.floor((s.ref.y - 1) / 64)}`),
      h("p", { class: "hint" }, s.ref.kind === "person" ? "Where they walk is their route: change it in Godot's Route Editor, or when they're here in the Locations tab." : "Move or change it in Godot."));
    return card;
  }
  if (s.kind === "prop" || s.kind === "baseprop") {
    const info = A.props.find((p) => p.scene === s.ref.scene) || { name: s.ref.scene };
    const c = aCellOf(s.ref);
    card.append(h("h4", {}, info.name), h("div", { class: "meta" }, `cell ${c[0]}, ${c[1]}${info.solid ? " · solid" : ""}${info.blocks_sight ? " · blocks sight" : ""}${s.ref.node ? " · " + s.ref.node : " · new"}`));
    if (s.kind === "baseprop") card.append(h("p", { class: "hint" }, "From the base area: change it there."));
    else card.append(h("p", {}, h("button", { class: "small danger", onclick: aDeleteSelected }, "Remove (Delete)")));
    return card;
  }
  const e = s.ref;
  if (e.base) {
    card.append(h("h4", {}, `🚪 ${e.id}`), h("p", { class: "hint" }, "A doorway of the base area: change it there."));
    return card;
  }
  const set = (fn) => { aSnapshot(); fn(); aChanged(); aDraw(); };
  const num = (v, fn) => h("input", { type: "number", value: v, style: "width:58px", onchange: (ev) => set(() => fn(Number(ev.target.value))) });
  const id = h("input", { value: e.id, onchange: (ev) => set(() => { e.id = ev.target.value.trim(); }) });
  const dir = h("select", { onchange: (ev) => set(() => { e.direction = ev.target.value.split(",").map(Number); }) },
    [["0,1", "▼ down"], ["0,-1", "▲ up"], ["-1,0", "◀ left"], ["1,0", "▶ right"]].map(([v, l]) => h("option", { value: v }, l)));
  dir.value = e.direction.join(",");
  const areas = A.area.areas;
  const target = h("select", { onchange: (ev) => set(() => { e.target_scene = ev.target.value; e.target_arrival = ""; }) },
    h("option", { value: "res://scenes/areas/world_map.tscn" }, "The world map"), areas.map((x) => h("option", { value: x.scene }, x.name)));
  target.value = e.target_scene;
  const tArea = areas.find((x) => x.scene === e.target_scene);
  const arrival = tArea
    ? h("select", { onchange: (ev) => set(() => { e.target_arrival = ev.target.value; }) }, h("option", { value: "" }, "—"), tArea.doors.map((d) => h("option", { value: d }, d)))
    : h("input", { value: e.target_arrival, placeholder: "(blank = this area's tile)", onchange: (ev) => set(() => { e.target_arrival = ev.target.value.trim(); }) });
  arrival.value = e.target_arrival;
  const desc = h("input", { value: e.description, onchange: (ev) => set(() => { e.description = ev.target.value; }) });
  card.append(h("h4", {}, "🚪 Doorway"),
    eField("Id", id, "Places and other doorways arrive through it by this id (world_map = from the world map)."),
    eField("Cells (x, y, width, height)", h("span", {}, num(e.cells[0], (v) => { e.cells[0] = v; }), num(e.cells[1], (v) => { e.cells[1] = v; }), num(e.cells[2], (v) => { e.cells[2] = Math.max(1, v); }), num(e.cells[3], (v) => { e.cells[3] = Math.max(1, v); }))),
    eField("Leave by walking", dir),
    eField("Arrive at cell", h("span", {}, num(e.arrive[0], (v) => { e.arrive[0] = v; }), num(e.arrive[1], (v) => { e.arrive[1] = v; })), "Where Seth stands when he comes in through it."),
    eField("Goes to", target), eField("Arriving at", arrival), eField("Looking at it says", desc),
    h("p", {}, h("button", { class: "small danger", onclick: aDeleteSelected }, "Remove doorway")));
  return card;
}

// ---- saving -------------------------------------------------------------------------------
async function aSave(force) {
  if (!A.area) return;
  const body = {
    scene: A.scene, mtime: A.area.mtime, force: !!force,
    terrain: [...A.terrain].map(([k, t]) => { const [x, y] = k.split(",").map(Number); return { x, y, t }; }),
    props: A.placed.map((p) => ({ node: p.node, scene: p.scene, x: p.x, y: p.y })),
    exits: A.exits, blocked: A.blocked, sight: A.sight,
    buildings: A.area.has_buildings ? [...A.buildings].map(([k, t]) => { const [x, y] = k.split(",").map(Number); return { x, y, t }; }) : null,
  };
  try {
    const r = await api("/api/area/save", body);
    await aOpen(A.scene, r);
    if (typeof W !== "undefined") W.loaded = false;
  } catch (e) {
    if (e.data && e.data.conflict) {
      if (confirm(e.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk (press Reload to see it).")) aSave(true);
    } else aStatus(e.message, true);
  }
}

$("a-area").addEventListener("change", (e) => { if (e.target.value) areasShown(e.target.value); });
$("a-canvas").addEventListener("pointerdown", aDown);
$("a-canvas").addEventListener("pointermove", aMove);
window.addEventListener("pointerup", aUp);
$("a-canvas").addEventListener("pointerleave", () => { A.hover = null; aDraw(); });
$("a-save").addEventListener("click", () => aSave(false));
$("a-undo").addEventListener("click", aUndo);
$("a-reload").addEventListener("click", () => { if (A.scene && (!A.dirty || confirm("Throw away your unsaved changes to this area?"))) aOpen(A.scene); });
$("a-zoom-in").addEventListener("click", () => { A.zoom = Math.min(2, A.zoom * 1.25); aDraw(); });
$("a-zoom-out").addEventListener("click", () => { A.zoom = Math.max(0.25, A.zoom / 1.25); aDraw(); });
document.addEventListener("keydown", (e) => {
  if (activeTab() !== "areas" || /INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName)) return;
  if ((e.ctrlKey || e.metaKey) && e.key === "s") { e.preventDefault(); aSave(false); }
  else if ((e.ctrlKey || e.metaKey) && e.key === "z") { e.preventDefault(); aUndo(); }
  else if (e.key === "Delete" || e.key === "Backspace") { e.preventDefault(); aDeleteSelected(); }
});
window.addEventListener("beforeunload", (e) => { if (A.dirty) { e.preventDefault(); e.returnValue = ""; } });
