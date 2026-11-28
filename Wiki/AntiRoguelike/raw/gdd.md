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

### Stats
The point of stats in this game is to have a strong understanding about what you will do when you have that data. The first time to you fight a monster you will not have the data that you need, but as you fight the monster the data will be revealed. We do need a dodge chance as defense itself is not a fun way to do combat.

- Hit Points - The standard number for this will need to be tweaked as we get items in to balance it out.
- Defense - Direct mitigation of damage dealt. This does mean there will be things that get dealt 0 damage when you hit them with weak weapons
- Dodge - This is a percent chance to evade the hit entirely
- Critical hit - This would double damage
- Immunity - Immune to that type of damage
- Vulnerability - Vulnerable to that type of damage
- Character stats - These are modifiers for multiple things. Combat and dialogue. If you're not strong enough a quest giver may not open up a quest that will need to you move something heavy. You can gain character stats from magical items and potions that give temporary buffs to them.
	- Strength - Directly adds damage to melee non finesse weapons. This will also augment health points.
	- Agility - Directly adds damage to ranged and melee finesse weapons. This will also augment dodge
	- Intelligence - adds damage to magic spells and adds max mana
	- Luck - This should augment crit hit chance and dodge slightly while having an air of being useful, which we may use in unveiling knowledge before they figured it out. Maybe unveiling hidden traps or chests unlock themselves.
- Types of damage:
	- Physical types:
		- Bludgeoning - Mace, Hammer, Thrown rock, etc
		- Slashing - Sword, other sword types
		- piercing - Sword, Rapier, Dagger, Arrow, etc
	- Magic types:
		- Fire
		- Ice
		- Lightning
		- Acid

### Equipment
We should try to make as little unique equipment as we can, while allowing for us to augment what it is through tinting as much as possible. We may add more later on depending on how the game plays out. If we can get away with showing any of the equipment that is in the non show category, we should try to show it. Players love to see what their customization is.

Equipment item types that should show visually:
- Head
- Chest - This will sometimes show arm skin or cover the arms depending on the item
- Hands
- Legs
- Feet

Equipment that will not show visually:
- Necklace
- Left Earring
- Right Earring
- Left hand Ring
- Right hand Ring
- Waist

### Ranged and Magic
Range should be dependent on the spell and the bow. A light crossbow won't fly as far as a bow will. The same is true for a low level magic missile. The ranges themselves should not go beyond the screen, so we will need to define the distance form camera before we align the range values. When you want to shoot a ranged or magic ability, you should be able to see the path and if it will hit or not. 

### Enemy Vision
The enemies vision should be a cone most of the time that is blocked generally by sight blocking items. There should be circular "vision" in creatures that may have tremorsense. We might also add in hearing, where you could sneak to be quieter and get around people better. 


## Progression
Progression is done through playing and learning the game. You learn the movements of the enemy, the loot they drop, what is where in the world. narrative is learned and unlocked. The character's view of the world will continue to grow as more things are interacted with.

### Steps
[TODO] Change this value after you learn more about the game
Start with 100 steps. That should get us to get the quest, get to the cave, combat, find dog, and return to turn in quest. That is a good chunk of mechanics in this game.

Steps to turn in place are 0.
Stepping in the path of an NPC will stop them as they are blocked. We should keep an open ability to push Seth out of the way in some circumstances. We should also have the ability to force conversation if they are blocked because they might be angry. When the blocked NPC gets unblocked, they will continue their pathing.

All actions take one step:
- Equipping an item, NOT unequipping
- walking
- attacking
- using an item (drinking a potion, activating a magic scroll, etc)
- engaging with dialogue that hasn't been seen previously
- casting a spell
- waiting in place

Actions may take more. One example is:
- Moving on the world map will take 10 for now. We need to see how many it should take over time. The point of this is to allow people to play in each map tile to learn what is there but they may not want to so they should move through the entire map tile to get to another. this allows for further travel and opens up the game more for fun interactions.

The catastrophe is part of the narrative. This is when mages inside the Maw open a doorway to hell. That's the moment you're trying to stop. Getting there isn't easy as it's beyond the mountains. This means during the game the time between catastrophe and death will be longer the further from the maw you are as the demons will be covering the world, if you're in the world map you can see the tiles changing to demon lands. If you're in game map, the demons will be pouring in. You can try to fight them but they will overtake you.

### The Loop
All items, gold, equipment, everything gets reset except the unlocked knowledge on everything you've learned. All that should remain.

On loop two you will literally see the NPCs you've seen move around's path they will be taking. This may show only 10 steps ahead with an arrow nearest them to show the direction. the tiles that are highlighted should fade as the timing goes out and you can't see the 11th time tile as it's opacity is 0. But when you move it will move slightly unveiling it. You also see any dialogue choices that you have made with the npc and read them without taking steps. new ones where you don't know what the answer is or what the reward may be should not be known. We could show a question mark potentially in the Dialogue UI to show you're not sure about it. You should also be able to inspect people and monsters and most anything to get a description of it. The stats and information should be visible as you gain that knowledge. to include vulnerabilities and immunities. 

Once you see an NPC, you gain their entire pathing knowledge for the next loop.

## World overview
The world is fairly large, and you can only move so much within it. We should have an overview tileset and every tile should be built to walk through. Each tile may have something that's interesting or some of it could be mostly blank. Walking through the world space tile takes more steps per change but much less steps than walking through it at the player level.


## Factions
There are factions, towns, bandits, political problems, and deity problems. All of these should be mainly laid out in individual pages over time.


## Main characters
First main character is just a guy who lives in a small town.


## Art style
probably 64x64. pixel art.


## Scope for a first playable
First playable should be a town with multiple NPCs (Veronica and Trina) that can give a quest to help get their lost dog. You exit onto the world map to go to the cave tile. Finding the tile, you can enter the cave itself, and fight some monsters. The dog will be in there and you will then turn it in. After that is done we should test the death mechanic quickly and then when you awake the second time you see the conversation, see the npc and monsters movement patterns and see what they drop. Also, we should work on melee, ranged, and magic as combat options. We should also have an inventory system and equip able items.

