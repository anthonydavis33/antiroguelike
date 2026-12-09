---
type: system
id: interactables
name: "Interactables"
status: draft
category: world
summary: "Things in the world Seth can use with E, like a sword stuck in a tree; each runs a conversation, so stat checks, items and flags all work."
rules:
  - "Pressing E facing a thing (or standing on it) starts its conversation."
  - "A thing's conversation is written like any other, in the Design Editor; its first speaker doesn't have to be a character."
  - "Stat checks never roll dice: the same stats always give the same result."
  - "A thing can be 'gone' for the rest of the day once a flag is set (the sword pulled out); it is back the next loop."
inputs: ["E (interact)", "Seth's stats", "dialogue flags and items"]
outputs: ["items given or taken", "flags", "facts learned", "steps spent"]
dependencies:
  - "[[dialogue]]"
  - "[[world-map-travel]]"
  - "[[knowledge-progression]]"
parameters: {}
godot_notes: "Interactable node (scripts/world/interactable.gd): conversations, description, gone_flag, hide_when_gone. TurnManager._on_interact falls back to it when no NPC is faced; DialogueBox talks to it like an NPC."
sources: []
last_reviewed: 2026-12-09
---

# Interactables

## Summary
Owner (chat, 2026-12-09): "fun things in random areas, such as a sword that's in a tree and you need a certain strength to get it out", hinted at in NPC conversations. An Interactable is that kind of thing: Seth walks up, presses E, and something happens. Since the world is the same every loop ([[deterministic-world]]), where these things are is something the player learns ([[knowledge-progression]]).

## Rules
- **E** facing the thing (or standing on its cell) starts its conversation. Talking to NPCs is tried first.
- Its conversation is a normal dialogue pitch ([[dialogue]]): a `**check:** strength 3, fail -> too-heavy` choice, `gives <item>`, `sets flag <name>`, `player learns <fact>`, lines with `requires`. New lines cost steps like any other.
- The first speaker can be anything, e.g. "**The sword:**" for narration. Such a conversation has no owner in the game until an Interactable lists it.
- **Gone for today:** when its `gone_flag` is set, the parts listed in `hide_when_gone` disappear (the sword's sprite). The next loop the flag is clear and they're back.
- **Inspect (L)** shows its name and description, and that E uses it.

## Inputs and outputs
- **In:** E, Seth's stats, flags and items.
- **Out:** items, flags, facts learned, steps.

## Dependencies
- [[dialogue]] runs it.
- [[world-map-travel]]: most will sit in a tile's own area.

## Tuning parameters

## Implementation notes (Godot)
Built 2026-12-09.
- **Node:** `Interactable` (`scripts/world/interactable.gd`). Put it in an area's `Actors` at the cell of the thing (next to the prop it belongs to); it shows as a cyan diamond in the editor. Fields: `npc_id` (its id in the day's records), `display_name`, `conversations` (dialogue file names, best first), `description`, `nothing_message`, `gone_flag`, `hide_when_gone`.
- **Example (placeholder):** a sword in an old tree, in `scenes/areas/wild/sword_glade.tscn` on world-map tile (7, 5), three tiles east of Stillbrook. That tile is shown on the map as plain "Forest". Its conversation is a placeholder written by Claude (`data/dialogue/placeholders/sword-in-the-tree-placeholder.md`): pull it with strength 3, or "it doesn't move an inch". It gives a placeholder **knight's sword** (`data/items/knights-sword.tres`, 4 slashing) and sets `took-tree-sword`. Sword sprite: Pixellab map object `dc53538f-a3e0-4219-a70f-362ca61be6e7`, its tip cut off so it looks buried in the trunk (`art/props/tree_sword.png`, draft — awaiting approval).
- **To write the real one:** a dialogue pitch in `raw/dialogue/` named `sword-in-the-tree-placeholder.md` replaces the placeholder; or any other name, then put that name in the Interactable's `conversations`.
- Test: `tests/test_wild_areas.gd`; screenshots `tests/capture_wild.gd`.

## Open questions
- Nothing raises Seth's strength yet (he has 1), so the sword can't be pulled in play. Where does strength come from: items, training, dialogue (`stat strength +1`)?
- The sword's story, name, numbers and the strength it needs are placeholders. Which NPC hints at it, and what do they say?
- Should a failed pull cost extra steps? For now it costs what any new line costs (1 step the first time ever, free after).
