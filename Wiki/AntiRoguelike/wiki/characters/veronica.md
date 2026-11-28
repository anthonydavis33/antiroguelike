---
type: character
id: veronica
name: "Veronica"
status: draft
role: townsperson
faction: ""
home_location: "[[starting-town]]"
relationships:
  - character: "[[seth]]"
    nature: "husband (Seth); she loves him"
abilities: []
stats: {}
personality: "Light-hearted and happy. Likes everyone in Stillbrook."
arc: "None: she is the same in every loop."
voice_notes: "If hit: \"Why?\" / \"What did I do?\""
route_resource: ""
schedule:
  - step: 0
    location: "[[starting-town]]"
    activity: "in the kitchen at home, cooking breakfast"
vision: {}
weaknesses: []
loot: []
loop_knowledge:
  - unlock: "conversations"
    how: "talk to her in an earlier loop"
art:
  visual_description: "woman slightly shorter than Seth, long black hair, coral dress with a flower pattern along the bottom of the skirt"
  pixellab_character_id: "540fd6d1-665e-4a13-899f-1755f382a74b"
  asset_paths:
    - "Game/anti-roguelike/art/characters/veronica/"
sources: [raw/character-pitches/Pitch-Veronica.md]
last_reviewed: 2026-11-28
---

# Veronica

## Summary
Seth's wife ([[seth]]). She keeps their house in Stillbrook ([[starting-town]]) and spends the whole loop doing things around it.

## Background
Lives with Seth in their small house just off the water in Stillbrook.

## Personality
Light-hearted and happy.

## Relationships
- [[seth]]: her husband, Seth. She loves him.
- Likes everyone in Stillbrook.

## Abilities and stats
She doesn't fight. If the player hits her, she backs away crying ("Why?", "What did I do?") and ends up cowering in a corner. She doesn't go back to her chores. After the player leaves town and returns, she is no longer in the house.

## Story arc
None. She is the same in every loop and has no connection to the broken time ([[broken-time]]).

## Dialogue/voice notes
- If hit: "Why?" / "What did I do?"
- If Seth doesn't kiss her good morning (any loop after the first): she asks what's wrong.

## Daily route and loop knowledge
- **Step 0:** in the kitchen, cooking breakfast.
- **Rest of the loop, until the end:** chores in and around the house: cooking, cleaning, tending the flowers outside. The order and step timing aren't set yet. Draw them with the Route Editor and link the file in `route_resource`.
- **Reacts to the player:** asks what's wrong if she gets no morning kiss. If attacked, she backs away crying, then **cowers in a corner and never goes back to her chores** that loop. If the player then leaves town and comes back, **she is gone from the house**. So she is a non-hostile NPC who reacts to the player ([[deterministic-world]]).
- **Loop knowledge:** the player can learn all her conversations.
- **Chores:** she will give small chore quests, because Seth is just living a normal life. To be written up later.

## Art notes
Visual description compiled from the pitch. Prompt = the [[art-style]] prefix + `visual_description`.
- **Sprite (draft — awaiting approval, 2026-11-28):** Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth (see [[art-style]]), prompt = prefix + `visual_description`. The first try (`c91ace3d-1ee3-4105-8633-17fa7e367b59`) copied Seth's satchel and strap, which aren't in her description, so it was redone with "no bag, no satchel, no strap" added to the prompt.
- Walk: `animate_character` skeleton-v3, template walk clip, 4 directions (12 generations). Imported with `tools/import_pixellab_character.py` into `idle_<dir>.png`, `walk_<dir>_<i>.png` and `sprites.json`. Walk group `6b1926fc-9f0f-4e63-aa2e-ad518d54c235`.
- She shows her sprites in `scenes/sandbox.tscn`.

## Open questions
- Which chores does she give? To be written up.
- Where does she go after the player leaves town and comes back? Is she somewhere the player can find her?
