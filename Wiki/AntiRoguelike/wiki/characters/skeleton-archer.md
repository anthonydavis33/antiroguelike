---
type: character
id: skeleton-archer
name: "Skeleton archer"
status: draft
role: enemy
quest_giver: false
faction: ""
home_location: "[[first-cave]]"
relationships: []
abilities: ["ranged", "melee"]
stats: {}
personality: "None."
arc: "None."
voice_notes: "No voice."
route_resource: ""
schedule: []
vision: {range: 6, shape: cone}
weaknesses: ["bludgeoning"]
loot: []
loop_knowledge:
  - unlock: "walking path"
    how: "observe it"
  - unlock: "what it drops"
    how: "see it die"
  - unlock: "weakness to bludgeoning"
    how: "hit it with a bludgeoning weapon, or be told"
  - unlock: "HP, defence and its shot"
    how: "fight it"
art:
  visual_description: ""
  pixellab_character_id: ""
  asset_paths: []
  parts: {}
sources: [raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md]
last_reviewed: 2026-12-07
---

# Skeleton archer

## Summary
The **ranged** kind of [[skeleton]]. The skeleton pitch plans "melee, ranged, and magic" skeletons; this page holds a **draft description by Claude** (2026-12-07) for the owner to rewrite or approve. **The owner is writing the pitch for it (2026-12-07)**; the pitch replaces this draft when it lands in `raw/`. Nothing here is built yet.

## Background
Same as the [[skeleton]]: caves, cemeteries. Draft placement: one in [[first-cave]], standing on a ledge or at the end of a long corridor so its range matters.

## Personality
None. It walks the path laid out for it, like every skeleton.

## Relationships
None.

## Abilities and stats
Draft, to be tuned (all numbers placeholders, matching the melee skeleton's scale in [[combat]]):
- **Shoots** when it sees Seth and has a clear line to him: an old bow, **2 piercing, range 5**, using the same straight-line shot rules as Seth's bow (it hits the first creature in the way, so it can hit Trina's dog or another skeleton).
- **Keeps its distance:** while Seth is in range and in sight it stays put and shoots instead of walking up. If Seth is next to it, it **swats with the bow** (1 bludgeoning) or steps back if there's room (open question).
- **Frail:** 6 HP, defence 0, dodge 10%. Weak to **bludgeoning**, like all skeletons.
- **Vision:** a cone 6 cells long, one more than the melee skeleton, so it spots Seth first.
- **The shot is shown before it happens** (once Seth knows its path and vision): the cells it will shoot along are marked, so a player who has learned it can step out of the line, the way Seth sees his own shot path when aiming. (Proposal; fits "the player knows exactly what will happen once they have the data".)

## Story arc
None.

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
Walks a hand-made route ([[deterministic-world]]) like every skeleton. Over loops the player learns its path and vision, its shot, HP and defence, what it drops, and its weakness to bludgeoning ([[knowledge-progression]]). Being shot by it teaches its attack.

## Loot (proposal)
A few arrows, or its old bow. Arrows only matter if bows start needing them (open question in [[open-questions#Ranged and magic rules]]).

## Art notes
Proposed `visual_description` (not set until the owner approves it):
"skeleton archer, weathered off-white bones, dark empty eye sockets, tattered brown hood and scraps of cloth, a worn leather quiver of arrows on its back, holding an old cracked wooden shortbow"
Same style settings as the [[skeleton]] ([[art-style]]); its sprite should read as a skeleton at a glance, with the bow and quiver as the difference. Needs walk and a **shoot** animation.

## Open questions
- Approve or rewrite the description, numbers and look above.
- Does it back away from Seth, or stand and swat?
- Should its shot line be shown to a player who knows it?
- What does it drop?
