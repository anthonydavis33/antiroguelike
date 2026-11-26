---
type: system
id: deterministic-world
name: "Deterministic World"
status: draft
category: world
summary: "Nothing is procedurally generated: NPCs and enemies walk hand-made routes and always drop the same loot."
rules:
  - "Nothing in the world is procedurally generated."
  - "Enemies and NPCs follow hand-made trails."
  - "Enemies drop exactly the same loot every loop."
inputs: ["world turn"]
outputs: ["NPC and enemy positions per step", "fixed loot drops"]
dependencies:
  - "[[turn-and-step-system]]"
parameters: {}
godot_notes: ""
sources: [raw/gdd.md]
last_reviewed: 2026-11-26
---

# Deterministic World

## Summary
The "anti" in Antiroguelike. Roguelikes are usually random; this world is fully authored and the same every loop, so it can be learned ([[knowledge-progression]]).

## Rules
- No procedural generation.
- NPCs and enemies walk hand-made trails, advancing on each world turn ([[turn-and-step-system]]).
- Loot drops are fixed per enemy.

## Inputs and outputs
- **In:** each world turn.
- **Out:** where every NPC and enemy is at each step, and fixed loot.

## Dependencies
- [[turn-and-step-system]]

## Tuning parameters

## Implementation notes (Godot)
One option: author routes as per-step waypoint lists, so position = route[step]. Not decided.

## Open questions
- When the player interferes (fights, blocks a path, talks to someone), do NPCs leave their routes for the rest of that loop?
- Are combat outcomes deterministic too (no damage rolls or hit chance), or only routes and loot?
