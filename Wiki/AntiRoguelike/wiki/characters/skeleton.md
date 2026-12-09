---
type: character
id: skeleton
name: "Skeleton"
status: draft
role: enemy
quest_giver: false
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
loot: ["parts it wears that drop (see Loot)", "bone club (skeleton_1)", "5 gold and leather gloves (skeleton_2)", "healing potion and rusty sword (skeleton_3)"]
loop_knowledge:
  - unlock: "walking path"
    how: "observe it"
  - unlock: "what it drops"
    how: "see it die"
  - unlock: "weakness to bludgeoning"
    how: "hit it with a bludgeoning weapon"
  - unlock: "HP, attack and defence"
    how: "fight it"
art:
  visual_description: "skeleton warrior, off-white bones, empty eye sockets, holding a rusty two-handed sword"
  pixellab_character_id: "663a1e6c-1d2e-4e0e-9571-7658babeff47"
  asset_paths:
    - "Game/anti-roguelike/art/characters/skeleton/"
  parts:
    legs: ["bare bones", "ragged pants", "rusted greaves"]
    shoulders: ["none", "one pauldron", "both pauldrons"]
    head: ["bare skull", "dented helmet"]
    bone colour: ["off-white", "yellowed", "grey"]
sources: [raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md, raw/character-pitches/Enemies/Pitch-Warrior-Skeleton.md]
last_reviewed: 2026-12-08
---

# Skeleton

## Summary
A basic enemy, probably just called "skeleton". Several kinds are planned (melee, ranged, magic); the **melee** skeleton, pitched as the **warrior skeleton** (2026-12-08), is built first, for the first playable in [[first-cave]]. The others are drafted as [[skeleton-archer]] and [[skeleton-mage]] (2026-12-07).

## Background
Lives in many places: caves, cemeteries.

## Personality
None. It walks the path laid out for it and nothing else.

## Relationships
None.

## Abilities and stats
- Melee only for the first playable ([[combat]]). Fights with a **rusty two-handed sword** (warrior pitch).
- **Weak to bludgeoning.**
- **Draft numbers in Godot** (`data/combat/skeleton.tres`, placeholders): 8 HP, defence 1, dodge 5%, crit 5%, a "rusty sword" for 2 slashing damage. Sees 5 cells in a 90-degree cone; gives up a chase after 3 steps out of sight and walks back to its route. Seth's fists take it down in 4 hits.

## Story arc
None; no connection to the broken time.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
Walks a hand-made path ([[deterministic-world]]); draw it with the Route Editor and link it in `route_resource`. Over loops the player learns its path, its weakness to bludgeoning, HP, attack and defence.

## Loot
**Worn parts drop (warrior pitch, 2026-12-08):** some parts are dropped as items when it dies, each with armour (defence) for Seth:

| Part | Drops | Armour |
|---|---|---|
| ragged pants (legs) | yes | +0 |
| rusted greaves (legs) | yes | +1 |
| one pauldron (shoulders) | yes | +0 |
| both pauldrons (shoulders) | yes | +1 |
| dented helmet (head) | yes | +1 |

Bare bones, no pauldrons, bare skull and the bone colours drop nothing. Since each skeleton's parts are picked by hand, what it drops is fixed every loop ([[deterministic-world]]). Not built: the items don't exist yet, and Seth has no shoulders slot (see Open questions).

### Placeholder loot (2026-11-30)
Each of the three skeletons in [[first-cave]] drops its own fixed loot, set on it in the scene: Skeleton 1 a bone club, Skeleton 2 5 gold and leather gloves, Skeleton 3 a healing potion and a rusty sword. The bone club is a bludgeoning weapon, which skeletons are weak to. From the next loop, what a skeleton drops shows over it once Seth has seen it die ([[inventory-and-equipment]]).

## Art notes
**Base (warrior pitch, 2026-12-08):** off-white bones, empty eye sockets, a rusty two-handed sword. This is now the `visual_description`; it replaces the one Claude wrote from the basic pitch ("scraps of tattered brown cloth at the waist and shoulder"), since cloth is now a part (ragged pants).

**Parts that can vary** (`art.parts`; the first option is the default; picked per skeleton in Godot with a CharacterLook node, [[modular-characters]]):
- Legs: bare bones | ragged pants | rusted greaves
- Shoulders: none | one pauldron | both pauldrons
- Head: bare skull | dented helmet
- Bone colour: off-white | yellowed | grey (tints)

**Never:** capes.

**The current sprite doesn't match yet:** it has tattered cloth and no sword (see below). It needs regenerating from the new `visual_description` (bare bones, holding the sword), then the parts generated as layers on it. Not done yet; waiting for a go-ahead, since it costs Pixellab generations.

The earlier sprite:
- **Sprite (draft — awaiting approval, 2026-11-28):** Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth (see [[art-style]]), prompt = prefix + `visual_description`. The pitch gives no exact look, so the `visual_description` was written from its art notes ("mostly bones, maybe some tattered clothing"); please confirm or rewrite it.
- Walk: `animate_character` skeleton-v3, template walk clip, 4 directions (12 generations). Imported with `tools/import_pixellab_character.py` into `idle_<dir>.png`, `walk_<dir>_<i>.png` and `sprites.json`. Walk group `bad55484-a9f9-447d-8fc8-17671586cf18`.
- Three skeletons walk placeholder patrols in [[first-cave]].

- **Attack (draft — awaiting approval, 2026-11-30):** Pixellab skeleton-v3 `cross-punch` (its sprite has no sword), 4 directions, group `78f7cab0-1e6e-4abf-9392-078dcbc0a658`, frames `attack_<dir>_<i>.png` ([[combat]]).

## Open questions
- Its loot is a placeholder chosen in Godot (2026-11-30). What should each skeleton really drop?
- Stats for the melee skeleton (HP, defence, dodge, damage)? Draft numbers above.
- Vision cone size? (Draft: 90 degrees, 5 cells.)
- Its sprite has no sword, so the attack animation is a punch for now; the new sprite will need a sword swing.
- What does it drop?
- Regenerate the sprite (bare bones, rusty two-handed sword) and generate the parts? Not done yet.
- Seth has no shoulders slot, so pauldrons can't be worn when picked up. Add a shoulders slot, or count pauldrons as chest armour?
- "both pauldrons (+1)": does it drop as one item (a pair) or two "one pauldron" items?
- Does the two-handed sword change its numbers (damage 2 slashing now), and does Seth get it as loot? Skeleton 3 drops the one-handed "rusty sword" today.
- The game's description of it (`data/combat/skeleton.tres`, shown when inspected) still mentions tattered cloth. Update it to the new look?
