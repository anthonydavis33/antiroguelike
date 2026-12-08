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
  - "Melee is bump-to-attack: walking into an enemy attacks it. Anyone, friendly or not, can be attacked on purpose (Shift + direction)."
inputs: ["player action", "equipped items", "enemy vision"]
outputs: ["damage", "enemy deaths", "loot drops"]
dependencies:
  - "[[turn-and-step-system]]"
  - "[[inventory-and-equipment]]"
  - "[[deterministic-world]]"
  - "[[conditions]]"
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
godot_notes: "scripts/combat/ (CombatStats resource, Combat rules, CombatHud, NpcOverlay, AimMode, Projectile, SpellData); data/combat/*.tres placeholder stats; data/spells/*.tres; TurnManager resolves attacks, shots, sight and enemy pathing; RouteNPC hostile/vision/chase; tests/test_combat.gd, tests/test_ranged.gd"
sources: [raw/gdd.md, raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md]
last_reviewed: 2026-12-07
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

### Attacking (decided 2026-11-28)
- **Bump to attack:** walking into an enemy attacks it, as in ADOM. It costs 1 step.
- **Anyone can be attacked on purpose** (owner, 2026-11-28): Shift + a direction attacks whoever is there, friends included. Walking into a friendly NPC never attacks it by accident.

## Inputs and outputs
- **In:** the player's action and equipped items.
- **Out:** damage, enemy deaths, loot drops.

## Dependencies
- [[turn-and-step-system]], [[inventory-and-equipment]], [[deterministic-world]]

## Tuning parameters
See the stat list in `parameters`. No numbers yet.

## Implementation notes (Godot)
Built 2026-11-28 (melee, draft). **All numbers are placeholders**, and three rules below were placeholders the owner didn't answer yet (marked):
- **Stats** are `CombatStats` resources in `data/combat/` (one per kind: `seth`, `skeleton`, `veronica`, `trina`, `trinas_dog`). Characters link theirs in `stats`. A hostile NPC also has `hostile`, `vision_range` (5) and `give_up_steps` (3).
- **One hit** (`scripts/combat/combat.gd`): damage = weapon damage + strength (agility for finesse) - defence, at least 0; x2 if vulnerable, 0 if immune. Then the target may dodge (dodge % + 1 per agility + 0.5 per luck); otherwise a crit (crit % + 0.5 per luck) doubles it. **No damage roll** (placeholder rule: only dodge and crit are random, so known stats tell you what a hit does).
- **Seth fights with his fists** (placeholder until inventory): 1 bludgeoning damage + strength 1. Skeletons are weak to bludgeoning, so each punch does 2 against their defence of 1.
- **Placeholder numbers:** Seth 20 HP, dodge 5, crit 5, all character stats 1. Skeleton 8 HP, defence 1, dodge 5, crit 5, "rusty sword" 2 slashing. Veronica 6 HP, Trina 4, the dog 5; they don't fight back.
- **Vision:** a 90-degree cone in front of the enemy, `vision_range` cells long, blocked by cave rock, building walls and trees (props in the `blocks_sight` group). An enemy also senses anyone right next to it.
- **Chasing:** when a hostile NPC sees the player it leaves its route ("!" above it), walks toward them (shortest way around walls and water) and attacks when next to them. If it can't see the player for `give_up_steps` steps it gives up ("?"), **walks back to the spot where it left its route, and carries on from there** (placeholder rule).
- **Death:** a killed NPC fades away and stays dead for the rest of the day, even if the player leaves the area and comes back. At 0 HP Seth dies and the loop restarts, as after the demons' overrun. Seth's HP carries between areas during the day.
- **Knowledge** (kept across loops, `LoopState.known_stats`): hitting an enemy reveals its HP (its health bar shows "?" until then) and defence, and whether it's weak or immune to the damage type used. Being hit reveals its attack. **Beating one** reveals everything else (attack, dodge, crit, character stats) except weaknesses and immunities, which only trying a damage type shows (owner, 2026-12-07). All of it goes in the codex ([[knowledge-progression]]).
- **Showing vision:** from the loop after you've seen a hostile NPC, the cells it can see are tinted red (with its path preview), so you can sneak past. GDD: "vision could be one of the things turned on after loop one".
- **HUD:** HP and a short combat log (bottom left), floating damage numbers, health bars over hurt or fighting NPCs. Placeholder visuals.
- Weapons and armour come from the inventory, and enemies drop loot (2026-11-30, see [[inventory-and-equipment]]).
- Not built yet: Trina running to her parents when hurt (and them coming after the player), ranged and magic enemies ([[skeleton-archer]], [[skeleton-mage]], drafted 2026-12-07), [[conditions]] (on fire and others) and [[stealth]].

## Ranged and magic in Godot (2026-11-30)
Built for the player (first pass; all numbers placeholders):
- **Bows:** a bow goes in the main hand ([[inventory-and-equipment]]). **F** aims it. It isn't a melee weapon: next to an enemy Seth still punches. The draft **shortbow** shoots 2 piercing, range 5, and needs no arrows.
- **Spells:** **C** aims a spell Seth has learned today (**C** again switches to the next one). A spell costs **mana**. Seth has 6 mana, plus 2 per point of intelligence (8 with his 1 intelligence). Mana comes back at **1 point every 5 steps**. Learned from a **spellbook**: reading it costs 1 step and teaches the spell for the rest of the day (the book is kept). Draft spells: **Firebolt** (3 mana, 4 fire, range 5) and **Frost shard** (3 mana, 4 ice, range 5).
- **Scrolls:** reading a scroll (from the inventory) aims its spell once, **without mana**; the scroll is used up when it's cast (GDD: activating a magic scroll costs a step). Draft: scroll of frost shard.
- **Aiming** (GDD: see the path and whether it will hit): the cursor starts on the nearest creature in reach (clear shots first). Arrows move it, **Tab** jumps to the next creature, **F / E** shoots, **Esc** cancels (nothing spent). The path is drawn cell by cell, green up to what it will hit and red past a wall or beyond the range; a line at the top says "Will hit the skeleton", "Will hit Veronica first", "Blocked" or "Out of range", with the target's HP once known.
- **A shot** costs 1 step (plus the spell's mana), flies in a straight line, stops at whatever blocks sight (rock, walls, trees), and hits the **first creature in the way**, friend or foe. Range is counted in cells, diagonals counting as 1. Damage: the shot's damage **plus agility (bows) or intelligence (spells)**, minus defence, with the usual dodge, crits, weaknesses and immunities, learned as with melee (e.g. ice reveals that cinder demons are weak to it, fire that they're immune).
- An enemy that's shot knows where Seth is and comes for him, even if it didn't see him.
- Where to find them (placeholders): the **shortbow** on the rug in Seth's house ([[starting-town]]); the **book of firebolt** and **2 scrolls of frost shard** on the cave floor near the entrance ([[first-cave]]). Items placed by hand use `ItemSpot` nodes in the scene.
- The HUD shows mana next to HP; the inventory screen lists the spells learned today. Not on the world map.
- Test: `tests/test_ranged.gd`. Screenshots: `tests/capture_ranged.gd`.

## Attack animations (2026-11-30)
- An attack plays the attacker's **attack animation** with a small lunge, where it has one; others still just lunge. Seth: Pixellab skeleton-v3 `cross-punch`, 6 frames, 4 directions, group `b02169ec-9a3c-4953-a1e3-023fe3d0d718`, with normal maps. Skeleton: the same clip, group `78f7cab0-1e6e-4abf-9392-078dcbc0a658` (a first try with a custom slash, `75153f33-d88e-4f7d-b18c-a4927ed60df1`, had artefacts and isn't used). Frames `attack_<dir>_<i>.png`, played at 14 frames a second (`attack_fps`). Drafts — awaiting approval.
- Demons ([[cinder-demon]], [[hollow-stalker]], [[magma-brute]], [[arcane-wraith]]) get theirs once their designs are approved.

## Open questions
- Is there an attack stat, or only damage from the weapon plus character stats? (There is no hit chance.) The skeleton pitch lists "attack" as something to learn; the draft treats it as the enemy's weapon damage.
- Fixed damage (draft) or a damage range per weapon?
- What does Seth fight with before he has an inventory? (Draft: fists.)
- What are the dodge and crit numbers, and how much do agility and luck add? (Draft: +1 dodge per agility, +0.5 dodge and crit per luck.)
- What do ranged and magic use up? For now spells use mana and bows need no arrows. How many tiles wide is the screen? (Range 5 for now; the screen shows about 4 cells either side vertically and 4–5 horizontally at the current zoom.)
- Is a learned spell knowledge that carries over to the next loop, or (as now) only for the day?
- Mana regeneration (1 per 5 steps for now)?
- Should solid props that don't block sight (stalagmites) stop shots?
- Vision cone width and range per enemy. (Draft: 90 degrees, 5 cells.)
- Once an enemy gives chase, does it ever give up? (Draft: after 3 steps out of sight it walks back to where it left its route.)
- What do friendly NPCs do when attacked? (GDD for Trina: she runs to her parents, who come after the player. Not built; for now they just get hurt.)
