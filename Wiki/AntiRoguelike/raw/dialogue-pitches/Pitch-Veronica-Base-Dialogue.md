# Dialogue pitch: Veronica, Base

## Who and where
Veronica, in Seth's house, while Seth wakes up.

## How it starts
The player talks to her

## Requirements to start it
None, apart from the step window above.

## The conversation
### start
**Veronica:** "Morning, love. You were muttering in your sleep again."
- "**Kiss Veronica**" -> back
  - **requires:** not flag kissed-veronica and not npc mood upset
  - **effects:** sets flag kissed-veronica
- "Just a bad dream." -> dream
- "Anything happening in town today?" -> town-news
- "I have to go." -> end

### dream
**Veronica:** "Me too, the mountain ridge is all on fire. "
- "...Same with me. How strange!" -> end
  - **requires:** loop >= 2
  - **effects:** player learns Veronica has the same dream
- "Huh! I'll have to keep an eye out." -> back

### town-news
**Veronica:** "Little Trina was crying by the well. Her dog ran off last night. I saw a black dog heading up toward the mountains at dawn."
- "I'll go have a chat with her. Maybe I can go have a look." -> end
  - **effects:** player learns dog went toward the mountains

## What it unlocks
Hearing `town-news` opens a new choice in Trina's conversation ("Veronica saw a dog heading for the mountains").

## What carries over to the next loop
- `town-news` is **knowledge**: once heard, the player keeps it forever. On loop 2 they can tell Trina about the mountains without visiting Veronica first, and they can reread this conversation for free.
- "Veronica has the same dream" is knowledge too.

## Steps

## If it goes wrong

## Anything else
