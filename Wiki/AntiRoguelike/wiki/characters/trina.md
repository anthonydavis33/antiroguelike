---
type: character
id: trina
name: "Trina"
status: draft
role: quest giver
faction: ""
home_location: "[[starting-town]]"
relationships: []           # her parents have no page yet; see Relationships
abilities: []
stats: {}
personality: "Cute and young in how she speaks, but sad about her lost dog. Happy with everyone."
arc: "None: she is the same every loop."
voice_notes: "Speaks like a 10-year-old."
route_resource: ""
schedule:
  - step: 0
    location: "[[starting-town]]"
    activity: "wanders around town for the whole loop, looking for her dog"
vision: {}
weaknesses: []
loot: []
loop_knowledge:
  - unlock: "walking path"
    how: "observe her during a loop"
  - unlock: "dialogue about finding the dog"
    how: "talk to her in an earlier loop"
  - unlock: "the reward for saving the dog"
    how: "return the dog to her in an earlier loop"
art:
  visual_description: "10-year-old girl, blonde hair with a pink bow, white dress with a pink belt, the hem of the dress a little dirty"
  pixellab_character_id: ""
  asset_paths: []
sources: [raw/gdd.md, raw/character-pitches/Pitch-Trina.md]
last_reviewed: 2026-11-27
---

# Trina

## Summary
A 10-year-old girl in Stillbrook ([[starting-town]]) who has lost her dog. She gives the [[lost-dog-quest]], the first real quest outside Veronica's small chores ([[veronica]]).

## Background
Lives in Stillbrook. Her parents live in a house in town.

## Personality
Cute and young in how she talks, but sad because her dog is lost. Happy with everyone.

## Relationships
- Her parents, who live in Stillbrook. No pages yet.
- Gets on with everyone.

## Abilities and stats
She doesn't fight. If the player hurts her, she runs away to find her parents, and **they come after the player**.

## Story arc
None; she is the same every loop and has no connection to the broken time.

## Dialogue/voice notes
Young and cute, but sad. Dialogue about the lost dog is not written yet.

## Daily route and loop knowledge
- Wanders around town for the whole loop. Draw the route with the Route Editor and link it in `route_resource`.
- The dog is in the cave outside town ([[first-cave]]). Bringing it back makes her "ever grateful".
- Over loops the player learns her walking path, her dialogue about the dog, and the reward for saving it.

## Art notes
Visual description compiled from the pitch. Prompt = the [[art-style]] prefix + `visual_description`. She is a child, so she is shorter than the adult cast. No art generated yet.

## Open questions
- The dog's name? (Its look is on [[trinas-dog]].)
- What is the reward for saving the dog?
- Her parents: names, looks, and how they fight when they come after the player. Do they get their own pages?
- Once her parents are chasing the player, do they keep chasing until the loop ends?
