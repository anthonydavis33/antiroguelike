---
type: system
id: ui
name: "User interface"
status: draft
category: interface
summary: "Every screen and HUD piece, the rules they share (always say what an action costs; reading and looking are free), and the plan for a real look."
rules:
  - "Reading the journal (codex) and looking at things never cost steps."
  - "Rereading a book, scroll or conversation used in an earlier loop costs no steps, and the UI must make that clear."
  - "Dialogue choices never picked show a question mark from loop 2 (GDD)."
  - "Stats and information show as the player gains the knowledge, including weaknesses and immunities (GDD)."
inputs: ["game state from every system"]
outputs: ["what the player sees and can do"]
dependencies:
  - "[[art-style]]"
  - "[[time-loop]]"
  - "[[combat]]"
  - "[[dialogue]]"
  - "[[inventory-and-equipment]]"
  - "[[knowledge-progression]]"
  - "[[skills]]"
parameters: {}
godot_notes: "Placeholder: every screen is drawn in code with Godot's fallback font and per-script colours. No shared Theme yet."
sources: [raw/gdd.md, raw/notes/art-direction.md]
last_reviewed: 2026-12-07
---

# User interface

## Summary
Started 2026-12-07 at the owner's request. Every UI piece so far is a **placeholder drawn in code**. This page lists them, the rules they share, and the steps to a real look. The UI section of `raw/notes/art-direction.md` is still empty, so the **look isn't decided**; [[art-style]] gives the limits (cozy, some saturation, cohesive; no pure-black outlines, neon or heavy dithering).

## Rules
- **Say what things cost.** Anything that spends steps says how many; anything free says "free". The owner wants players to know that rereading is free ([[skills]]).
- **Thinking is free:** the codex (journal), inspect, the inventory screen and rereading cost nothing. Not immersive, on purpose: the player may research or remember things as the player.
- **Unknowns show as "?"**: enemy numbers, weaknesses and immunities, dialogue choices never picked (GDD).
- **New knowledge is flagged:** "Codex: something new (J)" and log lines ([[knowledge-progression]]).

## Every piece now
| Piece | Where | Key | Script |
|---|---|---|---|
| Step meter, loop messages, end-of-day fade | top | – | `scripts/ui/loop_hud.gd` |
| HP, mana, combat log | bottom left | – | `scripts/combat/combat_hud.gd` |
| Today's quests | top right | – | `scripts/dialogue/quest_hud.gd` |
| Codex hint | bottom right | – | `scripts/ui/codex_screen.gd` |
| Over NPCs: health bar, "!" / "?", known loot | world | – | `scripts/combat/npc_overlay.gd` |
| Path previews and red vision cones | world | – | `scripts/world/path_preview.gd` |
| Dialogue box (with "free" and step costs) | bottom | E | `scripts/dialogue/dialogue_box.gd` |
| Inventory and equipment (with what E costs) | centre | I / Tab | `scripts/items/inventory_screen.gd` |
| Codex | centre | J | `scripts/ui/codex_screen.gd` |
| Inspect panel | beside the target | L / right click | `scripts/combat/inspect_mode.gd` |
| Aiming line and "Will hit…" | world + top | F / C | `scripts/combat/aim_mode.gd` |
| World map labels and red demon lands | world map | – | `scripts/world/world_map.gd`, `demon_lands.gd` |
| Opening (loop 1) | – | hold Esc | `scripts/story/opening_scene.gd` |

## Plan (proposal)
1. **Choose a direction** (owner). Fill in the UI section of the art-direction note, or pick from options like: warm wood and parchment (cozy, Witchbrook-like); dark panels with a gold edge (today's placeholder, more Eastward); or **Seth's journal**, where the codex, quests and inventory are pages of a hand-written notebook (ties into "the journal").
2. **One shared foundation in Godot:** a single `Theme` resource (panel, button, label, colours, a pixel font), so every screen changes together instead of 13 scripts each picking colours.
3. **Art:** Pixellab UI frames and icons (panel, button, slot, step icon, heart, mana), drafts until approved ([[art-style]]).
4. **Screen by screen:** the always-on HUD first (steps, HP, mana), then dialogue, then inventory and codex.

## Inputs and outputs
- **In:** state from every system.
- **Out:** what the player sees and can do.

## Dependencies
[[art-style]], [[time-loop]], [[combat]], [[dialogue]], [[inventory-and-equipment]], [[knowledge-progression]], [[skills]].

## Tuning parameters
None yet.

## Implementation notes (Godot)
- All placeholder: drawn in code with Godot's fallback font; colours repeated in each script.
- Free-reread hints built 2026-12-07 (see [[skills]]).

## Open questions
- What should the UI look like (the empty UI section of the art direction)?
- Which pixel font?
- Should the step meter show on loop 1? (It's hidden on loop 1 now, see [[time-loop]].)
