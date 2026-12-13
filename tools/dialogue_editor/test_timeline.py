"""Checks for the Timeline tab: reading routes, conversations and quests, and the small
edits dragging makes to pitches and route files. Run from the repo root:
    python tools/dialogue_editor/test_timeline.py
Nothing in the repo is changed: edits are made on copies in a temporary folder.
"""

import shutil
import sys
import tempfile
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import dialogue_format as fmt  # noqa: E402
import export_dialogue  # noqa: E402
import timeline as tl  # noqa: E402

REPO = HERE.parent.parent
VAULT = REPO / "Wiki" / "AntiRoguelike"
GAME = REPO / "Game" / "anti-roguelike"
fails = 0


def check(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("ok: " if ok else "FAIL: ") + what)


# --- routes ---------------------------------------------------------------------------
ROUTE = """[gd_resource type="Resource" script_class="RouteData" format=3]

[ext_resource type="Script" path="res://addons/route_editor/route_data.gd" id="1_x"]

[resource]
script = ExtResource("1_x")
cells = Array[Vector2i]([Vector2i(1, 1), Vector2i(1, 1), Vector2i(1, 1), Vector2i(2, 1), Vector2i(3, 1), Vector2i(3, 1)])
loop_mode = 1
allow_diagonal = false
notes = {
0: "wakes up",
4: "opens the shop"
}
facings = {
5: Vector2i(0, 1)
}
"""
r = tl.parse_route(ROUTE)
check(len(r["cells"]) == 6 and r["loop_mode"] == tl.REPEAT and r["notes"] == {0: "wakes up", 4: "opens the shop"}, "a route file is read")
# Same stepping as RouteData.index_at_step in Godot.
check([tl.index_at_step(s, 6, tl.REPEAT) for s in (0, 5, 6, 13)] == [0, 5, 0, 1], "repeat stepping")
check([tl.index_at_step(s, 4, tl.PING_PONG) for s in (0, 3, 4, 6, 7)] == [0, 3, 2, 0, 1], "back-and-forth stepping")
check([tl.index_at_step(s, 4, tl.HOLD) for s in (0, 3, 9)] == [0, 3, 3], "stop-at-the-end stepping")
segs = tl.route_segments(r, 12)
check([(s["kind"], s["start"], s["end"]) for s in segs] == [("wait", 0, 3), ("walk", 3, 4), ("wait", 4, 6), ("wait", 6, 9), ("walk", 9, 10), ("wait", 10, 12)],
      "waits and walks over the day (%s)" % [(s["kind"], s["start"], s["end"]) for s in segs])
loop = {"cells": [(1, 1), (1, 1), (2, 1), (1, 1)], "loop_mode": tl.REPEAT, "notes": {}}
check([(s["kind"], s["start"], s["end"]) for s in tl.route_segments(loop, 8)] == [("wait", 0, 2), ("walk", 2, 3), ("wait", 3, 6), ("walk", 6, 8)],
      "a wait running on into the next time round is one wait")
check(segs[0]["last_index"] == 2, "a wait knows its last route step")
check([n["step"] for n in tl.note_steps(r, 12)] == [0, 4, 6, 10], "notes on every cycle")

longer = tl.set_wait(ROUTE, 2, 2)
r2 = tl.parse_route(longer)
check(len(r2["cells"]) == 8 and r2["cells"][:5] == [(1, 1)] * 5, "a wait made 2 steps longer")
check(r2["notes"] == {0: "wakes up", 6: "opens the shop"} and "7: Vector2i(0, 1)" in longer, "notes and turns after it move along")
check(longer.split("cells =")[0] == ROUTE.split("cells =")[0] and "allow_diagonal = false" in longer, "the rest of the file is kept")
shorter = tl.set_wait(ROUTE, 2, -5)
check(tl.parse_route(shorter)["cells"][:2] == [(1, 1), (2, 1)], "a wait shortened as far as it goes (one step)")
try:
    tl.set_wait(ROUTE, 3, -1)
    check(False, "a walk step can't be shortened")
except ValueError:
    check(True, "a walk step can't be shortened")
moved = tl.move_note(ROUTE, 4, 5)
check(tl.parse_route(moved)["notes"] == {0: "wakes up", 5: "opens the shop"}, "a note moved")
for bad, what in ((lambda: tl.move_note(ROUTE, 4, 0), "onto another note"), (lambda: tl.move_note(ROUTE, 4, 9), "off the route")):
    try:
        bad()
        check(False, "a note can't be moved " + what)
    except ValueError:
        check(True, "a note can't be moved " + what)

# --- conversations ----------------------------------------------------------------------
PITCH = """# Dialogue pitch: Trina, test

## Who and where
Trina.

## How it starts
**starts:** player

## Requirements to start it
**requires:** loop >= 2

## The conversation
### start
**Trina:** "Hi."
- "Bye." -> later

### later
**requires:** step 10–20
**Trina:** "Later."
- (Leave.) -> end
"""
c = fmt.parse(PITCH)
check(tl._window(c["convo"]["options"]) is None and tl._window(c["lines"][1]["options"]) == [10, 20], "windows read")
t1 = tl.set_window(PITCH, "", [30, 60])
d1 = fmt.parse(t1)
check(tl._window(d1["convo"]["options"]) == [30, 60], "a window added to the conversation")
check("loop >= 2" in t1 and "**requires:** step 30–60" in t1, "its other requirement is kept (%r)" % t1.split("## The conversation")[0][-120:])
t2 = tl.set_window(t1, "", [40, 41])
check(tl._window(fmt.parse(t2)["convo"]["options"]) == [40, 41] and t2.count("step ") == 2, "moved, not added twice")
t3 = tl.set_window(t2, "", None)
check(tl._window(fmt.parse(t3)["convo"]["options"]) is None and "loop >= 2" in t3, "made any-time again, other requirement kept")
t4 = tl.set_window(PITCH, "later", [5, 8])
check(tl._window(fmt.parse(t4)["lines"][1]["options"]) == [5, 8], "a line's window moved")
check(fmt.render_doc(fmt.parse(t3)) == t3, "the result is stable")
# A window shared with another requirement on one row.
both = PITCH.replace("**requires:** loop >= 2", "**requires:** loop >= 2 and step 0–40")
t5 = tl.set_window(both, "", None)
check("loop >= 2" in t5 and "step" not in t5.split("## The conversation")[0], "removed from a row with an 'and'")
for bad in ([20, 10], [-1, 5]):
    try:
        tl.set_window(PITCH, "", bad)
        check(False, "a backwards window is refused %s" % bad)
    except ValueError:
        check(True, "a backwards window is refused %s" % bad)

# --- the real files ---------------------------------------------------------------------
ex = export_dialogue.Exporter()
sources = [(p, False) for p in sorted((VAULT / "raw" / "dialogue-pitches").glob("*.md"))]
sources += [(p, True) for p in sorted((GAME / "data" / "dialogue" / "placeholders").glob("*.md"))]
chars = {export_dialogue.npc_id(k): v["name"] for k, v in ex.chars.items()}
data = tl.build(GAME, sources, lambda n: ex.speaker(n)["npc"], chars, {"lost-dog-quest": {"name": "The Lost Dog", "step_estimate": "under 150"}})
check(data["budget"] == 150, "the step budget comes from the game (%d)" % data["budget"])
names = [l["name"] for l in data["lanes"]]
check("Trina" in names and "Veronica" in names, "a lane per person (%s)" % names)
trina = next(l for l in data["lanes"] if l["npc"] == "trina")
check(trina["areas"] == ["stillbrook"] and trina["routes"] and trina["convos"], "Trina: her route in Stillbrook and her conversations")
check(not any("sandbox" in l["areas"] for l in data["lanes"]), "the sandbox is left out")
town = next(a for a in data["areas"] if a["id"] == "stillbrook")
check(town.get("demons_at", 0) > 150, "when the demons reach Stillbrook (%s)" % town.get("demons_at"))
q = data["quests"][0]
check(q["name"] == "The Lost Dog" and q["beats"][0]["what"] == "starts" and any(b["what"].startswith("ends") for b in q["beats"]),
      "the lost dog quest's beats, from its conversations (%s)" % [b["what"] for b in q["beats"]])

# A real edit and back, on copies.
tmp = Path(tempfile.mkdtemp())
try:
    for p, _ in sources:
        before = p.read_text(encoding="utf-8")
        fmt_once = fmt.render_doc(fmt.parse(before))
        moved = tl.set_window(fmt_once, "", [3, 9])
        back = tl.set_window(moved, "", tl._window(fmt.parse(fmt_once)["convo"]["options"]))
        check(back == fmt_once, "%s: a window added and taken away again leaves it as it was" % p.name)
    for p in sorted((GAME / "data" / "routes").glob("*.tres")):
        text = p.read_text(encoding="utf-8")
        rr = tl.parse_route(text)
        waits = [s for s in tl.route_segments(rr, 150) if s["kind"] == "wait" and not s["open_end"]]
        if waits:
            i = waits[0]["last_index"]
            check(tl.set_wait(tl.set_wait(text, i, 3), i + 3, -3) == text, "%s: a wait lengthened and shortened back" % p.name)
finally:
    shutil.rmtree(tmp)

print("%d failure(s)" % fails)
sys.exit(1 if fails else 0)
