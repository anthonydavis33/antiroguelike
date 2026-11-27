# Open questions

Things that need a human decision: contradictions between sources, gaps, naming questions. Claude adds entries here and never resolves creative conflicts on its own. Record a decision under the entry and Claude will apply it on the next ingest or review.

Entry format: see `CLAUDE.md` §6.

## Open

No contradictions found so far. These are gaps that need a decision before the pages can firm up. Smaller per-page questions sit in each page's "Open questions" section.

### Step budget numbers  (opened 2026-11-26, partly answered)
- **Pages:** [[time-loop]], [[turn-and-step-system]], [[world-map-travel]]
- **Answered:** the final budget depends on world size and story; start low for testing.
- **Still open:** how many steps from the catastrophe to the overrun? Does every action cost exactly 1 step, or do some cost more? How many steps does one world-map tile cost?
- **Source:** raw/gdd.md (Core loop, World overview)
- **Decision:** _pending_

### Do items carry over between loops?  (opened 2026-11-26, partly answered)
- **Pages:** [[time-loop]], [[inventory-and-equipment]], [[knowledge-progression]]
- **Answered:** knowledge carries over and is unlocked in-game: walking paths, dialogue said, enemy HP once fought, weaknesses once found, and so on.
- **Still open:** do items, equipment or gold reset each loop? How is the unlocked knowledge shown on screen?
- **Source:** raw/gdd.md (Core loop)
- **Decision:** _pending_

### Non-hostile NPCs and fixed routes  (opened 2026-11-26, partly answered)
- **Pages:** [[deterministic-world]], [[combat]]
- **Answered:** enemies that see the player leave their route and come to fight.
- **Still open:** do friendly NPCs change their routes when the player talks to them, helps them or blocks them? Does a chasing enemy ever give up? Is combat itself deterministic (no hit or damage rolls)?
- **Source:** raw/gdd.md (One-paragraph pitch, Combat)
- **Decision:** _pending_

### Factions  (opened 2026-11-26)
- **Pages:** none yet
- **Question:** The GDD lists towns, bandits, political problems and deity problems, with no specifics, so no faction pages exist. Are the demons a faction?
- **Source:** raw/gdd.md (Factions)
- **Decision:** _pending_

### Names  (opened 2026-11-26)
- **Pages:** [[town-protagonist]], [[lost-dog-owner]], [[starting-town]]
- **Question:** The protagonist, the quest NPC, the dog and the town are all unnamed. Page ids will stay as they are; only `name` changes when names are decided.
- **Source:** raw/gdd.md
- **Decision:** _pending_

### Art specifics  (opened 2026-11-26, partly answered 2026-11-27)
- **Pages:** [[art-style]]
- **Answered:** main characters use 64x64; the view is roughly 3/4 top-down; there are 4 directions (up/down/left/right).
- **Still open:** tile size ("can vary"), UI style.
- **Source:** raw/gdd.md (Art style), raw/notes/art-direction.md
- **Decision:** _pending_

### Camera: straight 3/4 or angled like Witchbrook?  (opened 2026-11-27)
- **Pages:** [[art-style]]
- **Version A:** the Witchbrook environment reference (the plant shop) is drawn at a diagonal, close to isometric, and is described as "very near" the wanted environment. Source: raw/notes/art-direction.md
- **Version B:** the game moves on an up/down/left/right grid with 4 facing directions, which fits a straight 3/4 top-down view like the Eastward reference. Source: raw/notes/art-direction.md (Camera and scale)
- **Why it matters:** it decides which Pixellab tileset tool and camera setting to use (top-down vs isometric) and how the grid is drawn.
- **Decision:** _pending_

### Character proportions: 4 heads, or Witchbrook's?  (opened 2026-11-27)
- **Pages:** [[art-style]]
- **Version A:** "Characters should be about 4 heads tall." Source: raw/notes/art-direction.md (Character proportions)
- **Version B:** the Witchbrook references, praised for their proportions, look nearer 3-3.5 heads tall. Source: raw/notes/art-direction.md (Reference images)
- **Decision:** _pending_

### Animating layered characters  (opened 2026-11-27)
- **Pages:** [[modular-characters]], [[art-style]]
- **Question:** with separate gear layers and many characters, which animations does each character need (idle, walk, attack, hurt, death...)? Is every gear piece drawn for every frame? How do creatures work? The note leaves this for discussion.
- **Source:** raw/notes/art-direction.md (Directions and animation)
- **Decision:** _pending_

## Resolved

### Unclear wording in World overview  (opened 2026-11-26, resolved 2026-11-26)
- **Pages:** [[world-map-travel]], [[world-map]]
- **Decision:** "walk through" is correct: every world-map tile can be entered and walked through at player level. (raw/gdd.md updated)

### Quest page type  (opened 2026-11-26, resolved 2026-11-26)
- **Pages:** [[lost-dog-quest]]
- **Decision:** Added a `quest` template and a `wiki/quests/` folder; the lost dog quest moved there.
