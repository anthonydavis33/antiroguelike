---
type: location
id: starting-town
name: "Stillbrook"
status: draft
kind: town
region: "[[world-map]]"
factions_present: []
notable_characters:
  - "[[seth]]"
  - "[[veronica]]"
  - "[[trina]]"
points_of_interest:
  - name: "Seth and Veronica's house"
    description: "Small house just off the water; every loop starts in Seth's bed here."
connections:
  - "[[world-map]]"
danger_level: ""
art:
  tileset_description: "cozy fantasy pixel art ground for a mountain village: soft green mountain meadow grass, packed brown dirt path, worn grey cobblestone street with warm mortar, clear shallow mountain river water with a low earthy bank of rounded grey river stones; 32px tiles, low top-down"
  pixellab_tileset_id: "73119a62-2b6d-454d-8498-135b1158f8b5"
  asset_paths:
    - "Game/anti-roguelike/art/tilesets/stillbrook/ground/"
    - "Game/anti-roguelike/art/tilesets/stillbrook/objects/"
    - "Game/anti-roguelike/art/tilesets/stillbrook/walls/"
    - "Game/anti-roguelike/art/tilesets/stillbrook/stillbrook_ground.tres"
    - "Game/anti-roguelike/art/tilesets/stillbrook/stillbrook_terrain_paint.tres"
sources: [raw/gdd.md, raw/character-pitches/Pitch-Seth.md, raw/character-pitches/Pitch-Veronica.md]
last_reviewed: 2026-11-27
---

# Stillbrook

## Summary
A small mountain town beside a small, flowing river: home of Seth ([[seth]]) and his wife Veronica ([[veronica]]), and the player's start point. The first playable has two NPCs here: Veronica and [[trina]], the girl who lost her dog.

## Geography and layout
A mountain town next to a small flowing river (decided in chat 2026-11-27); Seth is a fisherman. Exits onto the [[world-map]]. Ground: grass, dirt paths, cobblestone streets, the river with stony banks. A stone well, pine and leafy trees, boulders.

## History

## Factions and people
- [[seth]] (Seth), a fisherman; well liked.
- [[veronica]] (Veronica), likes everyone in town.
- [[trina]], a 10-year-old girl who wanders town looking for her lost dog. Her parents also live here.

## Points of interest
- **Seth and Veronica's house:** small, just off the water. Every loop starts with Seth waking in his bed here; Veronica is cooking in the kitchen. She also tends flowers outside.

## Gameplay role
Start point for each loop, in Seth's bed ([[time-loop]]) and where the [[lost-dog-quest]] is given and turned in.

## Art notes
Ground tiles and objects: **approved by the owner as starting art** (2026-11-27, "good enough for a starting art"). The building kit (walls and shingle roof) is a **draft — awaiting approval**. Ground tiles are 32px; 2x2 tiles fill one 64px movement cell.
- **Ground** (Pixellab `create_topdown_tileset`, pro, 32px, low top-down, flat). Four chained sheets sharing exact grass, dirt and cobblestone tiles:
  - grass + dirt `73119a62-2b6d-454d-8498-135b1158f8b5`
  - grass + cobblestone `4d571c9e-d529-40b5-b5fa-9793f4f74b12`
  - grass + water (stony bank) `56cb4a4b-d69d-4ec1-a848-4166ba5e5289`
  - dirt + cobblestone `90947089-f8e8-46bc-93bb-84f8c9a3df1b`
  - Base tiles for chaining more terrains: grass `d084ebf6-e871-46fc-96fe-82480b2206bc`, dirt `d0d19fbc-acb0-4dd4-9142-9970ff887bb1`, cobblestone `b223b6bf-99f0-4adf-89c8-999efafc228d`, water `b78273ef-cc9b-4eaf-a10c-8273d33ab7dc`.
  - No sheet joins water to dirt or cobblestone: keep grass between them.
- **Objects** (`create_map_object`, low top-down): well `7f952761-6669-4e02-ab5d-ba6e953397c9`, pine tree `7dd92f4f-963d-4aca-8597-146155dccb0f`, leafy tree `0dc117d9-1e5f-43a8-834b-e0996181dee8`, boulders `0c0f45f2-e622-4766-baa9-ab524788fa0e`, pebbles `aef0decb-5330-4011-8888-368c629f9f0d` (weak; the river bank already has stones).
- **Buildings** (`create_building_kit`, square top-down, 32px, materials layout, `wall_tiles` 3, `tile_view_angle` 90 so the floor is a true 32x32 square, `wall_angle` 48.6, gable roof): grey fieldstone walls with warm mortar and a timber top beam, warm plank floor, **wooden shingle roof** (decided 2026-11-27). `6e521e70-ee69-43a3-993a-20eae08128e8`. 80 pieces on 52x124 canvases; roles and anchor in `walls/kit.json`. Wired into Godot with `BuildingBuilder` (paint floors and doors; walls, doors and roofs are built for you). It replaces an earlier kit (`8573e5ff-124e-438b-9533-9cc4ccd88793`) whose floor was squashed to 32x24 and whose roof was stone.


## Open questions
