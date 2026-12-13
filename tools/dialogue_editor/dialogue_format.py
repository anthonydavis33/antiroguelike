"""Read and write dialogue pitch files (templates/pitches/dialogue-pitch.md format).

A file becomes a plain dict the editor page can work with, and back. Anything the
reader doesn't understand is kept as text (a "note", or a "custom" tag), so saving
a file never loses what someone wrote by hand.

Document:
  {"title", "intro", "sections": [{"key", "heading", "text"}],
   "convo": {"options": [option...], "intro"},
   "lines": [line...]}
line:    {"id", "speakers": [{"name", "text", "quoted"}], "options": [option...],
          "choices": [choice...], "notes": [str]}
choice:  {"text", "kind": "say"|"action"|"other", "target", "options": [option...], "notes": [str]}
option:  {"key", "value"}  value depends on the key's type (see tags.OPTIONS):
          req -> expression, effects -> [term], variants -> [{"when", "text"}],
          check -> {"stat", "n", "fail"} or str, starts -> [term], others -> str
expression: {"terms": [term], "ops": ["and"|"or"]}  or  {"raw": str}
term:    {"tag": id or None, "not": bool, "values": {...}, "text": str (when tag is None)}
"""

import re

from tags import FIELD_TYPES, OPTION_KEYS, OPTIONS, match, render

OPTION_TYPE = {o["key"]: o["type"] for o in OPTIONS}

SECTIONS = [
    ("who", "Who and where"),
    ("how", "How it starts"),
    ("reqs", "Requirements to start it"),
    ("convo", "The conversation"),
    ("unlocks", "What it unlocks"),
    ("carries", "What carries over to the next loop"),
    ("steps", "Steps"),
    ("wrong", "If it goes wrong"),
    ("else", "Anything else"),
]
HEADING_KEY = {h.lower(): k for k, h in SECTIONS}
CONVO_SECTION_OPTIONS = {"how": ["starts"], "reqs": ["requires", "once", "ends if", "interrupt"]}

# Template prompts (italic hints and the > notes at the top) are dropped when reading.
_template_prompts = set()


def load_template_prompts(template_text):
    """Remember the template's hint paragraphs so files copied from it read clean."""
    _template_prompts.clear()
    # Headings sit right above their hint with no blank line, so take them out first.
    text = re.sub(r"^#.*$", "\n", template_text.replace("\r\n", "\n"), flags=re.M)
    for para in _paragraphs(text):
        p = para.strip()
        if p.startswith("_") or p.startswith(">") or p.startswith("- _"):
            _template_prompts.add(_norm(p))


def _norm(s):
    return re.sub(r"\s+", " ", s.strip())


def _paragraphs(text):
    return [p for p in re.split(r"\n\s*\n", text) if p.strip()]


def _drop_prompts(text):
    keep = [p for p in _paragraphs(text) if _norm(p) not in _template_prompts]
    return "\n\n".join(p.strip("\n") for p in keep).strip()


# --- Expressions ----------------------------------------------------------------

def _split_top(text, seps):
    """Split on any of `seps` outside [[ ]], quotes, < > and brackets. Returns (pieces, separators)."""
    pieces, found, buf, depth, quote, i = [], [], "", 0, False, 0
    while i < len(text):
        c = text[i]
        if c == '"':
            quote = not quote
        elif not quote and c in "[(<":
            depth += 1
        elif not quote and c in "])>":
            depth = max(0, depth - 1)
        if depth == 0 and not quote:
            hit = next((s for s in seps if text.startswith(s, i)), None)
            if hit:
                pieces.append(buf)
                found.append(hit)
                buf = ""
                i += len(hit)
                continue
        buf += c
        i += 1
    pieces.append(buf)
    return pieces, found


def _unticks(s):
    s = s.strip()
    # `a`, `b` style: drop all backticks.
    return s.replace("`", "").strip()


def parse_term(text, kind):
    text = _unticks(text)
    neg = False
    if text.startswith("not "):
        neg, text = True, text[4:].strip()
    tag, values = match(text, kind)
    if tag:
        return {"tag": tag, "not": neg, "values": values}
    return {"tag": None, "not": neg, "values": {}, "text": text}


def render_term(term):
    s = render(term["tag"], term.get("values", {})) if term.get("tag") else term.get("text", "")
    return ("not " + s) if term.get("not") else s


def parse_expr(text):
    text = _unticks(text)
    if not text:
        return {"terms": [], "ops": []}
    if "(" in text:
        return {"raw": text}
    pieces, seps = _split_top(text, [" and ", " or "])
    return {"terms": [parse_term(p, "req") for p in pieces], "ops": [s.strip() for s in seps]}


def render_expr(expr):
    if "raw" in expr:
        return expr["raw"]
    out = ""
    ops = expr.get("ops", [])
    for i, t in enumerate(expr.get("terms", [])):
        s = render_term(t).strip()
        if not s or s == "not":
            continue
        if out:
            out += " %s " % (ops[i - 1] if 0 < i <= len(ops) else "and")
        out += s
    return out


def parse_effects(text):
    pieces, _ = _split_top(_unticks(text), [", "])
    return [parse_term(p, "effect") for p in pieces if p.strip()]


def parse_starts(text):
    pieces, _ = _split_top(_unticks(text), [", "])
    return [parse_term(p, "start") for p in pieces if p.strip()]


# --- Options --------------------------------------------------------------------

_OPT_RE = re.compile(r"^\*\*([^*:]+):\*\*\s*(.*)$")


def parse_option(key, value):
    key = key.strip().lower()
    typ = OPTION_TYPE.get(key, "text")
    if typ == "req":
        return {"key": key, "value": parse_expr(value)}
    if typ == "effects":
        return {"key": key, "value": parse_effects(value)}
    if typ == "starts":
        return {"key": key, "value": parse_starts(value)}
    if typ == "variants":
        return {"key": key, "value": []}
    if typ == "check":
        m = re.match(r"^(\w+)\s+(\d+)(?:,\s*fail\s*->\s*`?([\w-]+)`?)?$", _unticks(value))
        if m:
            return {"key": key, "value": {"stat": m.group(1), "n": m.group(2), "fail": m.group(3) or ""}}
        return {"key": key, "value": _unticks(value)}
    return {"key": key, "value": _unticks(value)}


def render_option(opt):
    """One option as a list of '**key:** value' rows (effects and starts may give several)."""
    key, typ, v = opt["key"], OPTION_TYPE.get(opt["key"], "text"), opt["value"]
    if typ == "req":
        return ["**%s:** %s" % (key, render_expr(v))]
    if typ == "effects":
        return ["**%s:** %s" % (key, render_term(t)) for t in v if render_term(t).strip()]
    if typ == "starts":
        return ["**%s:** %s" % (key, ", ".join(r for r in (render_term(t).strip() for t in v) if r))]
    if typ == "check" and isinstance(v, dict):
        s = "%s %s" % (v.get("stat", ""), v.get("n", ""))
        if v.get("fail"):
            s += ", fail -> %s" % v["fail"]
        return ["**%s:** %s" % (key, s)]
    if typ == "variants":
        return ["**%s:**" % key]
    return ["**%s:** %s" % (key, v)]


def _empty_option(opt):
    v = opt["value"]
    if isinstance(v, dict) and "terms" in v:
        return not render_expr(v).strip()
    if isinstance(v, list) and opt["key"] in ("effects", "starts"):
        return not any(render_term(t).strip() for t in v)
    if isinstance(v, list):
        return not v and opt["key"] not in ("by loop", "by step")
    return v in ("", None)


# --- Lines and choices -------------------------------------------------------------

_SPEAKER_RE = re.compile(r"^\*\*([^*]+?):\*\*\s*(.*)$")
_CHOICE_RE = re.compile(r"^(.*?)\s*->\s*`?([^`\s]+)`?\s*$")


def _parse_choice(body):
    m = _CHOICE_RE.match(body)
    if not m:
        return None
    text, target = m.group(1).strip(), m.group(2).strip()
    if len(text) >= 2 and text[0] == '"' and text[-1] == '"':
        kind, text = "say", text[1:-1]
    elif len(text) >= 2 and text[0] == "*" and text[-1] == "*" and not text.startswith("**"):
        kind, text = "action", text[1:-1]
    else:
        kind = "other"
    return {"text": text, "kind": kind, "target": target, "options": [], "notes": []}


def _parse_line_block(line_id, body):
    line = {"id": line_id, "speakers": [], "options": [], "choices": [], "notes": []}
    variants = None  # the option currently collecting "- 1: ..." items
    choice = None
    para = []

    def flush_para():
        if para:
            text = "\n".join(para).strip()
            if text and _norm(text) not in _template_prompts:
                line["notes"].append(text)
            para.clear()

    for raw in body.split("\n"):
        if not raw.strip():
            flush_para()
            continue
        indent = len(raw) - len(raw.lstrip(" \t").replace("\t", "  "))
        s = raw.strip()
        item = s[2:].strip() if s.startswith("- ") else None

        # Indented list items: variants, or a choice's options/notes.
        if item is not None and indent >= 2:
            if variants is not None and choice is None:
                m = re.match(r"^([^:]+):\s*(.*)$", item)
                if m:
                    t = m.group(2).strip()
                    if len(t) >= 2 and t[0] == '"' and t[-1] == '"':
                        t = t[1:-1]
                    variants["value"].append({"when": m.group(1).strip(), "text": t})
                    continue
            if choice is not None:
                om = _OPT_RE.match(item)
                if om and om.group(1).strip().lower() in OPTION_KEYS:
                    choice["options"].append(parse_option(om.group(1), om.group(2)))
                else:
                    choice["notes"].append(item)
                continue
        if item is not None:
            flush_para()
            om = _OPT_RE.match(item)
            if om and om.group(1).strip().lower() in OPTION_KEYS:
                opt = parse_option(om.group(1), om.group(2))
                line["options"].append(opt)
                variants = opt if OPTION_TYPE.get(opt["key"]) == "variants" else None
                choice = None
                continue
            c = _parse_choice(item)
            if c:
                line["choices"].append(c)
                choice, variants = c, None
                continue
            line["notes"].append(s)
            choice = variants = None
            continue

        # Plain rows.
        om = _OPT_RE.match(s)
        if om and om.group(1).strip().lower() in OPTION_KEYS:
            flush_para()
            opt = parse_option(om.group(1), om.group(2))
            line["options"].append(opt)
            variants = opt if OPTION_TYPE.get(opt["key"]) == "variants" else None
            choice = None
            continue
        sm = _SPEAKER_RE.match(s)
        if sm:
            flush_para()
            text = sm.group(2).strip()
            quoted = len(text) >= 2 and text[0] == '"' and text[-1] == '"'
            line["speakers"].append({"name": sm.group(1).strip(), "text": text[1:-1] if quoted else text,
                                     "quoted": quoted or text == ""})
            choice = variants = None
            continue
        choice = variants = None
        para.append(s)
    flush_para()
    return line


GATE_KEYS = ("requires", "once", "priority")


def _render_line(line):
    out = ["### %s" % line["id"]]
    opts = [o for o in line["options"] if not _empty_option(o)]
    for o in opts:
        if o["key"] in GATE_KEYS:
            out += render_option(o)
    for sp in line["speakers"]:
        text = sp.get("text", "")
        if sp.get("quoted", True) and text:
            text = '"%s"' % text
        out.append(("**%s:** %s" % (sp.get("name", "").strip() or "NPC", text)).rstrip())
    for o in opts:
        if o["key"] in GATE_KEYS:
            continue
        out += render_option(o)
        if OPTION_TYPE.get(o["key"]) == "variants":
            for v in o["value"]:
                out.append('  - %s: "%s"' % (v.get("when", ""), v.get("text", "")))
    for c in line["choices"]:
        text = c.get("text", "")
        if c.get("kind") == "say":
            text = '"%s"' % text
        elif c.get("kind") == "action":
            text = "*%s*" % text
        out.append("- %s -> %s" % (text, c.get("target") or "end"))
        for o in c.get("options", []):
            if not _empty_option(o):
                out += ["  - " + r for r in render_option(o)]
        for n in c.get("notes", []):
            out.append("  - " + n)
    for n in line["notes"]:
        out.append("")
        out.append(n)
    return "\n".join(out)


# --- Whole files ---------------------------------------------------------------------

def parse(text):
    text = text.replace("\r\n", "\n")
    # The template's reference table at the bottom is not part of a conversation.
    cut = re.search(r"\n---+\s*\n+## Requirement words", text)
    if cut:
        text = text[:cut.start()]
    doc = {"title": "", "intro": "", "sections": [], "convo": {"options": [], "intro": ""}, "lines": []}
    m = re.search(r"^# (.*)$", text, re.M)
    if m:
        doc["title"] = re.sub(r"^Dialogue pitch:\s*", "", m.group(1)).strip()
        text = text[m.end():]
    chunks = re.split(r"^## (.*)$", text, flags=re.M)
    doc["intro"] = _drop_prompts(chunks[0])
    for i in range(1, len(chunks), 2):
        heading, body = chunks[i].strip(), chunks[i + 1]
        key = HEADING_KEY.get(heading.lower(), "")
        if key == "convo":
            parts = re.split(r"^### (.*)$", body, flags=re.M)
            doc["convo"]["intro"] = _drop_prompts(parts[0])
            for j in range(1, len(parts), 2):
                doc["lines"].append(_parse_line_block(parts[j].strip(), parts[j + 1]))
            continue
        keep = []
        for para in _paragraphs(body):
            rows = para.strip().split("\n")
            rest = []
            for r in rows:
                om = _OPT_RE.match(r.strip())
                k = om.group(1).strip().lower() if om else ""
                if key in CONVO_SECTION_OPTIONS and k in CONVO_SECTION_OPTIONS[key]:
                    doc["convo"]["options"].append(parse_option(k, om.group(2)))
                elif key == "how" and re.match(r"^`?starts:", r.strip()):
                    doc["convo"]["options"].append(parse_option("starts", r.strip().strip("`")[7:]))
                elif key == "reqs" and _is_requirement(r):
                    doc["convo"]["options"].append(parse_option("requires", r.strip()))
                else:
                    rest.append(r)
            if rest:
                keep.append("\n".join(rest))
        doc["sections"].append({"key": key or "extra", "heading": heading,
                                "text": _drop_prompts("\n\n".join(keep))})
    return doc


def _is_requirement(row):
    """A row in "Requirements to start it" written as tags (in backticks or not)."""
    r = row.strip()
    if re.fullmatch(r"`[^`]+`", r):
        return True
    e = parse_expr(r)
    return bool(e.get("terms")) and all(t.get("tag") for t in e["terms"])


def render_doc(doc):
    out = ["# Dialogue pitch: %s" % (doc.get("title") or "Untitled"), ""]
    if doc.get("intro"):
        out += [doc["intro"], ""]
    by_key = {}
    extras = []
    for s in doc.get("sections", []):
        if s["key"] in HEADING_KEY.values() and s["key"] != "extra":
            by_key[s["key"]] = s
        else:
            extras.append(s)
    convo_opts = [o for o in doc.get("convo", {}).get("options", []) if not _empty_option(o)]
    for key, heading in SECTIONS:
        out.append("## %s" % heading)
        if key == "convo":
            intro = doc.get("convo", {}).get("intro", "")
            if intro:
                out += [intro, ""]
            for line in doc.get("lines", []):
                out += [_render_line(line), ""]
            continue
        rows = []
        for o in convo_opts:
            if o["key"] in CONVO_SECTION_OPTIONS.get(key, []):
                rows += render_option(o)
        if rows:
            out += rows
        text = by_key.get(key, {}).get("text", "")
        if text:
            if rows:
                out.append("")
            out.append(text)
        out.append("")
    for s in extras:
        out += ["## %s" % s["heading"], s.get("text", ""), ""]
    return "\n".join(out).rstrip() + "\n"


def new_doc(title):
    return {"title": title, "intro": "", "sections": [{"key": k, "heading": h, "text": ""} for k, h in SECTIONS if k != "convo"],
            "convo": {"options": [], "intro": ""},
            "lines": [{"id": "start", "speakers": [{"name": "", "text": "", "quoted": True}], "options": [],
                       "choices": [], "notes": []}]}


# --- Checks -------------------------------------------------------------------------------

def _refs_in_expr(expr):
    for t in expr.get("terms", []) if isinstance(expr, dict) else []:
        yield t


def _all_terms(doc):
    """Every tag term in the document, with where it is."""
    def from_opts(opts, where):
        for o in opts:
            v = o["value"]
            if isinstance(v, dict) and "terms" in v:
                for t in v["terms"]:
                    yield t, where
            elif isinstance(v, list) and o["key"] in ("effects", "starts"):
                for t in v:
                    yield t, where
    yield from from_opts(doc.get("convo", {}).get("options", []), "conversation")
    for line in doc.get("lines", []):
        yield from from_opts(line["options"], "line %s" % line["id"])
        for i, c in enumerate(line["choices"]):
            yield from from_opts(c["options"], "line %s, choice %d" % (line["id"], i + 1))


def check(doc, index=None, pages=None):
    """Problems worth showing: broken targets and links, unreachable or duplicate lines."""
    warns = []
    ids = [l["id"] for l in doc.get("lines", [])]
    seen = set()
    for i in ids:
        if i in seen:
            warns.append("Two lines are called '%s'." % i)
        seen.add(i)
    if ids and "start" not in ids:
        warns.append("There's no line called 'start' (where the conversation begins).")
    reached = {"start"}
    for line in doc.get("lines", []):
        if any(o["key"] == "requires" for o in line["options"]):
            reached.add(line["id"])  # lines with their own requirement can open the conversation
        for c in line["choices"]:
            t = c.get("target") or "end"
            reached.add(t)
            if t not in ("end", "back") and t not in ids:
                warns.append("Line '%s': a choice goes to '%s', which doesn't exist." % (line["id"], t))
            for o in c["options"]:
                if o["key"] == "check" and isinstance(o["value"], dict) and o["value"].get("fail"):
                    f = o["value"]["fail"]
                    reached.add(f)
                    if f not in ("end", "back") and f not in ids:
                        warns.append("Line '%s': a check fails to '%s', which doesn't exist." % (line["id"], f))
    def check_opts(opts, where):
        for o in opts:
            typ, v = OPTION_TYPE.get(o["key"]), o["value"]
            if typ == "number" and not re.fullmatch(r"-?\d+", str(v).strip()):
                warns.append("%s: %s should be a whole number (got '%s')." % (where, o["key"], v))
            if typ == "steps" and not re.fullmatch(r"\d+|free", str(v).strip()):
                warns.append("%s: steps should be a number or 'free' (got '%s')." % (where, v))
    for line in doc.get("lines", []):
        check_opts(line["options"], "Line '%s'" % line["id"])
        for k, c in enumerate(line["choices"]):
            check_opts(c["options"], "Line '%s', choice %d" % (line["id"], k + 1))
    for i in ids:
        if i not in reached:
            warns.append("Nothing leads to line '%s'." % i)
    for t, where in _all_terms(doc):
        if t.get("tag") == "":
            warns.append("%s: a requirement or effect hasn't been picked yet (it's left out when saving)." % where.capitalize())
            continue
        if t.get("tag"):
            empty = [k for k, v in (t.get("values") or {}).items() if not str(v).strip()]
            if empty:
                warns.append("%s: '%s' still needs: %s." % (where.capitalize(), render_term(t).strip(), ", ".join(empty)))
        if t.get("tag") is None and t.get("text"):
            warns.append("%s: '%s' isn't a known tag (kept as written)." % (where.capitalize(), t["text"]))
        if pages is not None and t.get("tag"):
            kinds = {"npc": "character", "quest": "quest", "link": "page", "event": "world event"}
            for k, typ in FIELD_TYPES.get(t["tag"], {}).items():
                if typ in kinds:
                    v = (t.get("values") or {}).get(k, "")
                    page = re.sub(r"^\[\[|\]\]$", "", v).split("|")[0].strip()
                    if page and page not in pages.get(typ, set()):
                        warns.append("%s: [[%s]] isn't a %s in the wiki. Pick one from the list (or make its wiki page first)." % (where.capitalize(), page, kinds[typ]))
        ref = (t.get("values") or {}).get("ref")
        if ref and index is not None:
            m = re.match(r"^\[\[([^#\]|]+)(?:#([^\]|]+))?", ref)
            if m:
                f, l = m.group(1), m.group(2)
                if f not in index:
                    warns.append("%s: no dialogue file called '%s'." % (where.capitalize(), f))
                elif l and l not in index[f]:
                    warns.append("%s: '%s' has no line '%s'." % (where.capitalize(), f, l))
    return warns
