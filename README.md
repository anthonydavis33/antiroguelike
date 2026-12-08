# AntiRoguelike (working title)

A collaborative RPG built in **Godot 4.7** with pixel art from **Pixellab**, and a design wiki that Claude maintains.

## Layout

| Path | What it is |
|---|---|
| `Wiki/AntiRoguelike/` | Obsidian vault holding all design Markdown. Open this folder in Obsidian. |
| `Wiki/AntiRoguelike/raw/` | **Human-written** design notes: the GDD, free-form notes, character pitches. Claude only reads these. |
| `Wiki/AntiRoguelike/wiki/` | Compiled wiki Claude maintains: one page per character, faction, system, location, quest, lore topic. Start at `index.md`. You can edit it too, and your edits win. |
| `Wiki/AntiRoguelike/templates/` | Page templates (works with Obsidian's Templates plugin) and example pages. |
| `Game/anti-roguelike/` | Godot 4.7 project. Open `Game/anti-roguelike/project.godot`. |
| `tools/` | Scripts, such as the wiki linter. |
| `CLAUDE.md` | Rules and workflows for Claude. |

## How we work

1. Write ideas in `raw/`: `gdd.md`, `notes/`, or `character-pitches/`. Any format is fine. For a new character, quest or location, start from `templates/pitches/character-pitch.md`, `quest-pitch.md` or `location-pitch.md` (in Obsidian: *Insert template*). For a conversation, copy `templates/pitches/dialogue-pitch.md` into `raw/dialogue/` (one file per conversation, named `<npc>-<subject>-dialogue.md`); it explains how to write choices, what each one requires (including lines heard from other NPCs, in this loop or any earlier one) and what it unlocks. **Easiest: use the Dialogue Editor** (double-click `tools/dialogue_editor/Dialogue Editor.bat`, see its README), which fills in the format for you. Every tag you can use in a conversation (requirements like `stat strength >= 10`, effects, line options) is listed in `templates/pitches/dialogue-tags.md`. Name pitch files `<name>-pitch.md` (e.g. `seth-pitch.md`): page names must be unique across the vault, so a pitch called `Seth.md` would block a wiki page called `seth`. For the art style, fill in `templates/pitches/art-direction.md` into `raw/notes/` and put reference images in `raw/art-references/`.
2. Ask Claude to ingest them (or wait for the scheduled review, once it's set up). Claude updates the wiki, logs what changed in `wiki/log.md`, and adds anything it needs decided to `wiki/open-questions.md`.
3. Claude works on a branch and opens a PR, then merges it into `main` once the tests pass. The repo owner can review any PR. Nobody force-pushes `main`.

## Playing the game (Godot)

Press **F5** in the Godot editor (or the play button) to run Stillbrook (`scenes/areas/stillbrook.tscn`, drafted from the owner's sketch by `tools/build_stillbrook.gd`; edit the scene from now on, since running the tool again overwrites it). Seth wakes in his bed. On the first loop an opening plays: he gets up in his boxers, dresses at the wardrobe, kisses Veronica and her morning chat opens; then he's yours (hold **Esc** to speed it up). Walk with **WASD** or the **arrow keys**. Each key press walks one cell (hold to keep walking); **Space** waits one step. Every move or wait costs a step, then Veronica and Trina take their route step. The day has 150 steps; when they run out the catastrophe hits and demons come from the Maw, hunting Seth and everyone near him (one demon each, enemies included). They come from the Maw's side and arrive sooner the nearer the area is to it (Stillbrook: they reach him after about 30 steps and overrun him at 40; timing in `data/world/maw_front.tres`, placeholders; on the world map the land they cover turns red); then the day restarts (test: `... -s res://tests/test_demons.gd`). The step meter appears from loop 2, along with the paths of NPCs you saw in earlier loops. **E** talks to whoever Seth faces. **K** skips 10 steps (debug). **Items (draft):** **I** or **Tab** opens the inventory: **E** equips, takes off or drinks the selected item (equipping and drinking cost a step). Seth starts each day with a torch; enemies drop fixed loot that you pick up by walking onto it, and from the next loop their loot shows over their heads. Items live in `data/items/*.tres` (`ItemData`); test: `... -s res://tests/test_items.gd`. **Bows and spells (draft):** equip a bow and press **F** to aim; read a spellbook to learn a spell for the day and press **C** to aim it (it costs mana); scrolls cast once from the inventory. While aiming, the path shows green up to what you'll hit and red where it's blocked or out of range; **F / E** shoots, **Esc** cancels. There's a shortbow in Seth's house and a spellbook and scrolls in the cave. Test: `... -s res://tests/test_ranged.gd`. **Looking (draft):** **L** or a right click looks at things, for free: arrows, the mouse or **Tab** move the cursor, and a panel describes the creature, item, prop or way out under it. A monster's HP, defence, attack, weaknesses and immunities show as "?" until you learn them by fighting. Descriptions live in `CombatStats.description` and `ItemData.description`; props carry `metadata/inspect_name` and `inspect_text`. Test: `... -s res://tests/test_inspect.gd`. **Codex (draft):** **J** opens the codex, for free: creatures, places, items and notes Seth has found, with "???" for the rest. Fighting an enemy fills in its page, and beating one shows everything but its weaknesses and immunities, which only trying a damage type reveals. New knowledge is told in the log, and "Codex: something new (J)" shows until it's read. Places and notes live in `data/codex/codex.json`. Test: `... -s res://tests/test_codex.gd` (also covers the lost dog failing when the dog dies, and Trina's lucky charm). Conversations and books can teach codex knowledge too: in the Dialogue Editor, the Knowledge effects ("Seth learns a weakness", "... about a place", "Write a note in the codex"...); for books, `ItemData.teaches`. There's a torn journal by the bones in the cave. Test: `... -s res://tests/test_teaching.gd`. **Combat (melee, draft):** walk into an enemy to attack it; **Shift + a direction** attacks whoever is there, friends included. Attacks cost a step and play an attack animation where the character has one (Seth and skeletons so far). Skeletons in the cave see in a cone in front of them, chase you when they spot you and give up after a few steps out of sight. Placeholder stats live in `data/combat/*.tres` (`CombatStats`). Test: `... -s res://tests/test_combat.gd`. The old test scene `scenes/sandbox.tscn` (placeholder grid) is still there; run it with F6. In it, **G** cycles gloves and **H** toggles a torch (gear prototype). After adding or changing a character's frames, rebuild its hand data with `python tools/build_sprite_data.py Game/anti-roguelike/art/characters/<name>` (needs Pillow). Headless tests: `Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tests/test_grid_player.gd` (movement and gear) and `... -s res://tests/test_turn_loop.gd` (turns, steps and the loop).

**Painting a map (Stillbrook art, draft).** Open `scenes/areas/tile_test.tscn` as an example, or build your own scene:
1. Add a `TileMapLayer` named `TerrainPaint`. Give it the tile set `art/tilesets/stillbrook/stillbrook_terrain_paint.tres`.
2. Add a second `TileMapLayer` named `Ground` above it in the tree, with the script `scripts/world/ground_autotiler.gd` and the tile set `art/tilesets/stillbrook/stillbrook_ground.tres`. Set its `paint_layer` to `TerrainPaint`.
3. Paint on `TerrainPaint` with the four plain squares: green = grass, brown = dirt, grey = cobblestone, blue = water. `Ground` draws the real tiles with matching edges as you paint. Hide `TerrainPaint` to see the result; it hides itself in game.
4. Water joins only grass, so leave grass between water and dirt or stone.
5. Drag props from `scenes/props/` (well, trees, boulders, pebbles) into a `Node2D` with Y Sort enabled. Each prop's origin is at its base.

**Buildings.** Open `scenes/areas/building_test.tscn` as an example.
1. Add a `TileMapLayer` named `BuildingPaint` with the tile set `art/tilesets/stillbrook/stillbrook_building_paint.tres`. Its squares are 64px, one per movement cell.
2. Add a `Node2D` named `Buildings` with the script `scripts/world/building_builder.gd`, below `Ground` and above your Y-sorted world node in the tree. Set `paint_layer` to `BuildingPaint`, `wall_parent` to the Y-sorted node, and `watch` to the player.
3. Paint the inside of each house with the tan square (floor). Paint a red square (door) on a floor cell at the edge to put a doorway in its outside wall; put doors on straight walls, not corners. Every connected patch becomes one house, with stone walls around it and a shingle roof on top.
4. In game, walls block movement except through doors. When the player walks in, the roof fades out and the front wall turns see-through. Untick `show_roofs_in_editor` to see the rooms while you paint.

**The cave.** `scenes/areas/first_cave.tscn` is the first cave (draft): paint 0 = floor, 1 = rock on `TerrainPaint`; rock blocks movement (`Ground` > `blocked_terrains`). Props in the `solid` group (well, trees, boulders, stalagmites, torches) block their cell. Three skeletons walk placeholder routes and Trina's dog waits in the back room; redraw their routes with the Route Editor. Run the scene with F6 to walk around it.

**The world map.** Walk onto the yellow arrows where Stillbrook's road leaves the bottom of the town (or at the bottom of the sandbox, or of the cave's entrance tunnel) and keep walking off the map to reach `scenes/areas/world_map.tscn`. There each move is one tile and costs 10 steps; press **E** or **Enter** on a tile to go in (Stillbrook and the cave tile). The day's clock carries across areas (`DayState`), and dying always wakes Seth back in the main scene (Stillbrook). To add an exit to another area, add a `Node2D` with `scripts/world/area_exit.gd`: set its `player`, `turn_manager`, the `cells` it can be taken from, the `direction` to walk, and `target_arrival` (the place id on the world map). Add new enterable tiles to the `places` of the world map's `WorldMapRules` node. `tools/build_world_map.gd` laid out the draft map; edit the scene from now on (running the tool again overwrites it). Test: `... -s res://tests/test_area_travel.gd`.

**New characters.** Download a Pixellab character (`/mcp/characters/<id>/download`), unzip it, then run `python tools/import_pixellab_character.py <unzipped folder> Game/anti-roguelike/art/characters/<id>` (add `--canvas 96` for wide animals). Characters made on a smaller Pixellab canvas (Trina is 48px, so she stands shorter) are placed at the bottom of the 64px frame automatically. Point a `RouteNPC`'s `sprite_data_path` at the `sprites.json` it writes.

Ground tiles are 32px, so one 64px movement cell is 2x2 tiles. After re-generating a sheet in `art/tilesets/stillbrook/ground/`, rebuild the tile sets with `Godot_v4.7.2-stable_win64_console.exe --headless --path Game/anti-roguelike -s res://tools/build_tilesets.gd`.

## Route Editor (Godot)

Movement routes are drawn in the Godot editor, not written in Markdown. Select a character with a `RouteFollower` child, turn on **Draw** in the Route Editor dock, and click cells. Routes are saved to `Game/anti-roguelike/data/routes/`. Full instructions are in [the plugin README](Game/anti-roguelike/addons/route_editor/README.md).

## Wiki linter

Requires Python 3.9+ and no packages (it uses PyYAML if installed, otherwise a built-in parser).

```
python tools/lint_wiki.py              # check the real wiki
python tools/lint_wiki.py --examples   # check the example pages in templates/examples/
```

It checks frontmatter and required fields, broken `[[links]]`, pages missing from `index.md`, dead index entries, duplicate names and ids, and orphan pages (warnings only). It exits with code 1 if it finds errors.

## Secrets

The Pixellab API token goes in an environment variable (`PIXELLAB_API_TOKEN`), a local `.env` file (gitignored), or a GitHub Actions secret. Never commit it.

### Connecting Pixellab to Claude (each person does this once)

`.mcp.json` in the repo root tells Claude Code about Pixellab's MCP server. It contains no key: it reads `${PIXELLAB_API_TOKEN}` from your own machine, so each person uses their own Pixellab account.

1. Copy your API token from your Pixellab account.
2. In PowerShell, run (paste your token between the quotes):
   ```powershell
   [Environment]::SetEnvironmentVariable("PIXELLAB_API_TOKEN", "paste-token-here", "User")
   ```
3. Fully quit and reopen the Claude app (environment variables are only read at startup).
4. Open a session in this repo. When Claude Code asks whether to use the `pixellab` server from `.mcp.json`, approve it.
5. Ask Claude "are the Pixellab tools available?" to check.
