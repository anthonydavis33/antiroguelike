# Game Design Document

> This file belongs to the humans. Claude reads it but never edits it.
> Write answers under each prompt. Rough notes and bullet points are fine.

## Game name
Currently the working title is Antiroguelike.


## One-paragraph pitch
This is a play on the roguelike genre. Plays like one but all of the assumptions are wrong. For example, There are only a set number of steps before a catastrophic thing happens before you start eh game again. Nothing is procedurally generated. The enemies have hand made trails they walk, they drop the exact same loot. The game is won by playing through and learning the world, figuring out why time is broken.


## Genre and tone
Genre is proper roguelike. When you take a turn the world takes a turn right after. Like ADOM or NetHack. This will be pixel art. Tone is fantasy with primary time mechanic.


## Core loop
The player will be playing as the main character moving throughout the world trying to uncover why time is broken and potentially fixing it. When they start they day it will be in the players start point (there will be multiple character choices later on). If this is not the first play through they will have learned the movement patterns of the npcs and the dialogue if they've talked to them previously. Everything they do causes a step to occur. Talking, equipping, attacking, moving, etc. After the limited steps are done there is a catastrophic event somewhere in the world which is releasing demons into the world. After some more steps they come and overtake you. You die and start again.

[TODO] The amount of steps is not fully determined at this time as we are still working out the size of the world and the story if you had enough steps. For the beginning, let's start with a low number to test everything.

What carries on between loops is unlocking the npc's walking path, the dialogue that's been said, if they fought the enemy their hit points. IF they found weaknesses, the weakness. and so on. The game unveils itself as you play it.

## Combat
Combat is turn based like ADOM. You move or make an attack, then the enemy does. 

There should be a vision the npc has (which could also be added to the things turned on after loop one). If the player is seen, the enemy will then head toward them for combat.


## Progression
Progression is done through playing and learning the game. You learn the movements of the enemy, the loot they drop, what is where in the world. narrative is learned and unlocked. The character's view of the world will continue to grow as more things are interacted with.


## World overview
The world is fairly large, and you can only move so much within it. We should have an overview tileset and every tile should be built to walk through. Each tile may have something that's interesting or some of it could be mostly blank. Walking through the world space tile takes more steps per change but much less steps than walking through it at the player level.


## Factions
There are factions, towns, bandits, political problems, and deity problems. All of these should be mainly laid out in individual pages over time.


## Main characters
First main character is just a guy who lives in a small town.


## Art style
probably 64x64. pixel art.


## Scope for a first playable
First playable should be a town with a single NPC that can give a quest to help get their lost dog. You exit onto the world map to go to the cave tile. Finding the tile, you can enter the cave itself, and fight some monsters. The dog will be in there and you will then turn it in. After that is done we should test the death mechanic quickly and then when you awake the second time you see the conversation, see the npc and monsters movement patterns and see what they drop. Also, we should work on melee, ranged, and magic as combat options. We should also have an inventory system and equip able items.

