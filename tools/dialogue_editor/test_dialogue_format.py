"""Checks for the dialogue file reader/writer. Run from the repo root:
    python tools/dialogue_editor/test_dialogue_format.py
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import dialogue_format as fmt  # noqa: E402
from tags import match, render  # noqa: E402

PITCHES = HERE.parent.parent / "Wiki" / "AntiRoguelike" / "templates" / "pitches"
fails = 0


def check(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("ok: " if ok else "FAIL: ") + what)


fmt.load_template_prompts((PITCHES / "dialogue-pitch.md").read_text(encoding="utf-8"))

# Every tag pattern reads back what it writes.
for text, kind in [
    ("stat strength >= 10", "req"), ("heard this loop [[a#b]]", "req"), ('chose [[a#b]] "Yes."', "req"),
    ('chose [[a#b]] "Yes." this loop', "req"), ("loop >= 2", "req"), ("step 0–40", "req"),
    ("quest [[q]] not started", "req"), ("quest [[q]] stage told-mother", "req"), ("has 3 gold-coin", "req"),
    ("[[trina]] nearby", "req"), ("flag kissed-veronica", "req"), ("npc walks to House 1 then back to route", "effect"),
    ("stat strength +1 for 20 steps", "effect"), ("sets flag x forever", "effect"), ("when seth reaches the door", "start"),
]:
    tag, values = match(text, kind)
    check(tag is not None and render(tag, values) == text.replace("step 0–40", "step 0–40"), "tag round trip: %s (%s)" % (text, tag))
check(match("step 0-40", "req")[0] == "step", "step range also accepts a plain dash")

# The example pitches read, write and read again without changing.
for name in ["examples/example-trina-lost-dog-dialogue.md", "examples/example-veronica-morning-dialogue.md"]:
    doc = fmt.parse((PITCHES / name).read_text(encoding="utf-8"))
    once = fmt.render_doc(doc)
    check(fmt.render_doc(fmt.parse(once)) == once, "stable after one save: " + name)
    check(len(doc["lines"]) >= 3, "found its lines: " + name)

trina = fmt.parse((PITCHES / "examples/example-trina-lost-dog-dialogue.md").read_text(encoding="utf-8"))
start = trina["lines"][0]
check(start["id"] == "start" and start["speakers"][0]["name"] == "Trina", "first line is Trina's start")
req = start["choices"][2]["options"][0]
check(req["key"] == "requires" and req["value"]["terms"][0]["tag"] == "heard", "a choice's requirement is a 'heard' tag")
returned = next(l for l in trina["lines"] if l["id"] == "returned")
check(returned["options"][0]["key"] == "requires", "a line's own requirement is kept")
effects = next(o for o in returned["choices"][0]["options"] if o["key"] == "effects")
check([t["tag"] for t in effects["value"]] == ["takes", "ends_quest", "gives"], "comma-separated effects split into tags")

# Everything from a hand-written file survives, including things the editor doesn't know.
hand = """# Dialogue pitch: Veronica, no kiss

## How it starts
starts: npc forces, when seth reaches front door

## Requirements to start it
**requires:** loop >= 2 and not flag kissed-veronica and [[veronica]] nearby
**once:** yes
Only if she's home.

## The conversation
### start
**Veronica:** "Excuse me sir! Where's my morning kiss?"
**mood:** playful
**by loop:**
  - 2: "Excuse me sir!"
  - 3+: "Again?"
- *Kiss her.* -> kissed
  - **effects:** sets flag kissed-veronica
  - **wink:** something new
- "Sorry, in a hurry." -> hurt
  - **check:** agility 3, fail -> caught

### kissed
**Veronica:** "That's better."
- "Bye." -> end

### hurt
**Veronica:** "...Fine."
- (leave) -> end

### caught
**Veronica:** "Not so fast."
- "Fine." -> kissed
"""
doc = fmt.parse(hand)
out = fmt.render_doc(doc)
check(doc["convo"]["options"][0]["key"] == "starts" and len(doc["convo"]["options"][0]["value"]) == 2, "starts: read as two start tags")
check("**requires:** loop >= 2 and not flag kissed-veronica and [[veronica]] nearby" in out, "conversation requirement kept")
check("**once:** yes" in out and "Only if she's home." in out, "once and the plain note kept")
check('  - 3+: "Again?"' in out, "by-loop versions kept")
check("- *Kiss her.* -> kissed" in out and "- (leave) -> end" in out, "actions and other choices kept")
check("**check:** agility 3, fail -> caught" in out, "stat check with a fail line kept")
check("**wink:** something new" in out, "unknown rows kept as notes")
check(fmt.check(doc) == [], "no warnings for a complete conversation (got %s)" % fmt.check(doc))

# Warnings.
doc["lines"][0]["choices"][0]["target"] = "nowhere"
warns = fmt.check(doc)
check(any("nowhere" in w for w in warns), "a choice to a missing line is flagged")
check(any("Nothing leads to line 'kissed'" in w for w in warns) is False, "kissed is still reached from caught")
doc["lines"][0]["options"].append({"key": "requires", "value": {"terms": [{"tag": "stat", "not": False, "values": {"stat": "strength", "cmp": ">=", "n": ""}}], "ops": []}})
check(any("still needs" in w for w in fmt.check(doc)), "a tag with an empty value is flagged")

# Links to characters and quests must be wiki pages.
pages = {"npc": {"veronica"}, "quest": set(), "link": {"veronica"}}
doc = fmt.parse(hand)
check(fmt.check(doc, None, pages) == [], "[[veronica]] is a known character")
doc["convo"]["options"][1]["value"]["terms"][2]["values"]["npc"] = "[[Pitch-Veronica]]"
check(any("isn't a character in the wiki" in w for w in fmt.check(doc, None, pages)), "a link to a page that isn't in the wiki is flagged")
doc["lines"][0]["options"].append({"key": "priority", "value": "high"})
check(any("whole number" in w for w in fmt.check(doc)), "a priority that isn't a number is flagged")

print("%d failure(s)" % fails)
sys.exit(1 if fails else 0)
