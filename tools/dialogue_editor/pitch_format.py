"""Read and write character pitches (raw/character-pitches/*.md), the same markdown as
templates/pitches/character-pitch.md, so files written by hand and in the editor are
interchangeable.

A pitch is a title and "## " sections. Two sections have parts the editor shows as
fields:
- "What do they look like?": a free description, then **Base:**, **Parts that can
  vary:** (one "- Slot: a | b (note) | c" line per slot) and **Never:**.
- "Combat": free text, then **Numbers:** ("- HP: 8" lines).
Anything the editor doesn't recognise stays in the section's free text, so nothing in a
hand-written file is lost.
"""

import re

LOOK, COMBAT = "look", "combat"

# The numbers box under Combat, in order. Each: (key, label written in the file, hint).
NUMBERS = [
    ("hp", "HP", "8"),
    ("attack", "Attack", "rusty sword"),
    ("damage", "Damage", "2"),
    ("damage_type", "Damage type", "slashing"),
    ("range", "Range", "1 = melee; a bow is 5"),
    ("defence", "Defence", "1"),
    ("dodge", "Dodge %", "5"),
    ("crit", "Crit %", "5"),
    ("vision", "Sees (cells)", "6"),
    ("weak", "Weak to", "bludgeoning"),
    ("immune", "Immune to", "fire"),
    ("drops", "Drops", "bone-club, 3 gold"),
]
# Plain sections with boxes in the editor, written as "**Label:** value" lines at the top
# of the section, matching the wiki character page's frontmatter (role, home_location,
# faction), so an ingest copies them.
SEC_FIELDS = {
    "who-are-they": [("role", "Role")],
    "where-do-they-live-and-who-do-they-belong-to": [("home", "Home"), ("faction", "Faction")],
}
# Plain sections with rows: their day ("- Step 0: [[place]] — what they do", the wiki
# schedule) and relationships ("- [[someone]]: how they feel", the wiki relationships).
SCHEDULE, RELATIONS = "their-day-the-loop", "relationships"
_SCHED_RE = re.compile(r"^\s*[-*]\s*Step\s+(\d+)\s*:\s*(\[\[[^\]]+\]\])?\s*(?:(?:—|–|-{1,2})\s*)?(.*?)\s*$", re.I)
_REL_RE = re.compile(r"^\s*[-*]\s*(\[\[[^\]]+\]\])\s*:?\s*(.*?)\s*$")
_NUM_BY_LABEL = {re.sub(r"[^a-z]", "", label.lower()): key for key, label, _ in NUMBERS}

DEFAULT_SECTIONS = [
    "Who are they?",
    "Where do they live, and who do they belong to?",
    "What do they look like?",
    "Personality and voice",
    "Their day (the loop)",
    "What can the player learn about them over loops?",
    "Combat (if they fight)",
    "Relationships",
    "Connection to broken time",
    "Story arc",
    "Route Paste",
    "Anything else",
]

_template = {"sections": list(DEFAULT_SECTIONS), "prompts": {}, "hints": set()}


def section_key(heading):
    h = heading.strip().lower()
    if h.startswith("what do they look like"):
        return LOOK
    if h.startswith("combat"):
        return COMBAT
    return re.sub(r"[^a-z0-9]+", "-", h).strip("-")


def _norm(s):
    return re.sub(r"\s+", " ", s.strip())


def _paragraphs(lines):
    paras, cur = [], []
    for line in lines:
        if line.strip():
            cur.append(line)
        elif cur:
            paras.append(cur)
            cur = []
    if cur:
        paras.append(cur)
    return paras


def load_template(text):
    """Use the template's section list and remember its hint paragraphs, so a pitch
    copied from it reads clean and the editor can show each section's hint."""
    sections, prompts, hints = [], {}, set()
    body, current = {None: []}, None
    for raw in text.replace("\r\n", "\n").split("\n"):
        if raw.startswith("## "):
            current = raw[3:].strip()
            sections.append(current)
            body[current] = []
            continue
        body[current].append(raw)
    for sec, lines in body.items():
        for para in _paragraphs(lines):
            t = _norm(" ".join(para))
            if t.startswith("_") or t.startswith(">"):
                hints.add(t)
                if sec and t.startswith("_"):
                    prompts.setdefault(section_key(sec), []).append(t.strip("_").strip())
    if sections:
        _template.update(sections=sections, prompts=prompts, hints=hints)


def _drop_hints(lines):
    """The lines without the template's hint paragraphs."""
    out = []
    for para in _paragraphs(lines):
        if _norm(" ".join(para)) not in _template["hints"]:
            out += para + [""]
    return out


def template_info():
    return {"sections": [{"heading": h, "key": section_key(h), "hint": " ".join(_template["prompts"].get(section_key(h), []))}
                         for h in _template["sections"]],
            "numbers": [{"key": k, "label": l, "hint": h} for k, l, h in NUMBERS]}


# --- reading -------------------------------------------------------------------------

def _header(line):
    """("base"|"parts"|"never"|"numbers", rest of the line) for a sub-heading like
    "**Base** (every one): bones" or "Never: capes"; else None."""
    plain = line.replace("**", "").strip()
    m = re.match(r"(Base|Parts that can vary|Parts|Never|Numbers)\b", plain, re.I)
    if not m:
        return None
    depth, colon = 0, -1
    for i, c in enumerate(plain):
        if c == "(":
            depth += 1
        elif c == ")":
            depth -= 1
        elif c == ":" and depth == 0:
            colon = i
            break
    if colon < 0:
        return None
    word = m.group(1).lower()
    kind = {"parts that can vary": "parts"}.get(word, word)
    return kind, plain[colon + 1:].strip()


def _split_option(text):
    """"ragged pants (dropable +0 armor)" -> {"name": "ragged pants", "note": "dropable +0 armor"}"""
    t = text.strip()
    m = re.match(r"^(.*?)\s*\((.*)\)\s*$", t)
    if m and m.group(1):
        return {"name": m.group(1).strip(), "note": m.group(2).strip()}
    return {"name": t, "note": ""}


def _clean(lines):
    text = "\n".join(lines).strip("\n")
    return re.sub(r"\n{3,}", "\n\n", text).rstrip()


def _parse_look(body):
    look = {"description": [], "base": [], "parts": [], "never": []}
    current = "description"
    for raw in body:
        line = raw.rstrip()
        hd = _header(line.strip())
        if hd and hd[0] in ("base", "parts", "never"):
            current = hd[0]
            if hd[1] and current != "parts":
                look[current].append(hd[1])
            continue
        if current == "parts":
            m = re.match(r"^\s*[-*]\s*([^:|]+):\s*(.+)$", line)
            if m:
                opts = [_split_option(o) for o in m.group(2).split("|") if o.strip()]
                look["parts"].append({"slot": m.group(1).strip(), "options": opts})
                continue
            if not line.strip():
                continue
            current = "description"
        look[current].append(line)
    return {"description": _clean(look["description"]), "base": _clean(look["base"]),
            "parts": look["parts"], "never": _clean(look["never"])}


def _parse_combat(body):
    text, numbers, in_numbers = [], {}, False
    for raw in body:
        line = raw.rstrip()
        hd = _header(line.strip())
        if hd and hd[0] == "numbers":
            in_numbers = True
            continue
        if in_numbers:
            m = re.match(r"^\s*[-*]\s*([^:]+):\s*(.*)$", line)
            key = _NUM_BY_LABEL.get(re.sub(r"[^a-z]", "", m.group(1).lower())) if m else None
            if key:
                numbers[key] = m.group(2).strip()
                continue
            if not line.strip():
                continue
            in_numbers = False
        text.append(line)
    return {"text": _clean(text), "numbers": numbers}


def _parse_plain(key, body):
    fields = {k: "" for k, _ in SEC_FIELDS.get(key, [])}
    labels = {label.lower(): k for k, label in SEC_FIELDS.get(key, [])}
    rows, text = [], []
    for raw in body:
        line = raw.rstrip()
        m = re.match(r"^\*\*([^*:]+):\*\*[ \t]*(.*?)[ \t]*$", line.strip())
        if m and m.group(1).strip().lower() in labels and not fields[labels[m.group(1).strip().lower()]]:
            fields[labels[m.group(1).strip().lower()]] = m.group(2)
            continue
        if key == SCHEDULE:
            m = _SCHED_RE.match(line)
            if m:
                rows.append({"step": m.group(1), "place": m.group(2) or "", "doing": m.group(3)})
                continue
        if key == RELATIONS:
            m = _REL_RE.match(line)
            if m:
                rows.append({"who": m.group(1), "how": m.group(2)})
                continue
        text.append(line)
    sec = {"text": _clean(text)}
    if key in SEC_FIELDS:
        sec["fields"] = fields
    if key in (SCHEDULE, RELATIONS):
        sec["rows"] = rows
    return sec


def parse(text):
    """{"name", "braces", "preamble", "sections": [{heading, key, present, ...}]}"""
    lines = text.replace("\r\n", "\n").split("\n")
    name, braces, preamble = "", False, []
    sections, cur = [], None
    for raw in lines:
        if raw.startswith("# ") and not sections and cur is None and not name:
            t = raw[2:].strip()
            t = re.sub(r"^Character pitch:\s*", "", t, flags=re.I)
            braces = t.startswith("{{") and t.endswith("}}")
            name = t[2:-2].strip() if braces else t
            continue
        if raw.startswith("## "):
            cur = {"heading": raw[3:].strip(), "body": []}
            sections.append(cur)
            continue
        (cur["body"] if cur else preamble).append(raw)
    preamble = _drop_hints(preamble)
    out = []
    for s in sections:
        s["body"] = _drop_hints(s["body"])
        key = section_key(s["heading"])
        sec = {"heading": s["heading"], "key": key, "present": True}
        if key == LOOK:
            sec.update(_parse_look(s["body"]))
        elif key == COMBAT:
            sec.update(_parse_combat(s["body"]))
        else:
            sec.update(_parse_plain(key, s["body"]))
        out.append(sec)
    # Sections from the template the file doesn't have, at their template position.
    have = {s["key"] for s in out}
    for i, h in enumerate(_template["sections"]):
        k = section_key(h)
        if k in have:
            continue
        before = [section_key(x) for x in _template["sections"][:i]]
        pos = 0
        for j, s in enumerate(out):
            if s["key"] in before:
                pos = j + 1
        out.insert(pos, empty_section(h, present=False))
        have.add(k)
    return {"name": name, "braces": braces, "preamble": _clean(preamble), "sections": out}


def empty_section(heading, present=True):
    key = section_key(heading)
    sec = {"heading": heading, "key": key, "present": present}
    if key == LOOK:
        sec.update(description="", base="", parts=[], never="")
    elif key == COMBAT:
        sec.update(text="", numbers={})
    else:
        sec.update(_parse_plain(key, []))
    return sec


def new_doc(name):
    return {"name": name, "braces": False, "preamble": "",
            "sections": [empty_section(h) for h in _template["sections"]]}


# --- writing -------------------------------------------------------------------------

def _option_text(o):
    name = (o.get("name") or "").strip()
    note = (o.get("note") or "").strip()
    return "%s (%s)" % (name, note) if note else name


def _body(sec):
    if sec["key"] == LOOK:
        parts = []
        if sec.get("description", "").strip():
            parts.append(sec["description"].strip())
        if sec.get("base", "").strip():
            parts.append("**Base:** " + sec["base"].strip())
        rows = [p for p in sec.get("parts") or [] if (p.get("slot") or "").strip()]
        if rows:
            parts.append("**Parts that can vary:**\n" + "\n".join(
                "- %s: %s" % (p["slot"].strip(), " | ".join(_option_text(o) for o in p.get("options") or [] if (o.get("name") or "").strip()))
                for p in rows))
        if sec.get("never", "").strip():
            parts.append("**Never:** " + sec["never"].strip())
        return "\n\n".join(parts)
    if sec["key"] == COMBAT:
        parts = []
        if sec.get("text", "").strip():
            parts.append(sec["text"].strip())
        nums = sec.get("numbers") or {}
        rows = ["- %s: %s" % (label, str(nums[k]).strip()) for k, label, _ in NUMBERS if str(nums.get(k, "")).strip()]
        if rows:
            parts.append("**Numbers:**\n" + "\n".join(rows))
        return "\n\n".join(parts)
    parts = []
    lines = ["**%s:** %s" % (label, str((sec.get("fields") or {}).get(k, "")).strip())
             for k, label in SEC_FIELDS.get(sec["key"], []) if str((sec.get("fields") or {}).get(k, "")).strip()]
    if lines:
        parts.append("\n".join(lines))
    if sec["key"] == SCHEDULE:
        rows = ["- Step %s: %s" % (str(r.get("step", "")).strip() or "0",
                                    " — ".join(x for x in ((r.get("place") or "").strip(), (r.get("doing") or "").strip()) if x))
                for r in sec.get("rows") or [] if (r.get("place") or "").strip() or (r.get("doing") or "").strip()]
        if rows:
            parts.append("\n".join(rows))
    if sec["key"] == RELATIONS:
        rows = ["- %s: %s" % (r["who"].strip(), (r.get("how") or "").strip()) for r in sec.get("rows") or [] if (r.get("who") or "").strip()]
        if rows:
            parts.append("\n".join(r.rstrip(": ").rstrip() if r.endswith(": ") else r for r in rows))
    if (sec.get("text") or "").strip():
        parts.append(sec["text"].strip())
    return "\n\n".join(parts)


def render(doc):
    name = (doc.get("name") or "").strip()
    title = "{{%s}}" % name if doc.get("braces") else name
    out = ["# Character pitch: %s" % title, ""]
    if (doc.get("preamble") or "").strip():
        out += [doc["preamble"].strip(), ""]
    for sec in doc.get("sections") or []:
        body = _body(sec)
        if not body and not sec.get("present"):
            continue
        out.append("## " + sec["heading"])
        if body:
            out.append(body)
        out.append("")
    return "\n".join(out).rstrip() + "\n"


# --- checks --------------------------------------------------------------------------

def check(doc, pk=None):
    w = []
    if not (doc.get("name") or "").strip():
        w.append("Give them a name.")
    secs = {s["key"]: s for s in doc.get("sections") or []}
    look = secs.get(LOOK)
    if look and not (look.get("base") or "").strip() and not (look.get("description") or "").strip():
        w.append("Nothing under how they look yet; that becomes the art prompt.")
    if look:
        seen = set()
        for p in look.get("parts") or []:
            slot = (p.get("slot") or "").strip()
            opts = [o for o in p.get("options") or [] if (o.get("name") or "").strip()]
            if not slot:
                if opts:
                    w.append("A part has options but no slot name.")
                continue
            if slot.lower() in seen:
                w.append("Two parts are called \"%s\"." % slot)
            seen.add(slot.lower())
            if len(opts) < 2:
                w.append("%s has only %d option; give it at least two (the first is the default)." % (slot, len(opts)))
            if any("|" in (o.get("name") or "") + (o.get("note") or "") for o in opts):
                w.append("%s: an option has a | in it, which splits options. Take it out." % slot)
    day = secs.get(SCHEDULE)
    if day:
        steps = [r.get("step") for r in day.get("rows") or [] if (r.get("place") or r.get("doing"))]
        if any(not str(x).strip().isdigit() for x in steps):
            w.append("Their day: each row's step is a whole number (0 = the start of the day).")
        elif [int(x) for x in steps] != sorted(int(x) for x in steps):
            w.append("Their day: put the rows in step order.")
    if pk:
        from picklists import link_warnings
        f = lambda k, n: str(((secs.get(k) or {}).get("fields") or {}).get(n, ""))
        w += link_warnings("Home", f("where-do-they-live-and-who-do-they-belong-to", "home"), "locations", pk)
        w += link_warnings("Faction", f("where-do-they-live-and-who-do-they-belong-to", "faction"), "factions", pk)
        for r in (day or {}).get("rows") or []:
            w += link_warnings("Their day", r.get("place"), "locations", pk)
        for r in (secs.get(RELATIONS) or {}).get("rows") or []:
            w += link_warnings("Relationships", r.get("who"), "characters", pk)
        role = f("who-are-they", "role").strip()
        if role and role not in pk.get("roles", []):
            w.append("Role: \"%s\" is new (fine if you mean it; the usual ones are in the list)." % role)
        anyk = {**pk, "any": [e for k in ("characters", "locations", "factions", "quests", "events") for e in pk.get(k, [])]}
        for sec in doc.get("sections") or []:
            for key in ("text", "description", "base", "never"):
                w += link_warnings(sec["heading"], sec.get(key), "any", anyk)
    combat = secs.get(COMBAT)
    if combat:
        nums = combat.get("numbers") or {}
        for k, label, _ in NUMBERS:
            v = str(nums.get(k, "")).strip()
            if k in ("hp", "damage", "defence", "dodge", "crit", "vision", "range") and v and not re.fullmatch(r"-?\d+%?", v):
                w.append("%s should be a number (it's \"%s\"). Rough is fine; notes can go in the text above." % (label, v))
    return w
