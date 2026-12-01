---
type: character
id: seth
name: "Seth"
status: draft
role: protagonist
quest_giver: false
faction: ""
home_location: "[[starting-town]]"
relationships:
  - character: "[[veronica]]"
    nature: "wife (Veronica); he greets her with a kiss on the cheek every morning"
abilities: []
stats: {}
personality: "Goofy, but stern on serious topics. A natural father figure. Well liked in town."
arc: "Wakes up in the same day after dying, learns about the world, and tries to fix what broke time."
voice_notes: "Greets his wife with \"good morning lovely\"."
route_resource: ""
schedule:
  - step: 0
    location: "[[starting-town]]"
    activity: "wakes up in bed at home, in heart-print boxers"
vision: {}
weaknesses: []
loot: []
loop_knowledge: []
art:
  visual_description: "man in his late 30s, average build, medium-length dirty-blonde hair, neatly trimmed dirty-blonde beard, bright blue eyes, green plaid shirt, khaki trousers, leather satchel on a strap across the chest, brown leather boots"
  pixellab_character_id: "ea79bb31-9503-444e-8501-107977b5be84"
  asset_paths:
    - Game/anti-roguelike/art/characters/seth/idle_south.png
    - Game/anti-roguelike/art/characters/seth/idle_east.png
    - Game/anti-roguelike/art/characters/seth/idle_north.png
    - Game/anti-roguelike/art/characters/seth/idle_west.png
    - Game/anti-roguelike/art/characters/seth/boxers_south.png
    - Game/anti-roguelike/art/characters/seth/boxers_east.png
    - Game/anti-roguelike/art/characters/seth/boxers_north.png
    - Game/anti-roguelike/art/characters/seth/boxers_west.png
    - Game/anti-roguelike/art/characters/seth/boxers/
    - Game/anti-roguelike/art/characters/seth/kiss_west_0.png
sources: [raw/gdd.md, raw/character-pitches/Pitch-Seth.md]
last_reviewed: 2026-11-30
---

# Seth

## Summary
The first playable main character. Seth is a fisherman in his late 30s who lives a simple life with his wife Veronica ([[veronica]]) in a small house just off the water in Stillbrook ([[starting-town]]). Later there will be several playable characters to choose from.

## Background
A fisherman from Stillbrook. "Just a guy who lives in a small town" (GDD).

## Personality
Goofy, but stern on serious topics; someone you can picture as a great father figure. He's well liked in town. He dislikes bandits and anyone who tries to harm Stillbrook.

## Relationships
- [[veronica]]: his wife, Veronica.
- Liked by the townsfolk of [[starting-town]].
- Dislikes bandits and anyone threatening the town.

## Abilities and stats
Fights with whatever is equipped ([[combat]], [[inventory-and-equipment]]). **Draft (2026-11-28, placeholders):** fights with his fists (1 bludgeoning damage) until there is an inventory; 20 HP, dodge 5%, crit 5%, strength, agility, intelligence and luck all 1 (`data/combat/seth.tres`).

## Story arc
Caught in the [[time-loop]]. He notices it after he first dies and wakes up in his bed again. Across loops he learns about the world, uncovers why time is broken ([[broken-time]]), and tries to put it right.

## Dialogue/voice notes
- Morning greeting to Veronica: "good morning lovely".

## Daily route and loop knowledge
Player-controlled, so there is no fixed route.
- **First loop (scripted):** he gets out of bed and dresses, walks to Veronica in the kitchen, kisses her on the cheek and says "good morning lovely". **These actions already spend steps**, but the step meter stays hidden until the start of the second loop ([[time-loop]]).
- **Later loops:** the player has control from the moment he wakes up. If the player skips the kiss, Veronica asks what's wrong ([[veronica]]).
- Every loop starts in his bed at home ([[time-loop]] start point).

## Items (2026-11-30)
Each day he wakes up with a torch in his main hand (not a weapon; he fights with his fists). He has 8 mana (6, plus 2 for his 1 intelligence) for spells he learns that day ([[combat]]). Anything else he finds that day goes in his inventory and is gone the next loop ([[inventory-and-equipment]]).

## Art notes
Visual description compiled from the pitch. Prompt = the [[art-style]] prefix + `visual_description`. Needs a second look for the wake-up state: **heart-print boxers**, no shirt or trousers. That could be a Pixellab character state or a gear layer ([[modular-characters]]), since his starting clothes are equipment.

**Approved 2026-11-27 by the repo owner:** Pixellab character `ea79bb31-9503-444e-8501-107977b5be84`, made in pro mode styled on test A. Idle sprites for 4 directions are in `Game/anti-roguelike/art/characters/seth/`. **Seth is now the style reference for the whole cast** ([[art-style]]).

- The approved sprite also has a leather satchel and brown boots. They were added to `visual_description` at the repo owner's request (2026-11-27).
- **Wake-up look (draft — awaiting approval):** Pixellab state "Boxers v2" `6d55e938-c3ee-4d3f-8dc2-1e77ed1a3e77`, in the same group as the idle look. Shirtless and barefoot in white boxers with large, readable red hearts, messy hair. It replaced the first try (`d028b5ad-c362-44ab-bff3-68e93627f8ed`), whose hearts were too small to read. Sprites: `boxers_{south,east,north,west}.png`.
- **In Godot:** `scenes/characters/seth.tscn` (a `GridPlayer`) walks one cell per key press with WASD or the arrow keys, and swaps to the sprite for the direction he faces. No animation yet. Try it in `scenes/sandbox.tscn`, the project's main scene.
- **Walk (draft — awaiting approval):** Pixellab animation group `31076e1d-bbb9-4a08-a12f-a0c6fe128953` (`walking-4-frames` in skeleton-v3 mode, 12 generations), 4 frames × 4 directions in `walk_<dir>_<i>.png`. It keeps the satchel and strap in every frame. Pixellab returned 96x96 frames; they were cropped to 64x64, aligned to the idle sprite (offset about 16,16). The first try (`468f79a4-6511-415d-b24a-904fa06dbad6`, template mode) lost the strap in some frames and was replaced. Frame data for Godot: `sprites.json` (built by `tools/build_sprite_data.py`).
- Still to do: other animations, normal maps (on hold), and the outline colour fix.
- The rejected v3 test was `5d5c7311-3641-4306-848d-8f19275c9efd`.
- **Polish list:** the repo owner tracks art polish in `raw/notes/polish-pass.md` (e.g. one eye half-closes in a frame of the down walk).

## The first loop's opening (in Godot, 2026-11-29)
Built as asked by the owner (2026-11-29): on loop 1, at the start of the day, Seth wakes in bed **in his boxers**, walks to the **wardrobe** and **dresses** (a quick flash, then his usual clothes), walks to [[veronica]], **kisses her on the cheek** (both play a kiss animation, a heart floats up, and the flag `kissed-veronica` is set), and her morning conversation opens. When it ends, the player has Seth. Every action spends steps as usual (about 8 by the time she talks); holding Escape speeds the opening up. Later loops start with the player in control, dressed. `scripts/story/opening_scene.gd`, `tests/test_opening.gd`.
- **Art (draft — awaiting approval):** boxers walk, Pixellab skeleton-v3 `walking-4-frames` on the "Boxers v2" state, group `a26b7291-61f4-4eac-b475-5241a36af8a7` (8 directions, 4 used), in `art/characters/seth/boxers/`. Kiss: v3 custom "leaning forward and giving a quick gentle kiss on someone's cheek", **west only**, group `cde9300f-760c-4eae-bc19-d0d1f9125bb7`, frames `kiss_west_<i>.png`.
- **Normal maps:** every frame of his idle, walk, boxers and kiss has a `_n.png` next to it (Pixellab `create_normal_map`, lite), so lights shade him ([[art-style]]).

- **Attack (draft — awaiting approval, 2026-11-30):** punch, Pixellab skeleton-v3 `cross-punch`, 4 directions, group `b02169ec-9a3c-4953-a1e3-023fe3d0d718`, frames `attack_<dir>_<i>.png` with normal maps ([[combat]]). Facing east, the fist just touches the edge of the 64px frame on the last frame.

## Open questions
- On later loops, does he also wake in his boxers (and have to dress himself at the wardrobe), or start dressed as now?
- The kiss is only drawn facing west (Seth) and east (Veronica); other ways round they just stand close.
- Are his starting shirt and trousers equipped items that can be swapped out ([[inventory-and-equipment]])?
