---
type: character
id: seths-wife
name: "Veronica"
status: draft
role: townsperson
faction: ""
home_location: "[[starting-town]]"
relationships:
  - character: "[[town-protagonist]]"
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
  pixellab_character_id: ""
  asset_paths: []
sources: [raw/character-pitches/Veronica.md]
last_reviewed: 2026-11-27
---

# Veronica

## Summary
Seth's wife ([[town-protagonist]]). She keeps their house in Stillbrook ([[starting-town]]) and spends the whole loop doing things around it.

## Background
Lives with Seth in their small house just off the water in Stillbrook.

## Personality
Light-hearted and happy.

## Relationships
- [[town-protagonist]]: her husband, Seth. She loves him.
- Likes everyone in Stillbrook.

## Abilities and stats
She doesn't fight. If the player hits her, she only backs away and starts crying: "Why?", "What did I do?"

## Story arc
None. She is the same in every loop and has no connection to the broken time ([[broken-time]]).

## Dialogue/voice notes
- If hit: "Why?" / "What did I do?"
- If Seth doesn't kiss her good morning (any loop after the first): she asks what's wrong.

## Daily route and loop knowledge
- **Step 0:** in the kitchen, cooking breakfast.
- **Rest of the loop, until the end:** chores in and around the house: cooking, cleaning, tending the flowers outside. The order and step timing aren't set yet. Draw them with the Route Editor and link the file in `route_resource`.
- **Reacts to the player:** asks what's wrong if she gets no morning kiss; backs away crying if attacked. So she is a non-hostile NPC who reacts to the player ([[deterministic-world]]).
- **Loop knowledge:** the player can learn all her conversations.

## Art notes
Visual description compiled from the pitch. Prompt = the [[art-style]] prefix + `visual_description`. No art generated yet.

## Open questions
- Will she give small household quests? The pitch says "most likely". If so, which ones?
- After being hit, does she go back to her routine later in the loop, or stay upset until the loop ends?
- Is she in the first playable? The GDD scopes it as a town with a single NPC ([[lost-dog-owner]]). See [[open-questions]].
