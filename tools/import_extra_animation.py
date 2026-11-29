"""Add one more animation (e.g. a kiss) to a character that's already imported,
without touching its other frames or hand masks.

Usage:
    python tools/import_extra_animation.py <frames folder> <character folder> <anim> <direction>

<frames folder> holds frame_000.png, frame_001.png... from a Pixellab download
(<state>/animations/<anim>/<direction>/). Frames are cropped to the character's
64x64 canvas, lined up with its idle sprite for that direction (as
import_pixellab_character.py does), saved as <anim>_<direction>_<i>.png, and listed in
sprites.json as the strip "<anim>_<direction>". Needs Pillow.
"""
import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from import_pixellab_character import best_offset  # noqa: E402


def main(src: Path, dest: Path, anim: str, direction: str):
    idle = Image.open(dest / ("idle_%s.png" % direction)).convert("RGBA")
    frames = sorted(src.glob("frame_*.png"))
    if not frames:
        raise SystemExit("no frame_*.png in %s" % src)
    first = Image.open(frames[0]).convert("RGBA")
    ox, oy = best_offset(idle, first)
    names = []
    for i, f in enumerate(frames):
        im = Image.open(f).convert("RGBA").crop((ox, oy, ox + idle.width, oy + idle.height))
        name = "%s_%s_%d.png" % (anim, direction, i)
        im.save(dest / name)
        names.append(name)
    data_path = dest / "sprites.json"
    data = json.loads(data_path.read_text(encoding="utf-8"))
    data["strips"]["%s_%s" % (anim, direction)] = {"frames": names}
    data_path.write_text(json.dumps(data, indent=1) + "\n", encoding="utf-8")
    print("%s_%s: %d frames, crop offset (%d,%d)" % (anim, direction, len(names), ox, oy))


if __name__ == "__main__":
    if len(sys.argv) != 5:
        raise SystemExit(__doc__)
    main(Path(sys.argv[1]), Path(sys.argv[2]), sys.argv[3], sys.argv[4])
