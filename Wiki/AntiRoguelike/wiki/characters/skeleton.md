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
loot: ["bone club (skeleton_1)", "5 gold and leather gloves (skeleton_2)", "healing potion and rusty sword (skeleton_3)"]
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
  visual_description: "skeleton, weathered off-white bones, dark empty eye sockets, scraps of tattered brown cloth at the waist and shoulder"
  pixellab_character_id: "663a1e6c-1d2e-4e0e-9571-7658babeff47"
  asset_paths:
    - "Game/anti-roguelike/art/characters/skeleton/"
  parts: {}
sources: [raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md]
last_reviewed: 2026-12-07
---

# Skeleton

## Summary
A basic enemy, probably just called "skeleton". Several kinds are planned (melee, ranged, magic); the **melee** skeleton is built first, for the first playable in [[first-cave]]. The others are drafted as [[skeleton-archer]] and [[skeleton-mage]] (2026-12-07).

## Background
Lives in many places: caves, cemeteries.

## Personality
None. It walks the path laid out for it and nothing else.

## Relationships
None.

## Abilities and stats
- Melee only for the first playable ([[combat]]).
- **Weak to bludgeoning.**
- **Draft numbers in Godot** (`data/combat/skeleton.tres`, placeholders): 8 HP, defence 1, dodge 5%, crit 5%, a "rusty sword" for 2 slashing damage. Sees 5 cells in a 90-degree cone; gives up a chase after 3 steps out of sight and walks back to its route. Seth's fists take it down in 4 hits.

## Story arc
None; no connection to the broken time.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
Walks a hand-made path ([[deterministic-world]]); draw it with the Route Editor and link it in `route_resource`. Over loops the player learns its path, its weakness to bludgeoning, HP, attack and defence.

## Loot (placeholder, 2026-11-30)
Each of the three skeletons in [[first-cave]] drops its own fixed loot, set on it in the scene: Skeleton 1 a bone club, Skeleton 2 5 gold and leather gloves, Skeleton 3 a healing potion and a rusty sword. The bone club is a bludgeoning weapon, which skeletons are weak to. From the next loop, what a skeleton drops shows over it once Seth has seen it die ([[inventory-and-equipment]]).

## Art notes
Mostly bones, maybe some tattered clothing. Variety comes from colour variations and a few swappable parts, so skeletons can look different from each other ([[modular-characters]]). No `visual_description` written yet.
- **Sprite (draft — awaiting approval, 2026-11-28):** Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth (see [[art-style]]), prompt = prefix + `visual_description`. The pitch gives no exact look, so the `visual_description` was written from its art notes ("mostly bones, maybe some tattered clothing"); please confirm or rewrite it.
- Walk: `animate_character` skeleton-v3, template walk clip, 4 directions (12 generations). Imported with `tools/import_pixellab_character.py` into `idle_<dir>.png`, `walk_<dir>_<i>.png` and `sprites.json`. Walk group `bad55484-a9f9-447d-8fc8-17671586cf18`.
- Three skeletons walk placeholder patrols in [[first-cave]].

- **Attack (draft — awaiting approval, 2026-11-30):** Pixellab skeleton-v3 `cross-punch` (its sprite has no sword), 4 directions, group `78f7cab0-1e6e-4abf-9392-078dcbc0a658`, frames `attack_<dir>_<i>.png` ([[combat]]).

## Open questions
- Its loot is a placeholder chosen in Godot (2026-11-30). What should each skeleton really drop?
- Stats for the melee skeleton (HP, defence, dodge, damage)? Draft numbers above.
- Vision cone size? (Draft: 90 degrees, 5 cells.)
- What does it attack with? (Draft: "rusty sword", slashing.) Its sprite has no sword, so the attack animation is a punch for now.
- What does it drop?
- Confirm the `visual_description` (written from the pitch's art notes), and which parts vary between skeletons.
