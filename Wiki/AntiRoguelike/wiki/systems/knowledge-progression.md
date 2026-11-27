---
type: system
id: knowledge-progression
name: "Knowledge Progression"
status: draft
category: progression
summary: "The player progresses by learning the fixed world: enemy movements, loot, locations, dialogue and narrative persist across loops."
rules:
  - "Progression comes from playing and learning the game, not from random rewards."
  - "Learned NPC and enemy movement patterns, loot drops, locations and dialogue carry over to later loops."
  - "Narrative is learned and unlocked over time."
  - "The character's view of the world grows as more things are interacted with."
  - "Knowledge is unlocked in-game: NPC walking paths, dialogue already said, an enemy's hit points once fought, weaknesses once found, and so on."
  - "Enemy vision may also be revealed after the first loop."
inputs: ["interactions with NPCs, enemies, places and items"]
outputs: ["persistent known patterns", "persistent known dialogue", "persistent known loot", "unlocked narrative"]
dependencies:
  - "[[deterministic-world]]"
parameters: {}
godot_notes: ""
sources: [raw/gdd.md]
last_reviewed: 2026-11-26
---

# Knowledge Progression

## Summary
Instead of getting stronger at random, the player gets *wiser*. Because the world is hand-made and identical every loop ([[deterministic-world]]), anything learned stays useful. This is what carries across [[time-loop]] resets.

## Rules
- Learn enemy movements, what they drop, and what is where in the world.
- Dialogue already heard is remembered on later loops.
- Narrative is learned and unlocked as you go.
- The character's view of the world expands the more things are interacted with.
- "The game unveils itself as you play it."

### What unlocks across loops
| Unlock | How |
|---|---|
| An NPC's walking path | Observe it |
| Dialogue already said | Talk to them |
| An enemy's hit points | Fight it |
| An enemy's weakness | Find it |
| An enemy's vision | Possibly shown after loop one ([[combat]]) |
| The step meter itself | Shown from the second loop on ([[time-loop]]) |

The GDD says "and so on", so this list is open-ended. Each character page records its own unlocks in `loop_knowledge`.

## Inputs and outputs
- **In:** interactions with NPCs, enemies, places and items.
- **Out:** persistent knowledge, shown in-game. The first playable calls for the second loop to *show* the earlier conversation, the NPC and monster movement patterns, and their drops.

## Dependencies
- [[deterministic-world]]

## Tuning parameters

## Implementation notes (Godot)

## Open questions
- What does unlocked knowledge look like on screen: path overlays, a journal, HP bars on known enemies, dialogue marked as heard?
- Does "the character's view of the world grows" mean the map or fog of war expands, or something else?
