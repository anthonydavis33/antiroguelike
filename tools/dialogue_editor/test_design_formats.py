"""Checks for the Characters and Items tabs' file readers/writers. Run from the repo root:
    python tools/dialogue_editor/test_design_formats.py
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import item_format  # noqa: E402
import pitch_format  # noqa: E402

REPO = HERE.parent.parent
VAULT = REPO / "Wiki" / "AntiRoguelike"
GAME = REPO / "Game" / "anti-roguelike"
fails = 0


def check(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("ok: " if ok else "FAIL: ") + what)


# --- items ---------------------------------------------------------------------------
fields, slots = item_format.read_fields((GAME / "scripts" / "items" / "item_data.gd").read_text(encoding="utf-8"))
names = [f["name"] for f in fields]
check("display_name" in names and "teaches" in names and "held_offset" in names, "the item script's fields are read")
check(slots[:2] == ["main_hand", "head"], "the slot list is read")
f = {x["name"]: x for x in fields}
check(f["icon"]["type"] == "texture" and f["slot"]["type"] == "name" and f["teaches"]["type"] == "list"
      and f["held_offset"]["type"] == "vector2" and f["tone_dark"]["type"] == "color", "field types are worked out")
check(f["damage_type"]["default"] == "bludgeoning" and f["held_offset"]["default"] == {"vector2": [-3, -15]}, "defaults are read")
check(f["damage_type"]["group"].startswith("Weapon") and "replaces the wearer's attack" in f["is_weapon"]["help"], "groups and help are read")

# Every item in the game comes back byte for byte when saved untouched.
for p in sorted((GAME / "data" / "items").glob("*.tres")):
    text = p.read_text(encoding="utf-8")
    it = item_format.read_item(text, fields)
    check(item_format.write_item(it["values"], fields, text) == text.replace("\r\n", "\n"), "%s is unchanged when saved untouched" % p.name)

journal = (GAME / "data" / "items" / "torn-journal.tres").read_text(encoding="utf-8")
it = item_format.read_item(journal, fields)
check(it["values"]["icon"] == "res://art/items/torn-journal_icon.png", "an icon comes back as its path")
v = dict(it["values"], description='Says "hi"\nand more', teaches=it["values"]["teaches"] + ["note:x:a, b: c"],
         icon="res://art/items/gold_icon.png", defense=2)
out = item_format.write_item(v, fields, journal)
back = item_format.read_item(out, fields)["values"]
check(back["description"] == 'Says "hi"\nand more', "quotes and line breaks survive")
check(back["teaches"][-1] == "note:x:a, b: c" and back["defense"] == 2, "edited lists and numbers survive")
check(back["icon"] == "res://art/items/gold_icon.png" and "torn-journal_icon" not in out, "a new icon replaces the old file")

new = {x["name"]: x["default"] for x in fields}
new.update(display_name="dented helmet", slot="head", defense=1, icon="")
out = item_format.write_item(new, fields)
check(out.count("\n") == 9 and 'slot = &"head"' in out and "defense = 1" in out, "a new item writes only what isn't default")
check(item_format.check(dict(new, is_weapon=True), {"firebolt"}, GAME) != [], "a weapon not in the hand is flagged")
check(item_format.check(dict(new, teaches_spell="nope"), {"firebolt"}, GAME) != [], "an unknown spell is flagged")
check(item_format.check(dict(new, teaches=["weak:skeleton"]), set(), GAME) != [], "a half-filled teaches row is flagged")
check(item_format.check(new, set(), GAME) == [], "a plain helmet has no warnings")

# --- character pitches ---------------------------------------------------------------
pitch_format.load_template((VAULT / "templates" / "pitches" / "character-pitch.md").read_text(encoding="utf-8"))
info = pitch_format.template_info()
check(info["sections"][0]["heading"] == "Who are they?" and "Rough is fine" in info["sections"][4]["hint"], "the template's sections and two-line hints are read")

sample = """# Character pitch: {{E-Warrior-Skeleton}}

## Who are they?
Just skeleton

## What do they look like?
Base (every warrior skeleton): off-white bones, a rusty sword.

Parts that can vary (pick any mix):
- Legs: bare bones | ragged pants (dropable +0 armor) | rusted greaves (+1 armor)
- Bone colour: off-white | yellowed

Never: capes

## Combat (if they fight)
Melee only.

**Numbers:**
- HP: 10
- Weak to: bludgeoning
- Mood: grumpy
"""
doc = pitch_format.parse(sample)
look = next(s for s in doc["sections"] if s["key"] == "look")
combat = next(s for s in doc["sections"] if s["key"] == "combat")
check(doc["name"] == "E-Warrior-Skeleton" and doc["braces"], "the name is read from the title")
check(look["base"] == "off-white bones, a rusty sword." and look["never"] == "capes", "Base and Never are read")
check([p["slot"] for p in look["parts"]] == ["Legs", "Bone colour"], "parts slots are read")
check(look["parts"][0]["options"][1] == {"name": "ragged pants", "note": "dropable +0 armor"}, "an option's note is read")
check(combat["numbers"] == {"hp": "10", "weak": "bludgeoning"} and "Mood: grumpy" in combat["text"], "numbers are read; unknown rows stay as text")
check(not next(s for s in doc["sections"] if s["key"] == "relationships")["present"], "sections missing from the file are marked")
out = pitch_format.render(doc)
check("## Relationships" not in out, "empty sections the file didn't have aren't added")
check("- Legs: bare bones | ragged pants (dropable +0 armor) | rusted greaves (+1 armor)" in out, "parts are written back")
check(pitch_format.render(pitch_format.parse(out)) == out, "a written pitch reads back the same")
check(pitch_format.check(doc) == [], "a good pitch has no warnings")
look["parts"].append({"slot": "Legs", "options": [{"name": "x", "note": ""}]})
w = pitch_format.check(doc)
check(any("Two parts" in x for x in w) and any("only 1 option" in x for x in w), "a repeated slot and a one-option slot are flagged")

# Every real pitch and the template read back the same after one save.
for p in sorted((VAULT / "raw" / "character-pitches").rglob("*.md")) + [VAULT / "templates" / "pitches" / "character-pitch.md"]:
    once = pitch_format.render(pitch_format.parse(p.read_text(encoding="utf-8")))
    check(pitch_format.render(pitch_format.parse(once)) == once, "%s is stable" % p.name)
tmpl = pitch_format.render(pitch_format.parse((VAULT / "templates" / "pitches" / "character-pitch.md").read_text(encoding="utf-8")))
check("_Name, role" not in tmpl and "Rough is fine" not in tmpl, "the template's hints are dropped")

new = pitch_format.new_doc("Bone Hound")
check(len(new["sections"]) == len(info["sections"]) and pitch_format.render(new).startswith("# Character pitch: Bone Hound\n"), "a new pitch has every section")

print("%d failure(s)" % fails)
sys.exit(1 if fails else 0)
