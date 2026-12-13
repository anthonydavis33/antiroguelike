---
type: location
id: world-map
name: "World Map"
status: draft
kind: region
region: ""
factions_present: []
notable_characters: []
points_of_interest:
  - "[[starting-town]]"
  - "[[first-cave]]"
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
    - "Game/anti-roguelike/scenes/areas/world_map.tscn"
sources: [raw/gdd.md]
last_reviewed: 2026-12-13
---

# World Map

## Summary
The overworld: a fairly large world shown as an overview tileset. Every tile can be entered at player level. Travel rules are in [[world-map-travel]].

## Geography and layout
Not yet defined. The first playable needs at least [[starting-town]] and the cave tile ([[first-cave]]).

**Draft layout (2026-11-28)**, 14x7 tiles, in `scenes/areas/world_map.tscn` (laid out by `tools/build_world_map.gd`; edit the scene directly or in the Design Editor's World tab from now on, since running the tool again overwrites it). Stillbrook sits in the forest, mountains run along the north, and the cave tile is in the mountains 4 tiles from town (40 steps). A placeholder to make the first playable walkable, not a decided map.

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

**First tiles (draft — awaiting approval, 2026-11-28):** Pixellab `create_tiles_pro`, square top-down, 64px, flat `top-down` view, segmentation outlines, one call (15 generations), `13f8af38-3b31-46c7-8c16-afc9ce2220e6`. Four kinds, four variants each, in `world_tiles.png` (row = kind: 0 Stillbrook placeholder, 1 mountains, 2 pine forest, 3 cave entrance; column = variant). The world map is now playable (see [[world-map-travel]]). Seth is drawn at about half size on it, as a token, so the tile under him stays readable.

## Open questions
- Size of the world in world-map tiles?
- Where is [[the-maw]] on the map, and how far beyond the mountains?
