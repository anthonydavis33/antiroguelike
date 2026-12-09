"""Import a Pixellab character with swappable equipment into Godot: the bare body
plus every item as its own part layer (wiki: modular-characters).

Usage:
    python tools/import_pixellab_outfit.py <unzipped outfit> <character folder>
        [--canvas 96] [--slot bottoms=legs ...] [--anim walk=walk --anim attack=attack]

<unzipped outfit> is the ZIP from /mcp/characters/<id>/outfit (export_asset
format="outfit"): bare/ (the body without items), items/<slot>-<name>-<id>/ (one item
alone, lined up with bare/), and outfit.json (canvas, items, each animation's framing).

Writes into <character folder> (e.g. Game/anti-roguelike/art/characters/skeleton):
    idle_<dir>.png, <anim>_<dir>_<i>.png   the bare body, for the 4 grid facings
    sprites.json                           its strips (CharacterSprites)
    parts/<slot>-<item name>/...           each item, with the SAME frame names and its
                                           own sprites.json, ready for parts.json

Every frame is cut with the same window, so items stay on the body: a <canvas>-pixel
square centred on the 64px character (Pixellab grows the canvas when an item sticks
out above the head, so the character sits in its middle). Pixellab slot names are
renamed with --slot (e.g. bottoms=legs) to match the game's slots. Needs Pillow.
"""
import json
import re
import sys
from pathlib import Path

from PIL import Image

DIRS = ("south", "east", "north", "west")
BODY = 64


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower()).strip("-")


def main(argv):
    if len(argv) < 2:
        raise SystemExit(__doc__)
    src, dest = Path(argv[0]), Path(argv[1])
    opts = {"--canvas": "96"}
    renames, anims = {}, {}
    i = 2
    while i < len(argv):
        k, v = argv[i], argv[i + 1]
        if k == "--slot":
            a, b = v.split("=")
            renames[a] = b
        elif k == "--anim":
            a, b = v.split("=")
            anims[a] = b
        else:
            opts[k] = v
        i += 2
    canvas = int(opts["--canvas"])
    meta = json.loads((src / "outfit.json").read_text(encoding="utf-8"))
    cw, ch = meta["canvas"]["width"], meta["canvas"]["height"]
    # The character's 64px square is centred on Pixellab's canvas; our window is
    # centred on that square.
    x0 = (cw - BODY) // 2 - (canvas - BODY) // 2
    y0 = (ch - BODY) // 2 - (canvas - BODY) // 2

    def cut(path, dx, dy, out):
        im = Image.open(path).convert("RGBA")
        win = (x0 + dx, y0 + dy, x0 + dx + canvas, y0 + dy + canvas)
        bb = im.getbbox()
        if bb and not (bb[0] >= win[0] and bb[1] >= win[1] and bb[2] <= win[2] and bb[3] <= win[3]):
            print("  warning: %s sticks out of the %dpx window" % (path, canvas))
        im.crop(win).save(out)

    def write(folder, root, missing):
        """Cut one layer (bare/ or an item folder) into folder; return its strips."""
        folder.mkdir(parents=True, exist_ok=True)
        strips = {}
        for d in DIRS:
            rot = root / "rotations" / ("%s.png" % d)
            if rot.exists():
                cut(rot, 0, 0, folder / ("idle_%s.png" % d))
                strips["idle_" + d] = {"frames": ["idle_%s.png" % d]}
            for a in meta.get("animations", []):
                name = anims.get(a["name"], a["name"])
                fr = a.get("framing", {}).get(d, {})
                dx, dy = fr.get("dx", 0), fr.get("dy", 0)
                n = a.get("directions", {}).get(d, {}).get("frames", 0)
                names = []
                for k in range(n):
                    f = root / "animations" / a["folder"] / d / ("frame_%03d.png" % k)
                    if not f.exists():
                        missing.append(str(f.relative_to(src)))
                        continue
                    out = "%s_%s_%d.png" % (name, d, k)
                    cut(f, dx, dy, folder / out)
                    names.append(out)
                if names:
                    strips["%s_%s" % (name, d)] = {"frames": names}
        (folder / "sprites.json").write_text(json.dumps({"strips": strips}, indent=1) + "\n", encoding="utf-8")
        return strips

    missing = []
    # Old frames of the body go first, so nothing stale is left behind.
    for p in list(dest.glob("*.png")) + list(dest.glob("*.png.import")):
        p.unlink()
    strips = write(dest, src / "bare", missing)
    print("body: %d strips" % len(strips))
    for item in meta["items"]:
        slot = renames.get(item["slot"], item["slot"])
        folder = dest / "parts" / ("%s-%s" % (slot, slug(item["name"])))
        for p in list(folder.glob("*.png")) + list(folder.glob("*.png.import")):
            p.unlink()
        s = write(folder, src / item["folder"], missing)
        print("part %s: %d strips -> %s" % (item["name"], len(s), folder.relative_to(dest).as_posix()))
    if missing:
        print("MISSING %d frame(s) (still generating?):" % len(missing))
        for m in missing[:20]:
            print("  " + m)


if __name__ == "__main__":
    main(sys.argv[1:])
