---
type: character
id: skeleton-mage
name: "Skeleton mage"
status: draft
role: enemy
quest_giver: false
faction: ""
home_location: "[[first-cave]]"
relationships: []
abilities: ["magic", "melee"]
stats: {}
personality: "None."
arc: "None."
voice_notes: "No voice."
route_resource: ""
schedule: []
vision: {range: 5, shape: cone}
weaknesses: ["bludgeoning"]
loot: []
loop_knowledge:
  - unlock: "walking path"
    how: "observe it"
  - unlock: "what it drops"
    how: "see it die"
  - unlock: "weakness to bludgeoning"
    how: "hit it with a bludgeoning weapon, or be told"
  - unlock: "HP, defence and its spell"
    how: "fight it"
art:
  visual_description: ""
  pixellab_character_id: ""
  asset_paths: []
  parts: {}
sources: [raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md]
last_reviewed: 2026-12-07
---

# Skeleton mage

## Summary
The **magic** kind of [[skeleton]] from the skeleton pitch ("melee, ranged, and magic"). **Draft description by Claude** (2026-12-07) for the owner to rewrite or approve. **The owner is writing the pitch for it (2026-12-07)**; the pitch replaces this draft when it lands in `raw/`. Not built yet.

## Background
Same homes as other skeletons. A proposal that ties it to the world: a leftover of the mages who open the doorway in [[the-maw]], or of someone who studied them. That's a story question, so it's only a proposal (see Open questions).

## Personality
None.

## Relationships
None.

## Abilities and stats
Draft, to be tuned (placeholders):
- **Casts a spell** when it sees Seth and has a clear line, using the same straight-line rules as Seth's spells ([[combat]]). Proposal: **Firebolt**, 3 fire, range 5, which can set Seth **on fire** once [[conditions]] exist. That makes it the first enemy that teaches the player conditions.
- **Has mana:** 6, and each cast costs 3, so it casts **twice**, then has to wait (1 mana back every 5 steps, like Seth). This gives the player a learnable rhythm: dodge two casts, then close in. Out of mana, it walks up and hits with its staff (1 bludgeoning).
- **Frail:** 6 HP, defence 0, dodge 5%. Weak to **bludgeoning**. Proposal: **immune to fire** (its own element), which the player only finds by trying.
- **Vision:** a cone 5 cells long, like the melee skeleton.
- **Telegraphed:** the turn before it casts, its eyes or staff glow, and (once Seth knows it) the line it will cast along is marked.

## Story arc
None for now (see the proposal under Background).

## Dialogue/voice notes
No voice.

## Daily route and loop knowledge
Walks a hand-made route ([[deterministic-world]]). Over loops the player learns its path and vision, its spell and mana, HP and defence, what it drops, and its weakness to bludgeoning and its immunity ([[knowledge-progression]]).

## Loot (proposal)
A **scroll of firebolt**, or the **book of firebolt** (which would move the book out of the cave floor and make it a reward).

## Art notes
Proposed `visual_description` (not set until the owner approves it):
"skeleton mage, weathered off-white bones, small glowing orange lights in its eye sockets, a ragged dark purple hooded robe with frayed edges, holding a gnarled wooden staff topped with a glowing orange ember"
Same style settings as the [[skeleton]] ([[art-style]]). Needs walk and a **cast** animation; the ember and eye glow are a good place for the normal-mapped light ([[dusk-lighting]]).

## Open questions
- Approve or rewrite the description, numbers and look above.
- Which spell does it cast (fire, ice, something of its own)?
- Is it connected to the mages of the Maw?
- What does it drop?
