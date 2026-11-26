# TODO: wiki -> Godot data exporter (not built yet)

**Intent.** A script (likely `tools/export_godot_data.py`) that reads the frontmatter of every
`canon` page under `Wiki/AntiRoguelike/wiki/` and writes game data into
`Game/anti-roguelike/data/`, so designers edit the wiki and the game picks up the numbers.

**Planned behaviour**
- Reuse the frontmatter loader in `tools/lint_wiki.py`, and refuse to export if lint has errors.
- Per type, emit either JSON (`data/characters.json`, ...) or Godot `.tres` Resources
  (`data/characters/<id>.tres`) backed by `class_name` scripts such as `CharacterData`,
  `FactionData`, `SystemData` and `LocationData` in `Game/anti-roguelike/scripts/data/`.
- Turn `[[links]]` into plain ids (`"[[iron-pact]]"` -> `"iron-pact"`) so the game can look them up.
- Fields to export: character `stats`, `abilities`, `faction`, `relationships`, `home_location`, `art.asset_paths`;
  faction `members`, `allies`, `rivals`, `reputation`; system `parameters`, `rules`; location `connections`, `factions_present`, `danger_level`.
- Generated files carry a "do not edit, generated from the wiki" header. Make the output deterministic (sorted keys) so diffs stay small.
- Decide: export `draft` pages too (behind a flag) for prototyping?

Don't build this until the repo owner asks (see CLAUDE.md section 9).
