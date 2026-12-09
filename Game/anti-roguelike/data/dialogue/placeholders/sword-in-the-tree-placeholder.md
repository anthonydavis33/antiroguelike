# Dialogue pitch: Sword in the tree (PLACEHOLDER)

> **Placeholder written by Claude** to show an Interactable with a strength check (owner, chat 2026-12-09: "a sword that's in a tree and you need a certain strength to get it out"). Not canon: the words, the strength needed and the sword are all stand-ins. A real pitch in raw/dialogue with the same file name replaces it.

## Who and where
An old sword stuck in a tree, in a forest glade three tiles east of Stillbrook (scenes/areas/wild/sword_glade.tscn).

## How it starts
**starts:** player

## Requirements to start it

## The conversation
### start
**requires:** not flag took-tree-sword
**The sword:** *An old sword is driven deep into the trunk, moss creeping over its guard.*
- *Pull it out.* -> pulled
  - **check:** strength 3, fail -> too-heavy
- (Leave it.) -> end

### too-heavy
**The sword:** *You heave until your arms shake. It doesn't move an inch.*
- (Let go.) -> end

### pulled
**The sword:** *With a crack of splitting wood, the blade comes free.*
**effects:** gives knights-sword, sets flag took-tree-sword
- (Take it.) -> end

### empty
**requires:** flag took-tree-sword
**priority:** 2
**The sword:** *A deep, clean slit in the bark, where the sword was.*
- (Leave.) -> end

## What it unlocks
The knight's sword, if Seth is strong enough.

## What carries over to the next loop
Nothing: the sword is back in the tree the next day.

## Steps
Default.

## If it goes wrong

## Anything else
