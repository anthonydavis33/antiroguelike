"""Read and write simple pitches: "# <Kind> pitch: <name>", an optional intro, then "## "
sections, with a few **Field:** lines the editor shows as boxes. Used for world events
(raw/event-pitches, templates/pitches/event-pitch.md) and locations (raw/Locations,
templates/pitches/location-pitch.md), so files written by hand and in the editor are
interchangeable. The template's _italic hint_ paragraphs are dropped (shown as hints in
the editor); everything else in a section is kept as its text.
"""

import re


class Kind:
    def __init__(self, title, fields, sections):
        """title: "Event pitch". fields: [(key, label written in the file, section it sits under)]."""
        self.title = title
        self.fields = fields
        self.sections = list(sections)
        self.hints = {}
        self.intro = ""
        self.field_re = re.compile(r"^\*\*(%s):\*\*[ \t]*(.*?)[ \t]*$" % "|".join(re.escape(f[1]) for f in fields))
        self.by_label = {f[1]: f[0] for f in fields}

    def load_template(self, text):
        doc = self.parse(text, keep_hints=True)
        if doc["sections"]:
            self.sections = [s["heading"] for s in doc["sections"]]
            self.hints = {s["heading"]: s.get("hint", "") for s in doc["sections"]}
            self.intro = doc["intro"]

    def template_info(self):
        return {"sections": self.sections, "hints": self.hints,
                "fields": [{"key": k, "label": l, "section": sec} for k, l, sec in self.fields]}

    def parse(self, text, keep_hints=False):
        text = text.replace("\r\n", "\n")
        doc = {"name": "", "intro": "", "sections": []}
        for k, _, _ in self.fields:
            doc[k] = ""
        cur = None
        intro = []
        for line in text.split("\n"):
            m = re.match(r"^# (?:[A-Za-z ]+ pitch:\s*)?(.*)$", line)
            if m and not doc["name"] and cur is None:
                doc["name"] = m.group(1).strip()
                continue
            if line.startswith("## "):
                cur = {"heading": line[3:].strip(), "lines": []}
                doc["sections"].append(cur)
                continue
            f = self.field_re.match(line)
            if f and cur is not None:
                doc[self.by_label[f.group(1)]] = f.group(2)
                continue
            (cur["lines"] if cur is not None else intro).append(line)
        doc["intro"] = "\n".join(intro).strip("\n")
        if not keep_hints and doc["intro"] and doc["intro"] == self.intro:
            doc["intro"] = ""  # the template's own note about copying it
        for s in doc["sections"]:
            lines = s.pop("lines")
            # _Italic_ hint paragraphs (they can run over several lines).
            blocks, i = [], 0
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
            tmpl_hint = self.hints.get(s["heading"], "")
            drop = set()
            for a, b, t in blocks:
                if keep_hints or (tmpl_hint and t in tmpl_hint):
                    drop |= set(range(a, b + 1))
            if keep_hints:
                s["hint"] = " ".join(t for _, _, t in blocks)
            s["text"] = "\n".join(l for n, l in enumerate(lines) if n not in drop).strip("\n")
        return doc

    def render(self, doc):
        out = ["# %s: %s" % (self.title, (doc.get("name") or "").strip()), ""]
        if (doc.get("intro") or "").strip():
            out += [doc["intro"].strip("\n"), ""]
        sections = list(doc.get("sections", []))
        have = {s["heading"] for s in sections}
        for k, label, sec in self.fields:
            if sec not in have:
                pos = self.sections.index(sec) if sec in self.sections else len(sections)
                sections.insert(min(pos, len(sections)), {"heading": sec, "text": ""})
                have.add(sec)
        for s in sections:
            out.append("## " + s["heading"])
            for k, label, sec in self.fields:
                if sec == s["heading"]:
                    out.append("**%s:** %s" % (label, str(doc.get(k, "")).strip()))
            text = (s.get("text") or "").strip("\n")
            if text:
                out.append(text)
            out.append("")
        return "\n".join(out).rstrip("\n") + "\n"

    def new_doc(self, name):
        doc = {"name": name, "intro": "", "sections": [{"heading": h, "text": ""} for h in self.sections]}
        for k, _, _ in self.fields:
            doc[k] = ""
        return doc
