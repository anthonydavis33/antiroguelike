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
godot_notes: "scenes/areas/world_map.tscn: TurnManager.steps_per_action = 10; WorldMap (scripts/world/world_map.gd) lists places with their own area, and every other tile uses its terrain's base area (scenes/areas/wild/); AreaExit (scripts/world/area_exit.gd) leads out of areas; DayState carries the clock between scenes."
sources: [raw/gdd.md]
last_reviewed: 2026-12-13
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
- **Entering a tile:** stand on it and press E / Enter. Entering costs no steps.
  - The `WorldMap` node's `places` lists the tiles that have **their own area**: Stillbrook (`scenes/areas/stillbrook.tscn`, [[starting-town]]), the cave ([[first-cave]]) and, as an example, a forest glade with a sword in a tree (`scenes/areas/wild/sword_glade.tscn`, see [[interactables]]).
  - **Every other tile** (owner, 2026-12-09: "every walkable open map tile you can go into") uses the **base area of its terrain** (`WorldMap.wild_areas`): `scenes/areas/wild/forest.tscn` for forest tiles and `mountains.tscn` for mountain tiles. Placeholder layouts: a crossroads of paths with trees, boulders and pebbles, made by `tools/build_wild_areas.gd`. The world-map hint says "Forest (E: explore)".
  - Those areas stand for whichever tile was entered (`DayState.wild_tile`; their TurnManager's `location_id` is `wild`). Their records (items dropped, NPCs left behind) are kept **per tile**, and the demons reach them at that tile's time. Every forest tile looks the same until it gets its own area.
  - **Painting the map and making places:** the Design Editor's World tab paints `world_map.tscn`'s tiles and edits its `places` (and can make a new area from a base); `tests/test_world_map.gd` checks the result. Its Areas tab paints inside an area (terrain, houses, props, doorways); `tests/test_area_scenes.gd` checks every area.
  - **Giving a tile its own area by hand:** in the Godot editor, Scene > New Inherited Scene from `forest.tscn` (or `mountains.tscn`), add things, save it in `scenes/areas/wild/`, and add it to `places` in `world_map.tscn` with its tile (copy the `sword_glade` entry). Changes to the base flow into every tile made from it. Give it the terrain's name ("Forest") if it shouldn't stand out on the map, so the player has to hear about it.
  - Leaving: the four ends of the paths go back to the same world-map tile.
- **Leaving an area:** an `AreaExit` node marks cells at the edge of an area (yellow placeholder arrows). Walking off the map from them goes to the world map, onto that area's tile. The same node is where the player arrives when coming back.
- **Clock:** `DayState` (`scripts/core/day_state.gd`) keeps the day's step count, and the doorway the player is arriving through, across scene changes. Each area's TurnManager picks the step up and places NPCs where their routes say they are at that step. A loop restart clears it and wakes Seth in the main scene.
- Steps from the catastrophe to the overrun on the world map: when the demons from [[the-maw]] reach the tile Seth stands on (2026-11-30, placeholder timing: 2 steps per tile from the Maw, +6; +30 on Stillbrook's tile). The tiles the demons have covered turn red, spreading out from the Maw; corrupted art for them is in [[post-mvp]]. See [[the-catastrophe]].

## Open questions
- Do NPCs and enemies also move between world-map tiles, and are they visible from the overworld?
- How big is one world-map tile at player level? (The base areas are 18x12 cells, a placeholder.)
- Should leaving a base area by its north, east or west edge go to the next world-map tile in that direction, instead of back to the same one?
- Base areas for the village and cave-entrance terrains (no such tiles without their own area yet; they use forest and mountains).
