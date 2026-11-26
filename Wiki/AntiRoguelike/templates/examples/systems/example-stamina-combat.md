---
type: system
id: example-stamina-combat
name: "Stamina Combat (EXAMPLE)"
status: draft
category: combat
summary: "Turn-based combat where every action spends stamina."
rules:
  - "Each combatant starts a fight with full stamina."
  - "Actions cost stamina; at 0 stamina a combatant must Rest."
inputs: ["character stats", "chosen action"]
outputs: ["damage", "stamina change"]
dependencies: []
parameters: {rest_recovery: 4, base_crit_chance: 0.05}
godot_notes: "CombatAction Resource with a stamina_cost export."
sources: [raw/gdd.md]
last_reviewed: 2026-11-26
---

# Stamina Combat (EXAMPLE)

> Example page for lint testing. Not canon.

## Summary
Used by [[example-mara-voss]].

## Rules
## Inputs and outputs
## Dependencies
## Tuning parameters
## Implementation notes (Godot)
## Open questions
