"""Export every dialogue pitch to the game: Game/anti-roguelike/data/dialogue/dialogue.json.

The Dialogue Editor runs this after every save, so the game always has the latest
conversations. Run it by hand after editing dialogue files in Obsidian:
    python tools/dialogue_editor/export_dialogue.py

Reads:
  Wiki/AntiRoguelike/raw/dialogue-pitches/*.md and raw/dialogue/*.md  (the real ones)
  Game/anti-roguelike/data/dialogue/placeholders/*.md  (stand-ins written by Claude
      until a real conversation exists; dropped when a real conversation for the same
      character starts the same quest, or, if it starts none, has the same character)
  Wiki/AntiRoguelike/wiki/characters and quests (names, to resolve links)
"""

import json
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import dialogue_format as fmt  # noqa: E402
import timeline  # noqa: E402
from tags import FIELD_TYPES  # noqa: E402

REPO = HERE.parent.parent
VAULT = REPO / "Wiki" / "AntiRoguelike"
GAME = REPO / "Game" / "anti-roguelike"
OUT = GAME / "data" / "dialogue" / "dialogue.json"
PLACEHOLDERS = GAME / "data" / "dialogue" / "placeholders"


def use_folders(vault=None, game=None):
    """Read the pitches from another vault and write another game's dialogue.json
    (the Design Editor's --vault and --game)."""
    global VAULT, GAME, OUT, PLACEHOLDERS
    if vault:
        VAULT = Path(vault)
    if game:
        GAME = Path(game)
        OUT = GAME / "data" / "dialogue" / "dialogue.json"
        PLACEHOLDERS = GAME / "data" / "dialogue" / "placeholders"


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", str(s).lower().replace("'", "")).strip("-")


def npc_id(page_id):
    """Wiki page id -> the game's npc_id (trinas-dog -> trinas_dog)."""
    return page_id.replace("-", "_")


def _frontmatter(p):
    text = p.read_text(encoding="utf-8")
    m = re.match(r"^---\n(.*?)\n---", text.replace("\r\n", "\n"), re.S)
    fm = {}
    if m:
        for line in m.group(1).split("\n"):
            mm = re.match(r"^(\w+):\s*(.*)$", line)
            if mm:
                fm[mm.group(1)] = mm.group(2).strip().strip('"')
    return fm, text


def wiki_pages(folder):
    d = VAULT / "wiki" / folder
    out = {}
    for p in sorted(d.glob("*.md")) if d.exists() else []:
        fm, text = _frontmatter(p)
        info = {"id": p.stem, "name": fm.get("name") or p.stem}
        if folder == "quests":
            objs = re.search(r"^objectives:\n((?:  - .*\n)+)", text.replace("\r\n", "\n"), re.M)
            info["objectives"] = [o.strip()[2:].strip().strip('"') for o in objs.group(1).splitlines()] if objs else []
        out[p.stem] = info
    return out


class Exporter:
    def __init__(self):
        tmpl = VAULT / "templates" / "pitches" / "dialogue-pitch.md"
        if tmpl.exists():
            fmt.load_template_prompts(tmpl.read_text(encoding="utf-8"))
        self.chars = wiki_pages("characters")
        self.quests = wiki_pages("quests")
        self.places = wiki_pages("locations")
        self.events = {e["id"]: e for e in timeline.events(VAULT)}
        self.by_name = {c["name"].lower(): cid for cid, c in self.chars.items()}
        self.warnings = []
        self.files = {}  # file stem (any case) -> canonical stem

    def page(self, link):
        """[[x]] -> a wiki page id, resolving pitch names like [[Pitch-Veronica]]."""
        v = re.sub(r"^\[\[|\]\]$", "", link or "").split("|")[0].strip()
        if not v:
            return ""
        for cand in (v, v.lower(), slug(v), re.sub(r"^pitch-", "", slug(v))):
            if cand in self.chars or cand in self.quests or cand in self.places:
                if cand != v:
                    self.warnings.append("[[%s]] was read as [[%s]]; pick it from the list in the editor to fix the link." % (v, cand))
                return cand
        self.warnings.append("[[%s]] isn't a wiki page." % v)
        return slug(v)

    def lineref(self, link):
        m = re.match(r"^\[\[([^#\]|]+)(?:#([^\]|]+))?", link or "")
        if not m:
            return {"file": "", "line": ""}
        f = m.group(1).strip()
        return {"file": self.files.get(f.lower(), f), "line": (m.group(2) or "").strip()}

    def term(self, t):
        if not t.get("tag"):
            if t.get("text"):
                self.warnings.append("'%s' isn't a known tag; the game ignores it." % t["text"])
            return None
        values = {}
        for k, v in (t.get("values") or {}).items():
            typ = FIELD_TYPES.get(t["tag"], {}).get(k)
            if typ == "lineref":
                values[k] = self.lineref(v)
            elif typ in ("npc",):
                values[k] = npc_id(self.page(v))
            elif typ in ("quest", "link"):
                values[k] = self.page(v)
            elif typ == "event":
                values[k] = timeline._link_id(v)
            elif typ in ("fact", "flag", "item", "mood"):
                values[k] = slug(v)
            elif typ in ("number", "signed"):
                try:
                    values[k] = int(str(v).strip())
                except ValueError:
                    values[k] = 0
            elif typ == "choice":
                values[k] = str(v).strip().strip('"')
            else:
                values[k] = str(v).strip()
        if t["tag"] in ("before_event", "after_event"):
            # The game only knows steps: the event's step becomes a step window, so
            # moving the event moves every conversation tied to it.
            e = self.events.get(values.get("event", ""))
            if not e or e["step"] is None:
                self.warnings.append("event [[%s]] isn't a world event with a step; treated as not met." % values.get("event", ""))
                return {"tag": "step", "not": False, "values": {"from": 1, "to": 0}}
            window = {"from": 0, "to": e["step"] - 1} if t["tag"] == "before_event" else {"from": e["step"], "to": 1000000000}
            return {"tag": "step", "not": bool(t.get("not")), "values": window}
        return {"tag": t["tag"], "not": bool(t.get("not")), "values": values}

    def expr(self, e):
        if "raw" in e:
            self.warnings.append("'%s' uses brackets; the game can't read it yet and treats it as not met." % e["raw"])
            return {"raw": e["raw"]}
        terms, ops = [], []
        for i, t in enumerate(e.get("terms", [])):
            x = self.term(t)
            if x is None:
                continue
            if terms:
                ops.append(e.get("ops", [])[i - 1] if 0 < i <= len(e.get("ops", [])) else "and")
            terms.append(x)
        return {"terms": terms, "ops": ops}

    def options(self, opts):
        """Options as a dict: requires -> [expr], effects -> [term], others -> value."""
        out = {"requires": [], "effects": []}
        for o in opts:
            k, v = o["key"], o["value"]
            if k in ("requires", "ends if"):
                e = self.expr(v)
                if e.get("terms") or e.get("raw"):
                    out.setdefault(k, []).append(e)
            elif k == "effects":
                out["effects"] += [x for x in (self.term(t) for t in v) if x]
            elif k == "starts":
                out["starts"] = [x for x in (self.term(t) for t in v) if x]
            elif k in ("by loop", "by step"):
                out[k] = [{"when": x.get("when", ""), "text": x.get("text", "")} for x in v]
            elif k == "check" and isinstance(v, dict):
                out[k] = {"stat": v.get("stat", ""), "n": int(v.get("n") or 0), "fail": v.get("fail") or "end"}
            else:
                out[k] = v
        return out

    def speaker(self, name):
        cid = self.by_name.get((name or "").lower()) or (slug(name) if slug(name) in self.chars else "")
        return {"name": name, "npc": npc_id(cid) if cid else ""}

    def conversation(self, path, doc, placeholder):
        stem = path.stem
        lines = {}
        order = []
        ids = {l["id"] for l in doc["lines"]}
        for l in doc["lines"]:
            opts = self.options(l["options"])
            choices = []
            for c in l["choices"]:
                co = self.options(c["options"])
                target = c.get("target") or "end"
                if target not in ("end", "back") and target not in ids:
                    self.warnings.append("%s: line '%s' has a choice to '%s', which doesn't exist; it ends the conversation." % (stem, l["id"], target))
                    target = "end"
                choices.append({"text": c["text"], "kind": c["kind"], "target": target, **co})
            lines[l["id"]] = {"speakers": [{**self.speaker(s["name"]), "text": s["text"]} for s in l["speakers"]],
                              "choices": choices, **opts}
            order.append(l["id"])
        first = doc["lines"][0] if doc["lines"] else None
        start = next((l for l in doc["lines"] if l["id"] == "start"), first)
        owner = self.speaker(start["speakers"][0]["name"])["npc"] if start and start["speakers"] else ""
        convo = self.options(doc["convo"]["options"])
        # Tags written in backticks in "How it starts" / "Requirements" prose count too (e.g. `step 0–15`).
        for s in doc["sections"]:
            if s["key"] in ("how", "reqs"):
                for frag in re.findall(r"`([^`]+)`", s.get("text", "")):
                    e = fmt.parse_expr(frag)
                    if e.get("terms") and all(t.get("tag") for t in e["terms"]):
                        convo["requires"].append(self.expr(e))
        if not owner:
            self.warnings.append("%s: the first line's speaker isn't a wiki character, so only an Interactable in Godot that lists it (conversations) can start it." % stem)
        quests = sorted({t["values"].get("quest") for l in lines.values() for c in [l, *l["choices"]]
                         for t in c.get("effects", []) if t["tag"] == "starts_quest"})
        return {"id": stem, "title": doc["title"], "owner": owner, "placeholder": placeholder,
                "starts": convo.pop("starts", []), "requires": convo["requires"], "once": convo.get("once", ""),
                "ends_if": convo.get("ends if", []), "lines": lines, "order": order, "quests": quests}

    def presence(self):
        """Routes that only apply while a requirement holds (RouteData.here_requires):
        {route file name: expression}, for the game to check."""
        out = {}
        routes = GAME / "data" / "routes"
        for p in sorted(routes.glob("*.tres")) if routes.exists() else []:
            m = re.search(r'^here_requires = "((?:[^"\\]|\\.)*)"', p.read_text(encoding="utf-8"), re.M)
            text = m.group(1).replace('\\"', '"').strip() if m else ""
            if not text:
                continue
            e = fmt.parse_expr(text)
            bad = [t.get("text", "") for t in e.get("terms", []) if not t.get("tag")]
            if "raw" in e or bad or not e.get("terms"):
                self.warnings.append("%s: 'here only if' %r isn't a requirement the game knows; they're never there." % (p.stem, text))
            out[p.stem] = self.expr(e)
        return out

    def run(self):
        sources = []
        for d in (VAULT / "raw" / "dialogue-pitches", VAULT / "raw" / "dialogue"):
            sources += [(p, False) for p in sorted(d.glob("*.md"))] if d.exists() else []
        sources += [(p, True) for p in sorted(PLACEHOLDERS.glob("*.md"))] if PLACEHOLDERS.exists() else []
        for p, _ in sources:
            self.files[p.stem.lower()] = p.stem
        convos = []
        for p, placeholder in sources:
            try:
                doc = fmt.parse(p.read_text(encoding="utf-8"))
            except Exception as e:  # keep the rest
                self.warnings.append("%s couldn't be read: %s" % (p.name, e))
                continue
            convos.append(self.conversation(p, doc, placeholder))
        real = [c for c in convos if not c["placeholder"]]
        kept = []
        for c in convos:
            if c["placeholder"]:
                # Conversations of things (no owner) are only replaced by the same file name.
                same = [r for r in real if r["owner"] == c["owner"] and (c["owner"] or r["id"] == c["id"])]
                if any(set(r["quests"]) & set(c["quests"]) for r in same) or (same and not c["quests"]):
                    self.warnings.append("Placeholder %s replaced by the real conversation." % c["id"])
                    continue
            kept.append(c)
        data = {
            "conversations": {c["id"]: c for c in kept},
            "presence": self.presence(),
            "quests": {q: {"name": v["name"], "objectives": v.get("objectives", [])} for q, v in self.quests.items()},
            "characters": {npc_id(cid): c["name"] for cid, c in self.chars.items()},
        }
        OUT.parent.mkdir(parents=True, exist_ok=True)
        with open(OUT, "w", encoding="utf-8", newline="\n") as fh:  # LF on every computer
            fh.write(json.dumps(data, indent=1, ensure_ascii=False) + "\n")
        return data, self.warnings


def export():
    return Exporter().run()


if __name__ == "__main__":
    data, warns = export()
    print("Exported %d conversations to %s" % (len(data["conversations"]), OUT.relative_to(REPO)))
    for w in dict.fromkeys(warns):
        print("  note:", w)
