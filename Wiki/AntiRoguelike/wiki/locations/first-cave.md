---
type: location
id: first-cave
name: "The Cave (first playable)"
status: draft
kind: dungeon
region: "[[world-map]]"
factions_present: []
notable_characters:
  - "[[trinas-dog]]"
  - "[[skeleton]]"
points_of_interest: []
connections:
  - "[[world-map]]"
danger_level: ""
art:
  tileset_description: "cave floor of packed brown earth with small scattered stones; solid dark grey-brown cave rock wall mass, rough craggy rock top, rough rock cliff face; 32px tiles, low top-down"
  pixellab_tileset_id: "96394b47-f8ac-4507-8c18-e52e40579dd9"
  asset_paths:
    - "Game/anti-roguelike/art/tilesets/cave/ground/"
    - "Game/anti-roguelike/art/tilesets/cave/objects/"
    - "Game/anti-roguelike/art/tilesets/cave/cave_ground.tres"
    - "Game/anti-roguelike/art/tilesets/cave/cave_terrain_paint.tres"
    - "Game/anti-roguelike/scenes/areas/first_cave.tscn"
sources: [raw/gdd.md, raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md]
last_reviewed: 2026-11-28
---

# The Cave (first playable)

## Summary
A cave tile on the [[world-map]]. The player finds the tile, enters the cave at player level, fights monsters, and finds the lost dog ([[lost-dog-quest]]).

## Geography and layout
**Draft layout (2026-11-28)**, 20x13 cells, in `scenes/areas/first_cave.tscn`. You enter from the south through a short tunnel lined with two torches. It opens into a middle passage, which leads to a left chamber and, to the north-east, the back room where the dog waits. Stalagmites, bones and torches decorate it. Rock, stalagmites and torches block movement. The layout came from `tools/build_first_cave.gd`; edit the scene directly from now on (running the tool again overwrites it).

**Way out (2026-11-28):** walk down off the bottom of the entrance tunnel (three yellow placeholder arrows, an `AreaExit` node) to reach the [[world-map]], standing on the cave tile. Coming in from the world map puts Seth back at the tunnel mouth.

**Planned exit (owner, 2026-11-28):** proper cave exits come later. Light coming in from the entrance should guide the player out of the cave mouth. This waits until normal maps and lighting are set up ([[art-style]]); the yellow arrows are placeholders until then.

## History

## Factions and people
Melee [[skeleton]]s, the first enemy built. Their routes and drops are fixed ([[deterministic-world]]). The draft has **three**, on placeholder patrols (`data/routes/first_cave__skeleton_1.tres` to `_3`): a loop round the left chamber, back and forth along the middle passage, and a loop through the back room past the dog. They don't fight yet.

## Points of interest
- [[trinas-dog]], the lost dog, in the back room.

## Gameplay role
First [[combat]] space. Shows off learnable enemy patterns and fixed loot on the second loop.

## Art notes
**Draft — awaiting approval** (2026-11-28).
- **Ground:** Pixellab `create_topdown_tileset`, pro, 32px, low top-down, floor + rock with a low cliff (`transition_size` 0.25), `96394b47-f8ac-4507-8c18-e52e40579dd9`. Painted with the same dual-grid setup as Stillbrook (paint 0 = floor, 1 = rock); rock is listed in the Ground layer's `blocked_terrains`.
- **Props** (`create_map_object`, low top-down): bones `d7160145-1ef1-4d46-a678-004e3a3780f0`, stalagmites `298b713d-29e0-48da-85a4-61a70955b593`, standing torch `f398b47d-48dc-49d4-8813-e43992322aad` (gives off warm light). Two tries at a cave-exit prop (a daylight patch, then stone stairs) came out unusable, so the way out is just the tunnel at the bottom edge.
- **Mood:** a dark tint (`CanvasModulate`), warm torch lights, and a dim lantern light on Seth.

## Open questions
- How many skeletons, and where? (Draft: three on placeholder patrols; redraw them with the Route Editor.)
