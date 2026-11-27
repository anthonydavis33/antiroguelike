---
type: system
id: combat
name: "Combat"
status: draft
category: combat
summary: "ADOM-style turn-based combat with melee, ranged and magic options."
rules:
  - "Combat is turn based: the player moves or attacks, then the enemy acts."
  - "Attacking costs steps like any other action."
  - "Melee, ranged and magic are all planned combat options."
  - "Enemies have vision. If an enemy sees the player, it heads toward them to fight."
  - "Enemy vision may be shown to the player after the first loop."
inputs: ["player action", "equipped items", "enemy vision"]
outputs: ["damage", "enemy deaths", "loot drops"]
dependencies:
  - "[[turn-and-step-system]]"
  - "[[inventory-and-equipment]]"
  - "[[deterministic-world]]"
parameters: {}
godot_notes: ""
sources: [raw/gdd.md]
last_reviewed: 2026-11-26
---

# Combat

## Summary
Turn-based like ADOM: you move or attack, then the enemy does. Every attack is a step against the [[time-loop]] budget.

## Rules
- Player action, then enemy action ([[turn-and-step-system]]).
- Three planned options: **melee**, **ranged**, **magic**.
- Enemies drop fixed loot ([[deterministic-world]]).
- What you have equipped matters ([[inventory-and-equipment]]).
- **Vision:** each enemy can see a certain area. If it sees the player, it leaves its route and heads toward them to fight. Vision can be one of the things unlocked after loop one ([[knowledge-progression]]), so experienced players can sneak past.
- Once fought, an enemy's hit points are known on later loops. Weaknesses are known once found.

## Inputs and outputs
- **In:** the player's action and equipped items.
- **Out:** damage, enemy deaths, loot drops.

## Dependencies
- [[turn-and-step-system]], [[inventory-and-equipment]], [[deterministic-world]]

## Tuning parameters
No stats are defined yet.

## Implementation notes (Godot)

## Open questions
- Which stats exist (HP, attack, defence, mana, ammo)?
- How do ranged and magic work on a grid: range, line of sight, resources?
- Is there hit chance or other randomness, given the deterministic world?
- Vision shape and range: a cone in the facing direction, or a radius? Do walls block it?
- Once an enemy gives chase, does it ever give up and return to its route?
