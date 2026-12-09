---
type: system
id: modular-characters
name: "Modular Characters"
status: draft
category: art
summary: "Characters are assembled from a shared body plus separate gear and clothing parts, so equipment shows on the sprite and NPCs can be built from parts."
rules:
  - "Main characters use a 64x64 canvas so gear layers line up."
  - "Equipped gear changes how the character looks."
  - "NPCs should be assembled with a builder from shared parts rather than all drawn individually."
  - "Characters face 4 directions."
inputs: ["base body", "equipped gear and clothing", "NPC part selections"]
outputs: ["composited character sprite"]
dependencies:
  - "[[art-style]]"
  - "[[inventory-and-equipment]]"
parameters: {}
godot_notes: "Layer body and gear sprites, then outline and light the composite. Swappable parts for NPCs and enemies: CharacterLook + parts.json (built 2026-12-08); see Implementation notes."
sources: [raw/notes/art-direction.md]
last_reviewed: 2026-12-09
---

# Modular Characters

## Summary
Witchbrook-style proportions make it easy to swap parts. Characters are built from a body plus separate gear and clothing layers. That makes equipment visible ([[inventory-and-equipment]]), and lets NPCs be put together with a builder instead of getting custom art each.

## Rules
- 64x64 canvas for main characters, so every part lines up ([[art-style]]).
- Gear and clothing are separate parts drawn over the body.
- NPCs come from a builder that mixes shared parts.
- 4 facing directions.

## Inputs and outputs
- **In:** a base body, equipped items, NPC part choices.
- **Out:** one composited, outlined, normal-mapped sprite.

## Dependencies
- [[art-style]] for size, proportions and outlines.
- [[inventory-and-equipment]] for what is equipped.

## Tuning parameters

## Implementation notes (Godot)
- Stack the parts as child sprites that share the same animation frame, or bake them into one texture when equipment changes.
- Outline after compositing (see [[art-style]]), so overlapping parts don't get internal outlines.
- **Pixellab:** `transfer_outfit` re-skins whole animation frames rather than producing separate gear layers. Pixellab's Equipment creator returns an item drawn on each frame you give it, which suits separate layers. Both need checking against our 4-direction 64x64 setup.

### Proposed approach: avoid animating every part (prototype 2026-11-27, not decided)
Rotating or bending bones (Godot `Skeleton2D` / `Bone2D`) smears small pixel sprites, so it doesn't suit this style. The proposal is a mix:
1. **The body is animated frame by frame,** with base clothes. These are the only full frames.
2. **Colour swaps for gear that sits on the body.** A mask marks a region (e.g. hands), and the `gear_recolor` shader repaints it with a 3-tone ramp that keeps the light and shadow. Bare hands, leather gloves and iron gauntlets are one set of frames. Masks can be made by script from each frame (the prototype finds hand pixels by skin colour below the neck).
3. **Attachment points for held and worn items.** A `Marker2D` (e.g. `HandR`) moves to the hand's position for each facing, and later each animation frame. The item is one sprite that only moves, so pixels stay crisp. When facing up or left, the marker draws behind the body. When facing down or right, a **hand overlay** redraws just the holding hand on top of the handle so it looks gripped.
4. **New frames only for big silhouette changes** (robes, plate armour), e.g. via Pixellab outfit transfer.

**Prototype in Godot:** `scripts/player/character_gear.gd`, `shaders/gear_recolor.gdshader`, and a placeholder torch in `art/items/torch.png`. In `scenes/sandbox.tscn`, G cycles gloves and H toggles the torch.

**Walk test (2026-11-27):** the approach works with animation. Seth has a 4-frame Pixellab walk (template `walking-4-frames`, 4 generations). `tools/build_sprite_data.py` finds the hands in every frame and writes per-frame hand masks plus a right-hand point to `art/characters/seth/sprites.json`. When a hand is hidden, it borrows the mirrored point from the opposite view. In Godot, each step slides one cell while playing the 4 frames. Gloves and the torch follow every frame, with no extra art.

Findings:
- Pixellab's plain template walk drifted from the approved idle: the satchel and strap vanished in some frames. **skeleton-v3 mode fixed it** (3 generations per direction instead of 1). Its frames come back on a 96x96 canvas, so they have to be cropped to 64x64 aligned to the idle sprite. Use skeleton-v3 for character animations.
- In side views the far hand swings in and out of sight, so the torch jumps between in front of and behind the body. That's realistic but busy; a held-item pose could fix it.
- A hand can be cut into pieces (e.g. by the satchel) or be tiny in a frame, and then gloves drop off for that frame. The script now joins skin pieces up to 2 px apart and accepts hands from 8 px (fixed 2026-11-27 for Seth's up-facing walk).
- Hand finding uses skin colour below the neck, so it would also catch a bare chest (the boxers look). That needs another rule, e.g. drawing hands in reserved colours.

### Swappable parts for NPCs and enemies (built 2026-12-08)
Owner (chat, 2026-12-08): one pitch per kind of character (e.g. a warrior skeleton), with **parts that can vary** (pants, pauldrons...) so each one looks a little different but is still clearly that kind, without a page per variation.
- **In a pitch:** under "What do they look like?", a **Base** (every one has it; it becomes `art.visual_description`), **Parts that can vary** (one line per slot, options split by `|`, first = default) and optionally **Never** ([character pitch template](../../templates/pitches/character-pitch.md)).
- **On the wiki page:** `art.parts`, a map of slot to options, e.g. `{legs: ["bare bones", "ragged pants"], bone colour: ["off-white", "yellowed"]}`. The linter checks it. Parts are looks only: something that changes how a character fights is a different kind with its own page; a part that only adds a number says so in the page text.
- **In Godot:** `art/characters/<id>/parts.json` lists the same slots and options. An option can be:
  - nothing (the default look);
  - a **layer**: its own `sprites.json` whose frames have the body's frame names (`idle_south`, `walk_east_2`, `attack_north_0`...), drawn over the body and following every frame. A frame it lacks falls back to its idle frame for that facing, so a part can start with 4 idle frames and get walk and attack frames later. `"behind": ["north"]` draws it behind the body for those facings (a shield on the back);
  - a **tint**: the body is multiplied by a colour (everything on it, sword included);
  - a **recolour** (2026-12-09): only the body's pale, low-saturation pixels (bones) are turned toward a colour, keeping their shading; saturated ones (rust, a sword) and outlines stay. Used for bone colour, so "grey" really goes grey (`scripts/player/recolour.gdshader`);
  - **wears**: how inspect names it ("It wears a single pauldron and a dented helmet.");
  - **drops**: an item id it drops when it dies, added to that character's loot. Since parts are picked by hand, its loot is still the same every loop.
- **Picking parts:** add a **CharacterLook** node as a child of the NPC (`scripts/player/character_look.gd`). The inspector shows a **Parts** group with a dropdown per slot, and the editor draws a preview of the character with the chosen parts. Each character's choice is saved in the scene, so it looks the same every loop ([[deterministic-world]]).
- **Art for a part:** generated with Pixellab from the kind's `visual_description` plus the part (equipment layers per frame), stored in `art/characters/<id>/parts/<slot>-<option>/`, drafts until approved ([[art-style]]).
- **Making part art (2026-12-09):** Pixellab's equipment tool (`character_equipment`): `make_item` draws a piece on the character's rotations, `dress_animation` puts it on each animation, and the outfit download has the bare body plus every item as its own layer, lined up. `tools/import_pixellab_outfit.py <outfit> <character folder> --slot bottoms=legs` cuts body and parts with the same window (96px, centred on the 64px figure, so a helmet fits above the head) and writes their `sprites.json`. Parts that cover little (thin legs) can come out faint or broken from some sides: check every facing and remake with a more explicit description.
- **Placing enemies:** `scenes/characters/skeleton.tscn` is a skeleton ready to drop into an area's `Actors` (RouteNPC + Look + RouteFollower): set its name/`npc_id`, draw its route, pick its parts and its loot.
- **First kind with parts: the [[skeleton]]** (legs, shoulders, head, bone colour). The three in [[first-cave]] each wear a different mix. Test: `tests/test_parts.gd` with placeholder pauldrons in `tests/fixtures/parts/` (not game art); screenshot `tests/capture_parts.gd`.

## Open questions
- **Animation with layered gear:** does the approach above (frame-by-frame body, colour swaps, attachment points) work for us? It still needs testing with a real walk animation. How many animations does each character need, and how do creatures work? The note leaves this for discussion. See [[open-questions]].
- Which parts are swappable (hair, face, hat, top, bottom, shoes, held item)?
- Do major story characters use the builder too, or get hand-made art?
