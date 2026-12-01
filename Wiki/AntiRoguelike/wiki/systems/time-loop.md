---
type: system
id: time-loop
name: "Time Loop"
status: draft
category: core
summary: "Each run has a fixed step budget; when it runs out a catastrophe releases demons, they overrun the player, and the day restarts."
rules:
  - "A run starts at the player's start point at the beginning of the day."
  - "Every action spends steps (see turn-and-step-system)."
  - "When the step budget is spent, a catastrophic event happens somewhere in the world and releases demons."
  - "After some further steps the demons reach and overrun the player, who dies."
  - "On death the day starts again from the start point."
  - "What the player has learned carries over between runs (see knowledge-progression)."
  - "For early testing the step budget is set low; the final number depends on world size and story."
  - "Budget: 150 steps (raised from 100 by the owner, 2026-11-29), enough to get the lost dog quest, reach the cave, fight, find the dog and return it."
  - "On a new loop everything resets (items, gold, equipment) except unlocked knowledge."
inputs: ["steps spent by the player"]
outputs: ["catastrophe trigger", "demon overrun", "death and restart"]
dependencies:
  - "[[turn-and-step-system]]"
  - "[[knowledge-progression]]"
parameters: {step_budget: 150, steps_from_catastrophe_to_overrun: "depends on distance from the Maw (data/world/maw_front.tres): 2 steps per world-map tile + 6 + 10; Stillbrook 40, first cave 32 (placeholders)"}
godot_notes: "TurnManager has step_budget (150) and steps_to_overrun (set from the Maw data per area, and per tile on the world map); LoopState (static) keeps the loop number and knowledge across scene reloads."
sources: [raw/gdd.md]
last_reviewed: 2026-11-30
---

# Time Loop

## Summary
The central mechanic. The game plays like a roguelike, but each run is the *same* day. Spending all your steps triggers [[the-catastrophe]], demons pour out and overrun you, and you wake up at the start again. The goal across many loops is to learn why time is broken ([[broken-time]]) and possibly fix it.

## Rules
1. A run begins at the player's start point. Later there will be several playable characters, each possibly with its own start point.
2. Every action spends steps: moving, talking, equipping, attacking and so on ([[turn-and-step-system]]).
3. When the step budget runs out, [[the-catastrophe]] happens: mages in [[the-maw]] open a doorway to hell and demons pour out.
4. The demons spread across the world. The further the player is from the Maw, the longer until they arrive. On the world map tiles visibly turn into demon lands; at player level demons pour in. The player can fight, but is overtaken and dies.
5. The day restarts. The world is reset, and so are all items, gold and equipment. Only unlocked knowledge persists ([[knowledge-progression]]).

## Inputs and outputs
- **In:** steps spent by the player.
- **Out:** the catastrophe trigger, the demon overrun, death and restart.

## Dependencies
- [[turn-and-step-system]] for the step count.
- [[knowledge-progression]] for what carries over.

## Tuning parameters
- `step_budget`: **150** (the owner raised it from the starting 100 on 2026-11-29, once dialogue and the quest were in; the GDD marks the number TODO). That should cover getting the [[lost-dog-quest]], reaching the cave, fighting, finding the dog and returning it. The final number depends on the world's size and how much story fits in one loop.
- `steps_from_catastrophe_to_overrun`: **depends on distance from [[the-maw]]**, longer further away. No formula yet.

## Implementation notes (Godot)
Keep the budget a single tunable value, since it will change often while the world is built.

Built 2026-11-27 (core prototype):
- `TurnManager.step_budget` = 150. When it runs out, `catastrophe_started` fires; the sandbox tints red and shows a placeholder message.
- `steps_to_overrun` depends on the distance from [[the-maw]] (2026-11-30): each area takes it from `data/world/maw_front.tres` (Stillbrook 40, the first cave 32), and on the world map it follows the tile the player stands on. See [[the-catastrophe]]. Then `overrun` fires, the player can't act, the screen fades, and the scene reloads.
- `LoopState` (`scripts/core/loop_state.gd`) is static, so it survives the reload. It holds the loop number and learned knowledge. Nothing is saved to disk yet.
- The step meter (`scripts/ui/loop_hud.gd`) is hidden on loop 1 and shown from loop 2. After the catastrophe it counts down to the overrun.

## Step meter
The step meter UI is hidden during the first loop. Steps still count from the moment Seth wakes, including the scripted opening ([[seth]]). The meter first appears at the start of the second loop, once the player has died and woken again.

## Open questions
- How many steps pass between the catastrophe and the overrun?
- Can the player die before the overrun (e.g. in combat), and does that also restart the day?
