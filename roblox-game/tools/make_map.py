"""python3 tools/make_map.py <scene.json from tools/dump> <out.png>: paints the map shown in the game's travel window.
It covers the same square of land as Zones' ground: x -704..704, z -1376..224 (see client/Chart)."""
import json, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
d = json.load(open(sys.argv[1])); g = d["ground"]
p = np.array(g["points"], dtype=float).reshape(g["nz"], g["nx"], 4)[:400, :352]
W, H, S = 880, 1000, 880 / 1408
def up(a, mode=Image.BICUBIC):
    return np.array(Image.fromarray(a.astype(np.float32)).resize((W * 2, H * 2), mode), dtype=float)
h = up(p[..., 0])
rgb = np.stack([up(p[..., i + 1]) for i in range(3)], -1)
rgb = np.stack([np.array(Image.fromarray((rgb[..., i] * 255).clip(0, 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(2.2)), dtype=float) / 255 for i in range(3)], -1)
gy, gx = np.gradient(np.array(Image.fromarray(h.astype(np.float32)).resize((W * 2, H * 2))))
light = np.clip(1 + (-gx * 0.9 - gy * 0.9) * 0.55, 0.5, 1.5)
land = rgb * light[..., None] * 1.06 + 0.02
# water: pale at the shore, deep farther out, with fine rings like an old chart
deep = np.clip(-(h + 0.6) / 9.5, 0, 1)
sea = np.stack([0.42 - 0.26 * deep, 0.74 - 0.3 * deep, 0.84 - 0.2 * deep], -1)
sea += (np.abs(((-h) % 2.4) - 1.2) < 0.16)[..., None] * 0.09 * (1 - deep[..., None])
k = np.clip((h + 1.6) / 0.9, 0, 1)[..., None]
out = Image.fromarray(((land * k + sea * (1 - k)).clip(0, 1) * 255).astype(np.uint8))
draw = ImageDraw.Draw(out, "RGBA")
at = lambda x, z: ((x + 704) * S * 2, (z + 1376) * S * 2)
# town: its roads, squares and homes
PATH, STONE = (236, 212, 158, 255), (222, 205, 184, 255)
for (x0, z0), (x1, z1), w in (((0, 176), (0, -48), 14), ((-178, 110), (178, 110), 12), ((-178, 50), (178, 50), 12), ((-110, 50), (-110, -48), 11), ((110, 50), (110, -48), 11)):
    draw.line([at(x0, z0), at(x1, z1)], fill=PATH, width=int(w * S * 2))
for x, z, r in ((0, 8, 33), (-50, 2, 20), (50, 2, 20), (150, 5, 23)):
    a, b = at(x - r, z - r), at(x + r, z + r); draw.ellipse([*a, *b], fill=STONE)
TINTS = [(235, 95, 90), (255, 160, 70), (250, 205, 80), (120, 200, 100), (70, 190, 170), (80, 165, 240), (110, 120, 235), (170, 110, 230), (240, 120, 190), (190, 130, 90), (120, 150, 170), (230, 80, 130)]
for i, c in enumerate(TINTS):
    x, z = -150 + i % 6 * 60, 80 + i // 6 * 60
    draw.rounded_rectangle([*at(x - 21, z - 21), *at(x + 21, z + 21)], 8, fill=c, outline=(40, 30, 60, 200), width=2)
    draw.rounded_rectangle([*at(x - 9, z + 2), *at(x + 9, z + 16)], 4, fill=tuple(int(v * 0.6) for v in c))
draw.line([at(-196, -40), at(196, -40)], fill=(120, 84, 56, 255), width=5)
TREES = {"TreeA": (88, 150, 62), "TreeB": (110, 168, 70), "TreeC": (240, 158, 196), "Willow": (74, 112, 66), "Pine": (40, 94, 74), "SnowPine": (196, 222, 232), "DeadTree": (64, 50, 66), "Mushroom": (176, 110, 214), "CrystalA": (176, 130, 240), "Spire": (70, 62, 82), "IceShard": (150, 206, 240), "LavaRock": (255, 140, 60),
         "GreatOak": (70, 140, 56), "GreatBlossom": (255, 170, 208), "GreatWillow": (62, 110, 70)}
trees = [m for m in d["mapMeshes"] if m["name"] in TREES and abs(m["cf"][0]) < 690 and m["cf"][2] < 200 and m["cf"][2] > -1340]
for m in sorted(trees, key=lambda m: m["cf"][2]):
    x, y = at(m["cf"][0], m["cf"][2]); r = (22 if "Great" in m["name"] else 5.2) * m["scale"][0] ** (0.3 if "Great" in m["name"] else 0.7)
    c = TREES[m["name"]]; dark = tuple(int(v * 0.62) for v in c)
    draw.ellipse([x - r + 2.4, y - r + 3.4, x + r + 2.4, y + r + 3.4], fill=(20, 20, 40, 80))
    draw.ellipse([x - r, y - r, x + r, y + r], fill=dark)
    draw.ellipse([x - r * 0.86, y - r * 0.95, x + r * 0.62, y + r * 0.5], fill=c)
out = out.resize((W, H), Image.LANCZOS)
# darker toward the edges, so pins and names read well
yy, xx = np.mgrid[0:H, 0:W]
edge = np.minimum.reduce([xx, yy, W - 1 - xx, H - 1 - yy]) / 70
a = np.array(out, dtype=float) * (0.55 + 0.45 * np.clip(edge, 0, 1))[..., None]
Image.fromarray(a.clip(0, 255).astype(np.uint8)).save(sys.argv[2])
