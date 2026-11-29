# Dialogue Editor

A small app for writing dialogue pitches without typing the markdown by hand. It opens in your web browser, but runs only on your own computer, and it reads and writes the same markdown files as before, in your dialogue folder (by default `Wiki/AntiRoguelike/raw/dialogue-pitches/`). Files made in the editor and files written by hand (or in Obsidian) are interchangeable.

## Start it

- **Windows:** double-click `Dialogue Editor.bat` in this folder.
- **Anywhere:** from the repo root, run `python tools/dialogue_editor/dialogue_editor.py`.

Your browser opens at `http://127.0.0.1:8765`. Keep the black window open while you work; close it to stop the editor. Needs Python 3.9 or newer, nothing else.

**Which folder:** the 📁 button at the top left shows the folder it's using and how many conversations are in it. Click it to pick another: paste a path, use **Browse…** (a folder picker opens, sometimes behind the browser), or pick one of the project's folders it lists. The editor remembers your choice on your computer only (`settings.local.json`, not committed), so you and your partner can each use your own. Without a choice it uses `raw/dialogue-pitches/` or `raw/dialogue/`, whichever exists. Any `.md` file name works; new files are named `<npc>-<subject>-dialogue.md` unless you change the name.

**Into the game:** every save also updates the game's copy of all conversations (`Game/anti-roguelike/data/dialogue/dialogue.json`); the status bar says "Sent N conversations to the game". After editing a dialogue file by hand (in Obsidian), run `python tools/dialogue_editor/export_dialogue.py` instead. In the game, press **E** next to someone to talk. The first speaker of a conversation's first line is the character who has it.

## Using it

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

## For Claude and anyone changing the tags

- `tags.py` is the list of tags, options and their help text. It mirrors `Wiki/AntiRoguelike/templates/pitches/dialogue-tags.md`: when a tag is added there, add it here too.
- `dialogue_format.py` reads and writes the files; `dialogue_editor.py` is the local server; `static/` is the page.
- Tests: `python tools/dialogue_editor/test_dialogue_format.py`.
- Options: `--dialogue PATH` edits another folder (e.g. for testing), `--port N`, `--no-browser`.
- A standalone `.exe` (no Python needed) can be built later with PyInstaller.
