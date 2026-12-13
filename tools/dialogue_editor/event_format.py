"""Read and write world event pitches (raw/event-pitches/*.md), the same markdown as
templates/pitches/event-pitch.md, so files written by hand and in the editor are
interchangeable.

A pitch is "# Event pitch: <name>", an optional intro, then "## " sections. Two lines
are fields the editor shows as boxes: **Step:** (under When) and **Where:** (under Where).
The template's _italic hint_ lines are dropped from new pitches; everything else in a
section is kept as its text.
"""

import re

DEFAULT_SECTIONS = [
    "When", "Where", "What happens", "Who's involved", "What changes afterwards",
    "What the player loses", "Can the player stop or change it?",
    "How the player can find out about it beforehand", "What carries over between loops",
    "Connection to broken time", "Anything else",
]
_template = {"sections": list(DEFAULT_SECTIONS), "hints": {}, "intro": ""}
FIELD_RE = re.compile(r"^\*\*(Step|Where):\*\*[ \t]*(.*?)[ \t]*$")


def load_template(text):
    """Section order and hints from templates/pitches/event-pitch.md."""
    doc = parse(text, keep_hints=True)
    if doc["sections"]:
        _template["sections"] = [s["heading"] for s in doc["sections"]]
        _template["hints"] = {s["heading"]: s.get("hint", "") for s in doc["sections"]}
        _template["intro"] = doc["intro"]


def template_info():
    return {"sections": _template["sections"], "hints": _template["hints"]}


def parse(text, keep_hints=False):
    text = text.replace("\r\n", "\n")
    doc = {"name": "", "intro": "", "step": "", "where": "", "sections": []}
    cur = None
    intro = []
    for line in text.split("\n"):
        m = re.match(r"^# (?:Event pitch:\s*)?(.*)$", line)
        if m and not doc["name"] and cur is None and not line.startswith("##"):
            doc["name"] = m.group(1).strip()
            continue
        if line.startswith("## "):
            cur = {"heading": line[3:].strip(), "lines": []}
            doc["sections"].append(cur)
            continue
        f = FIELD_RE.match(line)
        if f and cur is not None:
            doc[f.group(1).lower()] = f.group(2)
            continue
        (cur["lines"] if cur is not None else intro).append(line)
    doc["intro"] = "\n".join(intro).strip("\n")
    if not keep_hints and doc["intro"] and doc["intro"] == _template["intro"]:
        doc["intro"] = ""  # the template's own note about copying it
    for s in doc["sections"]:
        lines = s.pop("lines")
        # _Italic_ hint paragraphs (they can run over several lines).
        blocks, kept, i = [], [], 0
        while i < len(lines):
            if lines[i].strip().startswith("_"):
                j = i
                while j < len(lines) and lines[j].strip() and not lines[j].strip().endswith("_"):
                    j += 1
                if j < len(lines) and lines[j].strip().endswith("_"):
                    blocks.append((i, j, " ".join(l.strip() for l in lines[i:j + 1]).strip("_")))
                    i = j + 1
                    continue
            i += 1
        tmpl_hint = _template["hints"].get(s["heading"], "")
        drop = set()
        for a, b, text in blocks:
            if keep_hints or (tmpl_hint and text in tmpl_hint):
                drop |= set(range(a, b + 1))
        if keep_hints:
            s["hint"] = " ".join(t for _, _, t in blocks)
        s["text"] = "\n".join(l for n, l in enumerate(lines) if n not in drop).strip("\n")
    return doc


def render(doc):
    out = ["# Event pitch: %s" % (doc.get("name") or "").strip(), ""]
    if (doc.get("intro") or "").strip():
        out += [doc["intro"].strip("\n"), ""]
    have = {s["heading"] for s in doc.get("sections", [])}
    sections = list(doc.get("sections", []))
    for h in ("When", "Where"):
        if h not in have:
            sections.insert(0 if h == "When" else 1, {"heading": h, "text": ""})
    for s in sections:
        out.append("## " + s["heading"])
        if s["heading"] == "When":
            out.append("**Step:** %s" % str(doc.get("step", "")).strip())
        elif s["heading"] == "Where":
            out.append("**Where:** %s" % (doc.get("where") or "").strip())
        text = (s.get("text") or "").strip("\n")
        if text:
            out.append(text)
        out.append("")
    return "\n".join(out).rstrip("\n") + "\n"


def new_doc(name):
    return {"name": name, "intro": "", "step": "", "where": "",
            "sections": [{"heading": h, "text": ""} for h in _template["sections"]]}


def check(doc):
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
    return w
