---
type: system
id: dusk-lighting
name: "Dusk Lighting"
status: draft
category: presentation
summary: "Normal-mapped lighting that slowly shifts toward dusk as steps are used, telling the player time is running out."
rules:
  - "Sprites and tiles are lit by engine lights through normal maps."
  - "The light direction shifts subtly as steps are used."
  - "There is no full day cycle; the scene leans toward dusk as the step budget runs out."
inputs: ["steps used", "step budget"]
outputs: ["light direction", "light colour and mood"]
dependencies:
  - "[[time-loop]]"
  - "[[turn-and-step-system]]"
  - "[[art-style]]"
parameters: {start_light_angle: "", end_light_angle: "", start_colour: "", dusk_colour: ""}
godot_notes: "Drive a DirectionalLight2D (rotation, colour, energy) from steps_used / step_budget; sprites use CanvasTexture normal maps."
sources: [raw/notes/art-direction.md]
last_reviewed: 2026-11-29
---

# Dusk Lighting

## Summary
The lighting doubles as a clock. As the player uses up steps in a loop ([[time-loop]]), the light slowly changes direction and the scene moves toward dusk. That tells the player time is running out without a UI counter. It relies on normal-mapped sprites ([[art-style]]).

## Rules
- All sprites and tiles carry normal maps and are lit by the engine.
- The light direction shifts subtly as steps are used.
- No full day/night cycle: only a slow lean toward dusk as the loop nears [[the-catastrophe]].

## Inputs and outputs
- **In:** steps used so far and the step budget ([[turn-and-step-system]], [[time-loop]]).
- **Out:** light direction, colour and mood.

## Dependencies
- [[time-loop]] and [[turn-and-step-system]] provide the step count.
- [[art-style]] defines normal maps and the overall look.

## Tuning parameters
Start and end light angle, start colour and dusk colour. None decided.

## Implementation notes (Godot)
Each world turn, compute `t = steps_used / step_budget` and interpolate a `DirectionalLight2D`'s rotation, colour and energy (or use a `Gradient` / `Curve`). Normal maps come from Pixellab's `create_normal_map`, OpenGL convention, assigned through `CanvasTexture`.

### Built so far (2026-11-29)
Only indoor light, not the dusk shift yet: `InteriorLighting` dims the area's CanvasModulate inside a building and fades in that house's lights (Seth's house: sun through the window as a slanted beam, `SunBeam`; the stove's glow; a soft fill). Outside stays white daylight (reddened after the catastrophe).

## Open questions
- Is the change linear, or does it speed up near the end?
- What happens to the light between the catastrophe and the demon overrun?
- Do interiors and caves (e.g. [[first-cave]]) also show the dusk shift?
