---
type: character
id: trina
name: "Trina"
status: draft
role: quest giver
quest_giver: true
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
  pixellab_character_id: "a7b59632-8241-461f-9951-8584d3b197c9"
  asset_paths:
    - "Game/anti-roguelike/art/characters/trina/"
sources: [raw/gdd.md, raw/character-pitches/Pitch-Trina.md]
last_reviewed: 2026-11-29
---

# Trina

## Summary
A 10-year-old girl in Stillbrook ([[starting-town]]) who has lost her dog. She gives the [[lost-dog-quest]], the first real quest outside Veronica's small chores ([[veronica]]).

## Background
Lives in Stillbrook with her parents, in House 1, the south-west house on the main road ([[starting-town]], owner 2026-11-28).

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
Visual description compiled from the pitch. Prompt = the [[art-style]] prefix + `visual_description`. She is a child, so she is shorter than the adult cast.
- **Sprite (draft — awaiting approval, 2026-11-28):** Pixellab `create_character`, pro, size 64, low top-down, `style_character_id` = Seth (see [[art-style]]), prompt = prefix + `visual_description`. The prompt also asks for a small child with a big head and short legs, and no bag. The first try (`597fe3fd-e248-44f6-a6f8-617aaa733f42`) copied Seth's satchel and was replaced.
- **Redrawn smaller (2026-11-28):** the owner asked for her to be smaller. The 64px version (`09a4b417-91c5-45af-9450-e9b902ef1b18`) was as tall as the adults (~61px), because pro mode fills the canvas. The current sprite (`a7b59632-8241-461f-9951-8584d3b197c9`) is pro at **size 48**, styled from Seth's south sprite scaled down to 48px (`style_image`; `style_character_id` needs the reference to fit the canvas). Her figure is ~45px, about 3/4 of an adult. The importer puts her 48px frames at the bottom centre of the 64px cells, so her feet line up with everyone else's.
- Walk: `animate_character` skeleton-v3, template walk clip, 4 directions (12 generations). Imported with `tools/import_pixellab_character.py` into `idle_<dir>.png`, `walk_<dir>_<i>.png` and `sprites.json`. Walk group `c88134da-79ed-469f-82ca-c3690810b987`.
- She shows her sprites in `scenes/areas/stillbrook.tscn` (and the old `scenes/sandbox.tscn`).

## Dialogue
- In the game she has a **placeholder** lost dog conversation written by Claude (see [[lost-dog-quest]]). Her real lines are still to be written as a dialogue pitch.

## Open questions
- The dog's name? (Its look is on [[trinas-dog]].)
- What is the reward for saving the dog?
- Her parents: names, looks, and how they fight when they come after the player. Do they get their own pages?
- Once her parents are chasing the player, do they keep chasing until the loop ends?
