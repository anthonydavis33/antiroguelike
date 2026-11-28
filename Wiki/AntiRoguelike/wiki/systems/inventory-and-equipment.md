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
godot_notes: "Visible slots use the gear layers in modular-characters."
sources: [raw/gdd.md]
last_reviewed: 2026-11-27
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
Sandbox gear prototype (`scripts/player/character_gear.gd`): putting gloves on or taking the torch out spends 1 step; taking them off is free.

## Open questions
- Is there an inventory size limit?
