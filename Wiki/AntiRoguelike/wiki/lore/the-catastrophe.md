---
type: lore
id: the-catastrophe
name: "The Catastrophe"
status: draft
category: event
era: "the looping day"
related:
  - "[[time-loop]]"
  - "[[broken-time]]"
  - "[[the-maw]]"
sources: [raw/gdd.md]
last_reviewed: 2026-11-30
---

# The Catastrophe

## Summary
The catastrophic event that ends every loop, and part of the story. When the player's step budget runs out, mages inside [[the-maw]] open a doorway to hell and demons pour out across the world. That moment is what the player is trying to stop. Getting there isn't easy: the Maw is beyond the mountains.

## Details
- Triggered by the step budget running out.
- Mages inside [[the-maw]] open a doorway to hell; demons pour out and cover the world.
- **Time to death depends on distance:** the further the player is from the Maw, the longer the demons take to arrive.
- On the [[world-map]], the player sees tiles turn into demon lands. At player level, demons pour into the area.
- The player can fight the demons, but they will overtake them.

## In Godot (2026-11-30)
- **The demons come from [[the-maw]]** (owner, 2026-11-30). In the finished game they will pour out of the Maw and cross the world, and the player will have much longer; for now the journey is **faked from data** (`data/world/maw_front.tres`, a `MawFront`, all numbers placeholders):
  - The Maw has a world-map tile, for now (9, -3): beyond the northern mountains, off the drawn map.
  - The demon front covers **2 steps per world-map tile**. Demons reach the player **6 steps** after the front reaches their tile, and the **overrun** comes **10 steps** after that.
  - So the nearer the player is to the Maw, the sooner the demons come, and it works wherever they are: Stillbrook (12 tiles away) +30 steps, overrun +40; the first cave (8 tiles) +22, overrun +32.
  - The player can read it: the closer the demons are when the catastrophe hits, the closer the Maw. The combat log says which way they come from ("The Maw has opened. Demons are coming from the north-east.").
- At player level, a `DemonSpawner` gives each demon a time it's due to reach its prey. It appears out of Seth's sight, **on the Maw's side**, about as many steps' walk away as it still has to go, so it arrives on time. If the area doesn't reach that far on that side, it is still on its way and appears later, at the edge. If the area has no ground on the Maw's side, they find a way round. **2 demons** come first, then one more every **3 steps**, up to **6** hunting Seth (demons sent after other characters don't count).
- Demons hunt: no route, they always know where their prey is and take the shortest way (round houses, through doors), and attack when next to it. Standing still in the middle of Stillbrook, the first two appear about 7 steps after the catastrophe in the north-east and reach Seth about 29 steps after it.
- **On the world map** the demons cover the land tile by tile from the Maw: the overrun comes when they reach Seth's tile (+30 on Stillbrook's tile, +22 on the cave's). Each tile turns **red** as the demons reach it, so the player watches the front spread out from the Maw (`scripts/world/demon_lands.gd`). Unique corrupted art for that land is planned for the [[post-mvp]] pass.
- **The demons attack everyone, not just Seth** (owner, 2026-11-30): every other character on screen or near enough (within 10 cells of Seth), enemies included, gets **one demon of its own**, sent from about as far away. It hunts that character and attacks it; enemies that can fight (skeletons) strike back. When its prey is dead, the demon comes for Seth. Characters who come near later get theirs then. Whoever dies stays dead for the rest of the day. Seth sees these fights in the combat log when they're on screen.
- Nothing is random: where they appear depends only on the area and where Seth stands.
- The **overrun** ends the day when the area's time is up (see above), whether the demons have caught him or not; they can also kill him sooner in a fight.
- Kinds so far (drafts): [[cinder-demon]], [[hollow-stalker]], [[magma-brute]], [[arcane-wraith]], taken in turn.

## Connections
Likely tied to why time is broken ([[broken-time]]). That link is not stated in the GDD.

## Open questions
- Who are the mages, and why do they open the doorway?
- Does the catastrophe itself break time, or is it a symptom ([[broken-time]])?
- Are the demons a faction with their own page? (Each kind has a character page for now.)
- Should demons follow Seth between areas? Today each area sends its own, and leaving an area loses the ones chasing him.
