# Dialogue pitch: Trina, lost dog (PLACEHOLDER)

> **Placeholder written by Claude** so the lost dog quest can be played. Not canon: the lines are made up from Trina's pitch and the quest pitch. Write the real conversation in the Dialogue Editor (in raw/dialogue-pitches). Once a real Trina conversation starts [[lost-dog-quest]], this file is ignored.

## Who and where
Trina, wherever she is in Stillbrook (she wanders all day).

## How it starts
**starts:** player

## Requirements to start it

## The conversation
### start
**Trina:** "Mister Seth... have you seen my dog? He ran off last night and he never came back."
**mood:** sad
- "I'll find him." -> accepts
- "Where did you last see him?" -> last-seen
- "Veronica saw a black dog heading for the mountains." -> mountains
  - **requires:** heard [[Pitch-Veronica-Base-Dialogue#town-news]]
- "Sorry, not now." -> end

### last-seen
**Trina:** "By the well. He chased something down the road and didn't come back."
- "I'll find him." -> accepts

### mountains
**Trina:** "The mountains? There's a cave up there... Papa says never to go in it."
- "I'll go and get him." -> accepts
  - **effects:** player learns dog-is-in-the-cave

### accepts
**Trina:** "Really? Thank you, thank you!"
**mood:** happy
- "Back soon." -> end
  - **effects:** starts quest [[lost-dog-quest]]

### waiting
**requires:** quest [[lost-dog-quest]] started and not has trinas-dog
**Trina:** "Did you find him yet?"
- "Not yet. I'm still looking." -> end

### returned
**requires:** has trinas-dog
**priority:** 2
**Trina:** "You found him!! Thank you, thank you so much! Here, take my lucky charm. For luck!"
**mood:** happy
- "He was in the cave. Keep him close." -> end
  - **effects:** takes trinas-dog
  - **effects:** gives lucky-charm
  - **effects:** ends quest [[lost-dog-quest]] done

### thanks
**requires:** quest [[lost-dog-quest]] done
**Trina:** "He's never leaving my sight again!"
**mood:** happy
- "Good." -> end

### dog-dead
**requires:** [[trinas-dog]] dead
**priority:** 3
**Trina:** "...He's not coming back, is he?"
**mood:** crying
- (Leave.) -> end
  - **effects:** ends quest [[lost-dog-quest]] failed

## What it unlocks
Starts and finishes [[lost-dog-quest]].

## What carries over to the next loop
What she said is knowledge (free to reread). The quest and the dog reset with the day.

## Steps
Default: 1 step per new line.

## If it goes wrong
If the dog is killed, the quest fails at once (the dog's `fails_quest`), and Trina knows when Seth next talks to her.

## Reward (placeholder)
Trina's lucky charm (necklace, +1 luck). The pitch's reward is still a TODO.

## Anything else
