---
type: character
id: arcane-wraith
name: "Arcane wraith"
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
weaknesses: []
loot: []
loop_knowledge:
  - unlock: "HP, attack and defence"
    how: "fight it"
  - unlock: "weaknesses and immunities"
    how: "hit it with that damage type"
art:
  visual_description: "arcane wraith demon, floating spirit with no legs, tattered dark maroon robes tapering to a wispy point, horned bone skull mask with two small white eyes and red streaks running down like tears, glowing red rune square on its chest, a floating red arcane sigil above its head, long wispy shadow claws for hands, arcane abomination of pure magic"
  pixellab_character_id: "341c7cbb-60ae-4680-bb84-79bfede31ab9"
  asset_paths:
    - "Game/anti-roguelike/art/characters/arcane-wraith/"
  parts: {}
sources: [raw/notes/art-direction.md]
last_reviewed: 2026-11-30
---

# Arcane wraith

## Summary
Floating horned-skull spirit under a red arcane sigil; immune to fists. One of the demons that pour out of [[the-maw]] at [[the-catastrophe]] (see [[time-loop]]).

## Background
The owner's art direction (`raw/notes/art-direction.md`, "Demon art", 2026-11-30): demons are **elemental types, pure magic and arcane abominations**. This one is drawn from the fourth reference: a floating, horned-skull spirit under a red arcane sigil. Its name is a working name, not from a raw note.

## Personality
None known.

## Relationships
None.

## Abilities and stats
- Hunts: it has no route. From the moment it appears it always knows where its prey is (Seth, or another character near him) and takes the shortest way there; next to its prey, it attacks ([[combat]]). Once its prey is dead it hunts Seth.
- **Draft numbers in Godot** (`data/combat/arcane_wraith.tres`, placeholders): 10 HP, defence 0, dodge 15%, crit 15%, intelligence 2, "hex" for 3 lightning damage. Immune to bludgeoning, so Seth's fists can't hurt it.

## Story arc
None.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
No route. Demons appear after the catastrophe (`DemonSpawner`, see [[the-catastrophe]]); where they appear depends only on the area and where Seth stands, so the same choices bring the same demons every loop.

## Art notes
- **Sprite (draft — awaiting approval, 2026-11-30):** Prompt = the [[art-style]] prefix + `visual_description` + "no bag, no satchel, no strap"; Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth. Idle in 4 directions only, in `art/characters/arcane-wraith/`.
- Not made yet: walk and attack animations, normal maps. The owner keeps the draft art for now and asked to hold off on animations (2026-11-30). Until then it glides between cells on its idle frame and lunges to attack.

## Open questions
- Is this demon approved, and is the working name right?
- Its stats, and what it drops (if anything)?
