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
  - "An enemy that sees the player leaves its route to chase them."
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
- **Exception:** an enemy that sees the player leaves its route and heads toward them ([[combat]]). The world is identical every loop until the player is seen.

## Inputs and outputs
- **In:** each world turn.
- **Out:** where every NPC and enemy is at each step, and fixed loot.

## Dependencies
- [[turn-and-step-system]]

## Tuning parameters

## Implementation notes (Godot)
One option: author routes as per-step waypoint lists, so position = route[step]. Not decided.

## Open questions
- Enemies leave their routes when they see the player. Do non-hostile NPCs also change their routes when the player talks to them, helps them, or blocks their path?
- Are combat outcomes deterministic too (no damage rolls or hit chance), or only routes and loot?
