---
type: location
id: the-maw
name: "The Maw"
status: draft
kind: ""
region: "[[world-map]]"
factions_present: []
notable_characters: []
points_of_interest: []
connections: []
danger_level: ""
art:
  tileset_description: ""
  pixellab_tileset_id: ""
  asset_paths: []
sources: [raw/gdd.md]
last_reviewed: 2026-11-30
---

# The Maw

## Summary
Where [[the-catastrophe]] happens. Mages inside the Maw open a doorway to hell, and demons pour out across the world. Stopping that moment is what the player is ultimately trying to do.

## Geography and layout
Beyond the mountains, so it is hard to reach. Nothing else is known yet.

## History

## Factions and people
Mages work inside it. Who they are is not yet defined.

## Points of interest

## Gameplay role
- The goal the loops build toward: reach the Maw and stop the doorway being opened ([[broken-time]]).
- Distance from the Maw sets how long the player survives after the catastrophe: the further away, the longer until the demons arrive ([[time-loop]]). The demons come from the Maw's direction, so they also point the way to it ([[the-catastrophe]]).

## In Godot (2026-11-30)
- `data/world/maw_front.tres` (`MawFront`) holds the Maw's world-map tile, how fast the demons spread, and each area's tile. **All placeholders:** the Maw sits at tile (9, -3), beyond the northern mountains and off the drawn [[world-map]]; the demons cover 2 steps per tile (walking distance, no diagonals), reach the player 6 steps after reaching their tile, and overrun them 10 steps later.
- Each area at player level takes its demon timing from it; on the world map the overrun follows the tile Seth stands on. Details in [[the-catastrophe]].
- When the real Maw is placed, update `maw_cell` (and `area_tiles` when areas move or are added; a test checks they match the world map).

## Art notes

## Open questions
- What kind of place is it (a cave, a crater, a fortress)?
- Who are the mages, and are they a faction?
- How far is it from [[starting-town]], in world-map tiles? (Placeholder: 12 tiles, north-east.)
