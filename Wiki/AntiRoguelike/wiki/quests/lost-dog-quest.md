---
type: quest
id: lost-dog-quest
name: "The Lost Dog (first playable quest)"
status: draft
quest_type: tutorial
giver: "[[trina]]"
locations:
  - "[[starting-town]]"
  - "[[world-map]]"
  - "[[first-cave]]"
characters_involved:
  - "[[trina]]"
  - "[[seth]]"
prerequisites: []
objectives:
  - "Talk to Trina, a girl in town who has lost her dog."
  - "Exit onto the world map and find the cave tile."
  - "Enter the cave and fight the monsters."
  - "Find the dog."
  - "Return the dog to Trina."
rewards: []
failure_conditions: []
step_estimate: ""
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
sources: [raw/gdd.md, raw/character-pitches/Pitch-Trina.md]
last_reviewed: 2026-11-27
---

# The Lost Dog (first playable quest)

## Summary
The quest that defines the first playable slice. It exercises town, world map, cave, [[combat]], death, and a second loop with knowledge carried over.

## Objectives
1. In [[starting-town]], [[trina]] asks the player to find her lost dog. She wanders the town all loop.
2. The player exits onto the [[world-map]] and finds the cave tile.
3. The player enters [[first-cave]] and fights monsters.
4. The player finds the dog and turns it in.

After the quest, the first playable quickly tests the death mechanic ([[time-loop]]). On waking for the second loop, the player can see the earlier conversation, the NPC and monster movement patterns, and what the monsters drop ([[knowledge-progression]]).

The slice should also include melee, ranged and magic combat, an inventory, and equippable items ([[inventory-and-equipment]]).

## Rewards
Trina is "ever grateful"; the actual reward is not yet defined. Learning the reward is itself loop knowledge.

## Failure
If the player hurts Trina, she runs to her parents and they come after the player ([[trina]]).

## Fitting it into one loop
The step budget is still to be decided; the GDD says to start with a low number for testing.

## Loop knowledge
See frontmatter `loop_knowledge`.

## Open questions
- What does the player get for returning the dog?
- The dog's name and look?
- Does it need to fit inside one loop, or is the low test budget meant to force a second attempt?
