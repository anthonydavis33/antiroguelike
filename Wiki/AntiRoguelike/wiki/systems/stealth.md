---
type: system
id: stealth
name: "Stealth"
status: draft
category: combat
summary: "Stealthed creatures can't be seen until close or revealed; once met, their path shows but not their body. Seth can learn stealth as a skill."
rules:
  - "Some creatures are stealthed: their body can't be seen."
  - "After the player has encountered a stealthed creature, its path is shown on later loops, but not its body."
  - "A stealthed creature's body shows when Seth is within a certain distance of it."
  - "A spell, skill or tool that grants sight reveals stealthed creatures."
  - "Stealth is also an ability Seth can learn."
  - "Skills are learned through conversation, books, scrolls or other means."
inputs: ["distance to the creature", "sight-granting spells, skills and tools", "knowledge of the creature"]
outputs: ["whether a creature is drawn", "whether enemies see Seth"]
dependencies:
  - "[[combat]]"
  - "[[knowledge-progression]]"
  - "[[skills]]"
parameters:
  reveal_distance: ""
godot_notes: "Not built. Proposal: CombatStats.stealthed and reveal_distance; RouteNPC hides its sprite unless revealed; the known path preview still draws."
sources: []
last_reviewed: 2026-12-07
---

# Stealth

## Summary
Owner's idea (chat, 2026-12-07). Two halves:
1. **Stealthed enemies.** After you've encountered one you can see its **path but not its body**, unless you're within a certain distance, or have a spell, skill or tool that gives that kind of sight.
2. **Stealth for Seth**, as an ability he can learn (see [[skills]]).

The rules in the frontmatter are the owner's; the details below are a **draft proposal by Claude**.

## Rules

### Stealthed creatures
- A stealthed creature isn't drawn. **The first time** Seth meets one, he only knows something is there when it's close or when it attacks. (Proposal: a shimmer or footprints at the reveal distance.)
- **On later loops** its route preview shows ([[knowledge-progression]], [[deterministic-world]]): the player knows *where it walks* even though they can't see *where it is right now*. Since the world is the same every loop, a player who counts steps can work out where it is. That's the intended skill.
- **Revealed** when:
  - Seth is within its **reveal distance** (proposal: 2 cells, per creature);
  - Seth has a sight effect: a spell (e.g. "See the unseen"), a skill, or a tool (e.g. a lantern of true light, a dust to throw);
  - it attacks (it shows for that step).
- Once revealed it's drawn and can be targeted normally; when hidden it can still be hit by bumping into its cell or by a shot along its line.
- Its codex page and inspect text work as for other creatures, but inspect on an empty-looking cell says nothing unless it's revealed.
- **Candidate:** the [[hollow-stalker]] (a gaunt shadow demon, already "hard to hit") would suit stealth. A cave creature would let the player meet stealth before the catastrophe. (Open question.)

### Stealth for Seth
- A **skill** ([[skills]]), learned through conversation, books, scrolls or other means. (Who teaches it is a story question.)
- Proposal for what it does: while sneaking (a toggle, e.g. **V**), enemies' **vision cones are shorter** against Seth (say, by 2 cells), and an enemy that would see him only notices him if he's in the near part of its cone. Sneaking could cost extra steps per move, so it trades time (the [[time-loop]] budget) for safety. That fits the loop's main tension.
- Combined with the red vision cones Seth already learns ([[combat]]), this makes sneaking past enemies a real route through an area.
- Later: noise. The GDD mentions hearing; running, fighting and doors could make noise that draws enemies, and stealth makes Seth quieter.

## Inputs and outputs
- **In:** distance, sight effects, what the player knows.
- **Out:** whether a creature is drawn; whether enemies notice Seth.

## Dependencies
[[combat]] (vision), [[knowledge-progression]] (paths kept across loops), [[skills]].

## Tuning parameters
Reveal distance per creature; how much sneaking shortens enemy vision; the step cost of sneaking.

## Implementation notes (Godot)
Not built. Proposal: `CombatStats.stealthed` and `reveal_distance`; `RouteNPC` hides its sprite and overlay unless revealed; the known-path preview already draws for known NPCs; a `sees_hidden` flag on Seth set by spells, skills or items. Sneaking would scale `vision_range` in `TurnManager`'s sight check.

## Open questions
- Which creature is the first stealthed one, and where?
- How close does Seth have to be to see one?
- What does sneaking cost (extra steps per move)? Is it a toggle?
- Who or what teaches Seth stealth?
