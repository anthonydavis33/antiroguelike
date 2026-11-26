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
  - "Moving across a world-map tile costs more steps than a single move at player level, but far fewer than walking the same area at player level."
inputs: ["player action"]
outputs: ["steps spent", "world turn (NPC and enemy actions)"]
dependencies: []
parameters: {steps_per_move: "", steps_per_talk: "", steps_per_equip: "", steps_per_attack: "", steps_per_world_tile: ""}
godot_notes: ""
sources: [raw/gdd.md]
last_reviewed: 2026-11-26
---

# Turns and Steps

## Summary
Turn-based like ADOM or NetHack: each player turn is followed by a world turn. Every action is also a *step*, which counts against the [[time-loop]] budget.

## Rules
- Player acts, then the world acts. NPCs walk their fixed routes and enemies act ([[deterministic-world]]).
- All actions cost steps, not just movement: talking, equipping, attacking, moving and the rest.
- Overworld travel costs more steps per tile but saves steps overall ([[world-map-travel]]).

## Inputs and outputs
- **In:** a player action.
- **Out:** steps spent, then one world turn.

## Dependencies
None. This is the base clock that other systems read.

## Tuning parameters
Step cost per action type is not yet defined.

## Implementation notes (Godot)

## Open questions
- Does every action cost exactly one step, or do costs vary by action?
- Does a multi-line conversation cost one step, or one step per line?
