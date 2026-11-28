# Dialogue pitch: Trina, lost dog (EXAMPLE)

> **Example only, not canon.** Invented to show how `dialogue-pitch.md` is filled in. The real lines for Trina, the dog's name and the reward are still yours to write.
> It depends on [[example-veronica-morning-dialogue]].

## Who and where
Trina, wherever she is in town (she wanders all day).

## How it starts
The player talks to her. Any step, as long as the catastrophe hasn't started.

## Requirements to start it
`not after catastrophe`

## The conversation
_Each `###` heading is one line, with an id. Other files point at it with `[[file#id]]`. Choices go under it: the words in quotes, then `->` and the id of the line it leads to, or `-> end`._

### start
**Trina:** "Have you seen my dog? He's black, with green eyes... he's been gone all night."
- "I'll find him." -> accepts
- "Where did you last see him?" -> last-seen
- "Veronica saw a black dog heading for the mountains." -> mountains
  - **requires:** `heard [[example-veronica-morning-dialogue#town-news]]`
- "Sorry, I'm busy." -> end

_The third choice is hidden until the player has heard Veronica's `town-news` line, in this loop or any earlier one. That is how a conversation depends on another NPC. On loop 1, if they skipped Veronica, they only see the other three._

### last-seen
**Trina:** "By the well. He chased something and ran off down the road."
- "I'll find him." -> accepts
- "Could he be hiding nearby?" -> cart

### mountains
**Trina:** "The mountains? There's a cave up there... Papa says never to go in it."
- "I'll go get him." -> accepts
  - **effects:** `player learns dog is in the first cave`

### accepts
**Trina:** "Really? Thank you, thank you!"
- "Back soon." -> end
  - **effects:** `starts quest [[lost-dog-quest]]`

### returned
_A line that is only reached when a requirement is met: the conversation starts here instead of at `start`._
- **requires:** `has trinas-dog`

**Trina:** "You found him!! Thank you so much!"
- "He was in the cave. Keep him close." -> end
  - **effects:** `takes trinas-dog`, `ends quest [[lost-dog-quest]] done`, `gives <reward, still to decide>`

### cart
_Reached from `last-seen`. Shows a stat check on a choice._

**Trina:** "He hid under the cart once. Can you lift it so I can look?"
- (Lift the cart.) -> end
  - **requires:** `stat strength >= 3`
  - **shown when locked:** yes
- "Not right now." -> end

_"Shown when locked: yes" means the choice stays visible but greyed out with its requirement, so the player knows to come back stronger. Without it, a choice whose requirement isn't met is hidden._

## What it unlocks
- `accepts` starts the [[lost-dog-quest]].
- `returned` ends it and gives the reward.

## What carries over to the next loop
- **Knowledge (kept):** everything Trina said, including where the dog is (`player learns dog is in the first cave`), and what the reward was. On loop 2 the player can reread the whole conversation without spending steps.
- **Reset with the day:** the quest is no longer started, the dog is back in the cave, the reward is gone. The player has to do it again, but now they can skip straight to the cave.
- Choices never picked show as "?" in the dialogue UI on later loops.

## Steps
1 step per choice.

## If it goes wrong
- If the player hurts Trina, she runs to her parents and this conversation is closed for the loop.
- If the catastrophe starts before the dog is returned, the quest fails for this loop.

## Anything else
The dog's name is a placeholder ("he").
