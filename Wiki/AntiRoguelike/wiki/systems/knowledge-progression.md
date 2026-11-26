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

## Inputs and outputs
- **In:** interactions with NPCs, enemies, places and items.
- **Out:** persistent knowledge, shown in-game. The first playable calls for the second loop to *show* the earlier conversation, the NPC and monster movement patterns, and their drops.

## Dependencies
- [[deterministic-world]]

## Tuning parameters

## Implementation notes (Godot)

## Open questions
- How is knowledge shown to the player: a journal, overlays of known patrol paths, dialogue marked as already heard?
- Does "the character's view of the world grows" mean the map or fog of war expands, or something else?
