# Wiki log

Reverse-chronological record of every ingest and review. Newest entry first. Format is defined in `CLAUDE.md` §4.

<!-- New entries go directly below this line. -->

## 2026-12-13 — ingest — pick-lists in the Design Editor; pitch field lines
- **Base commit:** 117d883
- **Raw sources:** none (owner's request)
- **Pages created:** none
- **Pages updated:** none. Templates `templates/pitches/character-pitch.md` (**Role:**, **Home:**, **Faction:** lines; schedule and relationship row formats) and `templates/pitches/quest-pitch.md` (**Giver:**, **Type:**, **Places:**, **People:**, **Needs:**, **Reward items:**, **Steps to finish:**; files go in `raw/quest-pitches/`). CLAUDE.md section 4 maps these lines to frontmatter.
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (see [[open-questions]]). Noticed: `raw/quest-pitches/qp-trina-dog.md` and `raw/character-pitches/Pitch-Veronica.md` link pitch file names (`[[Pitch-Trina]]`, `[[Pitch-Seth]]`); raw/ is the owner's, so left as is (the editor's Fix pitch links button rewrites them).

## 2026-12-13 — ingest — Areas tab paints inside areas
- **Base commit:** f5d07b5
- **Raw sources:** none (owner's request)
- **Pages created:** none
- **Pages updated:** [[world-map-travel]] (areas can be painted and dressed in the Design Editor)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (see [[open-questions]])

## 2026-12-13 — ingest — World tab paints the world map
- **Base commit:** 945816a
- **Raw sources:** none (owner's request)
- **Pages created:** none
- **Pages updated:** [[world-map-travel]], [[world-map]] (the map can be painted, and places made, in the Design Editor)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (see [[open-questions]])

## 2026-12-13 — ingest — people moving between areas; location pitches in the editor
- **Base commit:** 5e50094
- **Raw sources:** none (owner's request)
- **Pages created:** none
- **Pages updated:** [[deterministic-world]] (a route file says when it applies: steps and an optional requirement). Template `templates/pitches/location-pitch.md` now points at `raw/Locations/` and the editor's New location.
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (see [[open-questions]])

## 2026-12-13 — ingest — world events page type
- **Base commit:** 5658ac9
- **Raw sources:** none (schema change, owner's request)
- **Pages created:** none. New page type `event` (`wiki/events/`): `templates/event.md`, pitch `templates/pitches/event-pitch.md` (for `raw/event-pitches/`), example `example-harbor-fire`; linter knows it (`step` must be a whole number).
- **Pages updated:** [[index]] (Events heading); dialogue tags `before event [[x]]` / `after event [[x]]`.
- **Lint:** 0 errors, 0 warnings (examples: 0 errors, 0 warnings)
- **Open questions added:** 0 (see [[open-questions]])

## 2026-12-09 — ingest — Every world-map tile enterable; interactables (sword in a tree)
- **Base commit:** 3200b46
- **Raw sources:** chat 2026-12-09 ("every walkable open map tile you can go into"; "a sword that's in a tree and you need a certain strength to get it out", hinted at in NPC conversation)
- **Pages created:** [[interactables]]
- **Pages updated:** [[world-map-travel]], [[inventory-and-equipment]], [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 (see [[open-questions]])

## 2026-12-09 — ingest — Warrior skeleton art, parts and shoulders slot
- **Base commit:** 805ca26
- **Raw sources:** chat 2026-12-09 (shoulders slot; regenerate the skeleton for parts, animation and bone colours; damage stays 2; inspect text to match)
- **Pages created:** none
- **Pages updated:** [[skeleton]], [[inventory-and-equipment]], [[modular-characters]], [[open-questions]] (resolved: warrior skeleton parts and loot)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-12-08 — ingest — Warrior skeleton pitch
- **Base commit:** 3449f77
- **Raw sources:** raw/character-pitches/Enemies/Pitch-Warrior-Skeleton.md
- **Pages created:** none
- **Pages updated:** [[skeleton]] (new `visual_description` from Base, `art.parts` for legs, shoulders, head and bone colour, never capes, rusty two-handed sword, parts that drop with armour), [[index]], [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 (see [[open-questions]])

## 2026-12-08 — ingest — Design Editor: Characters and Items tabs
- **Base commit:** ed4fecf
- **Raw sources:** chat 2026-12-08 (a character creator and an item creator like the dialogue wizard, as tabs in the same app; make game design as easy as possible)
- **Pages created:** none
- **Pages updated:** none (tooling only: `tools/dialogue_editor/` is now the Design Editor; Characters writes `raw/character-pitches/`, Items writes `Game/anti-roguelike/data/items/`)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-12-08 — ingest — Swappable parts in pitches and in Godot
- **Base commit:** 72c8c8e
- **Raw sources:** chat 2026-12-08 (one pitch per kind with parts that vary, e.g. pants or pauldrons on warrior skeletons; update the pitch template; add the game side)
- **Pages created:** none
- **Pages updated:** [[modular-characters]], [[skeleton]], [[skeleton-archer]], [[skeleton-mage]], [[cinder-demon]], [[hollow-stalker]], [[magma-brute]], [[arcane-wraith]] (empty `art.parts`), [[index]]; templates `character.md`, `pitches/character-pitch.md`, example page (schema change: optional `art.parts`, checked by the linter)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-12-07 — ingest — Skills not kept, free rereads, conditions from use, UI started
- **Base commit:** 6fb5293
- **Raw sources:** chat 2026-12-07 (skills aren't kept, only where they're learned; rereading a known book, scroll or conversation is free, and the UI must say so; the journal is free; conditions come from what you use; a new stealth creature later; the owner writes the archer and mage pitches; start the UI)
- **Pages created:** [[ui]]
- **Pages updated:** [[skills]], [[conditions]], [[stealth]], [[skeleton-archer]], [[skeleton-mage]], [[index]], [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1, resolved 1 (see [[open-questions]])

## 2026-12-07 — ingest — Archer and mage skeletons; stealth, conditions, skills
- **Base commit:** 0a72017
- **Raw sources:** raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md (ranged and magic skeletons); chat 2026-12-07 (stealth enemies and stealth for Seth; conditions such as on fire; skills learned through conversation, books and scrolls)
- **Pages created:** [[skeleton-archer]], [[skeleton-mage]], [[conditions]], [[stealth]], [[skills]]
- **Pages updated:** [[skeleton]], [[combat]], [[index]], [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 4 (see [[open-questions]])

## 2026-12-07 — ingest — Knowledge from conversations and books
- **Base commit:** 0b59495
- **Raw sources:** chat 2026-12-07 (learning from books and NPC conversations; add it to the dialogue creator)
- **Pages created:** none
- **Pages updated:** [[knowledge-progression]], [[dialogue]], [[inventory-and-equipment]], [[open-questions]]; template `templates/pitches/dialogue-tags.md` (new Knowledge effects)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (one updated)

## 2026-12-07 — ingest — Codex, learning from fights, lost dog fixes
- **Base commit:** ecb9904
- **Raw sources:** raw/quest-pitches/qp-trina-dog.md (fails if the dog is killed; reward TODO), chat 2026-12-07 (looking is free; fighting teaches; hint and codex; fix the dog quest)
- **Pages created:** none
- **Pages updated:** [[knowledge-progression]] (codex, learning rules, hint), [[combat]], [[lost-dog-quest]] (immediate failure, placeholder reward), [[inventory-and-equipment]] (lucky charm), [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 2, resolved 1 (see [[open-questions]])

## 2026-12-07 — ingest — Inspect (looking at things)
- **Base commit:** 87efce4
- **Raw sources:** raw/gdd.md (The Loop: inspect people, monsters and most anything), chat 2026-12-07 (build inspect next)
- **Pages created:** none
- **Pages updated:** [[knowledge-progression]] (inspect built), [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 (see [[open-questions]])

## 2026-11-30 — ingest — Ranged and magic combat
- **Base commit:** 8ef9968
- **Raw sources:** raw/gdd.md (Combat: Stats, Ranged and Magic; Steps; Scope for a first playable), chat 2026-11-30 (build ranged and magic next)
- **Pages created:** none
- **Pages updated:** [[combat]] (bows, spells, scrolls, mana, aiming), [[inventory-and-equipment]] (new items, placed items), [[seth]] (mana), [[index]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 (Ranged and magic rules)

## 2026-11-30 — ingest — Inventory, equipment and loot
- **Base commit:** 5f88b2c
- **Raw sources:** raw/gdd.md (Scope for a first playable; Equipment; Steps; The Loop), chat 2026-11-30 (build inventory and loot next)
- **Pages created:** none
- **Pages updated:** [[inventory-and-equipment]] (built: items, slots, equipping, inventory screen, loot), [[skeleton]] (placeholder loot), [[knowledge-progression]] (known loot), [[seth]] (starts with the torch), [[index]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 (Items, slots and loot)

## 2026-11-30 — ingest — Red demon lands on the world map; post-MVP list
- **Base commit:** d19c238
- **Raw sources:** chat 2026-11-30 (tint the tiles the demons have reached red; unique corrupted art later, in a post-MVP pass)
- **Pages created:** [[post-mvp]] (new special page: work for after the first playable loop)
- **Pages updated:** [[the-catastrophe]], [[world-map-travel]], [[index]] (links post-mvp); CLAUDE.md and the linter know the new special page
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-30 — ingest — Demons come from the Maw
- **Base commit:** fd7b0b2
- **Raw sources:** chat 2026-11-30 (the demons come from the Maw across the map, faked from data for now; they arrive in time wherever the player is; the nearer the Maw, the closer the demons)
- **Pages created:** none
- **Pages updated:** [[the-catastrophe]] (timing and direction from the Maw), [[the-maw]] (placeholder tile and Godot data), [[time-loop]], [[world-map-travel]] (overrun from the distance to the Maw)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (updated "Time between the catastrophe and the overrun")

## 2026-11-30 — ingest — Demons attack everyone
- **Base commit:** 0c563ec
- **Raw sources:** chat 2026-11-30 (one more demon per person, enemies included, on screen or near enough; keep the draft demon art, no animations yet)
- **Pages created:** none
- **Pages updated:** [[the-catastrophe]] (a demon for every character near Seth), [[cinder-demon]], [[magma-brute]], [[hollow-stalker]], [[arcane-wraith]] (hunt their prey, then Seth; animations on hold)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-30 — ingest — Demons after the catastrophe; attack animations
- **Base commit:** 679091d
- **Raw sources:** raw/notes/art-direction.md (Demon art, 4 reference images); chat 2026-11-30 (demons spawn at the catastrophe and reach the player in about 30 steps; attack animations for Seth, skeletons, later demons)
- **Pages created:** [[cinder-demon]], [[hollow-stalker]], [[magma-brute]], [[arcane-wraith]]
- **Pages updated:** [[the-catastrophe]] (DemonSpawner), [[time-loop]] (overrun 40 steps), [[combat]] (attack animations), [[seth]], [[skeleton]] (attack art)
- **Art (draft):** 4 demon characters (idle, 4 directions); Seth and skeleton attack (cross-punch, 4 directions; Seth's with normal maps)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 2 (see [[open-questions]])

## 2026-11-29 — ingest — Loop-1 opening; Seth's house furnished and lit; normal maps
- **Base commit:** 40621f9
- **Raw sources:** raw/dialogue-pitches/Pitch-Veronica-Base-Dialogue.md, Pitch-Veronica-NoKiss-Dialogue.md, veronica-upset-dialogue.md (owner's rewrite); chat 2026-11-29 (opening: boxers, wardrobe, kiss, dialogue; furniture; normals; window sunlight)
- **Pages created:** none
- **Pages updated:** [[seth]] (opening, boxers walk, kiss), [[veronica]] (kiss, kiss flow), [[starting-town]] (house interior), [[art-style]] (normal maps in practice), [[dusk-lighting]] (indoor light), [[dialogue]] (back on the first line, bold choices)
- **Art (draft):** wardrobe, bed, rug, window, stove counter, kitchen table, plant; Seth boxers walk; Seth and Veronica kiss; normal maps for Seth, Veronica, props and the building kit
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 4 ([[seth]] 2, [[veronica]] 2)

## 2026-11-29 — ingest — Dialogue and the lost dog quest in the game; 150-step day
- **Base commit:** 7fa3146
- **Raw sources:** raw/dialogue-pitches/Pitch-Veronica-Base-Dialogue.md, raw/dialogue-pitches/Pitch-Veronica-NoKiss-Dialogue.md, raw/quest-pitches/qp-trina-dog.md; chat 2026-11-29 (steps up to 150)
- **Pages created:** [[dialogue]]
- **Pages updated:** [[time-loop]] (150 steps), [[lost-dog-quest]] (playable; placeholder lines), [[veronica]] (her two conversations), [[trina]] (placeholder conversation), index
- **Code:** dialogue export, DialogueDB/Rules/Box, quest list, PlaceMarker, followers across areas; tests/test_dialogue.gd, tests/capture_dialogue.gd
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 4 on [[dialogue]] (steps during talk, "?" on loop 1, nearby distance, followers in fights)

## 2026-11-29 — review — quest_giver field on characters
- **Base commit:** 4f765ba
- **Raw sources:** none (owner request in chat: mark which characters give quests, so the Dialogue Editor lists only them)
- **Pages created:** none
- **Pages updated:** [[trina]], [[veronica]] (quest_giver: true); [[seth]], [[skeleton]], [[trinas-dog]] (quest_giver: false)
- **Schema:** new required character field `quest_giver` (templates/character.md, tools/lint_wiki.py, example page)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-28 — ingest — Veronica's route; route turns
- **Base commit:** ea41b17
- **Raw sources:** raw/character-pitches/Pitch-Veronica.md (route summary)
- **Pages created:** none
- **Pages updated:** [[veronica]] (route_resource, schedule, route open questions)
- **Code:** Route Editor turns (a character can be set to face a direction at any route step; NPCs turn in game)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 2 on [[veronica]] (route wraps with a jump; which stops are which chores)

## 2026-11-28 — ingest — Melee combat
- **Base commit:** 2d6463f
- **Raw sources:** raw/gdd.md (Combat, Stats), raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md; chat 2026-11-28 (bump to attack; anyone can be attacked on purpose)
- **Pages created:** none
- **Pages updated:** [[combat]] (attacking decided; implementation; open questions), [[skeleton]] (draft numbers), [[seth]] (fists, draft stats), [[knowledge-progression]] (enemy stats and vision)
- **Code:** CombatStats, Combat rules, bump and Shift attacks, enemy vision cone and line of sight, chase / give up / return to route, killing and dying, HP across areas, the dead stay dead for the day, known stats, combat HUD and health bars, vision shown on later loops; tests/test_combat.gd, tests/capture_combat.gd
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 3 on [[combat]] (fixed damage, fists, friendly NPC reactions); placeholders marked

## 2026-11-28 — ingest — Stillbrook decisions
- **Base commit:** fb9e366
- **Raw sources:** chat 2026-11-28 (Seth's house placement confirmed; Trina's family lives in House 1; other houses empty until the core loop is done; north doors with dirt paths kept; places are representational for now)
- **Pages created:** none
- **Pages updated:** [[starting-town]], [[trina]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (3 answered on [[starting-town]])

## 2026-11-28 — ingest — Stillbrook town layout
- **Base commit:** 5b7325a
- **Raw sources:** chat 2026-11-28 (the owner's rough town sketch: town hall, general store, well, dock, Seth's house with kitchen, houses 1-3, river, roads)
- **Pages created:** none
- **Pages updated:** [[starting-town]] (draft layout, points of interest, the dock, the scene in Godot), [[veronica]], [[trina]], [[world-map-travel]], [[time-loop]] (Stillbrook replaces the sandbox)
- **Code:** tools/build_stillbrook.gd; scenes/areas/stillbrook.tscn (now the main scene, and Stillbrook's world map tile); placeholder routes for Veronica and Trina; GroundAutotiler.walkable_cells (docks, bridges); tests/capture_stillbrook.gd; test_area_travel starts in Stillbrook
- **Art:** dock (draft)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 4 (on [[starting-town]])

## 2026-11-28 — ingest — Cave exit plan
- **Base commit:** 0f8f37c
- **Raw sources:** chat 2026-11-28 (proper cave exits later; light from the entrance guides the player out, after normals and lighting)
- **Pages created:** none
- **Pages updated:** [[first-cave]] (planned exit; exit-prop question answered)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-28 — art — Trina smaller, Veronica slimmer, travel to the world map
- **Base commit:** 0c40dcc
- **Raw sources:** chat 2026-11-28 (Trina needs to be smaller; Veronica looks too wide; a way to get to the world map)
- **Pages created:** none
- **Pages updated:** [[trina]] (redrawn at 48px; height question answered), [[veronica]] (redrawn slimmer), [[world-map]] (playable draft layout), [[world-map-travel]] (implementation), [[first-cave]] (way out), [[turn-and-step-system]] (clock across areas), [[art-style]] (smaller characters), [[index]]
- **Code:** DayState (clock and arrival across scenes); TurnManager.travel, steps_per_action, wake_scene; AreaExit; WorldMap; GridPlayer.bumped and the interact key (E / Enter); tools/build_world_map.gd; scenes/areas/world_map.tscn (replaces world_map_sample.tscn); exits in the sandbox and the cave; the importer handles 48px characters; tests/test_area_travel.gd
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-28 — art — Cast sprites, cave, world map tiles
- **Base commit:** 35d5ef2
- **Raw sources:** chat 2026-11-28 (art for Veronica, Trina, the skeleton and the dog; cave art; Stillbrook, mountain, forest and cave world tiles; a cave with a few skeletons and the dog in the back)
- **Pages created:** none
- **Pages updated:** [[veronica]], [[trina]], [[trinas-dog]], [[skeleton]] (sprites, walks; skeleton visual_description written from the pitch), [[first-cave]] (draft layout, art), [[world-map]] (first tiles), [[art-style]] (cast lessons, cave and world tiles, NPC import), [[index]]
- **Code:** RouteNPC sprites and walk cycle; GridPlayer.move_rules; GroundAutotiler.blocked_terrains; solid props; tools/build_tilesets.gd (was build_town_tileset.gd), tools/build_first_cave.gd, tools/import_pixellab_character.py; scenes/areas/first_cave.tscn and world_map_sample.tscn
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 to [[open-questions]]; page-level: Trina's height, the skeleton's look, the cave exit

## 2026-11-27 — art — Stillbrook houses: shingle roof, walls wired into Godot
- **Base commit:** fef8273
- **Raw sources:** chat 2026-11-27 (starting art is good enough; shingle roofs; hide walls when inside; wire up the walls)
- **Pages created:** none
- **Pages updated:** [[starting-town]] (new building kit, shingle roof decided, ground/objects approved), [[art-style]] (building kit settings, BuildingBuilder)
- **Code:** BuildingBuilder (paint floors/doors -> walls, doors, roofs; roof fade and see-through front wall when inside; walls block movement), GridPlayer.is_move_blocked, building paint tile set, scenes/areas/building_test.tscn example
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (roof material resolved)

## 2026-11-27 — art — Stillbrook ground tiles, props and walls (draft)
- **Base commit:** f396ee7
- **Raw sources:** chat 2026-11-27 (mountain town next to a small flowing river; well, walls, grass, dirt, cobblestone, trees, stones, water)
- **Pages created:** none
- **Pages updated:** [[starting-town]] (art, river), [[art-style]] (32px ground tiles, dual-grid painting)
- **Code:** GroundAutotiler (dual grid), tools/build_town_tileset.gd (since renamed build_tilesets.gd), prop scenes, scenes/areas/tile_test.tscn example
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (roof material noted on [[starting-town]])

## 2026-11-27 — ingest — GDD answers on blocking, waiting, the catastrophe and seeing NPCs
- **Base commit:** 5a09656
- **Raw sources:** raw/gdd.md (Steps)
- **Pages created:** [[the-maw]]
- **Pages updated:** [[the-catastrophe]], [[time-loop]], [[turn-and-step-system]], [[knowledge-progression]], [[world-map]], [[index]], [[open-questions]]
- **Code:** blocked NPCs now continue their path from where they stopped (RouteNPC.delay); path preview follows the shifted path
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0; placeholder turn rules resolved; catastrophe-to-death formula still open

## 2026-11-27 — ingest — GDD action step costs
- **Base commit:** 483d785
- **Raw sources:** raw/gdd.md (Steps)
- **Pages created:** none
- **Pages updated:** [[turn-and-step-system]], [[inventory-and-equipment]], [[world-map-travel]], [[open-questions]]
- **Code:** sandbox gear prototype: equipping costs 1 step, unequipping is free; tests/test_turn_loop.gd covers it
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0; action costs and world-map tile cost answered

## 2026-11-27 — ingest — GDD steps rules; combat rolls decision
- **Base commit:** f184b4c
- **Raw sources:** raw/gdd.md (Steps); chat 2026-11-27 (dodge and crit)
- **Pages created:** none
- **Pages updated:** [[combat]], [[deterministic-world]], [[turn-and-step-system]], [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0; 1 resolved (dodge and crit are random per hit, no miss chance); placeholder turn rules narrowed

## 2026-11-27 — prototype — turn, step and loop core
- **Base commit:** 1680337
- **Raw sources:** raw/gdd.md (Steps, The Loop), via the previous ingest
- **Pages created:** none
- **Pages updated:** [[turn-and-step-system]], [[time-loop]], [[knowledge-progression]] (implementation notes), [[open-questions]]
- **Code:** TurnManager, LoopState, RouteNPC, PathPreview, LoopHud; GridPlayer gets wait and NPC blocking; placeholder routes for Veronica and Trina in data/routes/sandbox__*.tres; tests/test_turn_loop.gd
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 (placeholder rules in the turn core)

## 2026-11-27 — ingest — GDD stats, equipment, loop rules; dog, skeleton, lost dog quest pitch
- **Base commit:** 86d7b01
- **Raw sources:** raw/gdd.md (Stats, Equipment, Ranged and Magic, Enemy Vision, Steps, The Loop, first-playable scope), raw/notes/lost-dog.md, raw/notes/polish-pass.md, raw/quest-pitches/qp-trina-dog.md, raw/character-pitches/Enemies/Pitch-Basic-Skeleton.md
- **Pages created:** [[skeleton]], [[trinas-dog]]
- **Pages updated:** [[combat]], [[inventory-and-equipment]], [[time-loop]], [[knowledge-progression]], [[deterministic-world]], [[lost-dog-quest]], [[first-cave]], [[seth]], [[trina]], [[index]], [[open-questions]]
- **Not ingested:** raw/notes/godot-editor-tools.md (on hold at the repo owner's request)
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 (are dodge and crit rolls the same every loop?); 2 resolved (items reset; GDD scope now has two NPCs)

## 2026-11-27 — fix — gloves dropping off in Seth's up-facing walk
- **Base commit:** 870e78c
- **Raw sources:** none (reported in chat)
- **Pages created:** none
- **Pages updated:** [[modular-characters]] (hand-finding finding)
- **Assets changed:** Seth hand masks and sprites.json rebuilt; tools/build_sprite_data.py joins split hand pieces and accepts smaller hands
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-27 — art — Seth walk re-rolled in skeleton-v3 mode
- **Base commit:** 3afc449
- **Raw sources:** none (requested in chat)
- **Pages created:** none
- **Pages updated:** [[seth]], [[modular-characters]], [[art-style]] (use skeleton-v3 for animations)
- **Assets changed:** Seth walk frames replaced (keeps the satchel); hand data rebuilt
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-27 — prototype — Seth walk cycle with gear following each frame
- **Base commit:** 7ef9adf
- **Raw sources:** none (requested in chat)
- **Pages created:** none
- **Pages updated:** [[modular-characters]] (walk test results), [[seth]] (walk animation)
- **Assets added:** Seth walk frames (4 × 4, draft); per-frame hand masks and sprites.json; tools/build_sprite_data.py
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-27 — prototype — gear without per-part animation
- **Base commit:** 1f34054
- **Raw sources:** none (requested in chat)
- **Pages created:** none
- **Pages updated:** [[modular-characters]] (proposed approach and Godot prototype)
- **Assets added:** Seth hand masks; placeholder torch; gear_recolor shader; CharacterGear script; sandbox HUD
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0 (the layered-animation question now points at the prototype)

## 2026-11-27 — art — Seth's boxers look; Seth playable in Godot
- **Base commit:** 7388e43
- **Raw sources:** none (requested in chat)
- **Pages created:** none
- **Pages updated:** [[seth]] (satchel and boots added to visual_description; boxers state; Godot scene)
- **Assets added:** Game/anti-roguelike/art/characters/seth/boxers_{south,east,north,west}.png (draft); Godot player scene, sandbox scene and movement test
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-27 — art — Seth sprite approved as style reference
- **Base commit:** f8d35e9
- **Raw sources:** none (approval given in chat)
- **Pages created:** none
- **Pages updated:** [[seth]] (pixellab_character_id, asset_paths), [[art-style]] (approved style reference and generation settings)
- **Assets added:** Game/anti-roguelike/art/characters/seth/idle_{south,east,north,west}.png
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 1 on [[seth]] (add satchel and boots to the description?)

## 2026-11-27 — ingest — Trina pitch; page renames; answers on steps and Veronica
- **Base commit:** c0999be
- **Raw sources:** raw/character-pitches/Pitch-Trina.md (Pitch-Seth.md and Pitch-Veronica.md renamed only); answers given in chat
- **Pages created:** none (lost-dog-owner renamed to [[trina]] and filled in)
- **Pages updated:** renamed town-protagonist → [[seth]], seths-wife → [[veronica]], lost-dog-owner → [[trina]] (links updated everywhere, including older log entries); [[time-loop]], [[knowledge-progression]], [[starting-town]], [[lost-dog-quest]], [[index]], [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions:** 2 resolved (Veronica in first playable, scripted opening steps), 1 added (GDD scope says one NPC), names mostly answered (see [[open-questions]])

## 2026-11-27 — ingest — Seth and Veronica pitches; style test A chosen; location pitch template
- **Base commit:** 9eef3a8
- **Raw sources:** raw/character-pitches/Pitch-Seth.md, raw/character-pitches/Pitch-Veronica.md
- **Pages created:** [[veronica]]
- **Pages updated:** [[seth]] (now Seth), [[starting-town]] (now Stillbrook), [[art-style]] (test A chosen in chat), [[index]], [[open-questions]]
- **Schema:** added templates/pitches/location-pitch.md; pitch templates now suggest `<name>-pitch.md` file names.
- **Lint:** 0 errors, 0 warnings
- **Open questions:** 2 partly answered (names, non-hostile NPCs), 1 added (Veronica in the first playable) (see [[open-questions]])

## 2026-11-27 — ingest — art direction
- **Base commit:** eac9ed3
- **Raw sources:** raw/notes/art-direction.md (plus its 4 reference images)
- **Pages created:** [[art-style]], [[dusk-lighting]], [[modular-characters]]
- **Pages updated:** [[index]], [[open-questions]]
- **Lint:** 0 errors, 0 warnings
- **Open questions:** 1 partly answered (art specifics), 3 added (camera angle, proportions, layered animation); camera angle then resolved in chat: straight 3/4 top-down (see [[open-questions]])

## 2026-11-26 — schema — movement routes move to Godot (Route Editor)
- **Base commit:** 37d37d1
- **Raw sources:** none (requested in chat: routes are easier to design in Godot than in Markdown)
- **Pages created:** none
- **Pages updated:** [[deterministic-world]], [[seth]], [[trina]]
- **Schema:** character pages gain `route_resource` (link to a Godot route file). Route files in `Game/anti-roguelike/data/routes/` are the source of truth for movement; `schedule` is a readable summary.
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0

## 2026-11-26 — ingest — GDD answers; quest type; character loop fields
- **Base commit:** 52b2e94
- **Raw sources:** raw/gdd.md (step budget, loop carry-over, enemy vision, wording fixes)
- **Pages created:** none
- **Pages updated:** [[time-loop]], [[knowledge-progression]], [[combat]], [[deterministic-world]], [[seth]], [[trina]], [[lost-dog-quest]] (moved lore/ → quests/), [[index]], [[open-questions]]
- **Schema:** new `quest` type (templates/quest.md, wiki/quests/). Character template gained `schedule`, `vision`, `weaknesses`, `loot`, `loop_knowledge`. Added human pitch templates in templates/pitches/.
- **Lint:** 0 errors, 0 warnings
- **Open questions:** 2 resolved, 3 partly answered, 0 added (see [[open-questions]])

## 2026-11-26 — ingest — initial GDD concepts
- **Base commit:** 1f87b04
- **Raw sources:** raw/gdd.md
- **Pages created:** [[time-loop]], [[turn-and-step-system]], [[knowledge-progression]], [[deterministic-world]], [[combat]], [[inventory-and-equipment]], [[world-map-travel]], [[seth]], [[trina]], [[world-map]], [[starting-town]], [[first-cave]], [[broken-time]], [[the-catastrophe]], [[lost-dog-quest]]
- **Pages updated:** [[index]]
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 8 (see [[open-questions]])

## 2026-11-26 — setup — repository scaffolded
- **Base commit:** (initial commit)
- **Raw sources:** none yet
- **Pages created:** none (wiki is empty; examples live in `templates/examples/`)
- **Pages updated:** none
- **Lint:** 0 errors, 0 warnings
- **Open questions added:** 0
