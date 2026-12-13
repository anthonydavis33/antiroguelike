"""World event pitches (raw/event-pitches/*.md, templates/pitches/event-pitch.md): **Step:**
under When and **Where:** under Where are boxes in the editor. See simple_pitch.py."""

from simple_pitch import Kind

KIND = Kind("Event pitch", [("step", "Step", "When"), ("where", "Where", "Where")], [
    "When", "Where", "What happens", "Who's involved", "What changes afterwards",
    "What the player loses", "Can the player stop or change it?",
    "How the player can find out about it beforehand", "What carries over between loops",
    "Connection to broken time", "Anything else",
])
load_template = KIND.load_template
template_info = KIND.template_info
parse = KIND.parse
render = KIND.render
new_doc = KIND.new_doc


def check(doc, pk=None):
    w = []
    if not (doc.get("name") or "").strip():
        w.append("Give the event a name.")
    step = str(doc.get("step", "")).strip()
    if not step:
        w.append("No step yet: it can't go on the timeline until it has one.")
    elif not step.isdigit():
        w.append("The step should be a whole number (e.g. 3000).")
    where = (doc.get("where") or "").strip()
    if where and not where.startswith("[["):
        w.append("Where: pick a place from the list, so it links to its wiki page.")
    if pk:
        from picklists import link_warnings
        w += link_warnings("Where", where, "locations", pk)
        anyk = {**pk, "any": [e for k in ("characters", "locations", "factions", "quests", "events") for e in pk.get(k, [])]}
        for sec in doc.get("sections", []):
            w += link_warnings(sec["heading"], sec.get("text"), "any", anyk)
    return w
