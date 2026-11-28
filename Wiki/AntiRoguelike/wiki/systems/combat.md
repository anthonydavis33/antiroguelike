---
type: system
id: combat
name: "Combat"
status: draft
category: combat
summary: "ADOM-style turn-based combat with melee, ranged and magic options."
rules:
  - "Combat is turn based: the player moves or attacks, then the enemy acts."
  - "Attacking costs steps like any other action."
  - "Melee, ranged and magic are all planned combat options."
  - "Enemies have vision. If an enemy sees the player, it heads toward them to fight."
  - "Enemy vision may be shown to the player after the first loop."
  - "Stats: hit points, defence (flat damage reduction, can reach 0), dodge (percent chance to evade), critical hit (double damage), immunities and vulnerabilities by damage type."
  - "Character stats: strength, agility, intelligence, luck. They affect combat and dialogue checks; potions and magic items can buff them for a while."
  - "Damage types: physical (bludgeoning, slashing, piercing) and magic (fire, ice, lightning, acid)."
  - "Ranged and magic range depends on the weapon or spell and never goes past the screen; before shooting, the player sees the path and whether it will hit."
  - "Vision is usually a cone blocked by sight-blocking objects; creatures with tremorsense see in a circle. Hearing and sneaking may come later."
  - "An enemy's stats are unknown on the first fight and are revealed by fighting it."
  - "Dodge and crit are rolled at random on every hit; they are not the same every loop."
  - "Attacks have no miss chance. A hit always lands unless the target dodges, and dodge stays fairly low."
inputs: ["player action", "equipped items", "enemy vision"]
outputs: ["damage", "enemy deaths", "loot drops"]
dependencies:
  - "[[turn-and-step-system]]"
  - "[[inventory-and-equipment]]"
  - "[[deterministic-world]]"
parameters:
  stats: [hp, defense, dodge, crit, immunities, vulnerabilities]
  character_stats:
    strength: "adds damage to non-finesse melee weapons; raises HP"
    agility: "adds damage to ranged and finesse melee weapons; raises dodge"
    intelligence: "adds damage to spells; raises max mana"
    luck: "slightly raises crit chance and dodge; may reveal knowledge early (hidden traps, chests that unlock themselves)"
  damage_types:
    physical: [bludgeoning, slashing, piercing]
    magic: [fire, ice, lightning, acid]
  miss_chance: none
  dodge: "percent per hit, kept fairly low"
  mvp: "melee only first"
godot_notes: ""
sources: [raw/gdd.md, raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md]
last_reviewed: 2026-11-27
---

# Combat

## Summary
Turn-based like ADOM: you move or attack, then the enemy does. Every attack is a step against the [[time-loop]] budget.

## Rules
- Player action, then enemy action ([[turn-and-step-system]]).
- Three planned options: **melee**, **ranged**, **magic**.
- Enemies drop fixed loot ([[deterministic-world]]).
- What you have equipped matters ([[inventory-and-equipment]]).
- **Vision:** each enemy can see a certain area. If it sees the player, it leaves its route and heads toward them to fight. Vision can be one of the things unlocked after loop one ([[knowledge-progression]]), so experienced players can sneak past.
- Once fought, an enemy's hit points are known on later loops. Weaknesses are known once found.

### Stats
The point of stats is that the player knows exactly what will happen once they have the data. On a first fight the data is hidden; fighting reveals it.
- **Hit points.** Base numbers get tuned once items exist.
- **Defence:** flat reduction of damage taken. Weak weapons can deal 0 damage.
- **Dodge:** percent chance to evade a hit entirely. Dodge exists because pure defence isn't fun. Keep it **fairly low**.
- **No miss chance.** Attacks always land unless the target dodges.
- **Critical hit:** doubles damage.
- **Rolls are random.** Dodge and crit are a fresh percentage roll on every hit, so the same fight can go differently each loop. (Decided in chat 2026-11-27.)
- **Immunity / vulnerability** to a damage type.
- **Character stats** (also used in dialogue: a quest that needs something heavy moved may not open if Seth isn't strong enough). Potions and magic items can buff them temporarily.
  - **Strength:** damage with non-finesse melee weapons; more HP.
  - **Agility:** damage with ranged and finesse melee weapons; more dodge.
  - **Intelligence:** spell damage; more max mana.
  - **Luck:** a little crit chance and dodge; may reveal knowledge early, e.g. hidden traps, or chests that unlock themselves.

### Damage types
- **Physical:** bludgeoning (mace, hammer, thrown rock), slashing (swords), piercing (rapier, dagger, arrow).
- **Magic:** fire, ice, lightning, acid.

### Ranged and magic
Range depends on the bow or spell (a light crossbow reaches less far than a bow; a low-level magic missile is short). No range goes past the edge of the screen, so camera distance must be fixed before range values are set. When aiming, the player sees the path and whether it will hit.

### Vision
Usually a **cone**, blocked by sight-blocking objects. Creatures with **tremorsense** have a circle instead. **Hearing** (and sneaking to stay quiet) may be added later.

### First playable
Melee first. The first enemy is the melee [[skeleton]].

## Inputs and outputs
- **In:** the player's action and equipped items.
- **Out:** damage, enemy deaths, loot drops.

## Dependencies
- [[turn-and-step-system]], [[inventory-and-equipment]], [[deterministic-world]]

## Tuning parameters
See the stat list in `parameters`. No numbers yet.

## Implementation notes (Godot)

## Open questions
- Is there an attack stat, or only damage from the weapon plus character stats? (There is no hit chance.)
- What are the dodge and crit numbers, and how much do agility and luck add?
- What do ranged and magic use up (ammo, mana)? How many tiles wide is the screen?
- Vision cone width and range per enemy.
- Once an enemy gives chase, does it ever give up and return to its route?
