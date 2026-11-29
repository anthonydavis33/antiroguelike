# Dialogue pitch: {{title}}

> One file per conversation: one NPC (or a group) on one subject, e.g. Trina asking about her dog.
> **Easier:** the Dialogue Editor (`tools/dialogue_editor/Dialogue Editor.bat`) writes this format for you.
> Copy into `raw/dialogue/` (or insert with Obsidian's Templates plugin) and fill in what you can.
> Name the file `<npc>-<subject>-dialogue.md` (e.g. `trina-lost-dog-dialogue.md`). Wiki page names must be unique across the vault, and the `-dialogue` ending keeps this file from taking a character's or quest's name.
> Skip anything you don't know yet. Rough notes are fine. Claude compiles it into the wiki and asks about gaps.
> Filled-in examples: `templates/pitches/examples/` (Veronica's morning chat, and Trina's conversation that depends on it).
> **All the tags** (requirements, effects, line options, variety, who starts it, steps): `templates/pitches/dialogue-tags.md`.

## Who and where
_Who speaks? Where does the conversation take place?_


## How it starts
_Does the player start it, or does the NPC (calling out, or forcing it when the player blocks their path)? Can it only happen at some steps of the day, e.g. "only while she's at the well, steps 0–40"?_


## Requirements to start it
_What must be true before this conversation is available at all? Leave empty if anyone can start it anytime. Use the requirement words listed at the bottom of this file._


## The conversation
_Write it as a list of **lines**. Each line gets a short id as a `###` heading, so other conversations can point at it with a link like `[[trina-lost-dog-dialogue#asks-for-help]]`._

_Under each line:_
- _What is said (the speaker and their words)._
- _The player's **choices**. Each one gets:_
  - _the words;_
  - _where it leads (`-> line-id`; `-> back` to return to the line before and keep talking; or `-> end` to close the conversation);_
  - _any **requires:** that hides or locks it until a condition is met;_
  - _any **effects:** (starts a quest, gives an item, sets something other conversations can check)._
  - _**shown when locked: yes** if the player should see it greyed out while they can't pick it yet (otherwise it's hidden)._
- _Lines that only appear when a requirement is met get a **requires:** too._

### start
**NPC:** "..."
- "..." -> line-id
- "..." -> end

### line-id
**NPC:** "..."
- "..." -> end
  - **requires:** ...
  - **effects:** ...


## What it unlocks
_What does finishing this conversation, or choosing a particular option, change? For example, it starts a quest, the NPC walks somewhere new, an item is given, or another NPC's conversation opens up._


## What carries over to the next loop
_The GDD says the player can reread lines they've already heard without spending steps, and choices they haven't tried show as "?"._
- _Does anything said here become **knowledge** the player keeps, so they can use it in a later loop? (For example, Veronica's hint about the dog becomes something the player can tell Trina on loop 2 without hearing it again.)_
- _What resets with the day? (For example, the quest itself, or an item that was given.)_


## Steps
_How many steps does talking cost: per line, per choice, or for the whole conversation? Can the NPC walk away mid-conversation if their route moves on?_


## If it goes wrong
_Can the player anger them, lock themselves out, or miss it for this loop? What happens if the catastrophe starts in the middle of it?_


## Anything else


---

## Requirement words
_The most common ones. The full list, with effects and line options, is in `templates/pitches/dialogue-tags.md`. Use these in **requires:** lines, so Claude can turn them into game data. Combine them with "and" / "or", and write "not" in front to invert. If none fits, describe it in plain words: Claude adds a new word and asks._

| Write | Meaning | Example |
|---|---|---|
| `heard [[file#line]]` | The player has heard that line, **in any loop** (it's knowledge, so it carries over). | `heard [[veronica-morning-dialogue#dog-rumor]]` |
| `heard this loop [[file#line]]` | Heard it **today**: it doesn't count from earlier loops. | `heard this loop [[veronica-morning-dialogue#dog-rumor]]` |
| `chose [[file#line]] "option words"` | Picked that choice (add "this loop" if it must be today). | `chose [[trina-lost-dog-dialogue#start]] "I'll find him"` |
| `knows <fact>` | Learned something by any means (seeing it, reading it, being told). | `knows dog is in the first cave` |
| `quest [[quest-page]] <state>` | Quest is not started, started, at a stage, done or failed (this loop). | `quest [[lost-dog-quest]] started` |
| `has <item>` / `wearing <item>` | Carrying or equipped right now. | `has trinas-dog` |
| `stat <name> >= N` | A character stat check (counts potion and item buffs). | `stat strength >= 10` |
| `step <from>–<to>` | Only during these steps of the day. | `step 0–40` |
| `loop >= N` | Only from the Nth loop on. | `loop >= 2` |
| `met [[npc]]` | Has spoken to them before (any loop). | `met [[veronica]]` |
| `after catastrophe` | Once the demons are out. | `after catastrophe` |

_Effects use the same words: `starts quest [[lost-dog-quest]]`, `gives <item>`, `takes <item>`, `player learns <fact>`, `ends quest ... done`._
