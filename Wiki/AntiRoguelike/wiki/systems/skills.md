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
  - "Skills are not kept across loops. It's not an experience system: what is kept is the knowledge of where each skill is learned."
  - "Learning something again from a book, scroll or conversation already used in an earlier loop costs no steps."
  - "Reading the journal (codex) never costs steps; the player may research or remember things as the player, not the character."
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
- **Not kept (owner, 2026-12-07).** It's not an experience system. Each loop Seth has to learn the skill again; what the player keeps is the **knowledge of where it is learned**.
- **Relearning is free.** A book, scroll or conversation that already taught something in an earlier loop costs **no steps** the next time. Conversations already worked this way (lines heard before are free); books do too now (built 2026-12-07, see below).
- **The journal is free** too: reading the codex never costs steps. Not immersive, but the player should be able to research or remember things as the player, not as Seth.
- **The UI has to say so** (owner): anything that costs nothing says "free" (see Implementation notes).
- Skills show in the codex (a Skills tab, or in Notes) and on the inventory screen.

## Inputs and outputs
- **In:** conversations, books, scrolls.
- **Out:** new actions or passive abilities.

## Dependencies
[[knowledge-progression]], [[dialogue]], [[inventory-and-equipment]], [[stealth]].

## Tuning parameters
None yet.

## Implementation notes (Godot)
Skills themselves aren't built. Proposal: a `SkillData` resource per skill in `data/skills/`, held in `DayState.skills` (for the day), with `LoopState` remembering where each was learned; a Dialogue Editor tag "player learns the skill {skill}"; `ItemData.teaches` rows `skill:<id>` for books and scrolls.

**Free rereads (built 2026-12-07):**
- `LoopState.read` remembers every book read in any loop. Reading one again (a knowledge book or a spellbook) costs no step, and the log says "You read the X again (free: you've read it before)."
- The inventory screen shows what E does and what it costs for the selected item: "E: read (1 step)", "E: read again (free)" (in green), "E: equip (1 step)", "E: take off (free)", "E: use (1 step)", "E: aim it (1 step when cast; used up)".
- Dialogue: the hint line shows "Heard before: free" on a line heard in an earlier loop, and a running "This talk: free / N steps". Choices picked in an earlier loop end with "(free)" (or their step cost); choices never picked still show "?".
- Tests: `tests/test_teaching.gd`, `tests/test_dialogue.gd`.

## Open questions
- Spells from spellbooks already work like this (for the day; rereading is now free). Scrolls are used up, so "free" only applies if the scroll is found again.
- Which skills besides stealth?
