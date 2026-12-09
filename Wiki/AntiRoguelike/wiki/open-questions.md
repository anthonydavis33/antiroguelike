# Open questions

Things that need a human decision: contradictions between sources, gaps, naming questions. Claude adds entries here and never resolves creative conflicts on its own. Record a decision under the entry and Claude will apply it on the next ingest or review.

Entry format: see `CLAUDE.md` §6.

## Open

No contradictions found so far. These are gaps that need a decision before the pages can firm up. Smaller per-page questions sit in each page's "Open questions" section.

### Step budget numbers  (opened 2026-11-26, partly answered)
- **Pages:** [[time-loop]], [[turn-and-step-system]], [[world-map-travel]]
- **Answered:** the final budget depends on world size and story. Start with **100** (raw/gdd.md, Steps).
- **Answered:** every action costs 1 step (walking, attacking, equipping, using an item, casting, new dialogue); turning, unequipping and seen dialogue are free; one world-map tile costs 10 for now (raw/gdd.md, Steps).
- **Answered:** the time from the catastrophe to death depends on distance from [[the-maw]] (raw/gdd.md, Steps).
- **Still open:** the formula (steps per world-map tile of distance?).
- **Source:** raw/gdd.md (Core loop, World overview)
- **Decision:** _pending_

### Non-hostile NPCs and fixed routes  (opened 2026-11-26, partly answered)
- **Pages:** [[deterministic-world]], [[combat]]
- **Answered:** enemies that see the player leave their route and come to fight. Friendly NPCs react too. Veronica asks what's wrong if Seth skips the morning kiss. If hit, she cowers in a corner and stops her chores, and is gone from the house after Seth leaves town and returns. Trina runs to her parents if hurt, and they come after the player. (raw/character-pitches/Pitch-Veronica.md, Pitch-Trina.md; chat 2026-11-27)
- **Still open:** do friendly NPCs change their routes when the player talks to them, helps them or blocks them? Does a chasing enemy ever give up?
- **Source:** raw/gdd.md (One-paragraph pitch, Combat)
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

### Demon designs and names  (opened 2026-11-30)
- **Pages:** [[cinder-demon]], [[hollow-stalker]], [[magma-brute]], [[arcane-wraith]]
- **Question:** Four demons were drawn from the four references in `raw/notes/art-direction.md`, with working names. Approve (or redo) each before their walk and attack animations are made. Are the names right?
- **Decision:** _pending_

### Time between the catastrophe and the overrun  (opened 2026-11-30)
- **Pages:** [[time-loop]], [[the-catastrophe]]
- **Question:** It now depends on distance from [[the-maw]] (owner, 2026-11-30), faked from placeholder data: the Maw at world tile (9, -3), 2 steps per tile, demons reach the player 6 steps after their tile and overrun them 10 later (Stillbrook +30/+40, the first cave +22/+32). The owner wants much more time in the finished game. Where is the Maw really, and how fast should the demons spread?
- **Decision:** _pending_

### Items, slots and loot  (opened 2026-11-30)
- **Pages:** [[inventory-and-equipment]], [[skeleton]]
- **Question:** The first items and the skeletons' loot are placeholders chosen in Godot: torch, bone club, rusty sword, leather gloves, healing potion, gold. Weapons go in a new **main hand** slot (the GDD lists no weapon slot); there's one ring and one earring slot for now; picking up is free; there's no size limit. Are these right? Their icons are Pixellab drafts awaiting approval.
- **Decision:** _pending_

### Ranged and magic rules  (opened 2026-11-30)
- **Pages:** [[combat]], [[inventory-and-equipment]]
- **Question:** First pass built with placeholders: bows need no arrows; spells cost mana (6 + 2 per intelligence, 1 back every 5 steps) and are learned from spellbooks **for the day only**; scrolls cast once without mana; range 5 for everything; a shot hits the first creature in the way. Draft content: shortbow (in Seth's house), Firebolt book and Frost shard scrolls (in the cave). Should learned spells carry over between loops as knowledge? Arrows? Are the placements right?
- **Decision:** _pending_

### Inspect and codex text  (opened 2026-12-07)
- **Pages:** [[knowledge-progression]], [[combat]]
- **Draft text:** the in-game descriptions of Seth, Veronica, Trina, her dog, skeletons, the four demons and the props, and the codex pages for places and notes (`data/codex/codex.json`), were written by Claude from the wiki. Please rewrite or approve.
- **Decided (owner, 2026-12-07):** knowledge can also come from conversations and books, kept forever.
- **Draft content:** the torn journal in the cave (what it teaches and its note). Inspect doesn't work on the world map yet.
- **Decision:** _pending_

### Lost dog reward  (opened 2026-12-07)
- **Pages:** [[lost-dog-quest]], [[trina]]
- **Placeholder:** Trina gives her lucky charm (necklace, +1 luck). The pitch's reward is still a TODO. Keep it, or what should she give?
- **Decision:** _pending_

### Skeleton archer and mage  (opened 2026-12-07)
- **Pages:** [[skeleton-archer]], [[skeleton-mage]], [[skeleton]]
- **Owner (2026-12-07):** is writing the pitches; they replace the drafts.
- **Draft:** descriptions, numbers, behaviour and proposed `visual_description`s written by Claude from the skeleton pitch ("melee, ranged, and magic"). The archer keeps its distance and shoots (2 piercing, range 5); the mage casts firebolt twice, then must recover its mana. Please rewrite or approve before they're built or any art is generated.
- **Decision:** _pending_

### Conditions  (opened 2026-12-07)
- **Pages:** [[conditions]]
- **Decided (owner, 2026-12-07):** fire sets things on fire (damage each step until it goes out or is put out); some things can't burn, some are healed by it; the same pattern for other conditions.
- **Decided (owner, 2026-12-07):** no starter set; conditions come from the things you use (firebolt gives on fire).
- **Question:** always applied, or rolled? Does fire spread? How long does it burn, and what puts it out?
- **Decision:** _pending_

### Stealth  (opened 2026-12-07)
- **Pages:** [[stealth]], [[hollow-stalker]]
- **Decided (owner, 2026-12-07):** once met, a stealthed creature's path shows but not its body, unless Seth is close or has a sight spell, skill or tool. Seth can learn stealth.
- **Decided (owner, 2026-12-07):** the first stealthed creature will be a new one, designed later.
- **Question:** how close reveals it, and what does sneaking cost Seth?
- **Decision:** _pending_

### Sword in the tree and wild areas  (opened 2026-12-09)
- **Pages:** [[interactables]], [[world-map-travel]]
- **Strength:** nothing raises Seth's strength yet (he has 1), so the placeholder sword (strength 3) can't be pulled in play. Where does strength come from?
- **The sword:** its story, name, numbers, the strength it needs and which NPC hints at it are placeholders. A failed pull costs what any new line costs (1 step the first time); should it cost more?
- **Base areas:** leaving a forest or mountain tile by its north, east or west edge goes back to the same world-map tile. Should it lead to the neighbouring tile instead?
- **Decision:** _pending_

### UI look  (opened 2026-12-07)
- **Pages:** [[ui]], [[art-style]]
- **Question:** the UI section of the art direction is empty. Which direction (wood and parchment, dark with gold, Seth's journal, other), and which pixel font?
- **Decision:** _pending_

## Resolved

### Warrior skeleton parts and loot  (opened 2026-12-08, resolved 2026-12-09)
- **Pages:** [[skeleton]], [[inventory-and-equipment]], [[modular-characters]]
- **Decision (owner, chat 2026-12-09):** add a **shoulders** slot; a single pauldron is its own art (not mirrored), a pair is another item. Regenerate the skeleton to fit parts, animation and bone colours. Damage stays 2 (a damage and attack-speed pass comes later). Update the inspect text to match the generated skeleton. The warrior skeleton is the cave's melee skeleton (no objection raised).
- **Applied:** see [[skeleton]] (new sprite, parts, loot) and [[inventory-and-equipment]].

### Are skills kept across loops?  (opened 2026-12-07, resolved 2026-12-07)
- **Pages:** [[skills]]
- **Decision:** no (owner, 2026-12-07). Not an experience system: what's kept is the knowledge of where a skill is learned. A book, scroll or conversation used in an earlier loop costs no steps the next time, and the UI says so. Reading the journal (codex) is free.

### Does looking at things cost steps?  (opened 2026-12-07, resolved 2026-12-07)
- **Pages:** [[knowledge-progression]]
- **Decision:** no (owner, 2026-12-07). Fighting an enemy teaches about it; beating one teaches everything but weaknesses and immunities, which show only once tried. New knowledge gets a small hint and goes in a codex.

### Placeholder rules in the turn core  (opened 2026-11-27, resolved 2026-11-27)
- **Pages:** [[turn-and-step-system]], [[time-loop]], [[knowledge-progression]]
- **Decision:** every action costs 1 step, including waiting; turning in place is free. A blocked NPC stops, then continues its path when unblocked. The time from catastrophe to death depends on distance from [[the-maw]]. Seeing an NPC once teaches its whole path for the next loop. (raw/gdd.md, Steps)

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
