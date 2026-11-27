"""Build per-frame hand masks, hand attachment points and sprites.json for a character.

Usage:
    python tools/build_sprite_data.py Game/anti-roguelike/art/characters/seth

Expects, in that folder:
    idle_<dir>.png            one frame per facing (dir = south, east, north, west)
    walk_<dir>_<i>.png        walk frames (optional), i = 0, 1, 2...

Writes:
    masks/<frame>_hands.png   both hands (for glove colour swaps)
    masks/<frame>_hand_r.png  right hand only (drawn over a held item's handle)
    sprites.json              read by CharacterSprites in Godot

Hands are found as skin-coloured blobs below the neck. This works while the body
has no other bare skin below the neck (it would also catch a bare chest), so it
is a prototype heuristic. Needs Pillow.
"""
import colorsys
import json
import re
import sys
from pathlib import Path

from PIL import Image

DIRS = ("south", "east", "north", "west")
NECK_Y = 24          # hand blobs start below this row (64px sprites); the face/neck blob starts above it
MIN_BLOB = 8         # smaller skin blobs are noise (highlights, belt buckles...)
JOIN_GAP = 2         # skin pieces this close count as one hand (e.g. a hand split by a satchel strap)


def _hsv(p):
    return colorsys.rgb_to_hsv(p[0] / 255, p[1] / 255, p[2] / 255)


def is_skin(p):
    h, s, v = _hsv(p)
    return p[3] > 0 and h <= 0.09 and 0.2 <= s <= 0.7 and v >= 0.45 and p[0] > p[1] > p[2]


def is_skin_shadow(p):
    h, s, v = _hsv(p)
    return p[3] > 0 and h <= 0.1 and 0.2 <= s <= 0.85 and v >= 0.3 and p[0] > p[1] >= p[2]


def blobs(points, reach=1):
    """Group points into blobs; points up to `reach` pixels apart join the same blob."""
    points = set(points)
    out = []
    while points:
        stack = [points.pop()]
        blob = []
        while stack:
            x, y = stack.pop()
            blob.append((x, y))
            for dx in range(-reach, reach + 1):
                for dy in range(-reach, reach + 1):
                    q = (x + dx, y + dy)
                    if q in points:
                        points.remove(q)
                        stack.append(q)
        out.append(blob)
    return out


def find_hands(im):
    w, h = im.size
    px = im.load()
    skin = [(x, y) for y in range(h) for x in range(w) if is_skin(px[x, y])]
    hands = []
    for b in blobs(skin, JOIN_GAP):
        if len(b) >= MIN_BLOB and min(y for _, y in b) >= NECK_Y:
            grown = set(b)
            for x, y in b:  # grow once into the darker skin shading at the edges
                for dx in (-1, 0, 1):
                    for dy in (-1, 0, 1):
                        q = (x + dx, y + dy)
                        if 0 <= q[0] < w and 0 <= q[1] < h and is_skin_shadow(px[q]):
                            grown.add(q)
            hands.append(sorted(grown))
    return hands


def centre(blob):
    xs = [p[0] for p in blob]
    ys = [p[1] for p in blob]
    return ((min(xs) + max(xs)) / 2, (min(ys) + max(ys)) / 2)


def right_hand(direction, hands):
    """Pick Seth's right hand from the visible hand blobs (camera looks from the south)."""
    if not hands:
        return None
    if direction == "south":      # his right is on the viewer's left
        left = [b for b in hands if centre(b)[0] < 32]
        return min(left, key=lambda b: centre(b)[0]) if left else None
    if direction == "north":      # his right is on the viewer's right
        right = [b for b in hands if centre(b)[0] >= 32]
        return max(right, key=lambda b: centre(b)[0]) if right else None
    if direction == "east":       # right side faces the camera: the nearer, bigger hand
        return max(hands, key=len)
    # west: right side faces away; it's the smaller hand if two are visible
    return min(hands, key=len) if len(hands) > 1 else None


def save_mask(size, pixels, path):
    m = Image.new("RGBA", size, (0, 0, 0, 0))
    for p in pixels:
        m.putpixel(p, (255, 255, 255, 255))
    m.save(path)


def main(folder):
    folder = Path(folder)
    (folder / "masks").mkdir(exist_ok=True)
    strips = {}
    points = {}  # (anim, frame index, dir) -> right-hand point, for fallbacks
    # When the right hand is hidden, borrow the mirrored point from the opposite view.
    mirror_of = {"north": "south", "south": "north", "west": "east", "east": "west"}
    for d in DIRS:
        groups = {"idle": [folder / f"idle_{d}.png"]}
        walk = sorted(folder.glob(f"walk_{d}_*.png"), key=lambda p: int(re.search(r"_(\d+)\.png$", p.name).group(1)))
        if walk:
            groups["walk"] = walk
        for anim, frames in groups.items():
            strip = {"frames": [], "hand_masks": [], "hand_r_masks": [], "hand_points": []}
            for i, f in enumerate(frames):
                im = Image.open(f).convert("RGBA")
                hands = find_hands(im)
                stem = f.stem
                save_mask(im.size, [p for b in hands for p in b], folder / "masks" / f"{stem}_hands.png")
                rh = right_hand(d, hands)
                if rh:
                    save_mask(im.size, rh, folder / "masks" / f"{stem}_hand_r.png")
                    cx, cy = centre(rh)
                    point = [round(cx - im.width / 2 + 0.5), round(cy - im.height / 2 + 0.5)]
                else:
                    other = points.get((anim, i, mirror_of[d]))
                    point = [-other[0], other[1]] if other else [0, 10]
                points[(anim, i, d)] = point
                strip["frames"].append(f.name)
                strip["hand_masks"].append(f"masks/{stem}_hands.png")
                strip["hand_r_masks"].append(f"masks/{stem}_hand_r.png" if rh else None)
                strip["hand_points"].append(point)
                print(f"{stem:16} hands={len(hands)} right_hand={'yes' if rh else 'no '} point={point}")
            strips[f"{anim}_{d}"] = strip
    (folder / "sprites.json").write_text(json.dumps({"strips": strips}, indent=1) + "\n", encoding="utf-8")
    print("wrote", folder / "sprites.json")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
