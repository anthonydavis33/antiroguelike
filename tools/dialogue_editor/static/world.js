// World tab: the world map, painted here and saved straight into Godot's
// scenes/areas/world_map.tscn (its tiles and its places). world_format.py does the
// reading and writing. Uses h(), $, api() and slug() from app.js.
"use strict";

const W = {
  data: null,
  cells: new Map(),   // "x,y" -> [ax, ay]
  places: [],         // {id, name, cell:[x,y], scene, arrival}
  newAreas: [],       // {id, base, location}: made when saving
  tool: "paint",      // paint | erase | place
  brush: { row: 2, col: -1 },  // col -1 = a random look of that row
  zoom: 1,
  hover: null,
  selected: null,     // [x, y]
  history: [],
  dirty: false,
  img: null,
  loaded: false,
  painting: false,
};
const WKEY = (x, y) => x + "," + y;

async function worldShown() {
  if (!W.loaded) await wLoad();
  else wDraw();
}

async function wLoad(data) {
  try {
    const d = data || await api("/api/world");
    W.data = d;
    W.cells = new Map(d.cells.map((c) => [WKEY(c.x, c.y), [c.ax, c.ay]]));
    W.places = d.places.map((p) => ({ ...p, cell: [...p.cell] }));
    W.newAreas = [];
    W.history = [];
    W.dirty = false;
    W.loaded = true;
    if (!W.img) {
      W.img = new Image();
      W.img.onload = () => wDraw();
      W.img.src = d.tileset;
    }
    wPalette();
    wDraw();
    wStatus(data && data.message ? data.message : "");
  } catch (e) { wStatus("Couldn't read the world map: " + e.message, true); }
}

function wStatus(text, bad) {
  const s = $("w-status");
  s.textContent = (W.dirty ? "• unsaved changes  " : "") + (text || "");
  s.classList.toggle("dirty", !!bad || W.dirty);
}

// ---- the map ------------------------------------------------------------------------------
function wBounds() {
  // Used cells plus one empty cell all round (paint there to grow the map), and the Maw.
  let x0 = 0, y0 = 0, x1 = 0, y1 = 0, any = false;
  const grow = (x, y) => { if (!any) { x0 = x1 = x; y0 = y1 = y; any = true; } x0 = Math.min(x0, x); x1 = Math.max(x1, x); y0 = Math.min(y0, y); y1 = Math.max(y1, y); };
  for (const k of W.cells.keys()) { const [x, y] = k.split(",").map(Number); grow(x, y); }
  if (W.data.maw) grow(W.data.maw[0], W.data.maw[1]);
  return { x0: x0 - 1, y0: y0 - 1, x1: x1 + 1, y1: y1 + 1 };
}
const wSize = () => Math.round(64 * W.zoom);

function wDraw() {
  if (!W.data) return;
  const cv = $("w-canvas"), ctx = cv.getContext("2d");
  const b = wBounds(), s = wSize();
  cv.width = (b.x1 - b.x0 + 1) * s;
  cv.height = (b.y1 - b.y0 + 1) * s;
  ctx.imageSmoothingEnabled = false;
  ctx.fillStyle = "#15151a";
  ctx.fillRect(0, 0, cv.width, cv.height);
  const px = (x) => (x - b.x0) * s, py = (y) => (y - b.y0) * s;
  for (let y = b.y0; y <= b.y1; y++) for (let x = b.x0; x <= b.x1; x++) {
    const t = W.cells.get(WKEY(x, y));
    if (t && W.img && W.img.complete) ctx.drawImage(W.img, t[0] * 64, t[1] * 64, 64, 64, px(x), py(y), s, s);
    ctx.strokeStyle = t ? "rgba(0,0,0,.25)" : "rgba(255,255,255,.07)";
    ctx.strokeRect(px(x) + 0.5, py(y) + 0.5, s - 1, s - 1);
  }
  ctx.font = `${Math.max(10, Math.round(12 * W.zoom))}px sans-serif`;
  ctx.textAlign = "center";
  const label = (x, y, text, col) => {
    const w = ctx.measureText(text).width + 8;
    ctx.fillStyle = "rgba(0,0,0,.7)";
    ctx.fillRect(px(x) + s / 2 - w / 2, py(y) + s - 18 * W.zoom, w, 16 * W.zoom);
    ctx.fillStyle = col;
    ctx.fillText(text, px(x) + s / 2, py(y) + s - 6 * W.zoom);
  };
  // Location pitches that name a tile but aren't a place yet.
  for (const p of W.data.pitches) {
    if (W.places.some((pl) => pl.cell[0] === p.cell[0] && pl.cell[1] === p.cell[1])) continue;
    ctx.setLineDash([6, 4]);
    ctx.strokeStyle = "#f0b429";
    ctx.lineWidth = 2;
    ctx.strokeRect(px(p.cell[0]) + 3, py(p.cell[1]) + 3, s - 6, s - 6);
    ctx.setLineDash([]);
    ctx.lineWidth = 1;
    label(p.cell[0], p.cell[1], "📝 " + p.name, "#f0b429");
  }
  for (const p of W.places) {
    ctx.strokeStyle = "#ffffff";
    ctx.lineWidth = 2;
    ctx.strokeRect(px(p.cell[0]) + 2, py(p.cell[1]) + 2, s - 4, s - 4);
    ctx.lineWidth = 1;
    label(p.cell[0], p.cell[1], "📍 " + p.name, "#fff");
  }
  if (W.data.maw) {
    const [mx, my] = W.data.maw;
    ctx.fillStyle = "rgba(200,30,30,.55)";
    ctx.fillRect(px(mx), py(my), s, s);
    label(mx, my, "👹 the Maw", "#ff8080");
  }
  if (W.selected) {
    ctx.strokeStyle = "#6aa0ff";
    ctx.lineWidth = 3;
    ctx.strokeRect(px(W.selected[0]) + 1.5, py(W.selected[1]) + 1.5, s - 3, s - 3);
    ctx.lineWidth = 1;
  }
  if (W.hover) {
    ctx.strokeStyle = "rgba(255,255,255,.8)";
    ctx.strokeRect(px(W.hover[0]) + 0.5, py(W.hover[1]) + 0.5, s - 1, s - 1);
  }
  wSide();
}

function wCellAt(ev) {
  const cv = $("w-canvas"), r = cv.getBoundingClientRect(), b = wBounds(), s = wSize();
  const x = Math.floor((ev.clientX - r.left) * (cv.width / r.width) / s) + b.x0;
  const y = Math.floor((ev.clientY - r.top) * (cv.height / r.height) / s) + b.y0;
  return [x, y];
}

function wSnapshot() {
  W.history.push({ cells: new Map(W.cells), places: JSON.parse(JSON.stringify(W.places)), newAreas: JSON.parse(JSON.stringify(W.newAreas)) });
  if (W.history.length > 100) W.history.shift();
}
function wChanged() { W.dirty = true; wStatus(""); }

function wApply([x, y]) {
  const k = WKEY(x, y);
  if (W.tool === "erase") {
    if (!W.cells.has(k)) return false;
    if (W.places.some((p) => p.cell[0] === x && p.cell[1] === y)) { wStatus(`A place is on ${x}, ${y}: remove the place first.`, true); return false; }
    W.cells.delete(k);
    return true;
  }
  const col = W.brush.col >= 0 ? W.brush.col : Math.floor(Math.random() * 4);
  const old = W.cells.get(k);
  if (old && old[1] === W.brush.row && (W.brush.col < 0 || old[0] === col)) return false;
  W.cells.set(k, [col, W.brush.row]);
  return true;
}

function wDown(ev) {
  if (ev.button !== 0) return;
  const c = wCellAt(ev);
  if (W.tool === "place") { W.selected = c; wDraw(); return; }
  wSnapshot();
  W.painting = true;
  if (wApply(c)) wChanged();
  wDraw();
}
function wMove(ev) {
  const c = wCellAt(ev);
  if (!W.hover || W.hover[0] !== c[0] || W.hover[1] !== c[1]) {
    W.hover = c;
    if (W.painting && wApply(c)) wChanged();
    wDraw();
  }
}
function wUp() { W.painting = false; }

function wUndo() {
  const last = W.history.pop();
  if (!last) { wStatus("Nothing to undo."); return; }
  W.cells = last.cells; W.places = last.places; W.newAreas = last.newAreas;
  W.dirty = true;
  wDraw();
  wStatus("Undone.");
}

// ---- palette ----------------------------------------------------------------------------
function wPalette() {
  const pal = $("w-palette");
  pal.innerHTML = "";
  const tool = (id, label, tip) => h("button", { class: "small" + (W.tool === id ? " primary" : ""), title: tip,
    onclick: () => { W.tool = id; wPalette(); wDraw(); } }, label);
  pal.append(tool("paint", "🖌 Paint", "Paint tiles (click and drag)"), tool("erase", "⌫ Erase", "Remove tiles from the map"),
    tool("place", "📍 Places", "Click a tile to make it a place with its own area, or change one"));
  for (let row = 0; row < 4; row++) {
    const g = h("span", { class: "w-row", title: W.data.rows[row] });
    g.append(h("span", { class: "w-rowname" }, W.data.rows[row]));
    for (let col = -1; col < 4; col++) {
      const on = W.tool === "paint" && W.brush.row === row && W.brush.col === col;
      const sw = col < 0
        ? h("button", { class: "w-swatch any" + (on ? " on" : ""), title: `${W.data.rows[row]}, a random look each tile`, onclick: () => { W.brush = { row, col }; W.tool = "paint"; wPalette(); } }, "🎲")
        : h("button", { class: "w-swatch" + (on ? " on" : ""), title: `${W.data.rows[row]} ${col + 1}`,
          style: `background-image:url(${W.data.tileset});background-position:-${col * 32}px -${row * 32}px`,
          onclick: () => { W.brush = { row, col }; W.tool = "paint"; wPalette(); } });
      g.append(sw);
    }
    pal.append(g);
  }
}

// ---- side: the tile, and its place --------------------------------------------------------
function wAreaName(scene) {
  const a = W.data.areas.find((x) => x.scene === scene);
  const n = W.newAreas.find((x) => scene === `res://scenes/areas/${x.id}.tscn`);
  return a ? `${a.name} (${a.file})` : n ? `${n.id} (new, made when you save)` : scene;
}

function wSide() {
  const side = $("w-side");
  side.innerHTML = "";
  const c = W.selected || W.hover;
  if (!c) {
    side.append(h("h3", {}, "The world map"), h("p", { class: "hint" },
      "Pick a tile on the left and paint (🎲 picks a random look each tile, so forests don't repeat). Paint in the empty ring to make the map bigger. 📍 Places: click a tile to give it its own area. Save writes Godot's world_map.tscn."));
  } else {
    const [x, y] = c;
    const t = W.cells.get(WKEY(x, y));
    const place = W.places.find((p) => p.cell[0] === x && p.cell[1] === y);
    side.append(h("h3", {}, `Tile ${x}, ${y}`),
      h("div", { class: "meta" }, t ? `${W.data.rows[t[1]]} ${t[0] + 1}` : "empty (off the map)"));
    if (place) side.append(h("div", {}, `📍 ${place.name} → ${wAreaName(place.scene)}`));
    else if (t) {
      const wild = W.data.wild[t[1]];
      side.append(h("div", { class: "hint" }, wild ? `Goes into the shared ${wild.name} area (${wild.scene.replace("res://", "")}), as this tile.` : "Nowhere to go yet."));
    }
    const pitch = W.data.pitches.find((p) => p.cell[0] === x && p.cell[1] === y);
    if (pitch && !place) side.append(h("div", { class: "l-event" }, `📝 The ${pitch.name} pitch wants this tile.`));
    if (W.selected && t) side.append(wPlaceCard(x, y, place, pitch));
  }
  side.append(h("h4", {}, `Places (${W.places.length})`), ...W.places.map((p) =>
    h("div", { class: "t-cond clickable", onclick: () => { W.selected = [...p.cell]; W.tool = "place"; wPalette(); wDraw(); } },
      `📍 ${p.name} · ${p.cell[0]}, ${p.cell[1]}`)));
}

function wPlaceCard(x, y, place, pitch) {
  const card = h("div", { class: "item-card" });
  if (!place) {
    card.append(h("h4", {}, "Give this tile its own area"),
      h("p", { class: "hint" }, "A place has its own scene (a town, a dungeon, a special glade). Other tiles share their terrain's area."),
      h("button", { class: "small primary", onclick: () => {
        wSnapshot();
        const name = pitch ? pitch.name : prompt("What's it called?") || "";
        if (!name) { W.history.pop(); return; }
        const id = slug(name).replace(/-/g, "_");
        W.places.push({ id: W.places.some((p) => p.id === id) ? id + "_" + x + "_" + y : id, name, cell: [x, y], scene: "", arrival: "world_map" });
        wChanged(); wDraw();
      } }, pitch ? `Make it ${pitch.name}` : "Make it a place"));
    return card;
  }
  const set = (k, v) => { wSnapshot(); place[k] = v; wChanged(); wDraw(); };
  const name = h("input", { value: place.name, onchange: (e) => set("name", e.target.value) });
  const id = h("input", { value: place.id, title: "Its id in the game (lowercase_with_underscores)", onchange: (e) => set("id", e.target.value.trim()) });
  const scene = h("select", { onchange: (e) => set("scene", e.target.value) },
    h("option", { value: "" }, "— pick its area —"),
    h("optgroup", { label: "Areas in the game" }, W.data.areas.map((a) => h("option", { value: a.scene }, `${a.name} (${a.file.replace("scenes/areas/", "")})`))),
    W.newAreas.length ? h("optgroup", { label: "New (made when you save)" }, W.newAreas.map((n) => h("option", { value: `res://scenes/areas/${n.id}.tscn` }, n.id))) : null);
  scene.value = place.scene;
  const area = W.data.areas.find((a) => a.scene === place.scene);
  const doors = area ? area.doors : ["world_map"];
  const arrival = h("select", { onchange: (e) => set("arrival", e.target.value) }, doors.map((d) => h("option", { value: d }, d)));
  arrival.value = place.arrival;
  // A new area from a base (forest, mountains, …), to dress in Godot afterwards.
  const base = h("select", {}, W.data.areas.filter((a) => !a.base).map((a) => h("option", { value: a.scene }, a.name)));
  base.value = (W.data.areas.find((a) => a.name === "Forest") || {}).scene || "";
  const loc = h("select", {}, h("option", { value: "" }, "— its wiki location (optional) —"), W.data.locations.map((l) => h("option", { value: l.id }, l.name)));
  if (pitch) loc.value = pitch.id;
  card.append(h("h4", {}, "📍 Place"),
    eField("Name on the map", name), eField("Id", id),
    eField("Its area", scene, "The scene you go into from this tile."),
    eField("Arrive at doorway", arrival, "Where Seth comes in (an AreaExit's id in that scene)."),
    area ? h("p", {}, h("button", { class: "small", onclick: () => wOpenArea(area.scene) }, "🌲 Open its area")) : null,
    h("details", {}, h("summary", {}, "New area for it…"),
      h("p", { class: "hint" }, "Makes a copy of a base area (like the sword glade is the forest base) that you then dress in Godot: trees, props, people."),
      eField("Start from", base), eField("Wiki location", loc, "Its wiki page, so the timeline and the demons know it."),
      h("button", { class: "small", onclick: () => {
        const nid = place.id;
        if (W.data.areas.some((a) => a.file.endsWith("/" + nid + ".tscn")) || W.newAreas.some((n) => n.id === nid)) { alert("There's already an area called " + nid + "."); return; }
        wSnapshot();
        W.newAreas.push({ id: nid, base: base.value, location: loc.value });
        place.scene = `res://scenes/areas/${nid}.tscn`;
        wChanged(); wDraw();
      } }, `Make scenes/areas/${place.id}.tscn`)),
    h("p", {}, h("button", { class: "small danger", onclick: () => {
      wSnapshot();
      W.places = W.places.filter((p) => p !== place);
      W.newAreas = W.newAreas.filter((n) => place.scene !== `res://scenes/areas/${n.id}.tscn`);
      wChanged(); wDraw();
    } }, "Remove this place")));
  return card;
}

async function wOpenArea(scene) {
  if (W.dirty && !confirm("Your world map has unsaved changes. Open the area anyway? (They stay here until you save or reload.)")) return;
  showTab("areas");
  await areasShown(scene);
}

// ---- saving -------------------------------------------------------------------------------
async function wSave(force) {
  const body = { cells: [...W.cells].map(([k, [ax, ay]]) => { const [x, y] = k.split(",").map(Number); return { x, y, ax, ay }; }),
    places: W.places, new_areas: W.newAreas, mtime: W.data.mtime, force: !!force };
  try {
    const r = await api("/api/world/save", body);
    await wLoad(r);
    L.loaded = false; T.loaded = false;
  } catch (e) {
    if (e.data && e.data.conflict) {
      if (confirm(e.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk (press Reload to see it).")) wSave(true);
    } else wStatus(e.message, true);
  }
}

$("w-canvas").addEventListener("pointerdown", wDown);
$("w-canvas").addEventListener("pointermove", wMove);
window.addEventListener("pointerup", wUp);
$("w-canvas").addEventListener("pointerleave", () => { W.hover = null; wDraw(); });
$("w-save").addEventListener("click", () => wSave(false));
$("w-undo").addEventListener("click", wUndo);
$("w-reload").addEventListener("click", () => { if (!W.dirty || confirm("Throw away your unsaved changes to the map?")) wLoad(); });
$("w-zoom-in").addEventListener("click", () => { W.zoom = Math.min(2, W.zoom * 1.25); wDraw(); });
$("w-zoom-out").addEventListener("click", () => { W.zoom = Math.max(0.4, W.zoom / 1.25); wDraw(); });
document.addEventListener("keydown", (e) => {
  if (activeTab() !== "world") return;
  if ((e.ctrlKey || e.metaKey) && e.key === "s") { e.preventDefault(); wSave(false); }
  if ((e.ctrlKey || e.metaKey) && e.key === "z" && !/INPUT|TEXTAREA|SELECT/.test(document.activeElement.tagName)) { e.preventDefault(); wUndo(); }
});
window.addEventListener("beforeunload", (e) => { if (W.dirty) { e.preventDefault(); e.returnValue = ""; } });
