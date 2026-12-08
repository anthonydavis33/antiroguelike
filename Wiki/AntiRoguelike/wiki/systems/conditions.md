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
  - "Conditions are deterministic: what gives a condition, how long it lasts and what it does are fixed, so learned knowledge predicts them."
inputs: ["attacks with a damage type", "spells", "items", "terrain"]
outputs: ["damage or healing over time", "changed stats", "knowledge of reactions"]
dependencies:
  - "[[combat]]"
  - "[[turn-and-step-system]]"
  - "[[knowledge-progression]]"
parameters:
  starter_set:
    on_fire: "from fire attacks; damage each step; ends after a few steps or when put out"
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

### Proposed starter set
Only **on fire** comes from the owner; the rest are proposals that use the existing damage types ([[combat]]):

| Condition | Comes from | Each step | Ends | Notes |
|---|---|---|---|---|
| **On fire** | fire attacks (firebolt) | 1 fire damage | after 3 steps, or put out by water or ice | spreads to dry things next to it? (open question) |
| **Chilled** | ice attacks | moves only every other step | after 3 steps; fire ends it | puts out fire |
| **Shocked** | lightning | can't act next step | after 1 step | short, strong |
| **Corroded** | acid | defence -1 | after 4 steps | makes armoured things soft |
| **Poisoned** | poison weapons, bites | 1 damage | after 5 steps, or cured by a potion | skeletons immune |
| **Bleeding** | slashing crits? | 1 damage | after 3 steps, or bandaged | bloodless things immune |
| **Wet** | water, rain, rivers | nothing on its own | after a few steps | can't catch fire; doubles shock |

**Interactions** are what make this a system: fire and chill cancel out, wet stops fire and boosts lightning, and so on. They should be few and easy to read.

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
- Which conditions to start with (only "on fire" for now?), and are the proposed ones right?
- Does getting a condition always happen, or is it a roll?
- Does fire spread to neighbours (grass, trees, other creatures)?
- Can Seth put himself out (stand still, step in water)?
