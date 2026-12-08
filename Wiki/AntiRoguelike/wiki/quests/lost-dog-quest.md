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
rewards: ["Trina's lucky charm (placeholder)"]
failure_conditions: ["the dog is killed"]
step_estimate: "under 150"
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
last_reviewed: 2026-12-07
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
A real reward is still to be found (TODO in the pitch). **Placeholder (2026-12-07):** Trina gives Seth her **lucky charm** (necklace, +1 luck; draft icon). Learning the reward is itself loop knowledge: once the quest has been done, the codex's Notes say what she gives.

## Failure
- The quest fails if the dog is killed.
- If the player hurts Trina, she runs to her parents and they come after the player ([[trina]]).

## Fitting it into one loop
The pitch says under 100 steps; the day is now 150 steps ([[time-loop]]).

## Loop knowledge
See frontmatter `loop_knowledge`. Nothing from the quest itself carries over.

## Implementation notes (Godot)
Playable since 2026-11-29 ([[dialogue]]):
- Trina's conversation starts the quest. **Her lines are a placeholder** written by Claude from her pitch and the quest pitch (`data/dialogue/placeholders/trina-lost-dog-placeholder.md`), until a real Trina conversation is written. If Seth heard Veronica's town news, he can tell Trina about the mountains.
- In the cave, pressing E on the dog (placeholder conversation, "Come on, boy") makes it follow Seth, through the world map and back to Stillbrook.
- Talking to Trina with the dog: "You found him!!", she gives her lucky charm, the quest is done and the dog stays with her.
- **If the dog dies** (by Seth's hand or a demon's), the quest fails at once (`RouteNPC.fails_quest` on the dog) and the log says so. Next time Seth talks to Trina she knows (2026-12-07).
- The quest shows at the top right while it's going, with a tick when done.

## Open questions
- What does the player get for returning the dog? (Placeholder: Trina's lucky charm.)
- The dog's name?
- How does a following dog move: one step behind Seth each world turn?
