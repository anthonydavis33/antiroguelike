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

# --- world events -----------------------------------------------------------------------
PAGE = """---
type: event
id: bandit-raid
name: "Bandit raid"
summary: "Bandits take the town."
step: 3000   # every loop
end_step: 3040
location: "[[stillbrook]]"
sources:
  - raw/event-pitches/bandit-raid.md
---
# Bandit raid
step: 12 in the text is left alone
"""
moved = tl.set_event_step(PAGE, 2500)
check("step: 2500   # every loop" in moved and "end_step: 2540" in moved and "step: 12 in the text" in moved, "a page's step moves, its end moves with it")
PITCH_EV = "# Event pitch: Bandit raid\n\n> changes the **Step:** line below.\n\n## When\n**Step:** 3000\n\n## Where\n**Where:** [[stillbrook]]\n"
check("**Step:** 2999" in tl.set_event_step(PITCH_EV, 2999) and "> changes the **Step:** line" in tl.set_event_step(PITCH_EV, 2999), "a pitch's Step line moves")
try:
    tl.set_event_step("# nothing\n", 5)
    check(False, "a file with no step is refused")
except ValueError:
    check(True, "a file with no step is refused")

tmp = Path(tempfile.mkdtemp())
try:
    (tmp / "wiki" / "events").mkdir(parents=True)
    (tmp / "raw" / "event-pitches").mkdir(parents=True)
    (tmp / "wiki" / "events" / "bandit-raid.md").write_text(PAGE, encoding="utf-8")
    (tmp / "raw" / "event-pitches" / "bandit-raid.md").write_text(PITCH_EV, encoding="utf-8")
    (tmp / "raw" / "event-pitches" / "Ship-Leaves.md").write_text(PITCH_EV.replace("Bandit raid", "Ship leaves").replace("3000", "120"), encoding="utf-8")
    evs = {e["id"]: e for e in tl.events(tmp)}
    check(set(evs) == {"bandit-raid", "ship-leaves"}, "events from pages, and pitches without a page yet (%s)" % sorted(evs))
    check(evs["bandit-raid"]["step"] == 3000 and len(evs["bandit-raid"]["files"]) == 2 and evs["bandit-raid"]["location"] == "stillbrook",
          "a page knows its pitch, so both move together")
    check(evs["ship-leaves"]["pitch_only"] and evs["ship-leaves"]["step"] == 120, "a pitch alone is read")

    # Conversations tied to an event follow it.
    tied = PITCH.replace("**requires:** loop >= 2", "**requires:** loop >= 2 and before event [[bandit-raid]]")
    d = fmt.parse(tied)
    check(tl._event_term(d["convo"]["options"]) == {"event": "bandit-raid", "how": "before"}, "before event is read")
    cp = tmp / "tied.md"
    cp.write_text(tied, encoding="utf-8")
    data = tl.build(GAME, [(cp, False)], lambda n: "trina", {"trina": "Trina"}, {}, world_events=list(evs.values()))
    c = data["lanes"][[l["npc"] for l in data["lanes"]].index("trina")]["convos"][0]
    check(c["window"] == [0, 2999] and c["from_event"]["event"] == "bandit-raid", "its window ends when the event happens")
    check(not any("tied" in w for w in data["warnings"]) and any("Bandit raid" in w and "after the catastrophe" in w for w in data["warnings"]),
          "an event after the catastrophe is flagged, its conversations aren't")
    check([e["id"] for e in data["events"]] == ["ship-leaves", "bandit-raid"], "events in step order")

    export_dialogue.use_folders(tmp, None)
    ex2 = export_dialogue.Exporter()
    before = ex2.term(fmt.parse_term("before event [[bandit-raid]]", "req"))
    after = ex2.term(fmt.parse_term("after event [[ship-leaves]]", "req"))
    missing = ex2.term(fmt.parse_term("before event [[nowhere]]", "req"))
    check(before["tag"] == "step" and before["values"] == {"from": 0, "to": 2999}, "the game gets 'before' as a step window")
    check(after["values"]["from"] == 120 and after["values"]["to"] > 10 ** 6, "and 'after' from the event on")
    check(missing["values"]["from"] > missing["values"]["to"] and ex2.warnings, "an unknown event is never met, with a warning")
finally:
    export_dialogue.use_folders(VAULT, GAME)
    shutil.rmtree(tmp)

# --- Locations tab ----------------------------------------------------------------------
check(tl.schedule("schedule:\n  - step: 0\n    location: \"[[a]]\"\n  - step: 40\n    location: \"[[b]]\"\nloot: []\n") == [(0, "a"), (40, "b")],
      "a wiki schedule is read")
fake = {"budget": 100, "areas": [{"id": "town", "name": "Town", "location": "starting-town", "demons_at": 120}],
        "lanes": [{"npc": "trina", "name": "Trina", "areas": ["town"], "convos": [{"id": "c1", "title": "Hi"}],
                   "routes": [{"file": "town__trina.tres", "area": "town", "loop": "repeats", "segments": []}]}],
        "events": [{"id": "raid", "name": "Raid", "step": 50, "location": "town"}]}
chars = [{"id": "trina", "name": "Trina", "home_location": "starting-town", "schedule": [(0, "starting-town")]},
         {"id": "pedlar", "name": "Pedlar", "home_location": "", "schedule": [(0, "starting-town"), (30, "the-cave"), (60, "starting-town")]},
         {"id": "hermit", "name": "Hermit", "home_location": "the-cave", "schedule": []}]
v = tl.locations_view(fake, chars, [{"id": "starting-town", "name": "Stillbrook", "kind": "town"}, {"id": "world", "name": "World", "kind": "region"}])
pl = {p["id"]: p for p in v["places"]}
check("world" not in pl and pl["starting-town"]["name"] == "Stillbrook" and pl["starting-town"]["area"] == "town", "places from the wiki and Godot areas, regions left out")
town = {p["npc"]: p for p in pl["starting-town"]["people"]}
check([s["how"] for s in town["trina"]["spans"]] == ["route"] and town["trina"]["convos"] == ["c1"], "a route places someone, with their conversations")
check([(s["from"], s["to"]) for s in town["pedlar"]["spans"]] == [(0, 29), (60, None)] and [(s["from"], s["to"]) for s in {x["npc"]: x for x in pl["the-cave"]["people"]}["pedlar"]["spans"]] == [(30, 59)],
      "someone moving between towns by their wiki schedule")
check([s["how"] for s in {x["npc"]: x for x in pl["the-cave"]["people"]}["hermit"]["spans"]] == ["home"], "someone with only a home")
check(pl["starting-town"]["events"][0]["name"] == "Raid", "an event placed by its Godot area lands in the place")

# --- Events tab --------------------------------------------------------------------------
import event_format as ef  # noqa: E402
TEMPLATE = (VAULT / "templates" / "pitches" / "event-pitch.md").read_text(encoding="utf-8")
ef.load_template(TEMPLATE)
blank = ef.render(ef.parse(TEMPLATE.replace("{{title}}", "Raid")))
check("_" not in blank and "> A world event" not in blank and "**Step:** \n" in blank, "the template's hints and note are dropped")
check(ef.render(ef.parse(blank)) == blank, "an event pitch is stable")
hand = blank.replace("**Step:** ", "**Step:** 3000").replace("## What happens\n", "## What happens\nBandits _storm_ the gate.\n_my own note_\n")
d = ef.parse(hand)
check(d["step"] == "3000" and "Bandits _storm_ the gate." in ef.render(d) and "_my own note_" in ef.render(d), "hand-written text (and italics) are kept")
check(tl.set_event_step(ef.render(d), 10).count("**Step:** 10") == 1, "the timeline can move an editor-saved pitch")
check(any("whole number" in w for w in ef.check({**d, "step": "soon"})) and not ef.check({**d, "where": "[[x]]"}), "checks")

# Saving a pitch keeps its wiki page's step the same (and doesn't wipe the page).
import dialogue_editor as de  # noqa: E402
tmp = Path(tempfile.mkdtemp())
old_vault, old_game = de.CONFIG["vault"], de.GAME
try:
    de.GAME = tmp / "game"  # its export writes here, never into the real game
    (tmp / "wiki" / "events").mkdir(parents=True)
    (tmp / "raw" / "event-pitches").mkdir(parents=True)
    page = tmp / "wiki" / "events" / "bandit-raid.md"
    page.write_text(PAGE, encoding="utf-8")
    pitch = tmp / "raw" / "event-pitches" / "bandit-raid.md"
    pitch.write_text(PITCH_EV, encoding="utf-8")
    de.CONFIG["vault"] = tmp
    d = ef.parse(PITCH_EV)
    d["step"] = "2800"
    code, r = de.event_save({"file": "bandit-raid.md", "doc": d, "mtime": pitch.stat().st_mtime})
    check(code == 200 and "step: 2800" in page.read_text(encoding="utf-8") and "Bandit raid" in page.read_text(encoding="utf-8"),
          "saving a pitch moves its wiki page too, and keeps the page (%s)" % r)
    code, r = de.event_save({"file": "bandit-raid.md", "doc": d, "mtime": 1})
    check(code == 409, "a pitch changed on disk isn't overwritten")
    code, r = de.event_save({"file": "../escape.md", "doc": d})
    check(code == 400, "a file outside the folder is refused")
finally:
    de.CONFIG["vault"], de.GAME = old_vault, old_game
    export_dialogue.use_folders(VAULT, GAME)
    shutil.rmtree(tmp)

# --- When someone is in an area (RouteData.here_*) --------------------------------------
win = tl.set_presence(ROUTE, 10, 20, "flag bandits-gone")
rw = tl.parse_route(win)
check((rw["here_from"], rw["here_until"], rw["here_requires"]) == (10, 20, "flag bandits-gone"), "a step window and requirement written")
check(win.split("here_")[0] == ROUTE.rstrip("\n") + "\n" or win.startswith(ROUTE.rstrip("\n")), "the rest of the route file kept")
segs = tl.route_segments(rw, 100)
check(segs[0]["start"] == 10 and segs[-1]["end"] == 21 and segs[0]["first_index"] == 0, "the route starts when they arrive and stops when they leave")
check([n["step"] for n in tl.note_steps(rw, 100)] == [10, 14, 16, 20], "notes counted from when they arrive")
check(tl.route_index_for_step(rw, 14) == 4, "a dragged note lands on the right route step")
back = tl.set_presence(win, 0, -1, "")
check(back == ROUTE, "back to all day leaves the file as it was")
for bad in ((20, 10, ""), (0, -1, "flag x and banana")):
    try:
        tl.set_presence(ROUTE, *bad)
        check(False, "refused: %s" % (bad,))
    except ValueError:
        check(True, "refused: %s" % (bad,))

# The export gives the game the requirement.
tmp = Path(tempfile.mkdtemp())
try:
    (tmp / "data" / "routes").mkdir(parents=True)
    (tmp / "data" / "routes" / "town__pedlar.tres").write_text(tl.set_presence(ROUTE, 0, -1, "flag bandits-gone"), encoding="utf-8")
    (tmp / "data" / "routes" / "cave__pedlar.tres").write_text(tl.set_presence(ROUTE, 30, 60, ""), encoding="utf-8")
    export_dialogue.use_folders(None, tmp)
    pres = export_dialogue.Exporter().presence()
    check(list(pres) == ["town__pedlar"] and pres["town__pedlar"]["terms"][0]["tag"] == "flag", "only routes with a requirement are exported (%s)" % list(pres))
finally:
    export_dialogue.use_folders(VAULT, GAME)
    shutil.rmtree(tmp)

# --- Location pitches ---------------------------------------------------------------------
import location_format as lf  # noqa: E402
LT = (VAULT / "templates" / "pitches" / "location-pitch.md").read_text(encoding="utf-8")
lf.load_template(LT)
blank = lf.render(lf.parse(LT.replace("{{title}}", "Northwatch")))
check("_" not in blank and "> Copy" not in blank and "**Kind:** \n" in blank and "**World-map tile:**" in blank, "a location pitch from the template")
check(lf.render(lf.parse(blank)) == blank, "a location pitch is stable")
d = lf.parse(blank)
d["kind"], d["tile"] = "town", "4, 1"
next(x for x in d["sections"] if x["heading"] == "Look and feel")["text"] = "Grey stone on a windy ridge."
d2 = lf.parse(lf.render(d))
check(d2["kind"] == "town" and d2["tile"] == "4, 1" and "windy ridge" in lf.render(d2), "fields and look are kept")
check(lf.check(d2) == [] and any("tile" in w for w in lf.check({**d2, "tile": "north"})), "location checks")
check(ef.render(ef.parse(blank)).startswith("# Event pitch") is True, "events and locations don't mix up their titles")

print("%d failure(s)" % fails)
sys.exit(1 if fails else 0)
