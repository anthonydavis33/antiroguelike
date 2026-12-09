---
type: system
id: inventory-and-equipment
name: "Inventory and Equipment"
status: draft
category: items
summary: "An inventory of picked-up items, some of which can be equipped; equipping costs steps."
rules:
  - "The player has an inventory."
  - "Some items can be equipped."
  - "Equipping an item costs 1 step; unequipping is free."
  - "Using an item (drinking a potion, activating a scroll) costs 1 step."
  - "Everything in the inventory resets each loop: items, gold and equipment."
  - "Visible slots: head, chest, hands, legs, feet. Hidden slots: necklace, left and right earring, left and right ring, waist."
  - "Make as little unique equipment as possible; vary items by tinting."
inputs: ["loot", "player equip actions"]
outputs: ["equipped items used by combat"]
dependencies:
  - "[[turn-and-step-system]]"
parameters:
  visible_slots: [head, chest, hands, legs, feet]
  hidden_slots: [necklace, earring_left, earring_right, ring_left, ring_right, waist]
godot_notes: "Built 2026-11-30: ItemData (data/items/<id>.tres), Inventory (scripts/items/inventory.gd, state in DayState.items/equipped), InventoryScreen (I / Tab), ItemPickup (loot on the ground, DayState.ground); RouteNPC.loot; LoopState.known_loot."
sources: [raw/gdd.md]
last_reviewed: 2026-12-07
---

# Inventory and Equipment

## Summary
Required for the first playable. Items come from fixed loot ([[deterministic-world]]) and are used in [[combat]].

## Rules
- An inventory holds items.
- Some items are equippable. **Equipping costs 1 step; unequipping is free** ([[turn-and-step-system]]).
- Using an item (drinking a potion, activating a magic scroll) costs 1 step.
- **Everything resets each loop:** items, gold, equipment. Only knowledge carries over ([[time-loop]]).

### Slots
- **Shown on the sprite:** head, chest (some chest items show arm skin, others cover the arms), hands, legs, feet ([[modular-characters]]).
- **Not shown:** necklace, left earring, right earring, left ring, right ring, waist. If any of these can be shown after all, show it; players love seeing their customisation.

### Fewer unique items
Make as little unique equipment as possible and vary it by tinting. More may come later.

## Inputs and outputs
- **In:** loot, equip actions.
- **Out:** equipped items, which [[combat]] uses.

## Dependencies
- [[turn-and-step-system]]

## Tuning parameters

## Implementation notes (Godot)
Built 2026-11-30 (first pass, for the first playable):
- **Items are data:** one `ItemData` file per kind in `data/items/<id>.tres`; the file name is the id used by inventories, loot and dialogue (`gives bone-club`). Each has a name, description, slot, icon, and bonuses while equipped (max HP, defence, dodge, crit, strength, agility, intelligence, luck). A weapon replaces the attack (fists) with its own damage and type. A potion has `heal`.
- **Slots:** the 10 from the GDD (one ring and one earring slot for now, not left and right) plus **main hand**, for weapons and the torch, and **shoulders** (owner, 2026-12-09), for pauldrons. A single pauldron and a pair are separate items (the single one is its own art, not a mirrored copy). The GDD's list has no weapon slot; see open questions.
- **Knight's sword (2026-12-09, placeholder):** main hand, 4 slashing; pulled from a tree with strength 3 ([[interactables]]).
- **Armour from skeletons (2026-12-09, placeholders):** ragged pants (legs, +0), rusted greaves (legs, +1 defence), pauldron (shoulders, +0), pair of pauldrons (shoulders, +1), dented helmet (head, +1). Skeletons drop the parts they wear ([[skeleton]]). Icons are cut from the skeleton's part art. Shoulders, head and legs don't show on Seth yet.
- **Inventory** (`scripts/items/inventory.gd`): what's carried and equipped is kept in `DayState` for the day, so it follows Seth between areas and resets with the loop. Equipping costs 1 step, taking off is free, drinking a potion costs 1 step and is refused at full HP.
- **Starting kit:** Seth wakes up each day with the **torch** in his main hand (it was always in his hand before). It isn't a weapon: he still fights with his fists until he equips one.
- **On the sprite:** the main-hand item is drawn in his right hand (torch, bone club, rusty sword); gloves recolour his hands (the earlier glove prototype). Head, chest, legs and feet don't show yet: they need art layers ([[modular-characters]]).
- **Inventory screen:** **I** or **Tab** opens it (the world waits). Up/down picks an item, **E / Enter** equips it, takes it off or drinks it. It lists what's carried and what's in each slot, the selected item's numbers and description, and Seth's HP, attack, defence and dodge. Placeholder look, drawn in code.
- **Loot:** see [[combat]] and [[knowledge-progression]]. A character's `loot` is fixed per character in its scene (`RouteNPC.loot`). It falls on its cell when it dies (killed by Seth or by a demon), shows as a small glowing pile, and Seth picks it all up by **stepping onto it**, at no extra cost. Loot left on the ground stays there for the day.
- **Draft items (placeholders, 2026-11-30):** torch, bone club (3 bludgeoning, good against skeletons), rusty sword (3 slashing), leather gloves (+1 defence), healing potion (heals 8), gold (nothing to spend it on yet). Icons are Pixellab drafts (`art/items/<id>_icon.png`); the bone club and rusty sword in-hand sprites are hand-drawn to match the torch (`<id>_held.png`). **Draft — awaiting approval.**
- **More items (2026-11-30, with ranged and magic, see [[combat]]):** shortbow (F to shoot), book of firebolt (read: learn Firebolt for the day), scroll of frost shard (read: cast once, no mana). Items placed by hand lie on the ground from the first visit of the day (`ItemSpot` nodes in a scene, `DayState.seeded`).
- The old sandbox (`scenes/sandbox.tscn`) keeps the G / H gear prototype keys and has no inventory.
- Test: `tests/test_items.gd`. Screenshots: `tests/capture_items.gd`.
- **Books of knowledge (2026-12-07):** reading one (1 step, kept) teaches codex knowledge forever (`ItemData.teaches`, [[knowledge-progression]]). Draft: the **torn journal**, by the bones near the cave entrance; draft icon from Pixellab (awaiting approval).
- **Lucky charm (2026-12-07, draft):** necklace, +1 luck, Trina's reward for the lost dog ([[lost-dog-quest]]). Icon from Pixellab (draft — awaiting approval). Items Seth has held get a codex page ([[knowledge-progression]]).

## Open questions
- Is there an inventory size limit? (None for now.)
- Weapons need a slot: for now a **main hand** slot (also holds the torch). Is there an off hand, or two-handed weapons?
- One ring and one earring slot for now; the GDD has left and right of each.
- Picking up is free (part of the move onto the item). Should it cost a step?
- The draft items and the skeletons' loot are placeholders (see above).
