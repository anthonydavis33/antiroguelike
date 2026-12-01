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
godot_notes: "scenes/areas/world_map.tscn: TurnManager.steps_per_action = 10; WorldMap (scripts/world/world_map.gd) lists enterable places; AreaExit (scripts/world/area_exit.gd) leads out of areas; DayState carries the clock between scenes."
sources: [raw/gdd.md]
last_reviewed: 2026-11-30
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
Built 2026-11-28 (draft):
- `scenes/areas/world_map.tscn`: Seth walks tile to tile. Its TurnManager charges `steps_per_action` = 10 per move (and per wait).
- **Entering a tile:** stand on it and press E / Enter. The `WorldMap` node's `places` lists the tiles that have an area: Stillbrook (`scenes/areas/stillbrook.tscn`, [[starting-town]]) and the cave ([[first-cave]]). Other tiles say there's nothing to explore yet. Entering costs no steps.
- **Leaving an area:** an `AreaExit` node marks cells at the edge of an area (yellow placeholder arrows). Walking off the map from them goes to the world map, onto that area's tile. The same node is where the player arrives when coming back.
- **Clock:** `DayState` (`scripts/core/day_state.gd`) keeps the day's step count, and the doorway the player is arriving through, across scene changes. Each area's TurnManager picks the step up and places NPCs where their routes say they are at that step. A loop restart clears it and wakes Seth in the main scene.
- Steps from the catastrophe to the overrun on the world map: when the demons from [[the-maw]] reach the tile Seth stands on (2026-11-30, placeholder timing: 2 steps per tile from the Maw, +6; +30 on Stillbrook's tile). The tiles the demons have covered turn red, spreading out from the Maw; corrupted art for them is in [[post-mvp]]. See [[the-catastrophe]].

## Open questions
- Do NPCs and enemies also move between world-map tiles, and are they visible from the overworld?
- How big is one world-map tile at player level?
