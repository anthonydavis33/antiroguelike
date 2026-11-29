# Dialogue pitch: {{Veronica-NoKiss-Dialogue}}

## Who and where
Veronica is speaking and it will be either in or near their house in Stillbrook

## How it starts
**starts:** npc forces, when seth reaches front door of Seth's house

## Requirements to start it
**requires:** loop >= 2 and not flag kissed-veronica and [[veronica]] nearby
**once:** yes

## The conversation
### start
**Veronica:** "Excuse me sir! Where's my morning kiss?"
**mood:** playful
- *Kiss her.* -> kissed
  - **effects:** sets flag kissed-veronica
- "Sorry, I'm in a hurry." -> hurt
- "Is something wrong?" -> wrong
  - **requires:** loop >= 3
  - **shown when locked:** no

### kissed
**Veronica:** "That's better. Off you go."
- "Bye, love." -> end

### hurt
**Veronica:** "...Fine."
**mood:** sad
- (leave) -> end
  - **effects:** npc mood upset

## What it unlocks

## What carries over to the next loop

## Steps

## If it goes wrong

## Anything else
