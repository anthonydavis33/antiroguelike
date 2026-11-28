"""Import a Pixellab character download into the Godot project as idle + walk sprites.

Usage:
    python tools/import_pixellab_character.py <unzipped download> <dest folder> [--state Idle] [--anim walk] [--canvas 64]

<unzipped download> is the extracted ZIP from /mcp/characters/<id>/download:
    <state>/rotations/<dir>.png
    <state>/animations/<anim>/<dir>/frame_NNN.png

Writes into <dest folder> (e.g. Game/anti-roguelike/art/characters/trina):
    idle_<dir>.png          one 64x64 frame per facing (south, east, north, west)
    walk_<dir>_<i>.png      walk frames, cropped to 64x64 and lined up with the idle sprite
    sprites.json            frames per strip, read by CharacterSprites in Godot

Skeleton-v3 animations come back on a larger canvas (96x96); each direction's crop
is the 64x64 window whose silhouette best matches the idle sprite. Wide animals (a
dog's side walk) can stick out of 64x64: pass --canvas 96 to keep every frame,
idle included, on a larger canvas centred on the same spot.

Smaller characters (a child drawn on a 48px Pixellab canvas so she stands shorter
than the adults) are detected from the idle size: they are centred and placed at
the bottom of the 64x64 frame, so their feet line up with everyone else's. NPCs don't need
hand masks; for a player character with gear, run tools/build_sprite_data.py instead.
Needs Pillow.
"""
import json
import sys
from pathlib import Path

from PIL import Image

DIRS = ("south", "east", "north", "west")
SIZE = 64


def best_offset(idle, frame):
    """The (x, y) of the idle-sized window in `frame` whose alpha best matches `idle`."""
    w, h = idle.size
    if frame.size == idle.size:
        return 0, 0
    ia = [p[3] > 0 for p in idle.get_flattened_data()]
    best = None
    for ox in range(frame.width - w + 1):
        for oy in range(frame.height - h + 1):
            ca = [p[3] > 0 for p in frame.crop((ox, oy, ox + w, oy + h)).get_flattened_data()]
            score = sum(a == b for a, b in zip(ia, ca))
            if best is None or score > best[0]:
                best = (score, ox, oy)
    return best[1], best[2]


def main(argv):
    args, opts = [], {}
    it = iter(argv)
    for a in it:
        if a.startswith("--"):
            opts[a] = next(it)
        else:
            args.append(a)
    src, dest = Path(args[0]), Path(args[1])
    state = opts.get("--state", "Idle")
    anim = opts.get("--anim", "walk")
    canvas = int(opts.get("--canvas", SIZE))
    dest.mkdir(parents=True, exist_ok=True)
    strips = {}
    for d in DIRS:
        idle = Image.open(src / state / "rotations" / f"{d}.png").convert("RGBA")
        size = idle.width
        if idle.size != (size, size) or size > SIZE:
            raise SystemExit(f"{d}: idle is {idle.size}, expected a square up to {SIZE}x{SIZE}")
        # Where the idle sprite goes in the output: centred across; down, a 64px
        # sprite is centred and a smaller one stands on the bottom of the 64px frame.
        px = (canvas - size) // 2
        py = (canvas - SIZE) // 2 + (SIZE - size)
        out = Image.new("RGBA", (canvas, canvas))
        out.paste(idle, (px, py))
        out.save(dest / f"idle_{d}.png")
        strips[f"idle_{d}"] = {"frames": [f"idle_{d}.png"]}
        frames = sorted((src / state / "animations" / anim / d).glob("frame_*.png"))
        if not frames:
            continue
        first = Image.open(frames[0]).convert("RGBA")
        ox, oy = best_offset(idle, first)
        names = []
        for i, f in enumerate(frames):
            im = Image.open(f).convert("RGBA")
            bb = im.getbbox()
            x0, y0 = ox - px, oy - py
            if bb and not (bb[0] >= x0 and bb[1] >= y0 and bb[2] <= x0 + canvas and bb[3] <= y0 + canvas):
                print(f"  warning: {d} frame {i} sticks out of the {canvas}x{canvas} crop at ({x0},{y0})")
            name = f"walk_{d}_{i}.png"
            im.crop((x0, y0, x0 + canvas, y0 + canvas)).save(dest / name)
            names.append(name)
        strips[f"walk_{d}"] = {"frames": names}
        print(f"{d}: {len(names)} walk frames, crop offset ({ox},{oy})")
    (dest / "sprites.json").write_text(json.dumps({"strips": strips}, indent=1) + "\n", encoding="utf-8")
    print("wrote", dest / "sprites.json")


if __name__ == "__main__":
    main(sys.argv[1:])
