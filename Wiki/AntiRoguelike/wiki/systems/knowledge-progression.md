---
type: system
id: knowledge-progression
name: "Knowledge Progression"
status: draft
category: progression
summary: "The player progresses by learning the fixed world: enemy movements, loot, locations, dialogue and narrative persist across loops."
rules:
  - "Progression comes from playing and learning the game, not from random rewards."
  - "Learned NPC and enemy movement patterns, loot drops, locations and dialogue carry over to later loops."
  - "Narrative is learned and unlocked over time."
  - "The character's view of the world grows as more things are interacted with."
  - "Knowledge is unlocked in-game: NPC walking paths, dialogue already said, an enemy's hit points once fought, weaknesses once found, and so on."
  - "Enemy vision may also be revealed after the first loop."
  - "From loop 2, the tiles an NPC will walk next are highlighted, up to about 10 steps ahead, fading out with distance, with an arrow by the NPC showing its direction."
  - "Dialogue already chosen can be re-read without spending steps; unknown choices and rewards stay hidden, perhaps marked with a question mark."
  - "The player can inspect people, monsters and most things for a description; stats, vulnerabilities and immunities show once learned."
  - "Everything except knowledge resets each loop."
inputs: ["interactions with NPCs, enemies, places and items"]
outputs: ["persistent known patterns", "persistent known dialogue", "persistent known loot", "unlocked narrative"]
dependencies:
  - "[[deterministic-world]]"
parameters: {path_preview_steps: 10}
godot_notes: "LoopState.known_paths; PathPreview (scripts/world/path_preview.gd) draws known NPC paths."
sources: [raw/gdd.md]
last_reviewed: 2026-12-07
---

# Knowledge Progression

## Summary
Instead of getting stronger at random, the player gets *wiser*. Because the world is hand-made and identical every loop ([[deterministic-world]]), anything learned stays useful. This is what carries across [[time-loop]] resets.

## Rules
- Learn enemy movements, what they drop, and what is where in the world.
- Dialogue already heard is remembered on later loops.
- Narrative is learned and unlocked as you go.
- The character's view of the world expands the more things are interacted with.
- "The game unveils itself as you play it."

### What unlocks across loops
| Unlock | How |
|---|---|
| An NPC's walking path | Observe it |
| Dialogue already said | Talk to them |
| An enemy's hit points | Fight it |
| An enemy's weakness | Find it |
| What a character drops | See it die (built 2026-11-30) |
| An enemy's vision | Possibly shown after loop one ([[combat]]) |
| The step meter itself | Shown from the second loop on ([[time-loop]]) |

The GDD says "and so on", so this list is open-ended. Each character page records its own unlocks in `loop_knowledge`. Items, gold and equipment do **not** carry over.

### How knowledge is shown (from loop 2)
- **Paths:** the tiles a known NPC will walk are highlighted about **10 steps ahead**, fading with distance so the 11th tile is invisible. An arrow next to the NPC shows its direction. As the NPC moves, the highlight moves with it and reveals the next tile.
- **Dialogue:** choices already made with an NPC can be read again **without spending steps**. Choices whose answer or reward isn't known yet stay hidden; the dialogue UI might show a question mark for them.
- **Inspect:** the player can inspect people, monsters and most things for a description. Stats, vulnerabilities and immunities appear as they are learned ([[combat]]).

## Inputs and outputs
- **In:** interactions with NPCs, enemies, places and items.
- **Out:** persistent knowledge, shown in-game. The first playable calls for the second loop to *show* the earlier conversation, the NPC and monster movement patterns, and their drops.

## Dependencies
- [[deterministic-world]]

## Tuning parameters

## Implementation notes (Godot)
Built 2026-11-27 (core prototype):
- An NPC counts as **seen** when it is within the player's sight (for now a box about the camera's size: 5 cells either side and 3 above and below). At the end of the loop, every NPC seen becomes **known**, and its whole path is shown from the next loop on (GDD: seeing an NPC once gives its entire path for the next loop).
- `PathPreview` highlights the cells a known NPC will stand on over the next 10 steps. Wait cells appear once. The highlight fades to nothing at the 11th step. An arrow by the NPC shows its next direction.
- **Enemy stats (2026-11-28):** hitting an enemy reveals its HP and defence, and its weakness or immunity to the damage type used; being hit reveals its attack. Kept forever, by kind (all skeletons share what you learn). See [[combat]].
- **Enemy vision (2026-11-28):** from the loop after you've seen a hostile NPC, the cells it can see are tinted red.
- **Loot (2026-11-30):** when Seth sees a character die, he remembers what it dropped (`LoopState.known_loot`, by character, not by kind, since each drops its own). From then on small icons of its loot show over its head. Loot that drops out of sight isn't learned. See [[inventory-and-equipment]].
- **Inspect (2026-12-07):** **L** (or a right click) starts looking; arrows / WASD or the mouse move a cursor, Tab jumps to the next creature or item in view, L / Esc stops. It costs **no steps** and the world waits (owner, 2026-12-07: looking shouldn't cost anything). A panel shows:
  - a character or monster: its description, then HP, defence, attack, "weak to" and "immune to", each shown as "?" until learned by fighting; what it drops (if known), whether it's after Seth, and whether its path is known;
  - Seth: all his numbers and the spells he knows today;
  - items on the ground: what each one does and its description;
  - props (`metadata/inspect_name` and `inspect_text` on the prop scene), ways out (`AreaExit.description`, default "The way to the …") and places with a `PlaceMarker.description`; plain ground or rock otherwise.
  - Descriptions live in `CombatStats.description` (one per kind, `data/combat/*.tres`) and `ItemData.description`. They are **draft text** written from the wiki's visual descriptions; the owner should rewrite them.
  - Not on the world map yet. Things more than about a screen away are "too far away to make out".
- **Learning about enemies (owner, 2026-12-07):** fighting an enemy teaches about it, and **beating one teaches everything but its weaknesses and immunities**: HP and defence from the first hit, its attack when it hits Seth (or when beaten), and its dodge, crit, strength, agility, intelligence and luck once beaten. A weakness or immunity stays "?" until Seth **tries that damage type** on it. Kept forever, by kind.
- **The hint (2026-12-07):** anything new is told in the combat log ("New in the codex: Skeleton: HP, defence, weak to bludgeoning (J)"), and a small "Codex: something new (J)" line stays in the bottom-right corner until it's read.
- **Codex (2026-12-07):** **J** opens it, for free. Four tabs: **Creatures** (every kind in `data/combat`, opened by seeing one; the page fills in as above), **Places** (opened by visiting; the Maw by seeing the catastrophe), **Items** (opened by holding one) and **Notes** (facts from dialogue and finished quests, e.g. what Trina gives for her dog). Pages not found yet show "???", with an "n / m found" count; a page that says more than when it was last read gets a dot until read. Code: `Codex` (pages, text, unread), `CodexScreen`; places and notes in `data/codex/codex.json` (draft text by Claude). Kept in `LoopState` (`seen_kinds`, `items_known`, `unlocked`, `codex_read`). Not story lore, per the owner.
- **Knowledge from conversations and books (owner, 2026-12-07):** learning through conversation costs steps (talking does) but is kept forever, like fighting. Dialogue effects, also in the Dialogue Editor under Knowledge: `player learns [[creature]] is weak to <type>` / `is immune to <type>`, `player learns the stats of [[creature]]` (as if beaten), `player learns the path of [[character]]`, `player learns about [[place]]` (opens its codex page) and `codex note <fact> "<words>"` (a Notes page). Being told about a creature opens its codex page even before Seth has seen one. **Books of knowledge** do the same when read (1 step, the book is kept): `ItemData.teaches`, rows like `weak:skeleton:bludgeoning`, `stats:skeleton`, `place:the-maw`, `note:<fact>:<words>`. Draft book: the **torn journal** by the bones in the cave (skeletons' numbers, weak to bludgeoning, a note). Code: `Codex.teach`, `TurnManager.teach`. Test: `tests/test_teaching.gd`.
- Not built yet: dialogue log.

## Open questions
- Should the codex also cover people (Veronica, Trina) differently from monsters? For now they are "creatures" too.
- Is a path known after seeing the NPC walk any of it, or only the parts actually seen?
- Does "the character's view of the world grows" mean the map or fog of war expands, or something else?
