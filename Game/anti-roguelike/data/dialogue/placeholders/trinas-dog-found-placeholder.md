# Dialogue pitch: Trina's dog, found (PLACEHOLDER)

> **Placeholder written by Claude** so the dog can be led home (quest pitch: "interact with the dog and it will follow Seth back to Trina"). Not canon. Once a real conversation for Trina's dog exists in raw/dialogue-pitches, this file is ignored.

## Who and where
Trina's dog, in the first cave.

## How it starts
**starts:** player

## Requirements to start it

## The conversation
### start
**Trina's dog:** *It wags its tail and whimpers.*
- *Come on, boy. Let's get you home.* -> end
  - **effects:** npc follows seth
  - **effects:** gives trinas-dog
  - **effects:** quest [[lost-dog-quest]] stage found-the-dog

### following
**requires:** has trinas-dog
**Trina's dog:** *It pants happily, sticking close to you.*
- (Leave.) -> end

## What it unlocks
The dog follows Seth until he hands it to Trina.

## What carries over to the next loop
Nothing. The dog is back in the cave the next day.

## Steps
Default.

## If it goes wrong

## Anything else
