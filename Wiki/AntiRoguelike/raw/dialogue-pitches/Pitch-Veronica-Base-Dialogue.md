# Dialogue pitch: {{Veronica-Base-Dialogue}}

## Who and where
Veronica, in Seth's house, while Seth wakes up.

## How it starts
The player talks to her (walks up to her and presses E). Only while she's still at home: `step 0–15`. After that she leaves for the general store and this conversation is gone for the day.

## Requirements to start it
None, apart from the step window above.

## The conversation

### start
**Veronica:** "Morning, love. You were muttering in your sleep again."
- "Just a bad dream." -> dream
- "Anything happening in town today?" -> town-news
- "I have to go." -> end

### dream
**Veronica:** "The same one? The fire in the mountains?"
- "...How do you know about that?" -> end
  - **requires:** `loop >= 2`
  - **effects:** `player learns Veronica has the same dream`
- "Never mind." -> end

_That choice only appears from the second loop on. On loop 1 the player only sees "Never mind."_

### town-news
**Veronica:** "Little Trina was crying by the well. Her dog ran off last night. I saw a black dog heading up toward the mountains at dawn."
- "I'll keep an eye out." -> end
  - **effects:** `player learns dog went toward the mountains`

## What it unlocks
Hearing `town-news` opens a new choice in Trina's conversation ("Veronica saw a dog heading for the mountains").

## What carries over to the next loop
- `town-news` is **knowledge**: once heard, the player keeps it forever. On loop 2 they can tell Trina about the mountains without visiting Veronica first, and they can reread this conversation for free.
- "Veronica has the same dream" is knowledge too.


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
