---
type: character
id: cinder-demon
name: "Cinder demon"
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
  visual_description: "fire demon, slender humanoid made of cracked charcoal-black obsidian plates, two tall curved horns, one glowing orange rune on a blank face, molten glowing orange core in the chest, right forearm ends in a curved blade of fire, clawed left hand, legs taper into flickering flames instead of feet, elemental abomination of pure magic"
  pixellab_character_id: "a956a162-6b14-47bc-baad-97208a7d26a7"
  asset_paths:
    - "Game/anti-roguelike/art/characters/cinder-demon/"
  parts: {}
sources: [raw/notes/art-direction.md]
last_reviewed: 2026-11-30
---

# Cinder demon

## Summary
Fire demon: a plated obsidian humanoid with a blade of flame for an arm. One of the demons that pour out of [[the-maw]] at [[the-catastrophe]] (see [[time-loop]]).

## Background
The owner's art direction (`raw/notes/art-direction.md`, "Demon art", 2026-11-30): demons are **elemental types, pure magic and arcane abominations**. This one is drawn from the first reference: a horned, plated fire humanoid with a blade of flame for an arm. Its name is a working name, not from a raw note.

## Personality
None known.

## Relationships
None.

## Abilities and stats
- Hunts: it has no route. From the moment it appears it always knows where its prey is (Seth, or another character near him) and takes the shortest way there; next to its prey, it attacks ([[combat]]). Once its prey is dead it hunts Seth.
- **Draft numbers in Godot** (`data/combat/cinder_demon.tres`, placeholders): 12 HP, defence 1, dodge 10%, crit 10%, "fire blade" for 3 fire damage. Immune to fire, weak to ice.

## Story arc
None.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
No route. Demons appear after the catastrophe (`DemonSpawner`, see [[the-catastrophe]]); where they appear depends only on the area and where Seth stands, so the same choices bring the same demons every loop.

## Art notes
- **Sprite (draft — awaiting approval, 2026-11-30):** Prompt = the [[art-style]] prefix + `visual_description` + "no bag, no satchel, no strap"; Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth. Idle in 4 directions only, in `art/characters/cinder-demon/`.
- Not made yet: walk and attack animations, normal maps. The owner keeps the draft art for now and asked to hold off on animations (2026-11-30). Until then it glides between cells on its idle frame and lunges to attack.

## Open questions
- Is this demon approved, and is the working name right?
- Its stats, and what it drops (if anything)?
