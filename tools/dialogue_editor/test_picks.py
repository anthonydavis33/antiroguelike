"""Tests for the Design Editor's pick-lists (picklists.py), quest pitches (quest_format.py)
and the character pitch's fields (pitch_format.py: role, home, faction, schedule and
relationship rows). Reads the real vault and game; writes nothing.

    python tools/dialogue_editor/test_picks.py
"""
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
import picklists  # noqa: E402
import pitch_format as pf  # noqa: E402
import quest_format as qf  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
VAULT, GAME = ROOT / "Wiki" / "AntiRoguelike", ROOT / "Game" / "anti-roguelike"
fails = 0


def check(ok, what):
    global fails
    if not ok:
        fails += 1
    print(("ok   " if ok else "FAIL ") + what)


pk = picklists.picks(VAULT, GAME)
ids = lambda k: {e["id"] for e in pk[k]}
check({"trina", "seth", "veronica"} <= ids("characters") and {"starting-town", "first-cave"} <= ids("locations"), "wiki characters and places")
check(next(e for e in pk["characters"] if e["id"] == "trina")["pitch"] == "raw/character-pitches/Pitch-Trina.md", "a pitch is matched to its wiki page")
check("lost-dog-quest" in ids("quests") and next(e for e in pk["quests"] if e["id"] == "lost-dog-quest")["pitch"].endswith("qp-trina-dog.md"), "a quest pitch is matched to its page")
check({"quest giver", "enemy", "townsperson"} <= set(pk["roles"]) and pk["roles"][0] == "protagonist", "roles: the usual ones first")
check(len(pk["items"]) > 0 and len(pk["tiles"]) >= 98 and any(t["place"] == "Stillbrook" for t in pk["tiles"]), "items and world-map tiles")
check(picklists.pitch_id("Pitch-Warrior-Skeleton") == "warrior-skeleton" and picklists.pitch_id("northwatch-pitch") == "northwatch", "pitch ids")

w = picklists.link_warnings("Giver", "[[Pitch-Trina]]", "characters", pk)
check(len(w) == 1 and "[[trina]]" in w[0], "a pitch file name link says which id to use")
check(picklists.link_warnings("Home", "[[starting-town]]", "locations", pk) == [], "a good link is fine")
check("isn't one of the locations" in picklists.link_warnings("Home", "[[trina]]", "locations", pk)[0], "a link of the wrong kind")
check("nothing called" in picklists.link_warnings("Home", "[[atlantis]]", "locations", pk)[0], "a link to nothing")

# Quest pitches
qf.load_template((VAULT / "templates" / "pitches" / "quest-pitch.md").read_text(encoding="utf-8"))
blank = qf.render(qf.parse((VAULT / "templates" / "pitches" / "quest-pitch.md").read_text(encoding="utf-8").replace("{{title}}", "Dog")))
check("_" not in blank and "**Giver:**" in blank and "**Steps to finish:**" in blank, "a quest pitch from the template")
check(qf.render(qf.parse(blank)) == blank, "a quest pitch is stable")
real = qf.parse((VAULT / "raw" / "quest-pitches" / "qp-trina-dog.md").read_text(encoding="utf-8"))
check(real["name"] == "Lost Dog", "braces in a hand-written title are dropped")
real.update(giver="[[trina]]", type="side", places="[[starting-town]], [[first-cave]]", people="[[trina]]", steps="under 150")
for s in real["sections"]:
    s["text"] = s["text"].replace("[[Pitch-Trina]]", "[[trina]]")
again = qf.parse(qf.render(real))
check((again["giver"], again["type"], again["places"], again["steps"]) == ("[[trina]]", "side", "[[starting-town]], [[first-cave]]", "under 150"), "quest fields kept")
check(qf.check(again, pk) == [], "a filled-in quest has no warnings (%s)" % qf.check(again, pk))
bad = dict(again, type="epic", steps="soon", reward_items="moon-rock", needs="[[nowhere-quest]]")
wb = " ".join(qf.check(bad, pk))
check("Type" in wb and "Steps to finish" in wb and "moon-rock" in wb and "nowhere-quest" in wb, "quest checks")

# Character pitch fields
ct = (VAULT / "templates" / "pitches" / "character-pitch.md").read_text(encoding="utf-8")
pf.load_template(ct)
d = pf.new_doc("Bob")
sec = {s["key"]: s for s in d["sections"]}
sec["who-are-they"]["fields"]["role"] = "merchant"
sec["where-do-they-live-and-who-do-they-belong-to"]["fields"].update(home="[[starting-town]]", faction="[[iron-pact]]")
sec["their-day-the-loop"]["rows"] = [{"step": "0", "place": "[[starting-town]]", "doing": "opens the shop"}, {"step": "300", "place": "[[first-cave]]", "doing": ""}]
sec["their-day-the-loop"]["text"] = "Rough notes stay."
sec["relationships"]["rows"] = [{"who": "[[trina]]", "how": "her uncle"}]
md = pf.render(d)
check("**Role:** merchant" in md and "**Home:** [[starting-town]]" in md and "- Step 0: [[starting-town]] — opens the shop" in md and "- Step 300: [[first-cave]]\n" in md and "- [[trina]]: her uncle" in md, "fields and rows are written")
d2 = pf.parse(md)
s2 = {s["key"]: s for s in d2["sections"]}
check(pf.render(d2) == md and s2["their-day-the-loop"]["rows"][1]["place"] == "[[first-cave]]" and s2["their-day-the-loop"]["text"] == "Rough notes stay.", "and read back")
w = pf.check(d2, pk)
check(any("iron-pact" in x for x in w) and not any("starting-town" in x for x in w), "a faction with no page yet is flagged, a real home isn't")
s2["their-day-the-loop"]["rows"].reverse()
check(any("step order" in x for x in pf.check(d2, pk)), "schedule rows out of order")
for f in sorted((VAULT / "raw" / "character-pitches").rglob("*.md")):
    r = pf.render(pf.parse(f.read_text(encoding="utf-8")))
    check(pf.render(pf.parse(r)) == r, "%s is stable" % f.name)
blank_c = pf.render(pf.parse(ct.replace("{{title}}", "Bob")))
check("**Role:**" not in blank_c and "Home and faction" not in blank_c, "the character template's new lines read as empty fields and hints")

print("%d failure(s)" % fails)
