---
type: character
id: magma-brute
name: "Magma brute"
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
weaknesses: ["ice"]
loot: []
loop_knowledge:
  - unlock: "HP, attack and defence"
    how: "fight it"
  - unlock: "weaknesses and immunities"
    how: "hit it with that damage type"
art:
  visual_description: "hulking magma demon, body of molten orange lava glowing from within, huge hunched shoulders crusted with black volcanic rock and grey stone spikes, long heavy rock-crusted arms, small sunken head with one glowing orange slit eye, lower body tapers into a pool of lava instead of legs, elemental abomination of pure magic"
  pixellab_character_id: "6b97100e-c2cf-4acb-98d2-91e8dc1da4f6"
  asset_paths:
    - "Game/anti-roguelike/art/characters/magma-brute/"
  parts: {}
sources: [raw/notes/art-direction.md]
last_reviewed: 2026-11-30
---

# Magma brute

## Summary
Hulking lava demon under a spiked rock mantle; tough, hits hard. One of the demons that pour out of [[the-maw]] at [[the-catastrophe]] (see [[time-loop]]).

## Background
The owner's art direction (`raw/notes/art-direction.md`, "Demon art", 2026-11-30): demons are **elemental types, pure magic and arcane abominations**. This one is drawn from the second reference: a hulking lava body under a spiked rock mantle. Its name is a working name, not from a raw note.

## Personality
None known.

## Relationships
None.

## Abilities and stats
- Hunts: it has no route. From the moment it appears it always knows where its prey is (Seth, or another character near him) and takes the shortest way there; next to its prey, it attacks ([[combat]]). Once its prey is dead it hunts Seth.
- **Draft numbers in Godot** (`data/combat/magma_brute.tres`, placeholders): 24 HP, defence 3, no dodge, crit 5%, "molten fists" for 4 bludgeoning damage. Immune to fire, weak to ice. Seth's bare fists can't hurt it (1 + 1 strength - 3 defence = 0).

## Story arc
None.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
No route. Demons appear after the catastrophe (`DemonSpawner`, see [[the-catastrophe]]); where they appear depends only on the area and where Seth stands, so the same choices bring the same demons every loop.

## Art notes
- **Sprite (draft — awaiting approval, 2026-11-30):** Prompt = the [[art-style]] prefix + `visual_description` + "no bag, no satchel, no strap"; Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth. Idle in 4 directions only, in `art/characters/magma-brute/`.
- Not made yet: walk and attack animations, normal maps. The owner keeps the draft art for now and asked to hold off on animations (2026-11-30). Until then it glides between cells on its idle frame and lunges to attack.

## Open questions
- Is this demon approved, and is the working name right?
- Its stats, and what it drops (if anything)?
