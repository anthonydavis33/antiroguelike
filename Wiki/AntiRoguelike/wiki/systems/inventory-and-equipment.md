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
  - "Equipping an item costs steps."
inputs: ["loot", "player equip actions"]
outputs: ["equipped items used by combat"]
dependencies:
  - "[[turn-and-step-system]]"
parameters: {}
godot_notes: ""
sources: [raw/gdd.md]
last_reviewed: 2026-11-26
---

# Inventory and Equipment

## Summary
Required for the first playable. Items come from fixed loot ([[deterministic-world]]) and are used in [[combat]].

## Rules
- An inventory holds items.
- Some items are equippable. Equipping costs steps ([[turn-and-step-system]]).

## Inputs and outputs
- **In:** loot, equip actions.
- **Out:** equipped items, which [[combat]] uses.

## Dependencies
- [[turn-and-step-system]]

## Tuning parameters

## Implementation notes (Godot)

## Open questions
- Which equipment slots are there? Is there an inventory size limit?
- Does the inventory reset each loop?
