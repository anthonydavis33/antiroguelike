---
type: character
id: town-protagonist
name: "Seth"
status: draft
role: protagonist
faction: ""
home_location: "[[starting-town]]"
relationships:
  - character: "[[seths-wife]]"
    nature: "wife (Veronica); he greets her with a kiss on the cheek every morning"
abilities: []
stats: {}
personality: "Goofy, but stern on serious topics. A natural father figure. Well liked in town."
arc: "Wakes up in the same day after dying, learns about the world, and tries to fix what broke time."
voice_notes: "Greets his wife with \"good morning lovely\"."
route_resource: ""
schedule:
  - step: 0
    location: "[[starting-town]]"
    activity: "wakes up in bed at home, in heart-print boxers"
vision: {}
weaknesses: []
loot: []
loop_knowledge: []
art:
  visual_description: "man in his late 30s, average build, medium-length dirty-blonde hair, neatly trimmed dirty-blonde beard, bright blue eyes, green plaid shirt, khaki trousers"
  pixellab_character_id: ""
  asset_paths: []
sources: [raw/gdd.md, raw/character-pitches/Seth.md]
last_reviewed: 2026-11-27
---

# Seth

## Summary
The first playable main character. Seth is a fisherman in his late 30s who lives a simple life with his wife Veronica ([[seths-wife]]) in a small house just off the water in Stillbrook ([[starting-town]]). Later there will be several playable characters to choose from.

## Background
A fisherman from Stillbrook. "Just a guy who lives in a small town" (GDD).

## Personality
Goofy, but stern on serious topics; someone you can picture as a great father figure. He's well liked in town. He dislikes bandits and anyone who tries to harm Stillbrook.

## Relationships
- [[seths-wife]]: his wife, Veronica.
- Liked by the townsfolk of [[starting-town]].
- Dislikes bandits and anyone threatening the town.

## Abilities and stats
Fights with whatever is equipped ([[combat]], [[inventory-and-equipment]]). No stats yet.

## Story arc
Caught in the [[time-loop]]. He notices it after he first dies and wakes up in his bed again. Across loops he learns about the world, uncovers why time is broken ([[broken-time]]), and tries to put it right.

## Dialogue/voice notes
- Morning greeting to Veronica: "good morning lovely".

## Daily route and loop knowledge
Player-controlled, so there is no fixed route.
- **First loop (scripted):** he gets out of bed and dresses, walks to Veronica in the kitchen, kisses her on the cheek and says "good morning lovely".
- **Later loops:** the player has control from the moment he wakes up. If the player skips the kiss, Veronica asks what's wrong ([[seths-wife]]).
- Every loop starts in his bed at home ([[time-loop]] start point).

## Art notes
Visual description compiled from the pitch. Prompt = the [[art-style]] prefix + `visual_description`. Needs a second look for the wake-up state: **heart-print boxers**, no shirt or trousers. That could be a Pixellab character state or a gear layer ([[modular-characters]]), since his starting clothes are equipment. No art generated yet.

## Open questions
- Does the scripted first-loop opening use steps, or does the step count start when the player takes control?
- Are his starting shirt and trousers equipped items that can be swapped out ([[inventory-and-equipment]])?
