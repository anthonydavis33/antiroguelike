---
type: quest
id: lost-dog-quest
name: "The Lost Dog (first playable quest)"
status: draft
quest_type: side
giver: "[[trina]]"
locations:
  - "[[starting-town]]"
  - "[[world-map]]"
  - "[[first-cave]]"
characters_involved:
  - "[[trina]]"
  - "[[seth]]"
  - "[[trinas-dog]]"
prerequisites: []
objectives:
  - "Talk to Trina, a girl in town who has lost her dog."
  - "Exit onto the world map and find the cave tile."
  - "Enter the cave and fight the monsters."
  - "Find the dog and interact with it; it follows Seth."
  - "Lead the dog back to Trina."
rewards: ["happy dialogue from Trina (placeholder)"]
failure_conditions: ["the dog is killed"]
step_estimate: "under 100"
loop_knowledge:
  - unlock: "the owner's dialogue"
    how: "talk to them in an earlier loop"
  - unlock: "the owner's and the monsters' walking paths"
    how: "observe them in an earlier loop"
  - unlock: "monster loot"
    how: "see what they drop in an earlier loop"
related:
  - "[[time-loop]]"
  - "[[knowledge-progression]]"
sources: [raw/gdd.md, raw/character-pitches/Pitch-Trina.md, raw/quest-pitches/qp-trina-dog.md, raw/notes/lost-dog.md]
last_reviewed: 2026-11-27
---

# The Lost Dog (first playable quest)

## Summary
The quest that defines the first playable slice. Technically a side quest, but most likely the first thing the player does. No connection to [[broken-time]]. It exercises town, world map, cave, [[combat]], death, and a second loop with knowledge carried over.

## Objectives
1. In [[starting-town]], [[trina]] asks the player to find her lost dog. She wanders the town all loop.
2. The player exits onto the [[world-map]] and finds the cave tile.
3. The player enters [[first-cave]] and fights monsters.
4. The player finds [[trinas-dog]] and interacts with it. The dog follows Seth back to Trina.

After the quest, the first playable quickly tests the death mechanic ([[time-loop]]). On waking for the second loop, the player can see the earlier conversation, the NPC and monster movement patterns, and what the monsters drop ([[knowledge-progression]]).

The slice should also include melee, ranged and magic combat, an inventory, and equippable items ([[inventory-and-equipment]]).

## Rewards
For now, only happy dialogue from Trina. A real reward is still to be found (TODO in the pitch). Learning the reward is itself loop knowledge.

## Failure
- The quest fails if the dog is killed.
- If the player hurts Trina, she runs to her parents and they come after the player ([[trina]]).

## Fitting it into one loop
It should take under 100 steps, the starting budget ([[time-loop]]).

## Loop knowledge
See frontmatter `loop_knowledge`. Nothing from the quest itself carries over.

## Open questions
- What does the player get for returning the dog? (Placeholder: happy dialogue.)
- The dog's name?
- How does a following dog move: one step behind Seth each world turn?
