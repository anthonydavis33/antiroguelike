---
type: system
id: turn-and-step-system
name: "Turns and Steps"
status: draft
category: core
summary: "Classic roguelike turns: the player acts, then the world acts; every player action costs steps."
rules:
  - "The player takes a turn, then the world takes a turn (as in ADOM or NetHack)."
  - "Every action costs 1 step: walking, attacking, equipping, using an item (potion, scroll), casting a spell, and dialogue not seen before."
  - "Free actions: turning in place, unequipping, re-reading dialogue already seen."
  - "Some actions cost more: moving one world-map tile costs 10 steps for now."
  - "Turning in place costs 0 steps."
  - "Stepping into an NPC's path stops it: the NPC is blocked. Once unblocked it continues its path."
  - "Waiting in place costs 1 step."
  - "Later: in some cases an NPC can push Seth out of the way, or force a conversation when blocked (for example because it's angry)."
  - "Moving across a world-map tile costs more steps than a single move at player level, but far fewer than walking the same area at player level."
inputs: ["player action"]
outputs: ["steps spent", "world turn (NPC and enemy actions)"]
dependencies: []
parameters: {steps_per_move: 1, steps_per_attack: 1, steps_per_equip: 1, steps_per_unequip: 0, steps_per_use_item: 1, steps_per_spell: 1, steps_per_new_dialogue: 1, steps_per_seen_dialogue: 0, steps_per_turn_in_place: 0, steps_per_wait: 1, steps_per_world_tile: 10}
godot_notes: "TurnManager (scripts/core/turn_manager.gd): GridPlayer.stepped -> advance(1) -> every RouteNPC.take_turn(step)."
sources: [raw/gdd.md]
last_reviewed: 2026-11-28
---

# Turns and Steps

## Summary
Turn-based like ADOM or NetHack: each player turn is followed by a world turn. Every action is also a *step*, which counts against the [[time-loop]] budget.

## Rules
- Player acts, then the world acts. NPCs walk their fixed routes and enemies act ([[deterministic-world]]).
- **Every action costs 1 step:** walking, attacking, equipping an item, using an item (drinking a potion, reading a magic scroll), casting a spell, and dialogue the player hasn't seen before.
- **Free:** turning in place, unequipping, and re-reading dialogue already seen ([[knowledge-progression]]).
- **Costs more:** moving one world-map tile costs **10 steps** for now ([[world-map-travel]]).
- **Turning in place is free** (0 steps).
- **Waiting in place** costs 1 step.
- **Blocking:** stepping into an NPC's path stops it. Once unblocked, it continues its path from where it stopped. Keep room for exceptions: some NPCs may push Seth out of the way, and a blocked NPC may force a conversation, for example if it's angry.
- Overworld travel costs more steps per tile but saves steps overall ([[world-map-travel]]).

## Inputs and outputs
- **In:** a player action.
- **Out:** steps spent, then one world turn.

## Dependencies
None. This is the base clock that other systems read.

## Tuning parameters
See `parameters`. The world-map cost (10) will be tuned over time.

## Implementation notes (Godot)
Built 2026-11-27 (core prototype, `scripts/core/turn_manager.gd`):
- The player acts (a move, a wait or an equip, 1 step each; unequipping is free), then `TurnManager.advance()` runs one world turn per step: every `RouteNPC` (group `route_npcs`) moves to its route's cell for that step.
- Step 0 is waking up; after the first action it is step 1.
- Turning to face a blocked cell costs nothing, as the GDD says.
- The player can't walk into an NPC, and an NPC whose next cell holds the player waits (GDD: blocking stops it).
- A blocked NPC falls one step behind its route for every turn it's blocked (`RouteNPC.delay`), then carries on from there. The path preview shows the shifted path. The delay resets each loop. Pushing and forced conversations aren't built.
- Debug: K spends 10 steps.
- **Across areas (2026-11-28):** the clock carries over in `DayState` when the player changes area (see [[world-map-travel]]); the next area's TurnManager starts from it. `steps_per_action` sets how many steps an action costs in an area (1, or 10 on the world map). Arriving after the catastrophe keeps it going. An NPC's blocked delay is not carried between areas yet: it is back on its route when you return.

## Open questions
- Does a new multi-line conversation cost one step, or one step per line?
- Which NPCs can push Seth aside, and which force a conversation when blocked?
