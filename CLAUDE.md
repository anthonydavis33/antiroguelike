# CLAUDE.md — briefing for every Claude session

Read this first, every session. Nothing carries over between sessions except what is in this repo.

## 1. Project overview

A collaborative RPG with a large cast of characters, factions, systems and locations, built by two people sharing one GitHub repo.

Summaries below are compiled from `Wiki/AntiRoguelike/raw/gdd.md`, which is the source of truth and keeps changing.

- **Game name:** Antiroguelike (working title)
- **Pitch:** A roguelike where the genre's assumptions are inverted. Each day has a fixed number of steps before a catastrophe releases demons and you die and restart. Nothing is procedural: routes and loot are hand-made and identical every loop. You win by learning the world and finding out why time is broken. See [[time-loop]], [[deterministic-world]], [[broken-time]].
- **Tone:** Fantasy, built around a time mechanic. Proper turn-based roguelike in the style of ADOM or NetHack.
- **Art style:** Cozy, saturated pixel art, roughly 3/4 top-down. Witchbrook-like proportions with Eastward-like normal-mapped lighting. 64x64 main characters, 4 directions. Full guide: [[art-style]].

**Tools**

- **Engine:** Godot **4.7.2** stable (GDScript), Forward Plus renderer. The Godot project root (`res://`) is `Game/anti-roguelike/`.
- **Art:** Pixellab (AI pixel art; MCP server for characters with 4/8 directional views, animations, tilesets).
- **Collaboration:** one GitHub repo, two contributors. **The repo owner is the source of truth.** Claude may merge its own work into `main` (see section 7).
- **Design memory:** the "LLM Wiki" pattern. Humans write raw design notes; Claude compiles them into a persistent, interlinked Markdown wiki. A fresh session loads `index.md` and only the pages it needs instead of re-reading everything.

**Repo layout**

```
CLAUDE.md, README.md, .gitignore, .gitattributes
Wiki/AntiRoguelike/          # Obsidian vault = all design Markdown
  raw/                       # HUMAN-AUTHORED canon. Claude never edits.
    gdd.md
    notes/
    character-pitches/
    dialogue/                # one file per conversation (templates/pitches/dialogue-pitch.md)
  wiki/                      # Claude-maintained compiled wiki
    index.md  log.md  open-questions.md  post-mvp.md
    characters/ factions/ systems/ locations/ lore/ quests/ events/
  templates/                 # page templates, pitches/ (human fill-in prompts), examples/ (lint testing)
Game/anti-roguelike/         # Godot 4.7 project (res://): scenes/ scripts/ data/ art/{characters,tilesets,ui}/
tools/lint_wiki.py           # wiki lint
tools/dialogue_editor/        # Design Editor: local app with tabs for dialogue, character, quest and event pitches (people, places, items picked from lists), game items, the world map and each area's ground, houses, props and doorways (painted, saved into Godot), locations (who is where), world events and a timeline of the day (see its README)
.github/pull_request_template.md
```

In this file, `raw/`, `wiki/` and `templates/` mean the folders under `Wiki/AntiRoguelike/`.

## 2. Layers and ownership

| Layer | Owner | Claude may… |
|---|---|---|
| `raw/` | Humans | **Read only.** Never create, edit, rename or delete anything here. |
| `wiki/` | Claude (compiled) | Create and edit. Humans may also edit; **human edits win** over compiled text. |
| `templates/` | Shared | Edit only when asked, or when the schema itself changes (then update the linter too). |
| `Game/` (Godot project in `Game/anti-roguelike/`) | Humans | **Don't modify unless explicitly asked.** |
| `tools/` | Shared | Edit when asked or when fixing the linter. |

**Detecting human edits to the wiki:** before rewriting a wiki page, check `git log -- <page>`. If the most recent commit touching it was not one of Claude's (no `Co-Authored-By: Claude` trailer, or not on a `wiki/` branch), treat its current content as human-authored: keep it, merge new information around it, and if new raw material contradicts it, flag the conflict (section 6) rather than overwrite.

## 3. Page rules

- **One page per entity:** character, faction, system, location, quest, world event, or lore topic. Each lives in its type folder under `wiki/`.
- **File name = page name = `id`.** Lowercase kebab-case (`mara-voss.md`, `id: mara-voss`). Page names are unique across the whole vault, including `raw/` and `templates/`.
- **Every page uses its template** from `templates/` and starts with YAML frontmatter containing all required fields for its type (the linter enforces this). Leave unknown values empty (`""`, `[]`, `{}`), never invent them.
- **`status`** is `draft` or `canon`. Only a human promotes a page to `canon` (or a raw file explicitly states it).
- **Links:** `[[page-name]]` (Obsidian-compatible; `[[page-name|display text]]` and `[[page-name#Heading]]` are fine). In frontmatter, write references as quoted links (`faction: "[[iron-pact]]"`) so Obsidian's graph and Properties see them.
- **Every page is listed in `wiki/index.md`** under its type heading, as `- [[page-name]] — one-line summary`.
- **`sources`** lists the raw files a page was compiled from (paths relative to the vault, e.g. `raw/character-pitches/mara.md`).
- **`last_reviewed`** is the ISO date (`YYYY-MM-DD`) of the last ingest/review that touched the page.
- Special pages `index.md`, `log.md`, `open-questions.md`, `post-mvp.md` have no frontmatter requirements. `post-mvp.md` lists work the owner wants done after the first playable loop; add to it when they ask for something "later" or "post-MVP".
- **Loop data:** this game's world is identical every loop, so character pages record `schedule` (route by step), `vision`, `weaknesses`, `loot` and `loop_knowledge` (what the player can unlock, as `{unlock, how}`). Quest pages also record `loop_knowledge` and `step_estimate`. **World events** (`wiki/events/`, pitched in `raw/event-pitches/`) are things that happen at a fixed `step` every loop whatever the player does (bandits take a town at step 3000); conversations that only exist before or after one use `before event [[id]]` / `after event [[id]]`, so moving the event moves them.
- **Pitch templates** in `templates/pitches/` are prompts for humans to copy into `raw/`. They are not wiki pages; don't lint or index them.
- Example pages live only in `templates/examples/` and are named `example-*`. Never link to them from the real wiki and never list them in `wiki/index.md`.

## 4. Ingest workflow (raw notes or pitches changed)

1. Read `wiki/index.md` to see what exists.
2. Read the changed raw files.
3. For each entity mentioned: update its page if it exists (respecting human edits, section 2), or create it from the template. Fill frontmatter from the raw text only; anything unclear goes in the page's "Open questions" section and in `open-questions.md` if it needs a decision.
4. Add/adjust `[[links]]` between related pages (relationships, faction membership, home locations, system dependencies).
5. Update `wiki/index.md` (add new pages, refresh one-line summaries).
6. Prepend an entry to `wiki/log.md` (format below).
7. Run `python tools/lint_wiki.py` and fix any errors you introduced.

**Pitch field lines map to frontmatter** (the Design Editor writes them; hand-written pitches may have them too): character pitches `**Role:**` → `role`, `**Home:**` → `home_location`, `**Faction:**` → `faction`, `- Step N: [[place]] — doing` rows → `schedule`, `- [[someone]]: how` rows → `relationships`; quest pitches `**Giver:**` → `giver`, `**Type:**` → `quest_type`, `**Places:**` → `locations`, `**People:**` → `characters_involved`, `**Needs:**` → `prerequisites`, `**Reward items:**` → `rewards`, `**Steps to finish:**` → `step_estimate`; event pitches `**Step:**`, `**Where:**`; location pitches `**Kind:**`, `**Region:**`, `**World-map tile:**`. A link to a pitch file name (`[[Pitch-Trina]]`) means that pitch's wiki page (`[[trina]]`).

**`log.md` entry format** (newest first, directly under the header):

```
## YYYY-MM-DD — ingest|review — short title
- **Base commit:** <short sha the run started from>
- **Raw sources:** raw/..., raw/...
- **Pages created:** [[a]], [[b]]
- **Pages updated:** [[c]]
- **Lint:** N errors, M warnings (summary)
- **Open questions added:** N (see [[open-questions]])
```

## 5. Review workflow (scheduled run — documented only, NOT yet set up)

Intended future behaviour of a scheduled task that runs in a **fresh session with no memory**:

1. `git fetch` and start from the latest `main`. Create branch `wiki/YYYY-MM-DD-review`.
2. Find the last review: the newest `review` entry in `wiki/log.md` and its **Base commit**. If none exists, use the repo's first commit.
3. Find changes since then: `git log --name-status <base>..HEAD -- Wiki/AntiRoguelike/raw Wiki/AntiRoguelike/wiki` and `git diff <base>..HEAD -- <those paths>`. Changes under `wiki/` by humans are human edits (section 2).
4. Load `wiki/index.md` first, then **only** the pages affected by those changes (plus pages they link to, if needed for consistency). Don't read the whole wiki.
5. Apply the ingest workflow (section 4) for changed raw files.
6. Run `python tools/lint_wiki.py`. Fix mechanical problems (missing index entries, broken links caused by renames, missing frontmatter fields). Don't fix creative problems; flag them.
7. Put everything that needs a human decision in `wiki/open-questions.md`.
8. Prepend a `review` entry to `wiki/log.md` including the base commit and lint results.
9. Commit, push the branch, and open a PR using `.github/pull_request_template.md`. If nothing changed since the last review, make no PR; just report that.

## 6. Conflict rule

**Never silently resolve a contradiction in creative content** (between two raw files, between raw and a human wiki edit, or between a new note and existing canon). Add an entry to `wiki/open-questions.md`:

```
### <short title>  (opened YYYY-MM-DD)
- **Pages:** [[page]]
- **Version A:** "<quote or paraphrase>" — source: raw/notes/x.md
- **Version B:** "<quote or paraphrase>" — source: raw/character-pitches/y.md
- **Decision:** _pending_
```

Until resolved, the wiki page keeps the existing text and notes the conflict in its "Open questions" section. When a human records a decision, apply it and move the entry to the "Resolved" section.

## 7. Git rules

- Work on a branch, e.g. `wiki/YYYY-MM-DD-review`, `wiki/YYYY-MM-DD-ingest-<topic>`, or `feature/<topic>`.
- Clear commit messages (`wiki: ingest mara pitch; add iron-pact faction`).
- Open a PR for the work, so there's a record to review.
- **Claude may merge into `main` and push it** (owner's decision, 2026-11-29) once the work is committed and the tests and wiki lint pass. Prefer a fast-forward or a merge commit; **never force-push `main` or rewrite its history.** If the owner or their partner has pushed to `main` meanwhile, merge `main` into the branch first and re-run the tests.
- **Never commit secrets or API tokens** (`.env` is gitignored; check diffs before committing).

## 8. Pixellab rules

- The Pixellab API token lives in an environment variable (`PIXELLAB_API_TOKEN`) or a GitHub secret. **Never** in the repo, in a committed config file, or in chat.
- Every character page stores a canonical visual description in `art.visual_description`. **Reuse it verbatim** as the art prompt for every generation of that character, after the shared style prefix and with the settings from `wiki/systems/art-style.md` (only append pose/animation specifics) so the cast stays visually consistent. Change it only when a human asks.
- After generating, record `art.pixellab_character_id` and add paths to `art.asset_paths` (files under `Game/anti-roguelike/art/characters/<id>/`, `.../art/tilesets/`, `.../art/ui/`; store paths repo-relative).
- **Generated art is a draft until the repo owner approves it.** Note "draft — awaiting approval" in the page's Art notes, and mention new art in the PR.
- **Swappable parts** (`art.parts`, see `wiki/systems/modular-characters.md`): generate each part from the kind's `visual_description` plus the part, store it in `Game/anti-roguelike/art/characters/<id>/parts/<slot>-<option>/` with frame names matching the body's, and list it in that kind's `parts.json`. Make parts with Pixellab's equipment tool on the kind's character and import body and parts together with `tools/import_pixellab_outfit.py`; check every facing, since thin parts can come out faint.
- Locations may also carry an `art` block (tileset prompt, IDs, paths) under the same rules.

## 9. Godot data rules

- Structured data (stats, abilities, faction membership, relationships, system rules/inputs/outputs) lives in **page frontmatter**, so it can later be exported to Godot Resources (`.tres`) or JSON in `Game/anti-roguelike/data/`.
- Keep frontmatter machine-friendly: consistent keys, plain values, lists for lists, maps for maps.
- **Movement routes live in Godot, not Markdown.** They are drawn with the Route Editor plugin (`Game/anti-roguelike/addons/route_editor/`, see its README) and saved as `RouteData` files in `Game/anti-roguelike/data/routes/`. Those files are the source of truth for where a character is at each step; a person can have one per area, each saying when it applies (`here_from_step`, `here_until_step`, `here_requires`). A character page links its file in `route_resource`; its `schedule` is only a readable summary (the dock's "Copy summary for wiki" output is a good source). If a page's `schedule` and its route file disagree, the route file wins, but flag it in `open-questions.md`. Don't edit route files unless asked.
- The exporter does not exist yet. Intent is in `tools/TODO_godot_export.md`. Don't build it until asked.

## Commands

```
python tools/lint_wiki.py               # lint the real wiki
python tools/lint_wiki.py --examples    # lint the example pages (self-test)
```
