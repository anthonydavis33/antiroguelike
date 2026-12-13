"""Quest pitches (raw/quest-pitches/*.md, templates/pitches/quest-pitch.md). A few lines
are boxes in the editor, matching the wiki quest page's frontmatter so an ingest is a
straight copy: **Giver:** (giver), **Type:** (quest_type), **Places:** (locations),
**People:** (characters_involved), **Needs:** (prerequisites), **Reward items:**
(rewards), **Steps to finish:** (step_estimate). See simple_pitch.py."""

import re

from simple_pitch import Kind

TYPES = ["main", "side", "tutorial"]
KIND = Kind("Quest pitch", [
    ("giver", "Giver", "The hook"),
    ("type", "Type", "Main, side, or tutorial?"),
    ("places", "Places", "Who and where"),
    ("people", "People", "Who and where"),
    ("needs", "Needs", "Requirements"),
    ("reward_items", "Reward items", "Rewards"),
    ("steps", "Steps to finish", "Fitting it into one loop"),
], [
    "The hook", "Main, side, or tutorial?", "Steps", "Who and where", "Requirements", "Rewards",
    "Fitting it into one loop", "How it can fail", "What carries over", "Connection to broken time",
    "Anything else",
])
load_template = KIND.load_template
template_info = KIND.template_info
render = KIND.render
new_doc = KIND.new_doc


def parse(text, keep_hints=False):
    doc = KIND.parse(text, keep_hints)
    # Hand-written titles sometimes keep the template's braces: "{{Lost Dog}}".
    m = re.match(r"^\{\{(.*)\}\}$", doc["name"])
    if m:
        doc["name"] = m.group(1).strip()
    return doc


def split(value):
    return [v.strip() for v in str(value or "").split(",") if v.strip()]


def check(doc, pk=None):
    from picklists import link_warnings
    w = []
    if not (doc.get("name") or "").strip():
        w.append("Give the quest a name.")
    if not (doc.get("giver") or "").strip():
        w.append("Giver: who gives it? Pick them from the list.")
    t = (doc.get("type") or "").strip()
    if t and t not in TYPES:
        w.append("Type: main, side or tutorial.")
    s = (doc.get("steps") or "").strip()
    if s and not re.fullmatch(r"(under |about |~)?\d+", s):
        w.append("Steps to finish: a number, e.g. 150 or \"under 150\".")
    if pk:
        w += link_warnings("Giver", doc.get("giver"), "characters", pk)
        w += link_warnings("Places", doc.get("places"), "locations", pk)
        w += link_warnings("People", doc.get("people"), "characters", pk)
        w += link_warnings("Needs", doc.get("needs"), "quests", pk)
        items = {i["id"] for i in pk.get("items", [])}
        for it in split(doc.get("reward_items")):
            if it not in items:
                w.append("Reward items: %s isn't an item in the game yet (make it in the Items tab, or say it in the text)." % it)
        for sec in doc.get("sections", []):
            w += link_warnings(sec["heading"], sec.get("text"), "any", {**pk, "any": [e for k in ("characters", "locations", "factions", "quests", "events") for e in pk.get(k, [])]})
    return w
