---
type: character
id: hollow-stalker
name: "Hollow stalker"
status: draft
role: enemy
quest_giver: false
faction: ""
home_location: ""
relationships: []
abilities: ["melee"]
stats: {}
personality: ""
arc: ""
voice_notes: ""
route_resource: ""
schedule: []
vision: {}
weaknesses: ["lightning"]
loot: []
loop_knowledge:
  - unlock: "HP, attack and defence"
    how: "fight it"
  - unlock: "weaknesses and immunities"
    how: "hit it with that damage type"
art:
  visual_description: "gaunt shadow demon, tall hunched creature of dark grey smoky flesh, very long thin pale grey limbs, long clawed fingers, small head hanging forward with two glowing pale cyan eyes, wisps of shadow trailing off its back, arcane abomination, no clothes"
  pixellab_character_id: "6fd68188-910e-416f-958f-358e038b0ac9"
  asset_paths:
    - "Game/anti-roguelike/art/characters/hollow-stalker/"
  parts: {}
sources: [raw/notes/art-direction.md]
last_reviewed: 2026-11-30
---

# Hollow stalker

## Summary
Gaunt, long-limbed shadow demon with glowing eyes; hard to hit. One of the demons that pour out of [[the-maw]] at [[the-catastrophe]] (see [[time-loop]]).

## Background
The owner's art direction (`raw/notes/art-direction.md`, "Demon art", 2026-11-30): demons are **elemental types, pure magic and arcane abominations**. This one is drawn from the third reference: a gaunt, long-limbed shadow creature with glowing eyes. Its name is a working name, not from a raw note.

## Personality
None known.

## Relationships
None.

## Abilities and stats
- Hunts: it has no route. From the moment it appears it always knows where its prey is (Seth, or another character near him) and takes the shortest way there; next to its prey, it attacks ([[combat]]). Once its prey is dead it hunts Seth.
- **Draft numbers in Godot** (`data/combat/hollow_stalker.tres`, placeholders): 9 HP, defence 0, dodge 25%, crit 10%, "claws" for 3 slashing damage. Weak to lightning.

## Story arc
None.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
No route. Demons appear after the catastrophe (`DemonSpawner`, see [[the-catastrophe]]); where they appear depends only on the area and where Seth stands, so the same choices bring the same demons every loop.

## Art notes
- **Sprite (draft — awaiting approval, 2026-11-30):** Prompt = the [[art-style]] prefix + `visual_description` + "no bag, no satchel, no strap"; Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth. Idle in 4 directions only, in `art/characters/hollow-stalker/`.
- Not made yet: walk and attack animations, normal maps. The owner keeps the draft art for now and asked to hold off on animations (2026-11-30). Until then it glides between cells on its idle frame and lunges to attack.

## Open questions
- Is this demon approved, and is the working name right?
- Its stats, and what it drops (if anything)?
