"""python3 tools/make_textures.py <outdir>: paints the effect and wear textures from noise, no source images"""
import math, os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates

out = sys.argv[1]
os.makedirs(out, exist_ok=True)
rng = np.random.default_rng(11)

def noise(n, scale, seed, octaves=5):
    r = np.random.default_rng(seed)
    total, amp, field = 0, 1, np.zeros((n, n))
    for o in range(octaves):
        cells = max(2, int(scale * 2**o))
        g = r.random((cells, cells))
        c = np.arange(n) / n * cells
        field += amp * map_coordinates(g, np.meshgrid(c, c, indexing="ij"), order=3, mode="grid-wrap")
        total += amp
        amp *= 0.5
    return field / total

def save(name, alpha, rgb=(1, 1, 1)):
    alpha = np.clip(alpha, 0, 1)
    px = np.zeros((*alpha.shape, 4))
    px[..., :3] = rgb if not isinstance(rgb, np.ndarray) else np.clip(rgb, 0, 1)
    px[..., 3] = alpha
    Image.fromarray((px * 255).astype(np.uint8)).save(f"{out}/{name}.png")

def grid(n):
    y, x = np.mgrid[0:n, 0:n] / (n - 1) * 2 - 1
    return x, y, np.hypot(x, y), np.arctan2(y, x)

x, y, r, a = grid(256)
save("Streak", np.exp(-(x / 0.035) ** 2) * np.clip(1 - np.abs(y), 0, 1) ** 0.7)
save("Puff", np.clip(1 - r, 0, 1) ** 1.3 * np.clip(noise(256, 3, 1) * 2.6 - 0.75, 0, 1))
save("Flake", np.exp(-(r / 0.42) ** 2) * (0.65 + 0.35 * np.cos(a * 6)) + np.exp(-(r / 0.16) ** 2))
petal = (r < 0.92 * (0.62 + 0.38 * np.cos(a - math.pi / 2)) * 1.02).astype(float)
save("Petal", gaussian_filter(petal, 2.0), np.stack([np.ones_like(r), 0.72 + 0.2 * r, 0.82 + 0.12 * r], -1))
save("Ripple", np.exp(-((r - 0.78) / 0.05) ** 2) + 0.5 * np.exp(-((r - 0.48) / 0.05) ** 2))
save("Shaft", np.clip(1 - np.abs(x), 0, 1) ** 0.8 * (0.55 + 0.6 * noise(256, 6, 3, 3)[128][None, :]))

n = 512
x, y, r, a = grid(n)
edge = np.clip((1 - np.maximum(np.abs(x), np.abs(y))) * 5, 0, 1)
# water stains running down from the top, and dirt gathered at the foot
runs = noise(n, 14, 5, 4)[40][None, :] ** 3 * 5
stain = runs * np.clip(0.9 - (y + 1) * 0.55, 0, 1) + np.clip((y - 0.35) * 1.5, 0, 1) * noise(n, 8, 6) * 1.3
save("Grime", stain * edge * 0.75, (0.13, 0.1, 0.09))
# cracks: thin ridges where noise crosses its middle
def ridge(scale, seed, width):
    f = noise(n, scale, seed)
    gy, gx = np.gradient(f)
    return np.clip(1 - np.abs(f - 0.5) / (np.hypot(gx, gy) * width + 1e-6), 0, 1)
fade = np.clip(1.15 - r, 0, 1)
save("Cracks", np.maximum(ridge(3, 8, 2.6), 0.7 * ridge(6, 9, 1.4)) * np.clip(noise(n, 3, 21) * 3 - 1, 0, 1) * fade, (0.08, 0.07, 0.09))
moss = np.clip((noise(n, 5, 12) - 0.47) * 9, 0, 1) * np.clip((1 - r) * 3, 0, 1)
tone = noise(n, 40, 13)[..., None]
save("Moss", moss * 0.85, np.array([0.2, 0.36, 0.14]) * (0.6 + tone * 0.8))
litter = np.zeros((n, n))
tint = np.ones((n, n, 3))
for _ in range(260):  # fallen leaves
    cx, cy = rng.normal(0, 0.36, 2)
    t, s = rng.random() * 6.3, rng.uniform(0.03, 0.055)
    u, v = (x - cx) * math.cos(t) + (y - cy) * math.sin(t), -(x - cx) * math.sin(t) + (y - cy) * math.cos(t)
    m = (u / s) ** 2 + (v / (s * 0.45)) ** 2 < 1
    litter[m] = 1
    tint[m] = [(0.8, 0.45, 0.15), (0.65, 0.3, 0.12), (0.85, 0.62, 0.22), (0.45, 0.42, 0.16)][rng.integers(4)]
save("Leaves", gaussian_filter(litter, 0.7), tint)
# ritual circle for the Guardian's lair
ring = lambda c, w: np.exp(-((r - c) / w) ** 2)
rune = ring(0.95, 0.012) + ring(0.8, 0.01) + ring(0.42, 0.01)
for k in range(3):
    for turn in (0, math.pi / 3):
        d = np.abs(np.cos(turn + k * 2 * math.pi / 3) * x + np.sin(turn + k * 2 * math.pi / 3) * y - 0.4)
        rune += np.exp(-(d / 0.009) ** 2) * (r < 0.8)
band = (r > 0.83) & (r < 0.92)
cell = np.floor((a + math.pi) / (2 * math.pi) * 48).astype(int)
bits = rng.random((49, 3)) > 0.45
lane = np.clip(((r - 0.83) / 0.03).astype(int), 0, 2)
part = ((a + math.pi) / (2 * math.pi) * 48) % 1
rune += band * bits[cell, lane] * ((part > 0.25) & (part < 0.75))
save("Rune", gaussian_filter(np.clip(rune, 0, 1), 0.8) + 0.5 * gaussian_filter(np.clip(rune, 0, 1), 6))
# molten veins
veins = np.maximum(ridge(4, 31, 6), 0.8 * ridge(8, 32, 3))
glow = gaussian_filter(veins, 7) * 1.4
save("Lava", np.clip(veins + glow, 0, 1) * np.clip((1 - r) * 3.2, 0, 1), np.stack([np.ones((n, n)), 0.25 + 0.6 * veins, 0.05 + 0.35 * veins**3], -1))
