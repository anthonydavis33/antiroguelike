---
type: system
id: art-style
name: "Art Style Guide"
status: draft
category: art
summary: "Cozy, saturated 3/4 top-down pixel art: Witchbrook-like character proportions with Eastward-like normal-mapped lighting."
rules:
  - "Camera is a straight 3/4 top-down view (like Eastward), aligned to the up/down/left/right grid; no diagonal or isometric angle."
  - "Main characters use a 64x64 canvas wherever possible, so equipped gear can change their look."
  - "Every character faces only 4 directions: up, down, left, right."
  - "Characters are about 3 heads tall."
  - "Readability order: gear and clothing silhouette first, then the eyes."
  - "2-3 tones per material."
  - "Mood is cozy with some saturation; the palette is not limited, but must stay cohesive."
  - "Environments carry a little less detail than characters but stay readable."
  - "No pure-black outlines, no neon colours, no heavy dithering."
inputs: ["reference images", "character visual_description fields"]
outputs: ["Pixellab prompt prefix and settings", "art review criteria"]
dependencies:
  - "[[dusk-lighting]]"
  - "[[modular-characters]]"
parameters: {character_canvas_px: 64, figure_height_heads: 3, directions: 4, tones_per_material: "2-3", tile_size_px: 32}
godot_notes: "Sprites get normal maps (Pixellab create_normal_map, OpenGL convention) through CanvasTexture so 2D lights can shade them; see Implementation notes."
sources: [raw/notes/art-direction.md, raw/gdd.md]
last_reviewed: 2026-11-29
---

# Art Style Guide

## Summary
The look combines two references. **Witchbrook** gives the character proportions, which make customisation easy, and the cozy environments. **Eastward** gives the lighting, saturation, colour choices and depth: normals packed into the sprites make the 2D world feel 3D. The reference images and notes are in `raw/notes/art-direction.md`.

## Rules

### Camera and scale
- **Straight 3/4 top-down**, like Eastward, lined up with the up/down/left/right grid. Witchbrook's environments are a reference for mood and detail, not for their diagonal camera. (Decided 2026-11-27.)
- Main characters stay on a **64x64** canvas as much as possible so equipped gear can change their look ([[modular-characters]]).
- Tile sizes may vary.
- Every character and creature faces only **up, down, left and right**, matching the movement grid ([[turn-and-step-system]]).

### Characters
- About **3 heads tall**, close to the Witchbrook references. (Decided 2026-11-27; the note first said 4.)
- Readability first comes from the **gear and clothing silhouette**. Second come the **eyes**, when the face is visible; they are the most expressive feature and can be animated.

### Outlines
- No pure-black outlines.
- Outlines will probably come from a **shader**, not be drawn into each sprite. Gear is drawn separately from the body and animated, so silhouettes will overlap often. To be worked out (see Open questions).
- If the shader outline works, it also helps characters stand out from the environment.

### Shading and light
- 2-3 tones per material.
- Light comes from **normal maps** and the engine's lights, not only from shading painted into the sprite. The light direction shifts slowly as steps are used ([[dusk-lighting]]).
- Dithering: light use could be a nice touch, but no heavy dithering.

### Colour
- Cozy, with some saturation (Eastward's saturation and colour choices).
- No fixed palette, but everything must feel cohesive.
- No neon colours.

### Environment
- A little less detail than characters, but still readable.
- Depth comes from normal maps and engine shadows.
- No full day cycle; the world leans toward dusk as the loop runs out ([[dusk-lighting]]).

### UI
- Not decided yet.

## Inputs and outputs
- **In:** the reference images, and each character page's `art.visual_description`.
- **Out:** the shared Pixellab prompt prefix and settings below, and the checklist for reviewing generated art.

## Dependencies
- [[dusk-lighting]] for the lighting model.
- [[modular-characters]] for how characters are assembled from parts.

## Tuning parameters
- `character_canvas_px`: 64
- `figure_height_heads`: 3
- `directions`: 4
- `tones_per_material`: 2-3
- `tile_size_px`: **32 for ground tiles (draft)**, so 2x2 tiles fill one 64px movement cell. Objects use their own canvas (a well is 64x80, a pine 64x112).

## Pixellab prompt and settings (draft)
Every character prompt is **this prefix + the character's `art.visual_description`** (CLAUDE.md §8):

> cozy fantasy pixel art, 3/4 top-down view, about 3 heads tall, clear clothing and gear silhouette, readable eyes, dark coloured outline (not black), 2-3 tones per material, warm saturated but cohesive colours, no neon, minimal dithering

Settings to start from (Pixellab's style options are soft hints):
- `size`: 64. `view`: "low top-down" (the classic ~20° 3/4 RPG camera).
- Tilesets: Pixellab's top-down tileset tools (`create_topdown_tileset`, `create_tiles_pro`), not the isometric ones.
- `outline`: "single color outline", not "single color black outline".
- `detail`: "medium detail" for characters. Environments go one step lower.
- **Directions:** `mode: "standard"` with `n_directions: 4` gives the 4 directions directly. `mode: "v3"` draws in more detail but always makes 8 directions from text; we would keep 4 of them.
- **Style anchor:** once one sprite is approved, pass it as the style reference (`style_image`) for later characters, so the whole cast matches.
- **Normals:** run `create_normal_map` (OpenGL convention, `kind: "character"`) on each approved sprite and each animation frame.

These are a starting point. Tune them after the first test sprite.

### Style tests (2026-11-27, draft — awaiting approval)
Both tests used the prefix above and the same villager description: chestnut hair, rust jacket, cream shirt, satchel, olive trousers, boots. They are kept in Pixellab only; nothing has been added to `Game/`.

| Test | Pixellab id | Settings | Result |
|---|---|---|---|
| A | `21c7f180-67ed-47e9-be2d-15a4b734acbf` | v3, size 64, single color outline, medium detail (2 generations) | Rich detail and warm colour, about 3 heads tall. The figure fills the whole canvas (~62 px), leaving no room for hats or raised weapons. Mostly one orange-brown hue. Outline is pure black. |
| B | `af07f643-0342-4714-83be-30357f822184` | standard, 4 directions, size 48, cartoon proportions, medium shading (1 generation) | Cleaner and simpler, closer to Witchbrook's readability, but flatter. ~49 px tall on a 68x68 canvas, not 64. Dropped the jacket. Outline is near-black (#080403). |

Lessons:
- Pixellab ignores "not black" for outlines. Outline colour will need to be recoloured afterwards, or come from the outline shader.
- v3 at size 64 fills the canvas. To leave headroom, ask for a smaller size or plan a larger canvas.

**Chosen direction (repo owner, 2026-11-27): test A.** Its angle and saturation are right. (Superseded below: use pro mode styled on the approved reference.) The black outline is still wrong and has to be fixed by recolouring or by the outline shader. Test A is the style reference until a real cast member is approved.

**Seth tests (2026-11-27, draft — awaiting approval).** Same prompt prefix + [[seth]]'s `visual_description`:

| Test | Pixellab id | Settings | Result |
|---|---|---|---|
| Seth V | `5d5c7311-3641-4306-848d-8f19275c9efd` | v3, size 64, same settings as A (2 generations) | Drifted from A: more realistic and lanky, smaller head (closer to 3.5 heads), stern face, darker plaid with navy outlines. Same settings do **not** reliably give the same style. |
| Seth P | `ea79bb31-9503-444e-8501-107977b5be84` | pro, size 64, `style_character_id` = test A (10 generations) | Closely matches A: proportions, shading, warmth. Correct beard, blue eyes, green plaid, khaki. It also copied A's satchel and boots, which aren't in the description. Fills the canvas (~61 px). Almost no pure black (3 px); outlines are near-black. |

Lesson: to keep the cast consistent, generate in **pro mode with `style_character_id`** pointing at the approved style reference. v3 alone drifts between characters.

**Approved style reference (2026-11-27): Seth P** (`ea79bb31-9503-444e-8501-107977b5be84`, [[seth]]). Every new character uses `mode: "pro"`, `size: 64`, `view: "low top-down"`, `style_character_id: "ea79bb31-9503-444e-8501-107977b5be84"`, with the prompt prefix + the character's `visual_description`. Pro costs 10 generations per character. The outline colour fix is still to do.

**Cast (2026-11-28, drafts):** Veronica, Trina, the skeleton and Trina's dog were made this way and match Seth well. Lesson: the style reference also copies Seth's **satchel and strap** onto characters who shouldn't have one; add "no bag, no satchel, no strap" to the prompt. It also makes every figure fill the canvas, so a child comes out as tall as an adult. Fix for a child (Trina, 2026-11-28): pro at **size 48**, with Seth's south sprite scaled to 48px as `style_image`, then placed at the bottom centre of a 64px cell by the importer. The figure is ~45px, about 3/4 of an adult, and still matches the cast. Animals: `body_type: quadruped` with `template: dog` works in pro mode with the style reference.

**Animations:** use `animate_character` in **skeleton-v3** mode with a template clip (e.g. `walking-4-frames`), 3 generations per direction. It keeps the character's details, where plain template mode dropped the satchel. Frames come back 96x96; crop them to 64x64 aligned to the idle sprite. `tools/import_pixellab_character.py` does this for NPCs (idle + walk + `sprites.json`); pass `--canvas 96` for wide animals. Ask for only the 4 grid directions (`directions`), or it animates all 8 at double the cost.

## Implementation notes (Godot)
- **Ground tiles (2026-11-27):** `create_topdown_tileset` in pro mode, 32px, `view: "low top-down"`, flat, `boundary_amplitude` 0.1-0.15. Prompts carry the environment prefix "cozy fantasy pixel art, warm saturated but cohesive colours, 2-3 tones, minimal dithering, no neon". Chain sheets with base tile ids so shared terrains match exactly. 15 generations per sheet.
- **Painting maps (dual grid):** Godot's own terrain painter picks the wrong edge tiles with Pixellab's corner (Wang) sheets, leaving scalloped edges. Instead you paint plain terrain squares on a `TerrainPaint` layer, and `GroundAutotiler` (`scripts/world/ground_autotiler.gd`) draws the matching tiles half a tile offset, live in the editor. Regenerate the tile sets with `tools/build_tilesets.gd` after changing a sheet.
- **Buildings:** `create_building_kit`, square top-down, materials layout, `tile_view_angle` 90 (square floor matching the 32px ground grid; the default squashes it to 32x24), `wall_angle` 48.6 (24px per storey), `wall_tiles` 3 (72px walls, taller than a character). Pieces share a 52x124 canvas; `walls/kit.json` records each role's piece and the floor anchor. `BuildingBuilder` (`scripts/world/building_builder.gd`) builds houses from painted 64px floor/door cells: walls sort with the player, the roof fades and the front wall turns see-through when the player is inside, and walls block movement except at doors.
- **NPC sprites:** `RouteNPC.sprite_data_path` points at a character's `sprites.json`; the NPC shows its idle sprite and plays its walk while moving.
- **Cave ground:** `create_topdown_tileset` pro, 32px, floor + rock with `transition_size` 0.25 (a low cliff). `GroundAutotiler.blocked_terrains` makes rock (and Stillbrook's water, if set) block movement.
- **World map tiles:** `create_tiles_pro`, square top-down, 64px, `tile_view: top-down`, `outline_mode: segmentation`, 4 kinds x 4 variants in one call.
- **Solid props:** prop scenes in the group `solid` (well, trees, boulders, stalagmites, torches) block the cell their base stands on.
- **Objects:** `create_map_object`, low top-down, single colour outline, medium shading. Each has a prop scene in `scenes/props/` with its origin at its base, for y-sorting.
- Give each sprite a `CanvasTexture` with its diffuse and normal map, and light the scene with `DirectionalLight2D` / `PointLight2D`. That gives the Eastward-like depth.
- Outlines on layered characters: composite the body and gear layers first, then outline the combined result, so overlapping parts don't get internal lines. Options include rendering each character into a `SubViewport` or using a canvas-group shader. Prototype this before committing to a method.

## Normal maps in practice (2026-11-29)
- `tools/normal_maps.py gifs` turns a character's finished 64x64 frames into one animated GIF per facing; Pixellab `create_normal_map` (lite, kind character, 0.1 generation per GIF) returns a strip; `split` saves `<frame>_n.png` next to each frame. Props: `create_normal_map` on the object id, then `single`. Building kit pieces went through as three GIFs (kind topdown).
- In Godot, `LitTexture.load_lit` (used by CharacterSprites and BuildingBuilder) pairs a PNG with its `_n.png` as a CanvasTexture; prop scenes use a CanvasTexture directly.
- **Floors skip their normal map:** the kit floor's map bevelled every 32px tile into a pyramid under lights.
- Normals only show where there are lights (inside Seth's house for now).
- Done so far: Seth (dressed, boxers, kiss), Veronica, Seth's house furniture, the building kit. Not yet: Trina, the dog, skeletons, ground tiles, trees and other outdoor props.

## Open questions
- **Outline method:** shader on the combined sprite, or drawn outlines with a fallback?
- **UI style:** not decided.
