// Items tab: the game's items (Game/anti-roguelike/data/items/<id>.tres) as a form.
// The fields come from the item script (item_data.gd), so new fields show up here by
// themselves; see item_format.py. Uses h(), $, api() and slug() from app.js.
"use strict";

const I = {
  cat: null,      // items, fields, slots, spells, images, damage_types, kinds, npcs, places
  id: null,
  values: null,
  mtime: null,
  dirty: false,
  isNew: false,
  loaded: false,
};

// Friendlier names and extra help for fields. Anything not listed uses its own name.
const LABELS = {
  display_name: "Name", description: "Description", slot: "Slot", stackable: "Stacks",
  icon: "Icon", color: "Placeholder colour", is_weapon: "It's a weapon", attack_name: "Attack name",
  attack_damage: "Damage", damage_type: "Damage type", finesse: "Finesse", held_texture: "Picture in the hand",
  held_offset: "Offset in the hand", shot_range: "Range (cells)", shot_damage: "Damage", shot_type: "Damage type",
  max_hp: "Max HP", defense: "Defence", dodge: "Dodge", crit: "Crit", tone_dark: "Hand tone: dark",
  tone_mid: "Hand tone: mid", tone_light: "Hand tone: light", heal: "Heals", restore_mana: "Restores mana",
  teaches_spell: "Teaches a spell (for the day)", casts_spell: "Casts a spell (once)", teaches: "Teaches (kept forever, in the codex)",
};
const HELP = {
  display_name: "Lowercase, as it reads in a sentence: \"You pick up a bone club.\"",
  description: "Shown in the inventory when it's selected.",
  slot: "Where it's worn or held. Not worn: potions, gold, books, quest items.",
  attack_name: "Usually the item's name.",
  finesse: "A light weapon.",
  icon: "Pictures in art/items/. None = a coloured square with its first letter.",
  held_texture: "Drawn in Seth's right hand, like the torch.",
  held_offset: "x, y in pixels from the hand. Fiddle with it in Godot if the picture sits wrong.",
  teaches: "Reading it puts these in the codex for good (the book is kept). A creature kind is its combat file's kind, e.g. skeleton.",
};
// Fields whose help from the game script is for programmers; HELP replaces it.
const OWN_HELP = new Set(["teaches", "icon", "held_texture"]);
const GROUP_NAMES = { "": "Basics" };
const TEACH_KINDS = [
  { id: "weak", label: "Weak to…", parts: [["kind", "creature kind", "i-dl-kinds"], ["type", "damage type", "i-dl-damage"]] },
  { id: "immune", label: "Immune to…", parts: [["kind", "creature kind", "i-dl-kinds"], ["type", "damage type", "i-dl-damage"]] },
  { id: "stats", label: "A creature's numbers", parts: [["kind", "creature kind", "i-dl-kinds"]] },
  { id: "path", label: "Someone's walking path", parts: [["npc", "character id", "i-dl-npcs"]] },
  { id: "place", label: "A place", parts: [["place", "location id", "i-dl-places"]] },
  { id: "note", label: "A note", parts: [["fact", "note id", null], ["words", "what the codex says", null]] },
];

const resToUrl = (p) => "/game/" + p.replace(/^res:\/\//, "");
const same = (a, b) => JSON.stringify(a) === JSON.stringify(b);

// ---- icon, summary ------------------------------------------------------------------
function colorCss(c, fallback) {
  const v = c && c.color ? c.color : null;
  if (!v) return fallback || "#999";
  return `rgba(${Math.round(v[0] * 255)},${Math.round(v[1] * 255)},${Math.round(v[2] * 255)},${v.length > 3 ? v[3] : 1})`;
}
function iconEl(icon, color, name, big) {
  if (icon) return h("img", { class: "icon" + (big ? " big" : ""), src: resToUrl(icon), alt: "" });
  return h("span", { class: "icon" + (big ? " big" : ""), style: "background:" + colorCss(color) }, (name || "?").slice(0, 1).toUpperCase());
}
// The same one-liner as ItemData.summary() in the game.
function summary(v) {
  const parts = [];
  if (v.is_weapon) parts.push(`${v.attack_damage} ${v.damage_type}${v.finesse ? ", finesse" : ""}`);
  if (v.shot_range > 0) parts.push(`shoots ${v.shot_damage} ${v.shot_type}, range ${v.shot_range}`);
  for (const k of ["max_hp", "defense", "dodge", "crit", "strength", "agility", "intelligence", "luck"]) {
    const n = Number(v[k] || 0);
    if (n) parts.push(`${n > 0 ? "+" : ""}${n} ${{ max_hp: "max HP", defense: "defence" }[k] || k}`);
  }
  if ((v.teaches || []).length) parts.push("read it to learn something");
  if (v.heal > 0) parts.push(`heals ${v.heal}`);
  if (v.restore_mana > 0) parts.push(`restores ${v.restore_mana} mana`);
  if (v.teaches_spell) parts.push("teaches " + v.teaches_spell);
  if (v.casts_spell) parts.push("casts " + v.casts_spell);
  return parts.join(", ");
}
function iCard() {
  const v = I.values;
  if (!v) { $("i-card").replaceChildren(); return; }
  const where = v.slot ? "Worn: " + v.slot : "Not worn";
  $("i-card").replaceChildren(h("div", { class: "item-card" },
    h("div", { class: "top" }, iconEl(v.icon, v.color, v.display_name, true),
      h("div", {}, h("h3", {}, v.display_name || I.id), h("div", { class: "meta" }, where + (v.stackable ? " • stacks" : "")))),
    h("div", { class: "sum" }, summary(v) || "Does nothing yet."),
    v.description ? h("div", { class: "desc" }, v.description) : null,
    h("div", { class: "meta" }, "Saved as ", h("code", {}, "data/items/" + I.id + ".tres"), ". Loot, item spots and dialogue (\"gives " + I.id + "\") use the id.")));
}

// ---- status, warnings ------------------------------------------------------------------
function iStatus(extra) {
  const st = $("i-status");
  if (!I.values) { st.textContent = ""; return; }
  st.textContent = "data/items/" + I.id + ".tres" + (I.isNew ? " (new)" : "") + (I.dirty ? " • unsaved changes" : " • saved") + (extra ? " • " + extra : "");
  st.className = "status" + (I.dirty ? " dirty" : "");
  if (activeTab() === "items") document.title = (I.dirty ? "• " : "") + (I.values.display_name || I.id) + " — Design Editor";
}
let iTimer = null;
function iChanged(structural) {
  I.dirty = true;
  iStatus();
  iCard();
  if (structural) iRender();
  clearTimeout(iTimer);
  iTimer = setTimeout(iCheck, 250);
}
async function iCheck() {
  if (!I.values) return;
  try { iWarnings((await api("/api/item/check", { values: I.values })).warnings); } catch (e) { /* server gone */ }
}
function iWarnings(list) {
  $("i-warnings").replaceChildren(list.length ? "" : h("div", { class: "ok" }, "No problems found."),
    ...list.map((x) => h("div", { class: "w" }, x)));
}

// ---- files ----------------------------------------------------------------------------
async function iLoadCatalog() {
  I.cat = await api("/api/items");
  iList();
  let dl = $("i-datalists");
  if (!dl) { dl = h("div", { id: "i-datalists" }); document.body.append(dl); }
  const list = (id, vals) => h("datalist", { id }, ...vals.map((d) => h("option", { value: d })));
  dl.replaceChildren(list("i-dl-damage", I.cat.damage_types), list("i-dl-kinds", I.cat.kinds),
    list("i-dl-npcs", I.cat.npcs), list("i-dl-places", I.cat.places));
  I.loaded = true;
}
function iList() {
  $("i-list").replaceChildren(h("h4", {}, I.cat.items.length + " items"),
    ...I.cat.items.map((it) => h("a", { href: "#", class: it.id === I.id ? "on" : null, title: it.id,
      onclick: (e) => { e.preventDefault(); iOpen(it.id); } },
      iconEl(it.icon, it.color, it.name), h("span", {}, it.name), it.slot ? h("span", { class: "slot" }, it.slot) : null)));
}
function iConfirmLeave() {
  return !I.dirty || confirm("You have unsaved changes to " + (I.values.display_name || I.id) + ". Throw them away?");
}
async function iOpen(id) {
  if (!iConfirmLeave()) return;
  try {
    const r = await api("/api/item?id=" + encodeURIComponent(id));
    Object.assign(I, { id, values: r.values, mtime: r.mtime, dirty: false, isNew: false });
    iWarnings(r.warnings);
    iRender(); iCard(); iStatus(); iList();
  } catch (e) { alert(e.message); }
}
async function iSave(force) {
  if (!I.values) return;
  try {
    const r = await api("/api/item/save", { id: I.id, values: I.values, mtime: I.isNew ? null : I.mtime, force: !!force });
    Object.assign(I, { mtime: r.mtime, dirty: false, isNew: false });
    iWarnings(r.warnings);
    await iLoadCatalog();
    iStatus("the game uses it next time it runs");
  } catch (e) {
    if (e.data && e.data.conflict) {
      if (confirm(e.message + "\n\nOK = overwrite with my version. Cancel = keep the file on disk (you can then reopen it).")) iSave(true);
    } else alert(e.message);
  }
}
function iNew(copy) {
  if (!iConfirmLeave()) return;
  if (copy && !I.values) { alert("Open an item first, then copy it."); return; }
  $("i-new-title").textContent = copy ? "Copy " + (I.values.display_name || I.id) + " as a new item" : "New item";
  $("i-new-name").value = copy ? I.values.display_name + " (copy)" : "";
  $("i-new-id").value = copy ? slug($("i-new-name").value) : "";
  const dlg = $("i-new-dialog");
  dlg.returnValue = "";
  dlg.showModal();
  dlg.addEventListener("close", function once() {
    dlg.removeEventListener("close", once);
    if (dlg.returnValue !== "ok") return;
    const id = $("i-new-id").value.trim();
    if (I.cat.items.some((it) => it.id === id)) { alert("There's already an item called " + id + ". Pick another id."); return; }
    const values = {};
    for (const f of I.cat.fields) values[f.name] = copy ? structuredClone(I.values[f.name]) : (f.type === "texture" ? "" : structuredClone(f.default));
    values.display_name = $("i-new-name").value.trim();
    Object.assign(I, { id, values, mtime: null, dirty: true, isNew: true });
    iRender(); iCard(); iStatus(); iList(); iCheck();
  });
}

// ---- the form -------------------------------------------------------------------------
function set(name, value, structural) { I.values[name] = value; iChanged(structural); }

function numInput(name, step) {
  return h("input", { type: "number", step: step || 1, value: I.values[name] ?? 0,
    oninput: (e) => set(name, step ? Number(e.target.value || 0) : parseInt(e.target.value || "0", 10)) });
}
function hex(c) {
  const v = (c && c.color) || [0.7, 0.7, 0.7, 1];
  return "#" + v.slice(0, 3).map((x) => Math.round(Math.max(0, Math.min(1, x)) * 255).toString(16).padStart(2, "0")).join("");
}
function fromHex(s, alpha) {
  const n = (i) => Math.round(parseInt(s.slice(i, i + 2), 16) / 255 * 1000) / 1000;
  return { color: [n(1), n(3), n(5), alpha] };
}
function widget(f) {
  const v = I.values[f.name];
  const n = f.name;
  if (n === "slot") {
    return h("select", { onchange: (e) => set(n, e.target.value, true) },
      h("option", { value: "", selected: !v }, "(not worn)"), ...I.cat.slots.map((s) => h("option", { value: s, selected: v === s }, s)));
  }
  if (n === "teaches_spell" || n === "casts_spell") {
    const known = I.cat.spells.includes(v) || !v;
    return h("select", { onchange: (e) => set(n, e.target.value) },
      h("option", { value: "" }, "(none)"),
      ...I.cat.spells.map((s) => h("option", { value: s, selected: v === s }, s)),
      known ? null : h("option", { value: v, selected: true }, v + " (missing)"));
  }
  if (n === "teaches") return teachesWidget();
  switch (f.type) {
    case "bool": return h("label", { class: "inline" }, h("input", { type: "checkbox", checked: !!v, onchange: (e) => set(n, e.target.checked, true) }), "yes");
    case "int": return numInput(n);
    case "float": return numInput(n, 0.1);
    case "name": return h("input", { value: v || "", list: /type$/.test(n) ? "i-dl-damage" : null, oninput: (e) => set(n, e.target.value) });
    case "texture": {
      const opts = I.cat.images.filter((p) => n !== "icon" || !/_held\.png$/.test(p));
      return h("div", { class: "inline" },
        h("select", { onchange: (e) => set(n, e.target.value, true) },
          h("option", { value: "" }, n === "icon" ? "(none: a coloured square)" : "(none)"),
          ...opts.map((p) => h("option", { value: p, selected: v === p }, p.replace("res://art/items/", ""))),
          v && !opts.includes(v) ? h("option", { value: v, selected: true }, v + " (missing)") : null),
        v ? h("img", { class: "icon", src: resToUrl(v), alt: "" }) : null);
    }
    case "color": {
      const unset = f.default && f.default.color && f.default.color[3] === 0;  // tones: transparent = not used
      const alpha = v && v.color && v.color.length > 3 ? v.color[3] : 1;
      const on = !unset || alpha > 0;
      return h("div", { class: "inline" },
        unset ? h("label", { class: "inline" }, h("input", { type: "checkbox", checked: on,
          onchange: (e) => set(n, e.target.checked ? fromHex(hex(v), 1) : { color: [0, 0, 0, 0] }, true) }), "use") : null,
        on ? h("input", { type: "color", value: hex(v), oninput: (e) => set(n, fromHex(e.target.value, unset ? 1 : alpha)) }) : null);
    }
    case "vector2": {
      const xy = (v && v.vector2) || [0, 0];
      const one = (i) => h("input", { type: "number", value: xy[i], style: "width:70px",
        oninput: (e) => { const nv = { vector2: [...xy] }; nv.vector2[i] = Number(e.target.value || 0); xy[i] = nv.vector2[i]; set(n, nv); } });
      return h("div", { class: "inline" }, "x", one(0), "y", one(1));
    }
    case "list": return h("textarea", { value: (v || []).join("\n"), oninput: (e) => set(n, e.target.value.split("\n").filter((x) => x.trim())) });
    default:
      return f.multiline || n === "description"
        ? h("textarea", { value: v || "", rows: 3, oninput: (e) => set(n, e.target.value) })
        : h("input", { value: v || "", style: "width:100%", oninput: (e) => set(n, e.target.value) });
  }
}
function teachesWidget() {
  const rows = I.values.teaches = I.values.teaches || [];
  const parse = (s) => {
    const bits = s.split(":");
    const kind = TEACH_KINDS.find((k) => k.id === bits[0]) || TEACH_KINDS[0];
    const vals = kind.id === "note" ? [bits[1] || "", bits.slice(2).join(":")] : bits.slice(1);
    return { kind, vals };
  };
  const write = (i, kind, vals) => { rows[i] = [kind.id, ...vals.slice(0, kind.parts.length)].join(":"); iChanged(false); };
  return h("div", {},
    ...rows.map((row, i) => {
      const { kind, vals } = parse(row);
      return h("div", { class: "teach-row" },
        h("select", { onchange: (e) => { const k = TEACH_KINDS.find((x) => x.id === e.target.value); write(i, k, k.parts.map(() => "")); iRender(); } },
          ...TEACH_KINDS.map((k) => h("option", { value: k.id, selected: k === kind }, k.label))),
        ...kind.parts.map(([key, ph, list], j) => h("input", { class: key === "words" ? "words" : "txt", value: vals[j] || "", placeholder: ph, list,
          oninput: (e) => { vals[j] = e.target.value; write(i, kind, vals); } })),
        h("button", { class: "small ghost", title: "Remove", onclick: () => { rows.splice(i, 1); iChanged(true); } }, "✕"));
    }),
    h("button", { class: "small", onclick: () => { rows.push("weak::"); iChanged(true); } }, "+ something it teaches"));
}
function groupOpen(group, fields) {
  const v = I.values;
  if (!group) return true;
  if (fields.some((f) => !same(v[f.name], f.type === "texture" ? "" : f.default))) return true;
  if (/^Weapon|^Ranged/.test(group)) return v.slot === "main_hand";
  if (/^Look/.test(group)) return v.slot === "hands";
  if (/^Use/.test(group)) return !v.slot;
  if (/^Bonuses/.test(group)) return !!v.slot;
  return false;
}
function iRender() {
  const ed = $("i-editor");
  if (!I.values) { ed.replaceChildren(h("p", { class: "empty" }, "Pick an item on the left, or press ", h("b", {}, "New item"), ".")); return; }
  const scroll = ed.scrollTop;
  const groups = [];
  for (const f of I.cat.fields) {
    let g = groups.find((x) => x.name === f.group);
    if (!g) groups.push(g = { name: f.group, fields: [] });
    g.fields.push(f);
  }
  ed.replaceChildren(
    h("p", { class: "hint" }, "Edits the game's own item file. Numbers are placeholders until tuned. A section opens when it fits the slot or has something in it."),
    ...groups.map((g) => {
      const body = h("div", { class: "fgrid" }, ...g.fields.map((f) => h("div", { class: "f" + (["description", "teaches", "display_name"].includes(f.name) || f.multiline ? " wide" : "") },
        h("label", {}, h("b", {}, LABELS[f.name] || (f.name[0].toUpperCase() + f.name.slice(1)).replace(/_/g, " "))),
        widget(f),
        (HELP[f.name] || f.help) ? h("div", { class: "help" }, [HELP[f.name], OWN_HELP.has(f.name) ? "" : f.help].filter(Boolean).join(" ")) : null)));
      if (!g.name) return h("section", { class: "card" }, h("h3", {}, GROUP_NAMES[""]), body);
      return h("details", { class: "card", open: groupOpen(g.name, g.fields) }, h("summary", {}, h("b", {}, g.name)), body);
    }));
  ed.scrollTop = scroll;
}

// ---- start -------------------------------------------------------------------------------
$("i-new").addEventListener("click", () => iNew(false));
$("i-copy").addEventListener("click", () => iNew(true));
$("i-save").addEventListener("click", () => iSave());
$("i-new-name").addEventListener("input", () => { $("i-new-id").value = slug($("i-new-name").value); });
document.addEventListener("keydown", (e) => { if ((e.ctrlKey || e.metaKey) && e.key === "s" && activeTab() === "items") { e.preventDefault(); iSave(); } });
window.addEventListener("beforeunload", (e) => { if (I.dirty) { e.preventDefault(); e.returnValue = ""; } });
async function itemsShown() {
  if (I.loaded) { iStatus(); return; }
  try { await iLoadCatalog(); } catch (e) { $("i-editor").textContent = "Couldn't reach the editor's server: " + e.message; }
}
