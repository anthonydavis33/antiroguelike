# Dialogue pitch: Veronica, morning (EXAMPLE)

> **Example only, not canon.** Invented to show how `dialogue-pitch.md` is filled in. The lines and facts here are made up; nothing in this file goes into the wiki.
> It is the "earlier conversation" that [[example-trina-lost-dog-dialogue]] depends on.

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

_This line, `town-news`, is what Trina's conversation checks for. Its id is the heading, so the link to it is `[[example-veronica-morning-dialogue#town-news]]`._

## What it unlocks
Hearing `town-news` opens a new choice in Trina's conversation ("Veronica saw a dog heading for the mountains").

## What carries over to the next loop
- `town-news` is **knowledge**: once heard, the player keeps it forever. On loop 2 they can tell Trina about the mountains without visiting Veronica first, and they can reread this conversation for free.
- "Veronica has the same dream" is knowledge too.

## Steps
1 step per line the player picks a choice on. The whole conversation is 1 to 2 steps.

## If it goes wrong
If the player doesn't talk to her before step 15, she leaves and the chance is gone for this loop (but not forever, since the next loop starts at step 0 again).

## Anything else
Nothing.
