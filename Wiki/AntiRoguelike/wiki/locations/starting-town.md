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
  - name: "Town hall"
    description: "North-west corner, a road down to the well."
  - name: "General store"
    description: "North of the main road, between the town hall and the river."
  - name: "The well"
    description: "In a round cobblestone square on the west side of town."
  - name: "The dock"
    description: "A wooden fishing pier on the river, next to Seth's house."
  - name: "House 1"
    description: "South-west house on the main road: Trina's family's home."
  - name: "House 2, House 3"
    description: "Along the south side of the main road. No residents yet."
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
    - "Game/anti-roguelike/art/tilesets/stillbrook/objects/dock.png"
    - "Game/anti-roguelike/scenes/areas/stillbrook.tscn"
sources: [raw/gdd.md, raw/character-pitches/Pitch-Seth.md, raw/character-pitches/Pitch-Veronica.md]
last_reviewed: 2026-11-29
---

# Stillbrook

## Summary
A small mountain town beside a small, flowing river: home of Seth ([[seth]]) and his wife Veronica ([[veronica]]), and the player's start point. The first playable has two NPCs here: Veronica and [[trina]], the girl who lost her dog.

## Geography and layout
A mountain town next to a small flowing river (decided in chat 2026-11-27); Seth is a fisherman. Exits onto the [[world-map]]. Ground: grass, dirt paths, cobblestone streets, the river with stony banks. A stone well, pine and leafy trees, boulders.

**Draft layout (2026-11-28)**, from the owner's rough sketch (shared in chat). 38x23 cells, in `scenes/areas/stillbrook.tscn`:
- The river runs along the north edge, narrow in the west and widening to the east.
- **Town hall** in the north-west corner. A cobblestone road runs south from its door to the **well**, in a round cobblestone square on the west side.
- The **main road** runs east from the well square, then bends south and leaves town at the bottom edge: that is the way to the [[world-map]] (yellow placeholder arrows).
- The **general store** stands north of the main road, west of centre.
- **Seth and Veronica's house** is east of centre, near the river. It is L-shaped like the sketch: a long room along the north (Seth's bed in the north-east corner, where each loop starts), the kitchen in the west wing, and the front door in the notch, facing south.
- A wooden **dock** reaches into the river just west of Seth's house. Seth can walk out on it.
- **House 1, House 2 and House 3** line the south side of the main road. Their doors face north, onto the road; the dirt path shows where each door is under the roof (kept, owner 2026-11-28).
- **House 1** (the south-west one) is Trina's family's home ([[trina]]). Houses 2 and 3 have no residents yet; they get filled in once the core loop is finished.
- **Seth and Veronica's house** placement confirmed by the owner (2026-11-28).
- The places are **representational for now**: the town hall, store and houses are empty rooms, to be defined later.
- Dirt footpaths join each door, and the dock, to the roads. Trees are thick along the west, east and south edges (the town sits in the forest on the world map) and sparse in town.

Laid out by `tools/build_stillbrook.gd`; edit the scene directly from now on, since running the tool again overwrites it (and the two routes below).

## History

## Factions and people
- [[seth]] (Seth), a fisherman; well liked.
- [[veronica]] (Veronica), likes everyone in town.
- [[trina]], a 10-year-old girl who wanders town looking for her lost dog. Her parents also live here.

## Points of interest
- **Seth and Veronica's house:** small, just off the water. Every loop starts with Seth waking in his bed here; Veronica is cooking in the kitchen. She also tends flowers outside.

## Gameplay role
Start point for each loop, in Seth's bed ([[time-loop]]) and where the [[lost-dog-quest]] is given and turned in.

**In Godot (2026-11-28):** `scenes/areas/stillbrook.tscn` is now the main scene (F5): every loop wakes Seth in his bed here. Entering Stillbrook from the world map puts him on the south road. Veronica and Trina walk placeholder routes (`data/routes/stillbrook__veronica.tres`, `stillbrook__trina.tres`): Veronica starts in the kitchen, goes to the general store, stops by the well and comes home; Trina circles the well square. Redraw them with the Route Editor. The old sandbox (`scenes/sandbox.tscn`) is kept as a test scene.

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
- **Dock** (draft — awaiting approval, 2026-11-28): `create_map_object`, 128x256, low top-down, environment prefix + "small wooden fishing pier seen from above, weathered warm-brown planks, round posts, a coiled rope". `94e69413-713f-4c9a-b662-24e08d5f459b`. It covers 2x4 cells of water; those cells are made walkable with the ground's `walkable_cells`.


## Seth's house inside (2026-11-29)
Furnished and lit (draft art — awaiting approval). Pixellab `create_map_object`, low top-down, medium detail, environment prefix; each has a normal map (`_n.png`). Files in `Game/anti-roguelike/art/props/house/`, scenes in `scenes/props/house/`, placed by `tools/furnish_seths_house.py` on cells off Veronica's route:
- **Bed** (31,8)–(31,9), Seth wakes on it: `c3d3456e-0f04-43ba-8c5b-a290690ffe8a`.
- **Wardrobe** (32,8), blocks the way; Seth dresses at (32,9): `a495080b-6438-43cd-81be-1cfba8bf8989`.
- **Rug** (29,8)–(30,8): `910780ae-b8fd-44f6-88f8-6b1b02205791`.
- **Window** on the north wall above the rug: `90a1b847-1cfd-4303-a39e-85cdf134fbda`.
- **Stove counter** (26,11): `8422e06f-908a-40f5-9821-f798fc81ea0b`. **Kitchen table** (28,11): `f000f6e4-b9b4-4273-9989-80e27f4aad21`. **Plant** (32,10): `04d5d266-ef31-4cab-94dd-4c12222032e2`.
- **Light:** inside, the area dims (InteriorLighting) and three lights come on: morning sun through the window falling across the rug (SunBeam), the stove's warm glow, and a soft fill. Outside is plain daylight. The house's floors and roof show again (the Buildings node had been hidden in the editor).

## Open questions
- Who lives in Houses 2 and 3, and what's inside the town hall and the general store? (Later, after the core loop.)
