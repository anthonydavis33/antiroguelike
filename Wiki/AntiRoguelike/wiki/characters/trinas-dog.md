---
type: character
id: trinas-dog
name: "Trina's dog"
status: draft
role: quest target
quest_giver: false
faction: ""
home_location: "[[starting-town]]"
relationships:
  - character: "[[trina]]"
    nature: "her lost dog"
abilities: []
stats: {}
personality: "Happy."
arc: ""
voice_notes: ""
route_resource: "Game/anti-roguelike/data/routes/first_cave__trinas_dog.tres"
schedule:
  - step: 0
    location: "[[first-cave]]"
    activity: "lost in the back room of the cave"
vision: {}
weaknesses: []
loot: []
loop_knowledge: []
art:
  visual_description: "medium-sized short-haired black dog with green eyes, happy demeanour"
  pixellab_character_id: "82bdb5fc-6e50-4cac-848e-1de63dfe1106"
  asset_paths:
    - "Game/anti-roguelike/art/characters/trinas-dog/"
sources: [raw/notes/lost-dog.md, raw/quest-pitches/qp-trina-dog.md]
last_reviewed: 2026-11-28
---

# Trina's dog

## Summary
[[trina]]'s lost dog, found in [[first-cave]] during the [[lost-dog-quest]]. No name yet.

## Background
Lost in the cave outside Stillbrook.

## Personality
Happy.

## Relationships
- [[trina]], its owner.

## Abilities and stats
None defined. It can be killed, which fails the quest.

## Story arc
None.

## Dialogue/voice notes

## Daily route and loop knowledge
In the back room of the cave ([[first-cave]], cell 15,2) at the start of every loop; it stays put (chat 2026-11-28: "the dog in the back"). Once Seth interacts with it, it follows him back to Trina.

## Art notes
Visual description compiled from the note: a medium-sized, short-haired black dog with green eyes and a happy look. Animals may need a different Pixellab body type from the humanoid cast ([[art-style]]).
- **Sprite (draft — awaiting approval, 2026-11-28):** Pixellab `create_character`, pro, `body_type: quadruped`, `template: dog`, size 64, low top-down, styled on Seth.
- Walk: skeleton-v3 `walk-4-frames`, 4 directions, group `f9ea4d87-8908-4894-8f78-f2bd1b634947`. Its side walk is wider than 64px, so all its frames are on a **96x96** canvas (`--canvas 96`).

## Open questions
- Its name?
- Does it move before Seth finds it? (For now it stays in the back room.)
