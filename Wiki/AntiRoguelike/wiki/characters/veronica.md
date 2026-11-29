---
type: character
id: veronica
name: "Veronica"
status: draft
role: townsperson
quest_giver: true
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
route_resource: "res://data/routes/stillbrook__veronica.tres"
schedule:
  - step: 0
    location: "[[starting-town]]"
    activity: "in the kitchen at home, cooking breakfast"
  - step: 1
    location: "[[starting-town]]"
    activity: "steps 1-61, then the route repeats: around the house and out to its east side, stopping at a few spots; starts at cell (27, 11), ends at (30, 11), then starts again (see the route file)"
vision: {}
weaknesses: []
loot: []
loop_knowledge:
  - unlock: "conversations"
    how: "talk to her in an earlier loop"
art:
  visual_description: "woman slightly shorter than Seth, long black hair, coral dress with a flower pattern along the bottom of the skirt"
  pixellab_character_id: "04273980-527c-4deb-b966-d4217be56296"
  asset_paths:
    - "Game/anti-roguelike/art/characters/veronica/"
sources: [raw/character-pitches/Pitch-Veronica.md]
last_reviewed: 2026-11-29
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
- **Rest of the loop, until the end:** chores in and around the house: cooking, cleaning, tending the flowers outside. Which stop is which chore isn't set yet.
- **Route (drawn by the owner, 2026-11-28):** `data/routes/stillbrook__veronica.tres`, 62 steps, repeating. She starts in the kitchen at cell (27, 11), moves around the house, goes out to its east side (cells around (34, 8) to (35, 11)) with short waits, and comes back to (30, 11). Compiled from the route summary in the pitch; the route file is the source of truth.
- **Reacts to the player:** asks what's wrong if she gets no morning kiss. If attacked, she backs away crying, then **cowers in a corner and never goes back to her chores** that loop. If the player then leaves town and comes back, **she is gone from the house**. So she is a non-hostile NPC who reacts to the player ([[deterministic-world]]).
- **Loop knowledge:** the player can learn all her conversations.
- **Chores:** she will give small chore quests, because Seth is just living a normal life. To be written up later.

## Dialogue
- `raw/dialogue-pitches/Pitch-Veronica-Base-Dialogue.md`: her morning chat (steps 0–15): the bad dream (from loop 2, "...How do you know about that?"), and the town news about Trina's dog heading for the mountains. In the game since 2026-11-29 ([[dialogue]]).
- `raw/dialogue-pitches/Pitch-Veronica-NoKiss-Dialogue.md`: from loop 2, if Seth didn't kiss her, she stops him at the front door: "Excuse me sir! Where's my morning kiss?" Kissing her then sets the flag, so she doesn't ask again that day. Its "Is something wrong?" choice (loop 3+) leads to a `wrong` line that isn't written yet, so for now it ends the conversation.

## Art notes
Visual description compiled from the pitch. Prompt = the [[art-style]] prefix + `visual_description`.
- **Sprite (draft — awaiting approval, 2026-11-28):** Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth (see [[art-style]]), prompt = prefix + `visual_description`. The first try (`c91ace3d-1ee3-4105-8633-17fa7e367b59`) copied Seth's satchel and strap, which aren't in her description, so it was redone with "no bag, no satchel, no strap" added to the prompt.
- **Redrawn slimmer (2026-11-28):** the owner found the second version (`540fd6d1-665e-4a13-899f-1755f382a74b`) too wide, as if stretched. The current sprite (`04273980-527c-4deb-b966-d4217be56296`) adds "slender, slim build, narrow shoulders and waist, thin arms" to the prompt, after `visual_description` (unchanged). She is now about 35px wide instead of 41.
- Walk: `animate_character` skeleton-v3, template walk clip, 4 directions (12 generations). Imported with `tools/import_pixellab_character.py` into `idle_<dir>.png`, `walk_<dir>_<i>.png` and `sprites.json`. Walk group `89c4711b-c382-4917-a786-fb674395beb1`.
- She shows her sprites in `scenes/areas/stillbrook.tscn` (and the old `scenes/sandbox.tscn`).

## The kiss (2026-11-29)
- In the loop-1 opening Seth kisses her on the cheek before her morning chat ([[seth]]). Her half of the kiss is a Pixellab v3 animation facing **east** ("tilting her head to receive a kiss on the cheek, smiling"), group `4665d0d5-5b9d-4206-b379-982133c076d3`, frames `kiss_east_<i>.png` (draft — awaiting approval).
- Her morning chat (owner's rewrite, 2026-11-29) offers "Kiss Veronica" on its first line (leads `back`, so she keeps talking); the door scene asks for the kiss; walking out without it sets her mood to upset ("Fine. Go.", `raw/dialogue-pitches/veronica-upset-dialogue.md`).
- Normal maps on all her frames ([[art-style]]).

## Open questions
- When she's upset, should she refuse to talk at all? Today only the kiss choice checks her mood; her morning chat still opens.
- The upset scene has no "once" and doesn't check that she asked for the kiss, so it plays each time Seth steps outside unkissed, on any loop. Intended?
- Which chores does she give? To be written up.
- Where does she go after the player leaves town and comes back? Is she somewhere the player can find her?
- Her route repeats, but its last cell (30, 11) is 3 cells from its first (27, 11), so she jumps back to the kitchen each time it starts again. Add the walk back, or set it to "Stay put" at the end? The step 0 note in the route still says "placeholder route".
- Which stops on her route are which chores?
