---
type: character
id: "{{title}}"            # = file name, lowercase-kebab-case
name: ""
status: draft              # draft | canon (only a human promotes to canon)
role: ""                   # e.g. protagonist, quest giver, merchant, enemy, boss
quest_giver: false        # true = gives quests / has conversations; listed in the Dialogue Editor's character menus
faction: ""                # "[[faction-id]]" or ""
home_location: ""          # "[[location-id]]" or ""
relationships: []          # - character: "[[other-id]]"
                           #   nature: "rival; owes them a debt"
abilities: []              # - "[[system-or-ability]]" or plain names
stats: {}                  # e.g. {hp: 30, atk: 5, def: 3, spd: 4}
personality: ""
arc: ""
voice_notes: ""
# --- Loop data (the world is identical every loop; see deterministic-world) ---
route_resource: ""         # Godot route file, e.g. "res://data/routes/town__baker.tres" (the real route)
schedule: []               # human summary of the route, in step order:
                           # - step: 0
                           #   location: "[[location-id]]"
                           #   activity: "opens the shop"
vision: {}                 # e.g. {range: 5, shape: cone}; seeing the player makes enemies give chase
weaknesses: []             # e.g. ["fire", "[[some-item]]"]
loot: []                   # fixed drops, e.g. ["rusty key", "3 coins"]
loop_knowledge: []         # what the player unlocks about them across loops:
                           # - unlock: "walking path"
                           #   how: "observe them for a full loop"
art:
  visual_description: ""   # canonical Pixellab prompt; reuse verbatim for every generation
  pixellab_character_id: ""
  asset_paths: []          # e.g. Game/anti-roguelike/art/characters/<id>/idle_s.png
  parts: {}                # swappable looks, slot: [options], first = default, e.g.
                           # {legs: ["bare bones", "ragged pants"], bone colour: ["off-white", "yellowed"]}
                           # Godot: art/characters/<id>/parts.json, picked per character with CharacterLook
sources: []                # raw files, e.g. raw/character-pitches/<file>.md
last_reviewed: ""          # YYYY-MM-DD
---

# {{title}}

## Summary

## Background

## Personality

## Relationships

## Abilities and stats

## Story arc

## Dialogue/voice notes

## Daily route and loop knowledge

## Art notes

## Open questions
