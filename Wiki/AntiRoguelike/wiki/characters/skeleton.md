---
type: character
id: skeleton
name: "Skeleton"
status: draft
role: enemy
faction: ""
home_location: "[[first-cave]]"
relationships: []
abilities: ["melee"]
stats: {}
personality: "None."
arc: "None."
voice_notes: "No voice."
route_resource: ""
schedule: []
vision: {}
weaknesses: ["bludgeoning"]
loot: []
loop_knowledge:
  - unlock: "walking path"
    how: "observe it"
  - unlock: "weakness to bludgeoning"
    how: "hit it with a bludgeoning weapon"
  - unlock: "HP, attack and defence"
    how: "fight it"
art:
  visual_description: ""
  pixellab_character_id: ""
  asset_paths: []
sources: [raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md]
last_reviewed: 2026-11-27
---

# Skeleton

## Summary
A basic enemy, probably just called "skeleton". Several kinds are planned (melee, ranged, magic); the **melee** skeleton is built first, for the first playable in [[first-cave]].

## Background
Lives in many places: caves, cemeteries.

## Personality
None. It walks the path laid out for it and nothing else.

## Relationships
None.

## Abilities and stats
- Melee only for the first playable ([[combat]]).
- **Weak to bludgeoning.**
- No numbers yet.

## Story arc
None; no connection to the broken time.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
Walks a hand-made path ([[deterministic-world]]); draw it with the Route Editor and link it in `route_resource`. Over loops the player learns its path, its weakness to bludgeoning, HP, attack and defence.

## Art notes
Mostly bones, maybe some tattered clothing. Variety comes from colour variations and a few swappable parts, so skeletons can look different from each other ([[modular-characters]]). No `visual_description` written yet.

## Open questions
- Stats for the melee skeleton (HP, defence, dodge, damage)?
- Vision cone size?
- What does it drop?
- A canonical `visual_description` for Pixellab, and which parts vary.
