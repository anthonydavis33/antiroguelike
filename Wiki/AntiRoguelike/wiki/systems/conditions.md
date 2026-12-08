---
type: system
id: conditions
name: "Conditions"
status: draft
category: combat
summary: "Lasting effects on a creature, like being on fire, that act every step until they end or are removed; each creature reacts to each condition in its own way."
rules:
  - "Some attacks give the target a condition (owner: a firebolt sets its target on fire)."
  - "A condition acts every step (on fire: damage every step) until it runs out or is removed (put out)."
  - "Each creature has a reaction to each condition: normal, immune (can't get it) or healed by it (on fire heals it)."
  - "The same pattern applies to every condition; more are added over time."
  - "There is no starter set: conditions come from the things you use (firebolt sets things on fire)."
  - "Conditions are deterministic: what gives a condition, how long it lasts and what it does are fixed, so learned knowledge predicts them."
inputs: ["attacks with a damage type", "spells", "items", "terrain"]
outputs: ["damage or healing over time", "changed stats", "knowledge of reactions"]
dependencies:
  - "[[combat]]"
  - "[[turn-and-step-system]]"
  - "[[knowledge-progression]]"
parameters:
  on_fire: "from firebolt; damage each step; ends after a few steps or when put out"
godot_notes: "Not built. Proposal: a ConditionData resource per condition (data/conditions/), a per-creature reaction map on CombatStats (immune / heals / normal), and TurnManager ticking conditions once per world step."
sources: []
last_reviewed: 2026-12-07
---

# Conditions

## Summary
Owner's idea (chat, 2026-12-07): combat gets "slightly system" effects. Casting **firebolt** at something sets it **on fire**; it then takes damage every turn until the fire is put out or goes out. Some things **can't be set on fire**, and some are **healed** by it. The same pattern should carry over to other conditions, and more can be added over time.

Everything below "Rules" is a **draft proposal by Claude** for the owner to edit.

## Rules
- An attack, spell, item or place can give a creature a **condition**.
- While it lasts, the condition **acts once per step** (the world's turn, [[turn-and-step-system]]).
- It ends when it **runs out** (a fixed number of steps) or is **removed** (put out, cured).
- Every creature has a **reaction** to every condition: **normal**, **immune** (it never gets it) or **healed** (the effect heals instead of hurting). A [[cinder-demon]] could be healed by fire; a [[skeleton]] can't be poisoned.
- **Deterministic** ([[deterministic-world]]): whether an attack gives a condition and how long it lasts are fixed, not rolled, so a player who knows the rules can plan around them. (Open question: should the chance be rolled like dodge and crit?)
- **Learned like weaknesses** ([[knowledge-progression]]): a creature's reaction to a condition shows as "?" in the codex and on inspect until Seth sees it happen, or is told, or reads it.

### None to start with (owner, 2026-12-07)
Conditions come from the **things you use**: firebolt sets things on fire, and so on. There's no starter set; a condition is added when a spell, weapon, item or creature that causes it is added. The first is **on fire**, from firebolt.

| Condition | Comes from | Each step | Ends |
|---|---|---|---|
| **On fire** | Firebolt (and later other fire) | fire damage (draft: 1) | after a few steps (draft: 3), or put out |

Later conditions follow the same pattern (what gives it, what it does each step, what ends it, who is immune or healed), and can interact (e.g. something wet can't catch fire).

### Seth and conditions
Seth gets conditions too (a [[skeleton-mage]] firebolt sets him on fire). The HUD shows his conditions and how many steps they have left; NPC overlays show theirs. Stepping into the river could put him out ([[starting-town]]).

## Inputs and outputs
- **In:** attacks and spells (by damage type), items (potions, oil), places (rivers, fire).
- **Out:** damage or healing over time, changed stats, and knowledge of each creature's reactions.

## Dependencies
[[combat]], [[turn-and-step-system]], [[knowledge-progression]].

## Tuning parameters
How long each condition lasts, how much it does each step, and what ends it.

## Implementation notes (Godot)
Not built. Proposal:
- A `ConditionData` resource per condition in `data/conditions/` (name, steps, per-step effect, what ends it, what it cancels).
- Attacks and spells list the condition they give (`SpellData.gives`, `ItemData.gives`).
- `CombatStats.reactions`: a map of condition to `immune` or `heals` (everything else is normal).
- `TurnManager` ticks every creature's conditions once per world step; the HUD and `NpcOverlay` show icons with steps left.

## Open questions
- Does getting a condition always happen, or is it a roll?
- Does fire spread to neighbours (grass, trees, other creatures)?
- Can Seth put himself out (stand still, step in water)?
