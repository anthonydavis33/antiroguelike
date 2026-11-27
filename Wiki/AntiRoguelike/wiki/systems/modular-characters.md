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
godot_notes: "Layer body and gear sprites, then outline and light the composite; see Implementation notes."
sources: [raw/notes/art-direction.md]
last_reviewed: 2026-11-27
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

## Open questions
- **Animation with layered gear:** every gear piece needs a frame for every animation and direction. How many animations does each character need, and how do creatures work? The note leaves this for discussion. See [[open-questions]].
- Which parts are swappable (hair, face, hat, top, bottom, shoes, held item)?
- Do major story characters use the builder too, or get hand-made art?
