---
type: system
id: world-map-travel
name: "World Map Travel"
status: draft
category: world
summary: "Travel on an overworld of tiles; each tile can be entered at player level, and overworld moves cost more steps each but fewer in total."
rules:
  - "The world is shown on an overview tileset (the world map)."
  - "Every world-map tile is built to be entered and walked through at player level."
  - "A tile may hold something interesting, or be mostly empty."
  - "Moving one world-map tile costs more steps than one player-level move, but far fewer than crossing that area at player level."
inputs: ["player movement on the world map", "enter-tile action"]
outputs: ["steps spent", "player position"]
dependencies:
  - "[[turn-and-step-system]]"
parameters: {steps_per_world_tile: 10}
godot_notes: ""
sources: [raw/gdd.md]
last_reviewed: 2026-11-27
---

# World Map Travel

## Summary
The world is large and you can only move so far in one loop, so the [[world-map]] is a shortcut. Crossing a tile there is cheaper than walking it on foot, and you can step into any tile at player level.

## Rules
- The overworld is a tileset. Every tile can be entered and walked through.
- Tiles may have points of interest or be mostly blank.
- Overworld moves cost more steps each, but fewer overall ([[turn-and-step-system]]). **10 steps per world-map tile** for now; to be tuned.
- Why: players can explore a tile at player level to learn what's there, or skip through it to travel further. That opens the world up for more interactions.

## Inputs and outputs
- **In:** overworld movement, entering a tile.
- **Out:** steps spent, new position.

## Dependencies
- [[turn-and-step-system]]

## Tuning parameters
- `steps_per_world_tile`: 10 (placeholder from the GDD, to be tuned).

## Implementation notes (Godot)

## Open questions
- Do NPCs and enemies also move between world-map tiles, and are they visible from the overworld?
- How big is one world-map tile at player level?
