# Open questions

Things that need a human decision: contradictions between sources, gaps, naming questions. Claude adds entries here and never resolves creative conflicts on its own. Record a decision under the entry and Claude will apply it on the next ingest or review.

Entry format: see `CLAUDE.md` §6.

## Open

No contradictions found so far. These are gaps that need a decision before the pages can firm up. Smaller per-page questions sit in each page's "Open questions" section.

### Step budget numbers  (opened 2026-11-26, partly answered)
- **Pages:** [[time-loop]], [[turn-and-step-system]], [[world-map-travel]]
- **Answered:** the final budget depends on world size and story. Start with **100** (raw/gdd.md, Steps).
- **Answered:** every action costs 1 step (walking, attacking, equipping, using an item, casting, new dialogue); turning, unequipping and seen dialogue are free; one world-map tile costs 10 for now (raw/gdd.md, Steps).
- **Still open:** how many steps from the catastrophe to the overrun?
- **Source:** raw/gdd.md (Core loop, World overview)
- **Decision:** _pending_

### Non-hostile NPCs and fixed routes  (opened 2026-11-26, partly answered)
- **Pages:** [[deterministic-world]], [[combat]]
- **Answered:** enemies that see the player leave their route and come to fight. Friendly NPCs react too. Veronica asks what's wrong if Seth skips the morning kiss. If hit, she cowers in a corner and stops her chores, and is gone from the house after Seth leaves town and returns. Trina runs to her parents if hurt, and they come after the player. (raw/character-pitches/Pitch-Veronica.md, Pitch-Trina.md; chat 2026-11-27)
- **Still open:** do friendly NPCs change their routes when the player talks to them, helps them or blocks them? Does a chasing enemy ever give up?
- **Source:** raw/gdd.md (One-paragraph pitch, Combat)
- **Decision:** _pending_

### Placeholder rules in the turn core  (opened 2026-11-27)
- **Pages:** [[turn-and-step-system]], [[time-loop]], [[knowledge-progression]], [[deterministic-world]]
- **Question:** the core prototype needed rules the GDD doesn't give yet. Keep or change them?
  1. ~~Every action costs 1 step.~~ Answered by the GDD (Steps). Still open: is waiting in place an action (1 step)?
  2. Once an NPC is no longer blocked, it catches up with its route instead of falling behind. (The GDD now says blocking stops the NPC.)
  3. 10 steps from the catastrophe to the overrun.
  4. An NPC is "seen" when it comes within about a screen of the player. Seeing it once teaches its whole path for later loops.
- **Source:** chat 2026-11-27 (build the core)
- **Decision:** _pending_

### Factions  (opened 2026-11-26)
- **Pages:** none yet
- **Question:** The GDD lists towns, bandits, political problems and deity problems, with no specifics, so no faction pages exist. Are the demons a faction?
- **Source:** raw/gdd.md (Factions)
- **Decision:** _pending_

### Names  (opened 2026-11-26, mostly answered 2026-11-27)
- **Pages:** [[seth]], [[veronica]], [[trina]], [[starting-town]]
- **Answered:** the protagonist is Seth, his wife is Veronica, the dog owner is Trina, and the town is Stillbrook. Pages renamed to `seth`, `veronica`, `trina` after the pitches were renamed `Pitch-*.md`.
- **Still open:** the dog's name. (`starting-town` keeps its id; its name is Stillbrook.)
- **Source:** raw/character-pitches/Pitch-Seth.md, Pitch-Veronica.md, Pitch-Trina.md
- **Decision:** _pending_

### Art specifics  (opened 2026-11-26, partly answered 2026-11-27)
- **Pages:** [[art-style]]
- **Answered:** main characters use 64x64; the view is roughly 3/4 top-down; there are 4 directions (up/down/left/right).
- **Still open:** tile size ("can vary"), UI style.
- **Source:** raw/gdd.md (Art style), raw/notes/art-direction.md
- **Decision:** _pending_

### Animating layered characters  (opened 2026-11-27)
- **Pages:** [[modular-characters]], [[art-style]]
- **Question:** with separate gear layers and many characters, which animations does each character need (idle, walk, attack, hurt, death...)? Is every gear piece drawn for every frame? How do creatures work? The note leaves this for discussion.
- **Source:** raw/notes/art-direction.md (Directions and animation)
- **Decision:** _pending_

## Resolved

### Are dodge and crit rolls the same every loop?  (opened 2026-11-27, resolved 2026-11-27)
- **Pages:** [[combat]], [[deterministic-world]]
- **Decision:** no. Dodge and crit are a random percentage roll on every hit and can differ between loops. Attacks have no miss chance, only the target's dodge, which stays fairly low. (Decided in chat by the repo owner.)

### Do items carry over between loops?  (opened 2026-11-26, resolved 2026-11-27)
- **Decision:** no. Items, gold and equipment all reset; only unlocked knowledge remains. Loop 2 shows NPC paths about 10 steps ahead, re-readable dialogue and inspectable stats (raw/gdd.md, The Loop).

### The GDD's first-playable scope says one NPC  (opened 2026-11-27, resolved 2026-11-27)
- **Decision:** the GDD now says multiple NPCs (Veronica and Trina).

### Is Veronica in the first playable?  (opened 2026-11-27, resolved 2026-11-27)
- **Pages:** [[veronica]], [[starting-town]], [[lost-dog-quest]]
- **Decision:** yes. The first playable has Veronica plus Trina, the lost dog quest giver. (Decided in chat by the repo owner.)

### Does the scripted first-loop opening use steps?  (opened 2026-11-27, resolved 2026-11-27)
- **Pages:** [[seth]], [[time-loop]]
- **Decision:** yes. The step meter UI is hidden until the start of the second loop, so the player doesn't know yet. (Decided in chat by the repo owner.)

### Character proportions: 4 heads, or Witchbrook's?  (opened 2026-11-27, resolved 2026-11-27)
- **Pages:** [[art-style]]
- **Decision:** about 3 heads tall, close to the Witchbrook references. (Decided in chat by the repo owner; raw/notes/art-direction.md still says 4.)

### Camera: straight 3/4 or angled like Witchbrook?  (opened 2026-11-27, resolved 2026-11-27)
- **Pages:** [[art-style]]
- **Decision:** straight 3/4 top-down (like Eastward), matching the up/down/left/right grid. Witchbrook's environment is still the reference for mood and detail, not for its diagonal camera. (Decided in chat by the repo owner.)

### Unclear wording in World overview  (opened 2026-11-26, resolved 2026-11-26)
- **Pages:** [[world-map-travel]], [[world-map]]
- **Decision:** "walk through" is correct: every world-map tile can be entered and walked through at player level. (raw/gdd.md updated)

### Quest page type  (opened 2026-11-26, resolved 2026-11-26)
- **Pages:** [[lost-dog-quest]]
- **Decision:** Added a `quest` template and a `wiki/quests/` folder; the lost dog quest moved there.
