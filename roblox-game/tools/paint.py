"""Paints a model's texture: procedural bark, stone, fur, scales, leaves and crystal, with soft
shade in the creases, light on the sharp edges, and cool shadows. Used by make_meshes.py."""
import math
import bpy, bmesh
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from scipy.ndimage import distance_transform_edt
from scipy.spatial import cKDTree
from herd import HERD, CUTE, SCALY

FUR = {"Sparkit", "Nibbin", "Mothkin", "Voltfang", "Magmaw", "Guardian"} | (set(HERD) - SCALY)
SCALE = {"Spineback", "Razorclaw", "Wraithcoil", "Infernyx", "Venomire", "MeadowEgg", "CaveEgg", "TowerEgg"} | SCALY
SMALL = {"Tuft", "TuftFlower", "TuftDead", "Reeds", "Lily", "Flagpole", "Lantern", "IceShard", "CloudA", "CloudB"}
LEAFY = {"GreatOak", "GreatBlossom", "GreatWillow", "TreeA", "TreeB", "TreeC", "Willow", "Pine", "SnowPine"}

def _hash(i, seed):
    h = (i[..., 0] * 374761393 + i[..., 1] * 668265263 + i[..., 2] * 2147483647 + seed * 1274126177) & 0xFFFFFFFF
    h = ((h ^ (h >> 13)) * 1274126177) & 0xFFFFFFFF
    return ((h ^ (h >> 16)) & 0xFFFF) / 65535.0

def noise(p, seed=0):
    """smooth value noise, 0 to 1"""
    i = np.floor(p).astype(np.int64)
    f = p - i
    f = f * f * (3 - 2 * f)
    out = 0
    for c in range(8):
        o = np.array([c & 1, c >> 1 & 1, c >> 2 & 1])
        out = out + _hash(i + o, seed) * np.prod(np.where(o, f, 1 - f), -1)
    return out

def fbm(p, seed=0, octaves=4):
    out, amp, total = 0, 1.0, 0
    for k in range(octaves):
        out = out + noise(p * 2 ** k, seed + k) * amp
        total += amp
        amp *= 0.5
    return out / total

def cells(p, seed=0):
    """distance to the nearest scattered point, how much farther the next one is, and a value per cell"""
    i = np.floor(p).astype(np.int64)
    d1 = np.full(len(p), 9.0); d2 = d1.copy(); value = np.zeros(len(p))
    for x in (-1, 0, 1):
        for y in (-1, 0, 1):
            for z in (-1, 0, 1):
                j = i + np.array([x, y, z])
                q = j + np.stack([_hash(j, seed + k) for k in (1, 2, 3)], -1)
                d = np.linalg.norm(p - q, axis=1)
                near = d < d1
                d2 = np.where(near, d1, np.minimum(d2, d))
                d1 = np.where(near, d, d1)
                value = np.where(near, _hash(j, seed + 4), value)
    return d1, d2 - d1, value

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)

def kinds(model, c):
    """what each texel is made of, from the model and its flat colour: 0 plain 1 wood 2 stone 3 leaf 4 fur 5 scale 6 snow 7 bone"""
    r, g, b = c.T
    high, low = c.max(1), c.min(1)
    grey = high - low < 0.13
    wood = (r > g * 1.12) & (g > b * 1.05) & (r < 0.75) & (high - low > 0.1)
    out = np.zeros(len(c), int)
    if model in FUR or model in SCALE or model in ("Shade", "Dreadlich"):
        out[:] = 5 if model in SCALE else 4
        out[(low > 0.62) & (high - low < 0.25)] = 7
        return out
    out[grey] = 2
    out[wood] = 1
    if model in LEAFY:
        out[~wood] = 3
    if model in ("RockA", "RockB", "Ruin", "Spire", "LavaRock", "Cave", "CaveFrost", "CaveCanyon", "Podium", "MountainA", "MountainB"):
        out[:] = 2
    if model == "Mushroom" or model.startswith("Hat"):
        out[:] = 0
    if not model.startswith("Hat"):
        out[low > 0.84] = 6
    return out

def layout(pieces):
    """one mesh of every piece, unwrapped into one square; returns the object and each face's piece"""
    whole = bmesh.new()
    tag = whole.faces.layers.int.new("piece")
    shade = whole.faces.layers.int.new("shade")
    colors = []
    for n, s in enumerate(pieces.values()):
        me = bpy.data.meshes.new("t")
        s.bm.to_mesh(me)
        before = len(whole.faces)
        whole.from_mesh(me)
        whole.faces.ensure_lookup_table()
        for f in whole.faces[before:]:
            f[tag] = n
            f[shade] = len(colors) + f.material_index
            f.material_index = 0
        colors += s.colors
        bpy.data.meshes.remove(me)
    bmesh.ops.triangulate(whole, faces=whole.faces)
    me = bpy.data.meshes.new("whole")
    whole.to_mesh(me)
    whole.free()
    ob = bpy.data.objects.new("whole", me)
    bpy.context.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    me.uv_layers.new(name="UVMap")
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.003)
    bpy.ops.object.mode_set(mode="OBJECT")
    return ob, np.array(colors)

def paint(model, pieces):
    """returns (object with uvs, image pixels)"""
    ob, colors = layout(pieces)
    me = ob.data
    side = 256 if model in SMALL else 1024 if model in ("Guardian", "Cave", "CaveFrost", "CaveCanyon", "House5") else 512
    n = len(me.polygons)
    co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get("co", co); co = co.reshape(-1, 3)
    tri = np.empty(n * 3, int); me.polygons.foreach_get("vertices", tri); tri = tri.reshape(-1, 3)
    uv = np.empty(n * 6); me.uv_layers[0].data.foreach_get("uv", uv); uv = uv.reshape(-1, 3, 2) * side
    normal = np.empty(n * 3); me.polygons.foreach_get("normal", normal); normal = normal.reshape(-1, 3)
    shade = np.empty(n, int); me.attributes["shade"].data.foreach_get("value", shade)

    # sharp edges: +1 sticks out, -1 folds in
    edges = {}
    for f in range(n):
        for k in range(3):
            edges.setdefault(tuple(sorted((tri[f, k], tri[f, (k + 1) % 3]))), []).append((f, k))
    sharp = np.zeros((n, 3))
    for (a, b), sides in edges.items():
        if len(sides) == 2:
            (f, k), (g, m) = sides
            dot = float(normal[f] @ normal[g])
            if dot < 0.72:
                fold = normal[f] @ (co[tri[g, (m + 2) % 3]] - co[a])
                sharp[f, k] = sharp[g, m] = (1 if fold < 0 else -1) * min(1, (0.72 - dot) * 1.6 + 0.35)

    owner = np.full((side, side), -1)
    where = np.zeros((side, side, 3))
    rim = np.zeros((side, side))
    size = np.ptp(co, axis=0).max()
    band = size * 0.012
    for f in range(n):
        t = uv[f]
        lo = np.maximum(np.floor(t.min(0) - 1).astype(int), 0)
        hi = np.minimum(np.ceil(t.max(0) + 1).astype(int), side)
        area = (t[1, 0] - t[0, 0]) * (t[2, 1] - t[0, 1]) - (t[2, 0] - t[0, 0]) * (t[1, 1] - t[0, 1])
        if abs(area) < 1e-9 or (hi <= lo).any():
            continue
        xs, ys = np.meshgrid(np.arange(lo[0], hi[0]) + 0.5, np.arange(lo[1], hi[1]) + 0.5)
        w = np.empty((3, *xs.shape))
        for k in range(3):
            a, b = t[(k + 1) % 3], t[(k + 2) % 3]
            w[k] = ((b[0] - a[0]) * (ys - a[1]) - (b[1] - a[1]) * (xs - a[0])) / area
        inside = (w > -0.02).all(0)
        if not inside.any():
            continue
        p = co[tri[f]]
        spot = np.tensordot(np.clip(w, 0, 1), p, axes=(0, 0))
        light = np.zeros(xs.shape)
        double = np.linalg.norm(np.cross(p[1] - p[0], p[2] - p[0]))
        for k in range(3):
            if sharp[f, k]:
                away = w[(k + 2) % 3] * double / max(np.linalg.norm(p[(k + 1) % 3] - p[k]), 1e-9)
                light += sharp[f, k] * np.clip(1 - away / band, 0, 1)
        view = (slice(lo[1], hi[1]), slice(lo[0], hi[0]))
        owner[view][inside] = f
        where[view][inside] = spot[inside]
        rim[view][inside] = light[inside]

    ys, xs = np.nonzero(owner >= 0)
    face, p, edge = owner[ys, xs], where[ys, xs], rim[ys, xs]
    nrm = normal[face]
    base = colors[shade[face]]
    low = co.min(0)

    # soft shade where surfaces close in on each other
    tree = BVHTree.FromPolygons([tuple(v) for v in co], [tuple(t) for t in tri])
    rng = np.random.default_rng(1)
    pick = rng.choice(len(p), min(len(p), 7000), replace=False)
    rays = rng.normal(size=(22, 3)); rays /= np.linalg.norm(rays, axis=1)[:, None]
    reach = size * 0.22
    open_ = np.empty(len(pick))
    for i, j in enumerate(pick):
        nn = nrm[j]
        start = Vector(p[j] + nn * size * 0.004)
        shut = 0.0
        for r in rays:
            d = r + nn * 1.05
            hit = tree.ray_cast(start, Vector(d).normalized(), reach)
            if hit[3] is not None:
                shut += 1 - hit[3] / reach
        open_[i] = 1 - shut / len(rays)
    key = lambda k: np.concatenate([p[k] / size * 6, nrm[k]], 1)
    dist, idx = cKDTree(key(pick)).query(key(np.arange(len(p))), k=5)
    weight = 1 / (dist + 0.02)
    ao = (open_[idx] * weight).sum(1) / weight.sum(1)
    cute = model in {"Sparkit", "Nibbin", "Mothkin"} | CUTE  # soft and clean
    creature = model in FUR | SCALE | {"Shade", "Dreadlich"}
    ao = np.clip(ao * 1.12, 0, 1) ** (0.9 if creature else 1.4)
    ao = np.maximum(ao, 0.5 if creature else 0.28)

    first_leaf = next(iter(pieces.values())).leaves
    if first_leaf is not None:  # lone leaves are thin and lit from all around
        ao = np.where(shade[face] >= first_leaf, 0.96, ao)
        edge = np.where(shade[face] >= first_leaf, 0, edge)

    unit = p * (1 if size > 3 else 3 / size)  # tiny unit-sized models get detail to match
    if model.startswith("Mountain"):
        unit = p * 22
    kind = kinds(model, base)
    tone = 1 + (fbm(unit * 0.55, 5) - 0.5) * 0.36  # broad patches, so nothing is one flat colour
    tint = np.zeros((len(p), 3))
    def on(k, make):
        m = kind == k
        if m.any():
            make(m)
    def wood(m):
        q = unit[m] * (np.array([0.5, 3.4, 3.4]) if model == "Log" else np.array([3.4, 0.45, 3.4]))
        grain = fbm(q + fbm(unit[m] * 0.8, 9)[:, None] * 1.6, 11)
        tone[m] *= 0.72 + grain * 0.62
        tone[m] *= 1 - (0.12 if model == "Log" else 0.42) * smooth(0.06, 0.0, np.abs(noise(q * 1.3, 17) - 0.5))
    def stone(m):
        q = unit[m]
        tone[m] *= 0.8 + fbm(q * 1.6, 21) * 0.42
        _, gap, value = cells(q * 0.55 + fbm(q, 23)[:, None] * 0.7, 25)
        tone[m] *= (0.9 + value * 0.2) * (1 - 0.45 * smooth(0.055, 0.0, gap))
        tone[m] *= 1 + 0.25 * (noise(q * 9, 27) > 0.8)
        tint[m] += (fbm(q * 0.4, 29) - 0.5)[:, None] * np.array([0.10, 0.02, -0.10])
    def leaf(m):
        q = unit[m]
        # clumps, then single leaves in two sizes, each its own shade, darker where they part
        clump = fbm(q * 0.9, 33, 3)
        warp = q + (np.stack([noise(q * 2.1, s) for s in (35, 36, 37)], -1) - 0.5) * 0.9
        d1, _, v1 = cells(warp * np.array([2.6, 4.2, 2.6]), 31)
        d2, _, v2 = cells(warp * np.array([5.5, 7.5, 5.5]), 32)
        tone[m] *= 0.62 + smooth(0.28, 0.72, clump) * 0.62
        tone[m] *= (0.86 + v1 * 0.32) * (1.1 - 0.34 * d1 ** 2) * (0.9 + v2 * 0.2)
        tint[m] += ((v1 - 0.5) * 0.7 + (clump - 0.5))[:, None] * np.array([0.22, 0.06, -0.08])
        tone[m] *= 1 + 0.16 * nrm[m][:, 1]
    def fur(m):
        q = p[m]
        _, side_ = 0, q * np.array([9, 5, 2.2]) + fbm(q * 2, 41)[:, None] * 1.2
        strands = fbm(side_ * 1.3, 43, 3)
        fine = noise(side_ * 3.1, 47)
        coat = 0.5 + smooth(0.2, 0.8, strands) * 0.72 + (fine - 0.5) * 0.3
        tone[m] *= 1 + (coat - 0.88) * (0.4 if cute else 0.9)
        tone[m] *= 1 + 0.12 * nrm[m][:, 1]
    def scale(m):
        q = p[m] * (4.2 if creature else 2)
        d, gap, value = cells(q, 51)
        tone[m] *= (0.86 + value * 0.24) * (1.08 - 0.3 * smooth(0.12, 0.0, gap)) * (1.1 - 0.22 * d)
    def snow(m):
        tone[m] *= 0.93 + fbm(unit[m] * 1.4, 61) * 0.14
        tint[m] += np.clip(-nrm[m][:, 1] * 0.5 + 0.3, 0, 1)[:, None] * np.array([-0.10, -0.03, 0.05])
    def bone(m):
        tone[m] *= 0.8 + fbm(p[m] * np.array([8, 2, 8]), 71) * 0.36
    for k, make in ((1, wood), (2, stone), (3, leaf), (4, fur), (5, scale), (6, snow), (7, bone)):
        on(k, make)
    if "Crystal" in model or model == "IceShard":
        tone = 0.8 + 0.5 * smooth(0.1, 1, (p[:, 1] - low[1]) / size) + 0.25 * (noise(unit * np.array([5, 0.8, 5]), 81) > 0.7)
    if creature:
        # darker back, lighter belly, and markings that follow the body
        tone *= 1.05 - 0.13 * nrm[:, 1]
        marks = smooth(0.56, 0.62, noise(p * np.array([1.4, 1.1, 3.4]) + fbm(p, 91)[:, None] * 1.3, 93))
        tone *= 1 - (0.08 if cute else 0.24) * marks * (kind != 7)
    else:
        rise = np.clip((p[:, 1] - low[1]) / max(np.ptp(co[:, 1]), 1e-6), 0, 1)
        tone *= 0.84 + 0.26 * smooth(0, 0.35, rise)  # dirt and shade near the ground

    color = base * tone[:, None] + tint * base.max(1)[:, None]
    grey = color.mean(1)[:, None]
    color = grey + (color - grey) * 1.14
    shadow = np.array([0.62, 0.62, 0.84])
    color *= ao[:, None] + (1 - ao)[:, None] * shadow * 0.55
    color *= (1 + np.where(edge > 0, edge * 0.38, edge * 0.4) * (0.7 + 0.6 * noise(unit * 3, 95)))[:, None]
    canvas = np.zeros((side, side, 4), np.float32)
    canvas[ys, xs, :3] = np.clip(color, 0, 1)
    # carry the colour past each island's border, so no seams show from afar
    _, (iy, ix) = distance_transform_edt(owner < 0, return_indices=True)
    canvas = canvas[iy, ix]
    canvas[..., 3] = 1
    return ob, canvas
