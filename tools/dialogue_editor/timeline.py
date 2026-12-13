"""Timeline tab: everything that happens at a step of the day, in one picture.

Reads (nothing here is new data; it's gathered from the files that already exist):
  - NPC routes (Game/anti-roguelike/data/routes/<area>__<npc>.tres, drawn with the
    Route Editor): where each one waits and walks at each step, and the notes on it.
  - Conversations (the dialogue pitches, plus the game's placeholders): who has them,
    and their "step from–to" window, if any. Without one they can happen any time.
  - Quests: which conversations start, move or end each one (their effects), and
    which ones need a quest state (their requirements), so a quest is a chain of beats.
  - The day: the step budget (TurnManager.step_budget), and when the demons reach
    each area after the catastrophe (data/world/maw_front.tres).
  - World events (wiki/events/*.md, from raw/event-pitches/): things that happen at a
    fixed step whatever the player does (bandits take the town at step 3000), and the
    conversations tied to them with `before event [[x]]` / `after event [[x]]`.

Writes (dragging on the timeline), always as small text edits that keep the rest of
the file as it is:
  - a conversation's or line's `step from–to` requirement (added, moved, resized or
    removed) in its dialogue pitch, then re-exports the game's dialogue.json;
  - a route note's step, and the length of a wait on a route (cells repeated in the
    route file; everything after it moves along);
  - a world event's step, in its wiki page (`step:`) and in its pitch (`**Step:**`).
Every write records the old text so it can be undone.
"""

import re
from pathlib import Path

import dialogue_format as fmt

REPEAT, PING_PONG, HOLD = 1, 2, 0
LOOP_NAMES = {REPEAT: "repeats", PING_PONG: "back and forth", HOLD: "stops at the end"}


# --- Reading the game's files -------------------------------------------------------

def _read(p: Path) -> str:
    return p.read_text(encoding="utf-8")


def step_budget(game: Path) -> int:
    m = re.search(r"@export var step_budget := (\d+)", _read(game / "scripts" / "core" / "turn_manager.gd"))
    return int(m.group(1)) if m else 150


def maw(game: Path):
    p = game / "data" / "world" / "maw_front.tres"
    out = {"maw_cell": (9, -3), "steps_per_tile": 2, "walk_in_steps": 6, "fight_steps": 10, "area_tiles": {}}
    if not p.exists():
        return out
    t = _read(p)
    for k in ("steps_per_tile", "walk_in_steps", "fight_steps"):
        m = re.search(r"^%s = (\d+)" % k, t, re.M)
        if m:
            out[k] = int(m.group(1))
    m = re.search(r"^maw_cell = Vector2i\((-?\d+), (-?\d+)\)", t, re.M)
    if m:
        out["maw_cell"] = (int(m.group(1)), int(m.group(2)))
    m = re.search(r"^area_tiles = \{(.*?)\}", t, re.M | re.S)
    if m:
        for name, x, y in re.findall(r'"([^"]+)": Vector2i\((-?\d+), (-?\d+)\)', m.group(1)):
            out["area_tiles"][name] = (int(x), int(y))
    return out


def parse_route(text: str):
    cells = [(int(x), int(y)) for x, y in re.findall(r"Vector2i\((-?\d+), (-?\d+)\)",
                                                         _block(text, "cells"))]
    m = re.search(r"^loop_mode = (\d+)", text, re.M)
    loop = int(m.group(1)) if m else HOLD
    notes = {int(k): v for k, v in re.findall(r'^(\d+): "((?:[^"\\]|\\.)*)"', _block(text, "notes"), re.M)}
    f = re.search(r"^here_from_step = (\d+)", text, re.M)
    u = re.search(r"^here_until_step = (-?\d+)", text, re.M)
    q = re.search(r'^here_requires = "((?:[^"\\]|\\.)*)"', text, re.M)
    return {"cells": cells, "loop_mode": loop, "notes": notes, "here_from": int(f.group(1)) if f else 0,
            "here_until": int(u.group(1)) if u else -1, "here_requires": q.group(1).replace('\\"', '"') if q else ""}


def here_window(route, budget):
    """World steps [start, end) this route is in its area, within the day."""
    start = route.get("here_from", 0)
    until = route.get("here_until", -1)
    return start, budget if until < 0 else min(budget, until + 1)


def set_presence(text: str, here_from: int, here_until: int, requires: str) -> str:
    """When a route applies (RouteData: here_from_step, here_until_step, here_requires).
    Default values are left out of the file, as Godot does."""
    if here_from < 0 or (here_until >= 0 and here_until < here_from):
        raise ValueError("The steps run backwards: from %d to %d." % (here_from, here_until))
    requires = " ".join((requires or "").split())
    if requires:
        e = fmt.parse_expr(requires)
        bad = [t.get("text", "") for t in e.get("terms", []) if not t.get("tag")]
        if "raw" in e or bad:
            raise ValueError("'%s' isn't a requirement the game knows (write it like a dialogue requirement, e.g. flag bandits-gone)." % (bad[0] if bad else requires))
    for key, value, default in (("here_from_step", str(here_from), "0"), ("here_until_step", str(here_until), "-1"),
                                ("here_requires", '"%s"' % requires.replace('"', '\\"'), '""')):
        if value == default:
            text = re.sub(r"^%s = .*\n?" % key, "", text, flags=re.M)
        else:
            text = _replace_key(text, key, value)
    return text


def _block(text, key):
    m = re.search(r"^%s = (.*?)(?=^\w+ = |\Z)" % key, text, re.M | re.S)
    return m.group(1) if m else ""


def index_at_step(step, n, loop):
    """The same as RouteData.index_at_step in Godot."""
    if n == 0:
        return -1
    if step <= 0 or n == 1:
        return 0
    if loop == REPEAT:
        return step % n
    if loop == PING_PONG:
        period = 2 * (n - 1)
        m = step % period
        return m if m < n else period - m
    return min(step, n - 1)


def route_segments(route, budget):
    """The route over the whole day: [{kind: wait|walk, start, end (exclusive), cell,
    last_index}]. A wait is 2+ steps on one cell. last_index is the route index of its
    last step (where lengthening the wait adds cells)."""
    n, loop = len(route["cells"]), route["loop_mode"]
    segs = []
    if n == 0:
        return segs
    s, stop = here_window(route, budget)
    off = route.get("here_from", 0)
    while s < stop:
        i = index_at_step(s - off, n, loop)
        cell = route["cells"][i]
        e = s + 1
        while e < stop and route["cells"][index_at_step(e - off, n, loop)] == cell:
            e += 1
        kind = "wait" if e - s >= 2 else "walk"
        seg = {"kind": kind, "start": s, "end": e, "cell": list(cell),
               "last_index": index_at_step(e - 1 - off, n, loop), "first_index": i}
        # Waiting until the end of a "stops at the end" route can't be lengthened.
        seg["open_end"] = loop == HOLD and seg["last_index"] == n - 1
        if kind == "walk" and segs and segs[-1]["kind"] == "walk" and segs[-1]["end"] == s:
            segs[-1]["end"] = e
            segs[-1]["to"] = list(cell)
        else:
            seg["to"] = list(cell)
            segs.append(seg)
        s = e
    return segs


def note_steps(route, budget):
    """Each note at every step it's on (a repeating route passes it every cycle)."""
    n, loop = len(route["cells"]), route["loop_mode"]
    out = []
    start, stop = here_window(route, budget)
    for s in range(start, stop):
        i = index_at_step(s - route.get("here_from", 0), n, loop)
        if i in route["notes"] and "placeholder" not in route["notes"][i]:
            out.append({"step": s, "index": i, "text": route["notes"][i]})
    return out


def place_names(game: Path):
    """{(area, (x, y)): name} from the PlaceMarkers in the area scenes."""
    out = {}
    scenes = game / "scenes"
    if not scenes.exists():
        return out
    for p in sorted(scenes.rglob("*.tscn")):
        text = _read(p)
        if "place_marker.gd" not in text:
            continue
        for block in re.split(r"\n(?=\[node )", text):
            m = re.search(r'^place_name = "((?:[^"\\]|\\.)*)"', block, re.M)
            c = re.search(r"^cells = Array\[Vector2i\]\(\[(.*)\]\)", block, re.M)
            if m and c:
                for x, y in re.findall(r"Vector2i\((-?\d+), (-?\d+)\)", c.group(1)):
                    out[(p.stem, (int(x), int(y)))] = m.group(1)
    return out


# --- Conversations --------------------------------------------------------------------

def _step_term(opts):
    """The first `step from–to` term in a list of options' requirements, or None."""
    for o in opts:
        if o["key"] != "requires" or "terms" not in o["value"]:
            continue
        for t in o["value"]["terms"]:
            if t.get("tag") == "step" and not t.get("not"):
                return t
    return None


def _window(opts):
    t = _step_term(opts)
    if not t:
        return None
    try:
        return [int(t["values"]["from"]), int(t["values"]["to"])]
    except (KeyError, ValueError):
        return None


def _event_term(opts):
    """{"event", "how": before|after} for the first `before/after event [[x]]`, or None."""
    for o in opts:
        if o["key"] != "requires" or "terms" not in o["value"]:
            continue
        for t in o["value"]["terms"]:
            if t.get("tag") in ("before_event", "after_event") and not t.get("not"):
                ev = re.sub(r"^\[\[|\]\]$", "", str((t.get("values") or {}).get("event", ""))).split("|")[0].strip()
                return {"event": ev, "how": t["tag"].split("_")[0]}
    return None


def _quest_beats(doc):
    """[{quest, what, line}] for every quest effect, and requirement on a quest."""
    beats = []

    def scan(opts, line_id):
        for o in opts:
            if o["key"] == "effects":
                for t in o["value"]:
                    v = t.get("values") or {}
                    q = re.sub(r"^\[\[|\]\]$", "", str(v.get("quest", "")))
                    if t.get("tag") == "starts_quest":
                        beats.append({"quest": q, "what": "starts", "line": line_id})
                    elif t.get("tag") == "quest_to_stage":
                        beats.append({"quest": q, "what": "stage " + str(v.get("stage", "")), "line": line_id})
                    elif t.get("tag") == "ends_quest":
                        beats.append({"quest": q, "what": "ends (%s)" % v.get("how", ""), "line": line_id})
            elif o["key"] == "requires" and "terms" in o["value"]:
                for t in o["value"]["terms"]:
                    v = t.get("values") or {}
                    if t.get("tag") in ("quest_state", "quest_stage", "quest_done_ever"):
                        q = re.sub(r"^\[\[|\]\]$", "", str(v.get("quest", "")))
                        need = fmt.render_term(t).replace("[[%s]]" % q, "").replace("quest", "", 1).strip()
                        beats.append({"quest": q, "what": "needs " + need, "line": line_id, "needs": True})

    scan(doc["convo"]["options"], "")
    for line in doc["lines"]:
        scan(line["options"], line["id"])
        for ch in line["choices"]:
            scan(ch["options"], line["id"])
    return beats


def conversations(sources, speaker_npc):
    """sources: [(path, is_placeholder)]. speaker_npc(name) -> npc id or ""."""
    out = []
    real = {}
    for p, placeholder in sources:
        try:
            doc = fmt.parse(_read(p))
        except Exception as e:  # shown as broken, not fatal
            out.append({"id": p.stem, "title": p.stem, "error": str(e), "path": str(p)})
            continue
        start = next((l for l in doc["lines"] if l["id"] == "start"), doc["lines"][0] if doc["lines"] else None)
        owner = speaker_npc(start["speakers"][0]["name"]) if start and start["speakers"] else ""
        other = []
        for o in doc["convo"]["options"]:
            if o["key"] == "requires":
                s = fmt.render_expr(o["value"])
                s = re.sub(r"(^| and )(step \d+–\d+|(before|after) event \[\[[^\]]+\]\])", "", s).strip()
                s = re.sub(r"^and ", "", s)
                if s:
                    other.append(s)
            elif o["key"] == "starts":
                other.append("starts: " + ", ".join(fmt.render_term(t) for t in o["value"]))
        lines = [{"line": l["id"], "window": _window(l["options"]), "event": _event_term(l["options"])}
                 for l in doc["lines"] if _window(l["options"]) or _event_term(l["options"])]
        c = {"id": p.stem, "title": doc["title"] or p.stem, "owner": owner, "placeholder": placeholder,
             "path": str(p), "mtime": p.stat().st_mtime, "window": _window(doc["convo"]["options"]),
             "lines": lines, "quests": _quest_beats(doc), "conditions": other, "event": _event_term(doc["convo"]["options"])}
        out.append(c)
        if not placeholder:
            real[(owner, p.stem)] = True
    return out


# --- World events ---------------------------------------------------------------------

STEP_FM = re.compile(r"^(step:[ \t]*)(\S*)(.*)$", re.M)
STEP_PITCH = re.compile(r"^(\*\*Step:\*\*[ \t]*)(\d*)(.*)$", re.M)


def _slug(s):
    return re.sub(r"[^a-z0-9]+", "-", str(s).lower().replace("'", "")).strip("-")


def _fm_value(text, key):
    m = re.search(r"^%s:[ \t]*(.*?)[ \t]*(#.*)?$" % key, text, re.M)
    return m.group(1).strip().strip('"') if m else ""


def _fm_list(text, key):
    m = re.search(r"^%s:[ \t]*\n((?:[ \t]+-.*\n?)+)" % key, text, re.M)
    if not m:
        inline = _fm_value(text, key)
        return [x.strip().strip('"') for x in inline.strip("[]").split(",") if x.strip()] if inline.startswith("[") else []
    return [l.strip()[1:].strip().strip('"') for l in m.group(1).splitlines() if l.strip().startswith("-")]


def _int(v):
    try:
        return int(str(v).strip())
    except ValueError:
        return None


def _link_id(v):
    return re.sub(r"^\[\[|\]\]$", "", v or "").split("|")[0].split("#")[0].strip()


def events(vault: Path):
    """Every world event: its wiki page (wiki/events/) and its pitch (raw/event-pitches/).
    A pitch nobody has turned into a page yet is shown too, from the pitch alone."""
    vault = Path(vault)
    out, claimed = [], set()
    for p in sorted((vault / "wiki" / "events").glob("*.md")):
        text = _read(p).replace("\r\n", "\n")
        files = [p]
        for src in _fm_list(text, "sources"):
            sp = (vault / src).resolve()
            if sp.exists() and STEP_PITCH.search(_read(sp)):
                files.append(sp)
                claimed.add(sp)
        out.append({"id": p.stem, "name": _fm_value(text, "name") or p.stem, "step": _int(_fm_value(text, "step")),
                    "end_step": _int(_fm_value(text, "end_step")), "location": _link_id(_fm_value(text, "location")),
                    "summary": _fm_value(text, "summary"), "pitch_only": False,
                    "files": [{"path": str(f), "mtime": f.stat().st_mtime} for f in files]})
    pitches = vault / "raw" / "event-pitches"
    for p in sorted(pitches.rglob("*.md")) if pitches.exists() else []:
        if p.resolve() in claimed:
            continue
        text = _read(p)
        m = STEP_PITCH.search(text)
        title = re.search(r"^# (?:Event pitch:\s*)?(.+)$", text, re.M)
        name = title.group(1).strip() if title else p.stem
        loc = re.search(r"\*\*Where:\*\*[ \t]*(.*)", text)
        out.append({"id": _slug(re.sub(r"(?i)^pitch-|-pitch$", "", p.stem)), "name": name,
                    "step": _int(m.group(2)) if m else None, "end_step": None,
                    "location": _link_id(loc.group(1)) if loc else "", "summary": "", "pitch_only": True,
                    "files": [{"path": str(p), "mtime": p.stat().st_mtime}]})
    return out


def set_event_step(text: str, step: int) -> str:
    """Move an event: its wiki page's `step:` (and `end_step:` by as much), or its pitch's
    `**Step:**` line."""
    if step < 0:
        raise ValueError("A step can't be negative.")
    if text.startswith("---") and STEP_FM.search(text.split("\n---", 1)[0]):
        fm, rest = text.split("\n---", 1)
        old = _int(STEP_FM.search(fm).group(2))
        fm = STEP_FM.sub(lambda m: m.group(1) + str(step) + m.group(3), fm, count=1)
        end = re.search(r"^(end_step:[ \t]*)(\d+)(.*)$", fm, re.M)
        if end and old is not None:
            fm = fm[:end.start(2)] + str(max(step, int(end.group(2)) + step - old)) + fm[end.end(2):]
        return fm + "\n---" + rest
    if STEP_PITCH.search(text):
        return STEP_PITCH.sub(lambda m: m.group(1) + str(step) + m.group(3), text, count=1)
    raise ValueError("This file has no step to move (a `step:` line, or `**Step:**` in a pitch).")


# --- Writing ------------------------------------------------------------------------

def set_window(text: str, line_id: str, window):
    """The pitch with the conversation's (line_id "") or a line's step window set to
    window [from, to], or removed (None). Returns the new text."""
    doc = fmt.parse(text)
    if line_id:
        target = next((l for l in doc["lines"] if l["id"] == line_id), None)
        if target is None:
            raise ValueError("No line '%s' in that conversation." % line_id)
        opts = target["options"]
    else:
        opts = doc["convo"]["options"]
    t = _step_term(opts)
    if window is None:
        if t:
            for o in opts:
                if o["key"] == "requires" and "terms" in o["value"] and t in o["value"]["terms"]:
                    i = o["value"]["terms"].index(t)
                    o["value"]["terms"].pop(i)
                    ops = o["value"].get("ops", [])
                    if ops:
                        ops.pop(max(0, i - 1))
            # Drop requirement rows left empty.
            opts[:] = [o for o in opts if not (o["key"] == "requires" and "terms" in o["value"] and not o["value"]["terms"])]
    else:
        a, b = int(window[0]), int(window[1])
        if a < 0 or b < a:
            raise ValueError("A step window goes from a step to a later one.")
        if t:
            t["values"] = {"from": str(a), "to": str(b)}
        else:
            term = {"tag": "step", "not": False, "values": {"from": str(a), "to": str(b)}}
            opts.insert(0, {"key": "requires", "value": {"terms": [term], "ops": []}})
    return fmt.render_doc(doc)


def _cells_text(cells):
    return "Array[Vector2i]([%s])" % ", ".join("Vector2i(%d, %d)" % c for c in cells)


def _replace_key(text, key, value):
    m = re.search(r"^%s = .*?(?=^\w+ = |\Z)" % key, text, re.M | re.S)
    new = "%s = %s\n" % (key, value)
    if m:
        return text[:m.start()] + new + text[m.end():]
    return text.rstrip("\n") + "\n" + new


def _shift_dict(text, key, after, delta, drop_range=None):
    """Move integer keys > after by delta in a `key = {...}` block (notes, facings)."""
    body = _block(text, key)
    if not body.strip():
        return text

    def fix(m):
        k = int(m.group(1))
        if drop_range and drop_range[0] <= k < drop_range[1]:
            return m.group(0)
        if k > after:
            k += delta
        return "%d:" % k

    new_body = re.sub(r"^(\d+):", fix, body, flags=re.M)
    m = re.search(r"^%s = " % key, text, re.M)
    return text[:m.end()] + new_body + text[m.end() + len(body):]


def set_wait(text: str, index: int, delta: int):
    """Lengthen (delta > 0) or shorten (delta < 0) the wait ending at route index
    `index` by repeating or dropping that cell. Steps after it move along."""
    r = parse_route(text)
    cells = r["cells"]
    if not 0 <= index < len(cells):
        raise ValueError("That wait isn't on the route any more; reload the timeline.")
    if delta > 0:
        cells[index + 1:index + 1] = [cells[index]] * delta
    elif delta < 0:
        # Only drop repeats of the same cell, keeping at least one.
        first = index
        while first > 0 and cells[first - 1] == cells[index]:
            first -= 1
        can = index - first
        if can <= 0:
            raise ValueError("That wait is already as short as it goes.")
        delta = -min(-delta, can)
        del cells[index + delta + 1:index + 1]
    else:
        return text
    if any(k > index for k in r["notes"]) and delta < 0:
        for k in list(r["notes"]):
            if index + delta < k <= index:
                raise ValueError("A note sits in the part of the wait being removed; move it first.")
    text = _replace_key(text, "cells", _cells_text(cells))
    text = _shift_dict(text, "notes", index, delta)
    text = _shift_dict(text, "facings", index, delta)
    return text


def move_note(text: str, old_index: int, new_index: int):
    r = parse_route(text)
    if old_index not in r["notes"]:
        raise ValueError("That note isn't on the route any more; reload the timeline.")
    if new_index == old_index:
        return text
    if not 0 <= new_index < len(r["cells"]):
        raise ValueError("Notes stay on the route (steps 0–%d of it)." % (len(r["cells"]) - 1))
    if new_index in r["notes"]:
        raise ValueError("There's already a note on that step of the route.")
    body = _block(text, "notes")
    new_body = re.sub(r"^%d:" % old_index, "%d:" % new_index, body, count=1, flags=re.M)
    m = re.search(r"^notes = ", text, re.M)
    return text[:m.end()] + new_body + text[m.end() + len(body):]


def route_index_for_step(route, step):
    return index_at_step(step - route.get("here_from", 0), len(route["cells"]), route["loop_mode"])


# --- The whole picture ----------------------------------------------------------------

def area_scenes(game: Path):
    """{scene stem: {"location": wiki id, "name": shown}} for the area scenes."""
    out = {}
    for p in sorted((game / "scenes" / "areas").rglob("*.tscn")):
        m = re.search(r'^location_id = "([^"]*)"', _read(p), re.M)
        out[p.stem] = {"location": m.group(1) if m else "", "name": p.stem.replace("_", " ").capitalize()}
    return out


def build(game: Path, sources, speaker_npc, characters, quest_pages, hide_areas=("sandbox",), world_events=()):
    """Everything the Timeline tab draws.

    characters: {npc id: name}. quest_pages: {quest id: {"name", "step_estimate"}}."""
    budget = step_budget(game)
    mw = maw(game)
    scenes = area_scenes(game)
    names = place_names(game)
    warnings = []

    # Areas, and when the demons reach each one (after the catastrophe at `budget`).
    areas = {}
    for stem, info in scenes.items():
        tile = mw["area_tiles"].get(info["location"])
        a = {"id": stem, "name": info["name"], "location": info["location"]}
        if tile:
            d = abs(mw["maw_cell"][0] - tile[0]) + abs(mw["maw_cell"][1] - tile[1])
            a["demons_at"] = budget + d * mw["steps_per_tile"] + mw["walk_in_steps"]
            a["overrun_at"] = a["demons_at"] + mw["fight_steps"]
        areas[stem] = a

    lanes = {}

    def lane(npc, area=""):
        if npc not in lanes:
            lanes[npc] = {"npc": npc, "name": characters.get(npc, npc.replace("_", " ").capitalize() or "Things"),
                          "areas": [], "routes": [], "convos": []}
        if area and area not in lanes[npc]["areas"]:
            lanes[npc]["areas"].append(area)
        return lanes[npc]

    routes_dir = game / "data" / "routes"
    for p in sorted(routes_dir.glob("*.tres")) if routes_dir.exists() else []:
        if "__" not in p.stem:
            continue
        area, npc = p.stem.split("__", 1)
        if area in hide_areas:
            continue
        r = parse_route(_read(p))
        if not r["cells"]:
            continue
        segs = route_segments(r, budget)
        for s in segs:
            s["place"] = names.get((area, tuple(s["cell"])), "")
        lane(npc, area)["routes"].append({
            "file": p.name, "area": area, "loop": LOOP_NAMES.get(r["loop_mode"], ""), "length": len(r["cells"]),
            "here": {"from": r["here_from"], "until": r["here_until"], "requires": r["here_requires"]},
            "segments": segs, "notes": note_steps(r, budget), "mtime": p.stat().st_mtime})

    evs = list(world_events)
    ev_by_id = {e["id"]: e for e in evs}
    for e in evs:
        if e["step"] is None:
            warnings.append("Event %s has no step yet." % e["name"])
        elif e["step"] >= budget:
            warnings.append("%s (step %d) is after the catastrophe (step %d): it can't happen until the day is longer."
                            % (e["name"], e["step"], budget))
        loc = e["location"]
        e["area"] = next((a["id"] for a in areas.values() if loc and a["location"] == loc), "")

    def from_event(req):
        """A conversation's step window from `before/after event [[x]]`."""
        e = ev_by_id.get(req["event"]) if req else None
        if not req:
            return None
        if not e or e["step"] is None:
            warnings.append("before/after event [[%s]]: no such event, or it has no step." % req["event"])
            return None
        return [0, e["step"] - 1] if req["how"] == "before" else [e["step"], max(e["step"], budget - 1, e.get("end_step") or 0)]

    convos = conversations(sources, speaker_npc)
    for c in convos:
        if not c.get("window") and c.get("event"):
            c["window"], c["from_event"] = from_event(c["event"]), c["event"]
        for l in c.get("lines", []):
            if not l["window"] and l.get("event"):
                l["window"], l["from_event"] = from_event(l["event"]), l["event"]
        lane(c.get("owner") or "")["convos"].append(c)
        for w in [c.get("window")] + [l["window"] for l in c.get("lines", [])]:
            if w and w[1] >= budget and not c.get("from_event"):
                warnings.append("%s: its step window %d–%d goes past the catastrophe (step %d)." % (c["title"], w[0], w[1], budget))
        if c.get("error"):
            warnings.append("%s couldn't be read: %s" % (c["id"], c["error"]))

    # Quests: their beats, in the conversations that make them happen.
    quests = {}
    for c in convos:
        for b in c.get("quests", []):
            if not b["quest"]:
                continue
            q = quests.setdefault(b["quest"], {"id": b["quest"], "beats": [],
                                               **quest_pages.get(b["quest"], {"name": b["quest"], "step_estimate": ""})})
            line_w = next((l["window"] for l in c.get("lines", []) if l["line"] == b["line"]), None)
            q["beats"].append({**b, "convo": c["id"], "title": c["title"], "owner": c.get("owner", ""),
                               "window": line_w or c.get("window")})
    order = {"starts": 0, "stage": 1, "needs": 2, "ends": 3}
    state = {"started": 0, "stage": 1, "done": 2, "failed": 3}

    def beat_key(b):
        words = b["what"].split(" ")
        return (order.get(words[0], 1), state.get(words[1] if len(words) > 1 else "", 1), b["what"])
    for q in quests.values():
        q["beats"].sort(key=beat_key)
        if not any(b["what"] == "starts" for b in q["beats"]):
            warnings.append("%s: no conversation starts it." % q["name"])

    # Lanes: grouped by the area their route is in (people without a route last).
    def key(l):
        return (l["areas"][0] if l["areas"] else "~", l["npc"] == "", l["name"])
    used = {a for l in lanes.values() for a in l["areas"]}
    shown = [a for a in areas.values() if a["id"] in used or "demons_at" in a]
    return {"budget": budget, "areas": sorted(shown, key=lambda a: a["id"]),
            "events": sorted(evs, key=lambda e: (e["step"] is None, e["step"] or 0, e["name"])),
            "lanes": sorted(lanes.values(), key=key), "quests": sorted(quests.values(), key=lambda q: q["name"]),
            "warnings": warnings}


# --- Locations tab ----------------------------------------------------------------------

def schedule(text: str):
    """A character page's `schedule:` as [(step, location id)], in step order."""
    m = re.search(r"^schedule:[ \t]*\n((?:[ \t]+.*\n?)*)", text.replace("\r\n", "\n"), re.M)
    out = []
    if m:
        for e in re.finditer(r"-\s*step:\s*(\d+)\s*\n\s+location:\s*\"?(\[\[[^\]]+\]\])?", m.group(1)):
            if e.group(2):
                out.append((int(e.group(1)), _link_id(e.group(2))))
    return sorted(out)


def locations_view(data, characters, location_pages, npc_id=lambda i: i.replace("-", "_")):
    """Who is in each place, and when, for the Locations tab.

    data: build()'s result. characters: [{id, name, home_location, schedule, pitch}] from the
    wiki. location_pages: [{id, name, kind, region}]. Each person in a place has spans of
    steps there, from (strongest first) their route file, their wiki schedule, or only their
    home on their wiki page."""
    budget = data["budget"]
    places = {}

    def place(loc_id, name="", kind=""):
        if loc_id not in places:
            places[loc_id] = {"id": loc_id, "name": name or loc_id, "kind": kind, "area": "", "people": {}, "wiki": bool(name),
                              "events": [], "demons_at": None}
        return places[loc_id]

    for lp in location_pages:
        if lp.get("kind") != "region":
            place(lp["id"], lp["name"], lp.get("kind", ""))
    for a in data["areas"]:
        pl = place(a["location"] or a["id"], a["name"])
        pl["area"], pl["demons_at"] = a["id"], a.get("demons_at")
    area_loc = {a["id"]: (a["location"] or a["id"]) for a in data["areas"]}
    lanes = {l["npc"]: l for l in data["lanes"]}
    by_npc = {npc_id(c["id"]): c for c in characters}

    def person(pl, npc):
        c = by_npc.get(npc) or by_npc.get(re.sub(r"_\d+$", "", npc), {})
        lane = lanes.get(npc, {})
        if npc not in pl["people"]:
            pl["people"][npc] = {"npc": npc, "id": npc.replace("_", "-"), "name": lane.get("name") or c.get("name") or npc,
                                 "spans": [], "convos": [x["id"] for x in lane.get("convos", [])],
                                 "pitch": c.get("pitch", "") if c.get("id") == npc.replace("_", "-") else "",
                                 "picture": c.get("picture", ""), "role": c.get("role", "")}
        return pl["people"][npc]

    routed = {}
    for npc, lane in lanes.items():
        for r in lane["routes"]:
            loc = area_loc.get(r["area"], r["area"])
            routed.setdefault(npc, set()).add(loc)
            here = r.get("here") or {"from": 0, "until": -1, "requires": ""}
            person(place(loc), npc)["spans"].append({"from": here["from"], "to": None if here["until"] < 0 else here["until"],
                                                     "requires": here["requires"], "how": "route", "file": r["file"],
                                                     "segments": r["segments"], "loop": r["loop"], "mtime": r.get("mtime")})
    for npc, c in by_npc.items():
        sched = c.get("schedule") or []
        for i, (step, loc) in enumerate(sched):
            if loc in routed.get(npc, set()) or not loc:
                continue
            to = sched[i + 1][0] - 1 if i + 1 < len(sched) else None
            pp = person(place(loc), npc)
            if not any(sp["how"] == "schedule" and sp["to"] is not None and sp["to"] + 1 == step for sp in pp["spans"]):
                pp["spans"].append({"from": step, "to": to, "how": "schedule"})
            else:
                next(sp for sp in pp["spans"] if sp["how"] == "schedule" and sp["to"] + 1 == step)["to"] = to
        home = c.get("home_location")
        if home and not any(npc in pl["people"] for pl in places.values()):
            person(place(home), npc)["spans"].append({"from": 0, "to": None, "how": "home"})
    for e in data.get("events", []):
        if e.get("location"):
            place(area_loc.get(e["location"], e["location"]))["events"].append({"id": e["id"], "name": e["name"], "step": e["step"], "summary": e.get("summary", "")})
    out = []
    for pl in places.values():
        pl["people"] = sorted(pl["people"].values(), key=lambda p: (min(sp["from"] for sp in p["spans"]) if p["spans"] else 0, p["name"]))
        out.append(pl)
    out.sort(key=lambda pl: (not pl["people"], pl["name"]))
    convos = {c["id"]: {**c, "owner_name": l["name"]} for l in data["lanes"] for c in l["convos"]}
    return {"budget": budget, "places": out, "convos": convos, "events": data.get("events", [])}

