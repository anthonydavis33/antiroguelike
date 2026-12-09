"""Read and write the game's item files (Game/anti-roguelike/data/items/<id>.tres).

The fields come from the item script itself (scripts/items/item_data.gd): every
`@export var` there becomes a field in the editor, with its `##` comment as help and
its `@export_group` as the section. So when the game gains a new item field, the editor
shows it without changes here.

Writing keeps what it doesn't understand: unknown keys and values stay as they were,
and unchanged values keep their exact text, so saving an item you didn't touch gives
the same file back.
"""

import re

SCRIPT_PATH = "res://scripts/items/item_data.gd"

# Fields the editor shows with a special control. Everything else uses its type.
SPECIAL = {"slot", "damage_type", "shot_type", "teaches_spell", "casts_spell", "teaches", "icon", "held_texture"}


# --- the item script's fields ------------------------------------------------------

def read_fields(gd_text):
    """[{name, type, default, group, help}] from ItemData's exports, in order, plus
    the SLOTS list."""
    fields, help_lines, group = [], [], ""
    slots = []
    m = re.search(r"const SLOTS[^=]*=\s*\[(.*?)\]", gd_text, re.S)
    if m:
        slots = re.findall(r'&"([^"]*)"', m.group(1))
    for raw in gd_text.splitlines():
        line = raw.strip()
        if line.startswith("##"):
            help_lines.append(line[2:].strip())
            continue
        g = re.match(r'@export_group\("([^"]*)"', line)
        if g:
            group, help_lines = g.group(1), []
            continue
        e = re.match(r"@export(?:_\w+)?\s+var\s+(\w+)\s*(?::\s*([\w\[\]]+))?\s*(?::?=\s*(.+))?$", line)
        if e:
            name, typ, default = e.group(1), e.group(2), e.group(3)
            value = parse_value(default) if default else None
            fields.append({"name": name, "type": _type_of(typ, value, default), "default": value,
                           "group": group, "help": " ".join(help_lines),
                           "multiline": line.startswith("@export_multiline")})
            help_lines = []
        elif not line.startswith("@"):
            help_lines = []
    return fields, slots


def _type_of(typ, value, default):
    if typ in ("Texture2D", "Texture"):
        return "texture"
    if typ == "StringName" or (default or "").startswith("&"):
        return "name"
    if typ and typ.startswith("Array"):
        return "list"
    if isinstance(value, bool) or typ == "bool":
        return "bool"
    if isinstance(value, int) or typ == "int":
        return "int"
    if isinstance(value, float) or typ == "float":
        return "float"
    if isinstance(value, dict) and value.get("color"):
        return "color"
    if isinstance(value, dict) and value.get("vector2"):
        return "vector2"
    return "string"


# --- values ------------------------------------------------------------------------

def _num(s):
    s = s.strip()
    try:
        return int(s)
    except ValueError:
        return float(s)


def parse_value(text):
    """A Godot value as plain data. Unknown kinds come back as {"raw": text}."""
    t = text.strip()
    if t.startswith('"'):
        return _unquote(t)
    if t.startswith('&"'):
        return _unquote(t[1:])
    if t in ("true", "false"):
        return t == "true"
    if re.fullmatch(r"-?\d+", t):
        return int(t)
    if re.fullmatch(r"-?\d*\.\d+(e-?\d+)?", t):
        return float(t)
    m = re.fullmatch(r"Color\(([^)]*)\)", t)
    if m:
        return {"color": [_num(x) for x in m.group(1).split(",")]}
    m = re.fullmatch(r"Vector2\(([^)]*)\)", t)
    if m:
        return {"vector2": [_num(x) for x in m.group(1).split(",")]}
    m = re.fullmatch(r'ExtResource\("([^"]*)"\)', t)
    if m:
        return {"ext": m.group(1)}
    m = re.fullmatch(r"(?:Array\[\w+\]\()?\[(.*)\]\)?", t, re.S)
    if m:
        return [_unquote(s) for s in re.findall(r'&?"(?:[^"\\]|\\.)*"', m.group(1))]
    return {"raw": t}


def _unquote(s):
    s = s.strip()
    if s.startswith("&"):
        s = s[1:]
    body = s[1:-1]
    return re.sub(r"\\(.)", lambda m: {"n": "\n", "t": "\t"}.get(m.group(1), m.group(1)), body)


def _quote(s):
    return '"' + str(s).replace("\\", "\\\\").replace('"', '\\"') + '"'


def _fmt_num(x):
    x = float(x)
    if x == int(x):
        return str(int(x))
    return ("%.6f" % x).rstrip("0").rstrip(".")


def format_value(value, field_type):
    if field_type == "name":
        return "&" + _quote(value)
    if field_type == "bool":
        return "true" if value else "false"
    if field_type == "int":
        return str(int(value))
    if field_type == "float":
        return _fmt_num(value)
    if field_type == "color":
        return "Color(%s)" % ", ".join(_fmt_num(c) for c in value["color"])
    if field_type == "vector2":
        return "Vector2(%s)" % ", ".join(_fmt_num(c) for c in value["vector2"])
    if field_type == "list":
        return "Array[String]([%s])" % ", ".join(_quote(v) for v in value)
    if isinstance(value, dict) and "raw" in value:
        return value["raw"]
    return _quote(value)


def same(a, b):
    """Equal as values (1 == 1.0, colours compared by number)."""
    if isinstance(a, dict) and isinstance(b, dict):
        if a.keys() != b.keys():
            return False
        return all(same(a[k], b[k]) for k in a)
    if isinstance(a, list) and isinstance(b, list):
        return len(a) == len(b) and all(same(x, y) for x, y in zip(a, b))
    if isinstance(a, (int, float)) and isinstance(b, (int, float)) and not isinstance(a, bool) and not isinstance(b, bool):
        return abs(float(a) - float(b)) < 1e-6
    return a == b


# --- the .tres file ----------------------------------------------------------------

def _split_values(body):
    """[(key, raw value)] from the [resource] section. Values may span lines (a
    description with line breaks in it)."""
    out, i, n = [], 0, len(body)
    while i < n:
        m = re.compile(r"[ \t]*([\w/]+)\s*=\s*").match(body, i)
        if not m:
            j = body.find("\n", i)
            i = n if j < 0 else j + 1
            continue
        key, i = m.group(1), m.end()
        start, depth, in_str = i, 0, False
        while i < n:
            c = body[i]
            if in_str:
                if c == "\\":
                    i += 1
                elif c == '"':
                    in_str = False
            elif c == '"':
                in_str = True
            elif c in "([{":
                depth += 1
            elif c in ")]}":
                depth -= 1
            elif c == "\n" and depth == 0:
                break
            i += 1
        out.append((key, body[start:i].rstrip()))
        i += 1
    return out


def parse_tres(text):
    """{"header", "ext": [{type, path, id, uid}], "values": [(key, raw)]}"""
    text = text.replace("\r\n", "\n")
    header = text.split("\n", 1)[0]
    ext = []
    for m in re.finditer(r"^\[ext_resource ([^\]]*)\]", text, re.M):
        attrs = dict(re.findall(r'(\w+)="([^"]*)"', m.group(1)))
        ext.append(attrs)
    res = text.split("\n[resource]\n", 1)
    values = _split_values(res[1]) if len(res) > 1 else []
    return {"header": header, "ext": ext, "values": values}


def read_item(text, fields):
    """The item as the editor sees it: {"values": {field: value}, "extra": [keys we
    keep but don't show]}. Textures come back as res:// paths."""
    t = parse_tres(text)
    by_id = {e.get("id"): e for e in t["ext"]}
    known = {f["name"]: f for f in fields}
    values, extra = {}, []
    for key, raw in t["values"]:
        if key == "script":
            continue
        v = parse_value(raw)
        if key in known and known[key]["type"] == "texture":
            v = by_id.get(v.get("ext"), {}).get("path", "") if isinstance(v, dict) else ""
        if key in known:
            values[key] = v
        else:
            extra.append(key)
    for f in fields:
        values.setdefault(f["name"], f["default"] if f["type"] != "texture" else "")
    return {"values": values, "extra": extra}


def write_item(values, fields, old_text=None):
    """The .tres text for an item. Keeps the old file's key order, its unknown keys,
    and the exact text of values that didn't change."""
    old = parse_tres(old_text) if old_text else {"header": "", "ext": [], "values": []}
    old_raw = dict(old["values"])
    known = {f["name"]: f for f in fields}

    # External files: the script, then each texture field's file.
    ext = [{"type": "Script", "path": SCRIPT_PATH, "id": "1_item"}]
    for e in old["ext"]:
        if e.get("type") == "Script" and e.get("path") == SCRIPT_PATH:
            ext[0] = e
    tex_ids = {}
    for f in fields:
        if f["type"] != "texture":
            continue
        path = values.get(f["name"]) or ""
        if not path:
            continue
        reuse = next((e for e in old["ext"] if e.get("path") == path and e.get("type") == "Texture2D"), None)
        if reuse:
            e = reuse
        else:
            base = {"icon": "3_icon", "held_texture": "2_held"}.get(f["name"], "%d_%s" % (len(ext) + 1, f["name"]))
            used = {x["id"] for x in ext}
            nid, k = base, 2
            while nid in used:
                nid, k = "%s%d" % (base, k), k + 1
            e = {"type": "Texture2D", "path": path, "id": nid}
        if e not in ext:
            ext.append(e)
        tex_ids[f["name"]] = e["id"]

    # Values: old order first, then new keys in the script's order. Defaults are left out.
    lines = ['script = ExtResource("%s")' % ext[0]["id"]]
    order = [k for k, _ in old["values"] if k != "script"]
    order += [f["name"] for f in fields if f["name"] not in order]
    for key in order:
        if key not in known:
            if key in old_raw:
                lines.append("%s = %s" % (key, old_raw[key]))
            continue
        f = known[key]
        if f["type"] == "texture":
            if key in tex_ids:
                lines.append('%s = ExtResource("%s")' % (key, tex_ids[key]))
            continue
        v = values.get(key, f["default"])
        if key in old_raw and same(parse_value(old_raw[key]), v):
            lines.append("%s = %s" % (key, old_raw[key]))
        elif v is None or same(v, f["default"]):
            continue
        else:
            lines.append("%s = %s" % (key, format_value(v, f["type"])))

    head = old["header"] or '[gd_resource type="Resource" script_class="ItemData" format=3]'
    head = re.sub(r" load_steps=\d+", "", head)
    out = [head, ""]
    for e in ext:
        attrs = " ".join('%s="%s"' % (k, e[k]) for k in ("type", "uid", "path", "id") if k in e)
        out.append("[ext_resource %s]" % attrs)
    out += ["", "[resource]"] + lines
    return "\n".join(out) + "\n"


# --- checks --------------------------------------------------------------------------

def check(values, spells, game_root):
    """Plain-language warnings about an item."""
    w = []
    if not str(values.get("display_name", "")).strip():
        w.append("It has no name. The game shows the file name instead.")
    slot = values.get("slot") or ""
    if values.get("is_weapon") and slot != "main_hand":
        w.append("It's a weapon, so its slot should be main_hand (held in the hand).")
    if values.get("is_weapon") and not values.get("attack_damage"):
        w.append("It's a weapon with 0 damage.")
    if (values.get("shot_range") or 0) > 0 and slot != "main_hand":
        w.append("It shoots, so its slot should be main_hand.")
    for k in ("teaches_spell", "casts_spell"):
        s = values.get(k) or ""
        if s and s not in spells:
            w.append("%s: there's no spell called \"%s\" (data/spells/)." % (k.replace("_", " "), s))
    if values.get("teaches_spell") and values.get("casts_spell"):
        w.append("It both teaches and casts a spell. Reading it does both.")
    for k in ("icon", "held_texture"):
        p = values.get(k) or ""
        if p and not (game_root / p.replace("res://", "")).exists():
            w.append("%s file not found: %s" % (k.replace("_", " "), p))
    for row in values.get("teaches") or []:
        parts = row.split(":", 2)
        need = {"weak": 3, "immune": 3, "note": 3, "stats": 2, "path": 2, "place": 2}.get(parts[0])
        if not need or len(parts) < need or not all(x.strip() for x in parts[1:need]):
            w.append("Teaches \"%s\" isn't a row the game understands." % row)
    return w
