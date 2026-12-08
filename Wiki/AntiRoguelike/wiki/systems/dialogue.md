---
type: system
id: dialogue
name: "Dialogue"
status: draft
category: dialogue
summary: "Conversations written as dialogue pitches; lines, choices, requirements and effects run in the game, and what was said is kept across loops."
rules:
  - "Talking: stand next to someone, face them and press E. The NPC can also start a conversation (when Seth reaches a place, or blocks their path)."
  - "A line heard for the first time ever costs 1 step; lines heard in an earlier loop are free to read again (GDD)."
  - "From the second loop, choices never picked before show a '?' (GDD)."
  - "A choice whose requirement isn't met is hidden, or greyed out when marked 'shown when locked'."
  - "Lines, choices and facts heard or learned are knowledge kept forever; quests, items, flags and moods reset with the day."
inputs: ["dialogue pitches (raw/dialogue-pitches)", "player actions (E, choices)", "LoopState and DayState", "player stats"]
outputs: ["knowledge (heard lines, chosen choices, facts)", "quests started, advanced, finished or failed", "items given and taken", "flags and moods", "NPCs following Seth", "steps spent"]
dependencies:
  - "[[knowledge-progression]]"
  - "[[turn-and-step-system]]"
  - "[[time-loop]]"
parameters: {step_per_new_line: 1, nearby_cells: 3, question_mark_from_loop: 2}
godot_notes: "tools/dialogue_editor/export_dialogue.py -> data/dialogue/dialogue.json; scripts/dialogue/ (DialogueDB, DialogueRules, DialogueBox, QuestHud); PlaceMarker for named places; TurnManager starts conversations, forced ones and followers; tests/test_dialogue.gd"
sources: [raw/gdd.md, raw/dialogue-pitches/Pitch-Veronica-Base-Dialogue.md, raw/dialogue-pitches/Pitch-Veronica-NoKiss-Dialogue.md, raw/quest-pitches/qp-trina-dog.md]
last_reviewed: 2026-11-29
---

# Dialogue

## Summary
Conversations are written as dialogue pitches (one file per conversation, in `raw/dialogue-pitches/`), usually with the Dialogue Editor. The format and every tag are in `templates/pitches/dialogue-tags.md`. The game reads them and runs them: lines, choices, requirements, effects, quests. Like everything in the [[time-loop]], what was said is kept as knowledge ([[knowledge-progression]]); the rest of the day resets.

## Rules
- **Talking:** stand next to someone, face them and press **E**. The conversation is the one whose first speaker is that character. If they have several, the most specific one that's available wins (one with its own requirements, or one that starts at a line with a requirement, such as Trina's "You found him!").
- **NPCs can start it:** "when seth reaches a place" (named places are PlaceMarkers in the area) or "when blocked". "npc forces" means Escape doesn't leave it.
- **Steps (GDD):** a line heard for the first time ever costs 1 step ("steps:" on a line or choice changes that). Lines heard in an earlier loop are free. The steps are spent when the conversation ends (placeholder rule, see open questions).
- **"?" (GDD):** from loop 2, choices never picked show a "?".
- **Keep talking:** a choice that leads to `back` returns to the line before and its choices (no step, its effects don't repeat); on the first line it stays there (e.g. Veronica's "Kiss Veronica"). `end` closes the conversation.
- **Bold choices:** buttons can't show bold, so `**` is dropped; a choice written all in bold shows as an action (*Say Nothing*).
- **Locked choices** are hidden, or greyed out with "shown when locked: yes" (showing the "locked text" if there is one).
- **Kept forever:** lines heard, choices picked, facts learned ("player learns"), people talked to, flags set "forever", quests finished. **Reset with the day:** quests in progress, items, flags, moods.

## Inputs and outputs
See frontmatter. Quests started in dialogue show at the top right of the screen.

## Dependencies
[[knowledge-progression]], [[turn-and-step-system]], [[time-loop]]. Quests: [[lost-dog-quest]].

## Tuning parameters
See frontmatter `parameters`.

## Implementation notes (Godot)
Built 2026-11-29.
- **From pitches to the game:** `tools/dialogue_editor/export_dialogue.py` turns every dialogue pitch into `data/dialogue/dialogue.json`. The Dialogue Editor runs it on every save; after editing a pitch by hand, run it yourself.
- **Placeholders:** `data/dialogue/placeholders/` holds stand-in conversations written by Claude so the [[lost-dog-quest]] can be played: Trina's quest conversation and the dog's ("Come on, boy"). They're not canon and are dropped automatically once a real conversation for that character starts the same quest (or, for one that starts none, once the character has any real conversation).
- **Scripts** (`scripts/dialogue/`): `DialogueDB` loads the data; `DialogueRules` checks requirements and applies effects; `DialogueBox` shows and runs a conversation (W/S or the arrow keys move between choices, E/Enter/Space or 1–9 pick, Escape leaves); `QuestHud` lists today's quests.
- **Places:** `PlaceMarker` nodes name cells in an area (in Stillbrook: "front door of Seth's house", the cell inside the door, (30, 9); "outside Seth's house", the cell just outside, (30, 10)). "npc at" also matches the cell of a Route Editor note with that text.
- **Followers:** "npc follows seth" makes an NPC walk one step behind Seth, also into other areas (not on the world map). Seth swaps places with a follower instead of bumping into it. Taking an item named after a follower ("takes trinas-dog") ends the following: it stays where it is for the rest of the day.
- **Nearby** means within 3 cells.
- Someone whose mood today is upset, angry, sad or crying and has no conversation left says they won't talk to Seth.
- Not built yet: "npc calls out" (counts as the player starting it), "npc walks to", "npc leaves", stat buffs from dialogue, "interrupt", "bark", "reacts to". They're ignored with a warning in Godot's output.

- **Knowledge effects (2026-12-07):** a conversation can teach codex knowledge (weaknesses, immunities, a creature's numbers, a path, a place, a note), kept forever. See [[knowledge-progression]] and the tag guide (`templates/pitches/dialogue-tags.md`).

## Open questions
- Steps: should a conversation's steps be spent line by line (so NPCs keep walking while you talk), or at the end as now? Can an NPC walk away mid-conversation?
- Should the "?" on unpicked choices also show on the first loop?
- How close is "nearby"? (Draft: 3 cells.)
- How should a following NPC behave when Seth fights (does the dog get hurt, run, help)?
