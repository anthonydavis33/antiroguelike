# Dialogue Editor

A small app for writing dialogue pitches without typing the markdown by hand. It opens in your web browser, but runs only on your own computer, and it reads and writes the same files as before: `Wiki/AntiRoguelike/raw/dialogue/<npc>-<subject>-dialogue.md`. Files made in the editor and files written by hand (or in Obsidian) are interchangeable.

## Start it

- **Windows:** double-click `Dialogue Editor.bat` in this folder.
- **Anywhere:** from the repo root, run `python tools/dialogue_editor/dialogue_editor.py`.

Your browser opens at `http://127.0.0.1:8765`. Keep the black window open while you work; close it to stop the editor. Needs Python 3.9 or newer, nothing else.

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
