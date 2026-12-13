"""Location pitches (raw/Locations/*.md, templates/pitches/location-pitch.md). Three lines
are boxes in the editor: **Kind:** under "What is it?", **Region:** and **World-map tile:**
under "Where is it?". See simple_pitch.py."""

import re

from simple_pitch import Kind

KINDS = ["town", "dungeon", "wilds", "building", "room", "landmark", "region"]
KIND = Kind("Location pitch", [("kind", "Kind", "What is it?"), ("region", "Region", "Where is it?"),
                               ("tile", "World-map tile", "Where is it?")], [
    "What is it?", "Where is it?", "Layout", "Who is here, and when?", "Points of interest", "Danger",
    "The loop", "What can the player learn here over loops?", "Look and feel", "History and lore",
    "Quests", "Anything else",
])
load_template = KIND.load_template
template_info = KIND.template_info
parse = KIND.parse
render = KIND.render
new_doc = KIND.new_doc


def check(doc, pk=None):
    w = []
    if not (doc.get("name") or "").strip():
        w.append("Give the place a name.")
    tile = (doc.get("tile") or "").strip()
    if tile and not re.match(r"^\(?\s*-?\d+\s*,\s*-?\d+\s*\)?$", tile):
        w.append("World-map tile: two numbers, x, y (e.g. 4, 2).")
    region = (doc.get("region") or "").strip()
    if region and not region.startswith("[["):
        w.append("Region: pick a place from the list, so it links to its wiki page.")
    if pk:
        from picklists import link_warnings
        w += link_warnings("Region", region, "locations", pk)
        m = re.match(r"^\(?\s*(-?\d+)\s*,\s*(-?\d+)\s*\)?$", tile)
        if m and pk.get("tiles"):
            t = next((t for t in pk["tiles"] if (t["x"], t["y"]) == (int(m.group(1)), int(m.group(2)))), None)
            if not t:
                w.append("World-map tile %s, %s isn't on the map yet: paint it in the World tab." % m.groups())
            elif t["place"] and t["place"].lower() != (doc.get("name") or "").strip().lower():
                w.append("World-map tile %s, %s is already %s." % (m.group(1), m.group(2), t["place"]))
    look = next((s["text"] for s in doc.get("sections", []) if s["heading"].lower().startswith("look")), "")
    if not look.strip():
        w.append("Look and feel is empty: it becomes the tileset prompt, so a few concrete words help.")
    return w
