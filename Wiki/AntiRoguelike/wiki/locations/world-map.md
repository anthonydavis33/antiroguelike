---
type: location
id: world-map
name: "World Map"
status: draft
kind: region
region: ""
factions_present: []
notable_characters: []
points_of_interest: []
connections:
  - "[[starting-town]]"
  - "[[first-cave]]"
danger_level: ""
art:
  tileset_description: "64px top-down world map tiles: small mountain village with shingle roofs by a river; rocky snow-capped mountains; dense pine forest; rocky mountain with a dark cave entrance"
  pixellab_tileset_id: "13f8af38-3b31-46c7-8c16-afc9ce2220e6"
  asset_paths:
    - "Game/anti-roguelike/art/tilesets/world/world_tiles.png"
    - "Game/anti-roguelike/art/tilesets/world/world_tiles.tres"
    - "Game/anti-roguelike/scenes/areas/world_map_sample.tscn"
sources: [raw/gdd.md]
last_reviewed: 2026-11-28
---

# World Map

## Summary
The overworld: a fairly large world shown as an overview tileset. Every tile can be entered at player level. Travel rules are in [[world-map-travel]].

## Geography and layout
Not yet defined. The first playable needs at least [[starting-town]] and the cave tile ([[first-cave]]).

## History

## Factions and people
The GDD plans towns, bandits, political problems and deity problems, but none are defined yet.

## Points of interest
- [[starting-town]]
- [[first-cave]]

## Gameplay role
Lets the player cross distance cheaply within the [[time-loop]] budget.

## Art notes
Needs an overview tileset, separate from the player-level tilesets.

**First tiles (draft — awaiting approval, 2026-11-28):** Pixellab `create_tiles_pro`, square top-down, 64px, flat `top-down` view, segmentation outlines, one call (15 generations), `13f8af38-3b31-46c7-8c16-afc9ce2220e6`. Four kinds, four variants each, in `world_tiles.png` (row = kind: 0 Stillbrook placeholder, 1 mountains, 2 pine forest, 3 cave entrance; column = variant). `scenes/areas/world_map_sample.tscn` is a small example map, not a decided layout. Moving on the world map isn't built yet.

## Open questions
- Size of the world in world-map tiles?
- Where is [[the-maw]] on the map, and how far beyond the mountains?
