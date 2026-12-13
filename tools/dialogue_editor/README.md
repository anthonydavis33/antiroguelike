# Design Editor (dialogue, characters, items, locations, events, timeline)

A small app for game design without typing markdown or Godot files by hand. It opens in your web browser but runs only on your own computer. Six tabs:

- **💬 Dialogue:** conversations, written to your dialogue folder (by default `Wiki/AntiRoguelike/raw/dialogue-pitches/`).
- **🧍 Characters:** character pitches, written to `Wiki/AntiRoguelike/raw/character-pitches/` (see [Characters](#characters)).
- **🗡️ Items:** the game's items, written straight to `Game/anti-roguelike/data/items/` (see [Items](#items)).
- **📍 Locations:** who is in each place (and when), and a click from a person to their conversations (see [Locations](#locations)).
- **⚡ Events:** world events, things that happen at a set step every loop, written to `Wiki/AntiRoguelike/raw/event-pitches/` (see [Events](#events)).
- **🕒 Timeline:** every route, conversation and quest on the steps of the day; drag them to change when things happen (see [Timeline](#timeline)).

Files made in the editor and files written by hand (or in Obsidian) are interchangeable.

## Start it

- **Windows:** double-click `Design Editor.bat` in this folder (`Dialogue Editor.bat` still works too).
- **Anywhere:** from the repo root, run `python tools/dialogue_editor/dialogue_editor.py`.

Your browser opens at `http://127.0.0.1:8765`. Keep the black window open while you work; close it to stop the editor. Needs Python 3.9 or newer, nothing else. Each tab has its own **Save** (or Ctrl+S on the tab you're looking at), and warns you before throwing away unsaved changes.

**Which dialogue folder:** on the Dialogue tab, the 📁 button at the top left shows the folder it's using and how many conversations are in it. Click it to pick another: paste a path, use **Browse…** (a folder picker opens, sometimes behind the browser), or pick one of the project's folders it lists. The editor remembers your choice on your computer only (`settings.local.json`, not committed), so you and your partner can each use your own. Without a choice it uses `raw/dialogue-pitches/` or `raw/dialogue/`, whichever exists. Any `.md` file name works; new files are named `<npc>-<subject>-dialogue.md` unless you change the name.

**Into the game:** every save also updates the game's copy of all conversations (`Game/anti-roguelike/data/dialogue/dialogue.json`); the status bar says "Sent N conversations to the game". After editing a dialogue file by hand (in Obsidian), run `python tools/dialogue_editor/export_dialogue.py` instead. In the game, press **E** next to someone to talk. The first speaker of a conversation's first line is the character who has it.

## Dialogue

| To | Do |
|---|---|
| Open a conversation | Pick it from the list at the top. |
| Start a new one | **New**, then who speaks and what it's about. The file name is made for you. |
| Add a line | **+ line** at the bottom, or pick **+ new line…** in a choice's arrow menu. |
| Add a choice | **+ choice** under a line. Pick **Seth says** (words in quotes), **Seth does** (an action, e.g. *Kiss her.*) or **Other** (written exactly as typed). The arrow menu says where it leads. |
| Add a requirement | **+ requirement**, then **pick a condition…**. Boxes appear for whatever it needs (a stat and a number, a character, a quest...). **+ another condition** joins more with *and* / *or*; tick **not** to turn one around. |
| Add an effect | **+ effect**, then pick one. |
| Link another conversation | Requirements like *Heard a line* or *Picked a choice*: pick the conversation, then the line (it shows who says what). For *Picked a choice*, the choices of that line are listed. |
| Anything else | **+ option ▾**: mood, once, shown when locked, locked text, stat check, steps, versions by loop or time of day, barks, notes... Hover over anything for what it means. |
| Rename a line | Type over its id. Choices that lead to it are updated. |
| Save | **Save** or Ctrl+S. |

The right side shows the markdown that will be saved, and a list of problems: choices that lead to a missing line, lines nothing leads to, links to missing conversations, and boxes left empty.

**Guards against mistakes**
- **Characters, quests and places are picked from the wiki**, never typed, so a link always points at a real page. Character menus list only **quest givers**: characters whose wiki page has `quest_giver: true` (now Trina and Veronica). **show every character…** at the bottom of a menu lists everyone, and "Someone is dead" / "Has seen" always list everyone, since enemies count there. To add someone to the menus, set `quest_giver: true` on their wiki page (or ask Claude). A link that isn't in the wiki (from a hand-written file) shows in red and in the problem list. A new character, quest or place needs its wiki page first: ask Claude to compile its pitch.
- **Speakers** are picked from the quest givers, Seth and people already used; **+ someone else…** adds a minor speaker (e.g. *Old man*) on purpose.
- **Item, fact and flag names** are tidied to lowercase-with-dashes when you leave the box, and the box suggests names already used, so `Trina's Dog` and `trinas-dog` can't become two different things.
- **Places** are picked from the game: spots named by PlaceMarker nodes in the Godot scenes (e.g. *outside Seth's house*), and, for "Speaker is at a place", notes on NPC routes. A new spot is added in Godot (a PlaceMarker node with a name and its cells), or ask Claude.
- **Numbers** only accept whole numbers. **Moods** come from a list; **+ new mood…** adds one on purpose.
- Lines, stats, comparisons, quest states and line links are all dropdowns.

**Tips**
- Text boxes suggest what's been used before (facts, flags, items, places, moods, characters), so names stay the same everywhere.
- If your partner (or git) changed a file after you opened it, Save warns you instead of overwriting their work.
- Anything the editor doesn't recognise in a hand-written file is kept as written and shown as a note or as "Write it myself…".

## Characters

A form for the character pitch template (`templates/pitches/character-pitch.md`): one box per section, with the template's hint above it.

| To | Do |
|---|---|
| Open a pitch | Pick it from the list (grouped by folder, e.g. *Enemies*). |
| Start a new one | **New**, then the name and folder. The file is named `Pitch-<Name>.md`. |
| Describe the look | **Base** is what every one of them has (the art prompt). **Never** is what would make it a different kind. |
| Add parts that vary | **+ part**, name the slot (Legs, Head, Bone colour...), then fill in the options. The first option is the **default**; ★ makes another one the default. Each option has a **note** for things like "drops, +1 armour". |
| Say who they are and where | **Role** (the usual ones, or ＋ Other), **Home** and **Faction** are dropdowns of what exists. |
| Plan their day | Under *Their day*: **+ where they are next**, then a step, a place from the list and what they do. Becomes the wiki schedule (the real route is still drawn in Godot). |
| Relationships | **+ someone**: pick them, then how they feel about each other. |
| Give rough numbers | The **Numbers** box under Combat: HP, attack, damage, defence, dodge, what it sees, weak to, immune to, drops. Leave blank what you don't know. |

Saving writes plain markdown (the right side shows it), e.g. `**Base:** ...`, `- Legs: bare bones | ragged pants (drops, +0 armour)` and `- HP: 10`. Text the editor doesn't recognise stays in the section's text box, so nothing in a hand-written pitch is lost. Sections a file doesn't have show faded ("not in the file yet") and are only added if you write in them.

A pitch isn't in the game by itself: ask Claude to ingest it, and it becomes a wiki page (and, for enemies, combat numbers, parts and art).

## Items

Edits the game's own item files (`Game/anti-roguelike/data/items/<id>.tres`), so a saved item is in the game the next time it runs. The list on the left shows each item's icon and slot; the right side shows the item as the inventory would (its one-line summary and description) and any problems.

| To | Do |
|---|---|
| Change an item | Click it on the left, edit, **Save**. |
| Make a new one | **New item** and a name; the id (file name) is made from it. **Copy as new** starts from the open item. The id can't be changed later, since loot, item spots and dialogue (`gives dented-helmet`) point to it. |
| Pick its picture | **Icon** lists the pictures in `art/items/`. With none, the game draws a coloured square with the item's first letter. |
| Make it teach something | Under **Use**, **+ something it teaches**: a creature's weakness or numbers, someone's path, a place, or a note. Kept forever in the codex. |

The form is built from the item script itself (`scripts/items/item_data.gd`): each field there is a box here, with its comment as help and its group as a section. A section opens when it fits the slot (Weapon for main hand, Use for things you don't wear) or already has something in it. Saving keeps everything else in the file as it was. New pictures need Godot to import them once (open the project in the editor).

## World

Paints the world map and saves it straight into Godot's `scenes/areas/world_map.tscn` (only its tiles and its `places`; nothing else in the scene changes). Reopen the scene in Godot after saving.

- **Paint:** pick a tile in the palette (🎲 picks a random look of that terrain each tile, so forests don't repeat) and click or drag. Paint in the empty ring round the edge to make the map bigger. **Erase** removes tiles. Ctrl+Z undoes; Ctrl+S saves.
- **📍 Places:** click a tile to give it its own area (a town, a dungeon, a special glade); other tiles go into their terrain's shared area. Pick its area scene and the doorway Seth arrives through, or **New area for it…** to make `scenes/areas/<id>.tscn` from a base area (forest, mountains…), which you then dress in Godot. A place linked to a wiki location also moves that location's tile in `data/world/maw_front.tres`, so the demons reach it at the right time.
- A location pitch that names a **World-map tile** shows as a dashed 📝 tile: click it in Places and **Make it** turns it into a place.
- The Maw is shown in red. `tests/test_world_map.gd` checks a saved map in Godot (every place on a tile, its area loads, its doorway exists).

## Areas

Inside one area (a town, the cave, a forest tile): paint it, dress it, set its doorways. Open it from the list, or **🌲 Open its area** on a place in the World tab. Saving writes the area's `.tscn` (only what you changed); reopen it in Godot after.

- **🖌 Terrain:** paint grass, dirt, cobblestone, water (the cave: floor, rock). The edges are drawn as in the game: Godot rebuilds them from the paint whenever the area loads. A 1-cell brush lines up with the grid you walk on. **Ground in this area** sets which terrains you can't walk on or see past (water blocks in Stillbrook but not in the forest, unless you tick it).
- **🏠 Houses** (areas with a building layer, like Stillbrook): paint a house's floor, one cell per square, and a **floor with a door**. Each patch is one house; Godot builds its stone walls, the door in the outside wall (south first) and its roof.
- **🌲 Props:** pick a tree, rock, well or piece of furniture (everything in `scenes/props/`) and click or drag to place it. **👆 Select** to drag props around (Delete removes); **⌫ Erase props** to clear them.
- **🚪 Doorway:** drag over the cells Seth leaves by, then set where it goes (the world map, or a doorway in another area), which way he walks to leave, and where he stands when he arrives.
- People, Seth and Interactables are shown so you can build around them, not moved: people walk their routes (Route Editor; when they're here in the Locations tab).
- An area **made from a base** (like the sword glade from the forest) shows the base's props and doorways lighter: change those in the base. What you add is its own, and painting its ground changes it only there.
- Not yet: adding a building layer to an area that has none, or interior walls. `tests/test_area_scenes.gd` checks every area in Godot after edits.

## Locations

For finding people, and getting to their conversations fast. Nothing to fill in: it's read from the route files, the wiki and the dialogue.

- **Left:** every place (wiki location pages and Godot areas) with how many people are there.
- **Middle:** the people in the place, with their picture, role and what they're doing. **Step** (the slider or box) shows who is there at that step, and what they're doing then; people who are there at other times are greyed out. **Whole day** shows everyone. World events in the place (⚡) and when the demons arrive are at the top.
- **Click a person:** the right side lists where they are, and all their conversations with when they can happen. **Click a conversation** to open it in the Dialogue tab. **Open their character pitch** goes to the Characters tab.
- **Can't remember where a line is?** Type in the search box: it finds people by name, and by the titles of their conversations, in every place.
- **New location** (or **📝 Write a pitch for it** on a place) opens a location pitch as a form, saved to `raw/Locations/`: name, kind, region, world-map tile, then the template's sections with **🎨 Look and feel** first (it becomes the tileset prompt). The place shows in the list straight away (📝 until Claude ingests it into a wiki page). People fill in later, from their routes and conversations.
- **When someone is here:** under a person, each route has **Steps from–to** and **Only if** (a dialogue requirement, e.g. `flag bandits-gone`). Someone who moves from town to town has a route file in each with the steps they're there; outside them the game hides them. Saving re-exports for the game.

Where someone is comes from, strongest first: their **route file** (in that area for its steps, and only if its requirement holds), their wiki page's **`schedule`** (`- step: 40` / `location: "[[the-cave]]"` entries: here from step 40 to the next entry, which is how someone travels from town to town), or only their **`home_location`** ("lives here, no route yet").

## Picking instead of typing

Wherever a form wants a person, place, faction, quest, event, item, role or map tile, it's a dropdown of what the project already has (`picklists.py`): wiki pages, plus pitches not ingested yet (📝, under the id their wiki page will get). **＋ Something new…** makes a link to something that doesn't exist yet, and the warnings say so until it does.

The warnings on the right also catch links that point nowhere, including `[[Pitch-Trina]]` (a pitch's file name) instead of `[[trina]]` (its wiki id). **🔧 Fix pitch links** rewrites those for you.

Fields are saved as plain lines an ingest copies straight into the wiki page: `**Role:**`, `**Home:** [[place]]`, `**Faction:**`, `- Step 0: [[place]] — what they do`, `- [[someone]]: how` in character pitches; `**Giver:**`, `**Type:**`, `**Places:**`, `**People:**`, `**Needs:**`, `**Reward items:**`, `**Steps to finish:**` in quest pitches.

## Quests

Quest pitches in `raw/quest-pitches/`, as a form: **Giver**, **Type** (main, side, tutorial), **Places** and **People** (add several), **Needs** (quests done first), **Reward items** (from the game's items) and **Steps to finish**, each in its section above that section's text. **New** names the file after the quest.

## Events

World events are things that happen at a set step every loop, whatever the player does (bandits take the town at step 3000). Each is a pitch in `raw/event-pitches/`; Claude turns it into a wiki page under `wiki/events/`.

- **New**, a name, then the **Step**, **Where** (a place in the wiki, or one only pitched so far) and the sections (what happens, what changes afterwards, what the player loses, whether it can be stopped, how the player finds out). **Save** (Ctrl+S).
- **Conversations tied to it** lists every conversation that says `before event [[this]]` or `after event [[this]]`; click one to open it.
- Changing the step here also changes its wiki page's `step:`, so the timeline and the game agree. It's on the timeline straight away.

## Timeline

One picture of the whole day, so you can see who is where and what can happen at each step. Nothing new to fill in: it's read from the files that already exist.

- **Across:** the steps of the day, up to the catastrophe (red line) and on to when the demons reach each area and overrun it (shaded red).
- **Down:** grouped by area. Each person has their **route** (from the Route Editor's files in `Game/anti-roguelike/data/routes/`: blue blocks are where they wait, dotted lines where they walk, ⚑ the notes on the route) and their **conversations** (green bars over their step window; a dashed bar spanning the day can happen any time). Thin purple strips under a bar are lines with their own step window.
- **⚡ World events** at the top: things that happen at a fixed step every loop, whatever the player does (bandits take the town at step 3000). Each is a gold line down the whole chart. They come from `wiki/events/` pages and from pitches in `raw/event-pitches/` (copy `templates/pitches/event-pitch.md`; it shows here as soon as its **Step:** line has a number, even before Claude makes its wiki page).
- **Quests** at the bottom: each beat (▶ starts, ◆ stage, … needs, ■ ends) sits on the conversation that makes it happen, so you can see if the order works. ⚠ marks a beat that ends before the one above it can start.
- **Point at any step:** the side panel says where everyone is at that step, which conversations can happen, and where the demons are.

| To | Do |
|---|---|
| Move when a conversation can happen | Drag its bar. Drag an end to make the window longer or shorter. |
| Give an any-time conversation a time | Drag an end of its dashed bar. |
| Type exact steps, or make it any time again | Click the bar; use the boxes and **Set** or **Any time** on the right. |
| Make someone wait longer or shorter | Drag the right edge of a blue wait block. The rest of their route moves along with it. |
| Move a note on a route | Drag the ⚑. |
| Move a world event | Drag its ◆, or click it and type the step. Its wiki page (`step:`) and its pitch (`**Step:**`) both change. |
| Make a conversation exist only before (or after) an event | In the Dialogue tab, add the requirement **Before a world event** (`before event [[bandit-raid]]`) or **After a world event**. On the timeline its bar ends (or starts) at the event, in gold, and follows the event when you drag it. The game gets it as a step window, re-exported each time. |
| Undo | **↶ Undo** or Ctrl+Z (the last 50 changes made on this tab while the editor is open). |
| Zoom | **+** / **−**, **Whole day**, or Ctrl+scroll. |
| See your partner's or Godot's changes | **⟳ Reload**. If a file changed since the timeline loaded, a drag is refused and the timeline reloads, so nothing is overwritten. |

What a drag writes: a `step from–to` requirement in the pitch's "Requirements to start it" (or on the line), as a small change that leaves the rest of the file as it was; the game's dialogue is re-exported straight away. On a route, cells are added or removed at that wait (and later notes and turns shift with them). Placeholder conversations (written by Claude, in `Game/anti-roguelike/data/dialogue/placeholders/`) can be moved too, but are better replaced by real pitches.

Not shown yet: Seth himself (he goes wherever the player goes), and how long it takes to walk between areas.

## For Claude and anyone changing the tags

- `tags.py` is the list of tags, options and their help text. It mirrors `Wiki/AntiRoguelike/templates/pitches/dialogue-tags.md`: when a tag is added there, add it here too.
- `dialogue_format.py` reads and writes dialogue files, `pitch_format.py` character pitches, `item_format.py` item `.tres` files; `timeline.py` gathers the timeline and makes its edits; `dialogue_editor.py` is the local server; `event_format.py` event pitches; `static/` is the page (`app.js` dialogue, `characters.js`, `items.js`, `locations.js`, `events.js`, `timeline.js`, `tabs.js`).
- Tests: `python tools/dialogue_editor/test_dialogue_format.py`, `python tools/dialogue_editor/test_design_formats.py` (also checks that every real item and pitch comes back unchanged when saved untouched) and `python tools/dialogue_editor/test_timeline.py` (the timeline's reading and edits, including a round trip on every real pitch and route).
- Options: `--dialogue PATH` edits another folder, `--vault PATH` another wiki, `--game PATH` another Godot project's items (e.g. copies, for testing), `--port N`, `--no-browser`.
- A standalone `.exe` (no Python needed) can be built later with PyInstaller.
