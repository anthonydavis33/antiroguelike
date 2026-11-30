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
- When the step budget runs out, a `DemonSpawner` in every area (not the world map) sends in **2 demons**, out of the player's sight and about **30 steps' walk** away, from different sides. Then **one more every 6 steps**, each a little closer, up to **6** hunting Seth (demons sent after other characters don't count).
- Demons hunt: no route, they always know where Seth is and take the shortest way (round houses, through doors), and attack when next to him. Standing still in the middle of Stillbrook, the first reaches Seth after about 24 steps (the town is smaller than 30 steps across).
- **The demons attack everyone, not just Seth** (owner, 2026-11-30): every other character on screen or near enough (within 10 cells of Seth), enemies included, gets **one demon of its own**, sent from about as far away. It hunts that character and attacks it; enemies that can fight (skeletons) strike back. When its prey is dead, the demon comes for Seth. Characters who come near later get theirs then. Whoever dies stays dead for the rest of the day. Seth sees these fights in the combat log when they're on screen.
- Nothing is random: where they appear depends only on the area and where Seth stands.
- The **overrun** still ends the day **40 steps** after the catastrophe (20 on the world map), whether the demons have caught him or not; they can also kill him sooner in a fight.
- Kinds so far (drafts): [[cinder-demon]], [[hollow-stalker]], [[magma-brute]], [[arcane-wraith]], taken in turn.

## Connections
Likely tied to why time is broken ([[broken-time]]). That link is not stated in the GDD.

## Open questions
- Who are the mages, and why do they open the doorway?
- Does the catastrophe itself break time, or is it a symptom ([[broken-time]])?
- Are the demons a faction with their own page? (Each kind has a character page for now.)
- Should demons follow Seth between areas? Today each area sends its own, and leaving an area loses the ones chasing him.
