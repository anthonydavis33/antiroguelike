"""Normal maps for character frames and props (wiki: art-style, dusk-lighting).

Pixellab's create_normal_map takes an animated GIF and returns a strip, one map per
frame in order. This tool makes those GIFs from a character's finished frames (so the
maps line up with our cropped 64x64 frames exactly) and splits the strips back into
<frame>_n.png files next to each frame. Godot picks them up automatically
(LitTexture: "walk_east_0.png" + "walk_east_0_n.png").

Usage:
    python tools/normal_maps.py gifs  <character folder> <out folder>
        writes <out>/<direction>.gif (idle, then every other strip for that facing)
        and <out>/<direction>.json (the frame files, in order)
    python tools/normal_maps.py split <character folder> <out folder> <direction> <strip.png>
        splits a returned strip into <frame>_n.png in the character folder
    python tools/normal_maps.py single <normal.png> <sprite.png>
        saves a prop's normal map as <sprite>_n.png

Needs Pillow.
"""
import json
import sys
from pathlib import Path

from PIL import Image

DIRS = ("south", "east", "north", "west")


def frames_by_direction(folder: Path):
    data = json.loads((folder / "sprites.json").read_text(encoding="utf-8"))
    out = {d: [] for d in DIRS}
    for key, strip in data["strips"].items():
        anim, _, direction = key.rpartition("_")
        if direction not in out:
            continue
        frames = [f for f in strip.get("frames", []) if f]
        if anim == "idle":
            out[direction] = frames + out[direction]
        else:
            out[direction] += frames
    return out


def gifs(folder: Path, out: Path):
    out.mkdir(parents=True, exist_ok=True)
    for direction, files in frames_by_direction(folder).items():
        if not files:
            continue
        imgs = [Image.open(folder / f).convert("RGBA") for f in files]
        size = imgs[0].size
        pal = []
        for im in imgs:
            if im.size != size:
                raise SystemExit("%s: frames differ in size" % direction)
            # Transparent pixels -> index 255 of each frame's palette.
            p = im.convert("RGB").quantize(colors=255, method=Image.Quantize.MEDIANCUT)
            alpha = im.getchannel("A")
            p.paste(255, mask=alpha.point(lambda a: 255 if a < 128 else 0))
            p.info["transparency"] = 255
            pal.append(p)
        pal[0].save(out / ("%s.gif" % direction), save_all=True, append_images=pal[1:], duration=100,
                    loop=0, transparency=255, disposal=2, optimize=False)
        (out / ("%s.json" % direction)).write_text(json.dumps(files), encoding="utf-8")
        print("%s: %d frames -> %s.gif" % (direction, len(files), direction))


def split(folder: Path, out: Path, direction: str, strip_path: Path):
    files = json.loads((out / ("%s.json" % direction)).read_text(encoding="utf-8"))
    strip = Image.open(strip_path).convert("RGBA")
    first = Image.open(folder / files[0])
    w, h = first.size
    n = strip.width // w
    # A GIF drops a frame that's identical to the one before it, so the strip can be
    # shorter: those frames share the previous frame's map.
    index, k, prev = [], -1, None
    for f in files:
        data = Image.open(folder / f).convert("RGBA").tobytes()
        if data != prev:
            k += 1
        index.append(k)
        prev = data
    if n not in (len(files), k + 1) or strip.height != h:
        raise SystemExit("%s: strip is %dx%d, expected %d frames of %dx%d" % (direction, strip.width, strip.height, len(files), w, h))
    if n == len(files):
        index = list(range(n))
    for i, f in enumerate(files):
        j = index[i]
        tile = strip.crop((j * w, 0, (j + 1) * w, h))
        dest = folder / (Path(f).stem + "_n.png")
        tile.save(dest)
    print("%s: wrote %d normal maps" % (direction, len(files)))


def single(normal: Path, sprite: Path):
    img = Image.open(normal).convert("RGBA")
    if img.size != Image.open(sprite).size:
        raise SystemExit("size mismatch: %s vs %s" % (img.size, Image.open(sprite).size))
    img.save(sprite.with_name(sprite.stem + "_n.png"))
    print("wrote", sprite.with_name(sprite.stem + "_n.png"))


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else ""
    if cmd == "gifs":
        gifs(Path(sys.argv[2]), Path(sys.argv[3]))
    elif cmd == "split":
        split(Path(sys.argv[2]), Path(sys.argv[3]), sys.argv[4], Path(sys.argv[5]))
    elif cmd == "single":
        single(Path(sys.argv[2]), Path(sys.argv[3]))
    else:
        print(__doc__)
