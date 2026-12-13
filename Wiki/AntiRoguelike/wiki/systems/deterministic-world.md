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
  - "Combat rolls (dodge, crit) are random, not fixed per loop."
inputs: ["world turn"]
outputs: ["NPC and enemy positions per step", "fixed loot drops"]
dependencies:
  - "[[turn-and-step-system]]"
parameters: {}
godot_notes: "Routes are RouteData resources drawn with the Route Editor plugin; see Implementation notes."
sources: [raw/gdd.md]
last_reviewed: 2026-12-13
---

# Deterministic World

## Summary
The "anti" in Antiroguelike. Roguelikes are usually random; this world is fully authored and the same every loop, so it can be learned ([[knowledge-progression]]).

## Rules
- No procedural generation.
- NPCs and enemies walk hand-made trails, advancing on each world turn ([[turn-and-step-system]]).
- Loot drops are fixed per enemy.
- **Exception:** an enemy that sees the player leaves its route and heads toward them ([[combat]]). The world is identical every loop until the player is seen.
- **Exception:** dodge and crit are random rolls on every hit ([[combat]]), so a fight can play out differently each loop. Routes and loot stay fixed. (Decided in chat 2026-11-27.)

## Inputs and outputs
- **In:** each world turn.
- **Out:** where every NPC and enemy is at each step, and fixed loot.

## Dependencies
- [[turn-and-step-system]]

## Tuning parameters

## Implementation notes (Godot)
Routes are drawn in Godot with the **Route Editor** plugin (`Game/anti-roguelike/addons/route_editor/`). Each route is a `RouteData` resource in `Game/anti-roguelike/data/routes/` listing the cell occupied at every step, with a loop mode (stay put, repeat, walk back and forth) and optional per-step notes. A `RouteFollower` node moves the character; the game calls `apply_step(step)` once per world turn. Character pages link to the file in `route_resource`. One person can be in several areas over the day, with a route file in each saying when it applies (`here_from_step`, `here_until_step`) and, optionally, only while a dialogue requirement holds (`here_requires`, e.g. after an event or a quest); the Design Editor's Locations tab shows and edits these.

## Open questions
- Enemies leave their routes when they see the player. Do non-hostile NPCs also change their routes when the player talks to them, helps them, or blocks their path?
