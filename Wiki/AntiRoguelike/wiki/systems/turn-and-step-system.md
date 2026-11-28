---
type: system
id: turn-and-step-system
name: "Turns and Steps"
status: draft
category: core
summary: "Classic roguelike turns: the player acts, then the world acts; every player action costs steps."
rules:
  - "The player takes a turn, then the world takes a turn (as in ADOM or NetHack)."
  - "Every action costs steps: moving, talking, equipping, attacking, and so on."
  - "Turning in place costs 0 steps."
  - "Stepping into an NPC's path stops it: the NPC is blocked."
  - "Later: in some cases an NPC can push Seth out of the way, or force a conversation when blocked (for example because it's angry)."
  - "Moving across a world-map tile costs more steps than a single move at player level, but far fewer than walking the same area at player level."
inputs: ["player action"]
outputs: ["steps spent", "world turn (NPC and enemy actions)"]
dependencies: []
parameters: {steps_per_move: "", steps_per_talk: "", steps_per_equip: "", steps_per_attack: "", steps_per_world_tile: ""}
godot_notes: "TurnManager (scripts/core/turn_manager.gd): GridPlayer.stepped -> advance(1) -> every RouteNPC.take_turn(step)."
sources: [raw/gdd.md]
last_reviewed: 2026-11-27
---

# Turns and Steps

## Summary
Turn-based like ADOM or NetHack: each player turn is followed by a world turn. Every action is also a *step*, which counts against the [[time-loop]] budget.

## Rules
- Player acts, then the world acts. NPCs walk their fixed routes and enemies act ([[deterministic-world]]).
- All actions cost steps, not just movement: talking, equipping, attacking, moving and the rest.
- **Turning in place is free** (0 steps).
- **Blocking:** stepping into an NPC's path stops it. Keep room for exceptions: some NPCs may push Seth out of the way, and a blocked NPC may force a conversation, for example if it's angry.
- Overworld travel costs more steps per tile but saves steps overall ([[world-map-travel]]).

## Inputs and outputs
- **In:** a player action.
- **Out:** steps spent, then one world turn.

## Dependencies
None. This is the base clock that other systems read.

## Tuning parameters
Step cost per action type is not yet defined.

## Implementation notes (Godot)
Built 2026-11-27 (core prototype, `scripts/core/turn_manager.gd`):
- The player acts (a move or a wait, **1 step each for now**), then `TurnManager.advance()` runs one world turn per step: every `RouteNPC` (group `route_npcs`) moves to its route's cell for that step.
- Step 0 is waking up; after the first action it is step 1.
- Turning to face a blocked cell costs nothing, as the GDD says.
- The player can't walk into an NPC, and an NPC whose next cell holds the player waits (GDD: blocking stops it).
- **Placeholder, not from the GDD:** once unblocked, the NPC catches up with its route (it doesn't fall behind). Pushing and forced conversations aren't built. See [[open-questions]].
- Debug: K spends 10 steps.

## Open questions
- Does every action cost exactly one step, or do costs vary by action?
- Does a multi-line conversation cost one step, or one step per line?
- After being blocked, does an NPC fall behind its schedule, or catch up?
- Which NPCs can push Seth aside, and which force a conversation when blocked?
