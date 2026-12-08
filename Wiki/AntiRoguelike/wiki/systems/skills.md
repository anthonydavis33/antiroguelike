---
type: system
id: skills
name: "Skills"
status: draft
category: progression
summary: "Abilities Seth learns (stealth and others), through conversation, books, scrolls or other means."
rules:
  - "Skills are learned through conversation, books or scrolls, or other means not decided yet."
  - "Stealth is one of them."
inputs: ["conversations", "books", "scrolls"]
outputs: ["new actions or passive abilities for Seth"]
dependencies:
  - "[[knowledge-progression]]"
  - "[[dialogue]]"
  - "[[inventory-and-equipment]]"
  - "[[stealth]]"
parameters: {}
godot_notes: "Not built. Proposal: SkillData resources in data/skills/; LoopState.skills (kept) or DayState.skills (day only); a dialogue effect 'player learns the skill {skill}' and ItemData.teaches rows 'skill:<id>'."
sources: []
last_reviewed: 2026-12-07
---

# Skills

## Summary
Owner (chat, 2026-12-07): skills are learned **through conversation, books or scrolls, or other means** not thought of yet. [[stealth]] is the first one named. This uses the same routes as knowledge ([[knowledge-progression]]): talking takes steps, reading takes a step.

The rest is a **draft proposal by Claude**.

## Rules
- A skill is an **action or passive ability** Seth doesn't start with: sneaking, seeing hidden things, picking locks, swimming across the river, a weapon technique.
- **Ways to learn one:**
  - **Conversation:** a dialogue effect, written in the Dialogue Editor like the knowledge effects ([[dialogue]]): `player learns the skill [[stealth]]`.
  - **Books:** reading costs a step and the book is kept, like the torn journal ([[inventory-and-equipment]]).
  - **Scrolls:** used up when read.
  - **Other means**, open for now (practice? a trainer? a quest reward?).
- **Kept or not?** This is the big question. Knowledge is kept across loops; spells from spellbooks are currently **for the day only**. Two options:
  - **Kept forever:** skills are knowledge in Seth's head, which fits "you win by learning the world". The loop gets faster as Seth learns more.
  - **Day only, but learning gets faster:** the skill has to be re-learned each loop, but once learned the conversation can be skipped (a short version), so it costs fewer steps on later loops.
  - Possible split: **conversations and books teach for good** (Seth understood it); **scrolls grant it for the day** (magic that wears off).
- Skills show in the codex (a Skills tab, or in Notes) and on the inventory screen.

## Inputs and outputs
- **In:** conversations, books, scrolls.
- **Out:** new actions or passive abilities.

## Dependencies
[[knowledge-progression]], [[dialogue]], [[inventory-and-equipment]], [[stealth]].

## Tuning parameters
None yet.

## Implementation notes (Godot)
Not built. Proposal: a `SkillData` resource per skill in `data/skills/`; `LoopState.skills` if kept (or `DayState.skills` if for the day); a Dialogue Editor tag "player learns the skill {skill}"; `ItemData.teaches` rows `skill:<id>` for books and scrolls.

## Open questions
- Are skills kept across loops, or for the day only? Is it different for books, conversations and scrolls?
- Should learned spells follow the same rule as skills?
- Which skills besides stealth?
