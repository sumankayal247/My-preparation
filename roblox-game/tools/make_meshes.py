"""Sculpts game models in Blender: python3 tools/make_meshes.py <blueprints.json> <outdir> [name...]

Each model becomes one mesh with one painted texture (see paint.py), so the game draws one
object instead of dozens of parts.
"""
import fcntl, json, math, os, re, sys
import bpy  # must come first: it provides bmesh and mathutils
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
from skimage.measure import marching_cubes
from beasts import BEASTS, Beast
from herd import HERD
from paint import paint, LEAFY
from weapons import weapons

BEASTS |= HERD
SWAP = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox Y-up to Blender Z-up

def matrix(p):
    c = p["cf"]
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))

class Sculpt:
    """collects coloured faces, in Roblox coordinates"""
    def __init__(self):
        self.bm = bmesh.new()
        self.colors = []
        self.leaves = None  # colours from here on belong to single leaves

    def color(self, rgb):
        rgb = tuple(round(max(0, min(1, c)), 3) for c in rgb)
        if rgb not in self.colors:
            self.colors.append(rgb)
        return self.colors.index(rgb)

    def add(self, bm, rgb, smooth, shade=None):
        """shade(center, normal) may return a different colour per face"""
        me = bpy.data.meshes.new("t")
        bm.normal_update()
        for f in bm.faces:
            f.smooth = smooth
            f.material_index = self.color(shade(f.calc_center_median(), f.normal) if shade else rgb)
        bm.to_mesh(me)
        bm.free()
        self.bm.from_mesh(me)
        bpy.data.meshes.remove(me)

def ball(p, detail):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=0.5)
    size = p["size"] if p["shape"] == "Egg" else [min(p["size"])] * 3
    bm.transform(matrix(p) @ Matrix.Diagonal((*size, 1)))
    return bm

def solid(p, bevel, segments=1, sides=20):
    """box, wedge or cylinder with softened edges"""
    bm = bmesh.new()
    x, y, z = p["size"]
    if p["shape"] == "Cylinder":
        bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=min(y, z) / 2, radius2=min(y, z) / 2, depth=x)
        bm.transform(Matrix.Rotation(math.pi / 2, 4, "Y"))
    else:
        bmesh.ops.create_cube(bm, size=1)
        bm.transform(Matrix.Diagonal((x, y, z, 1)))
        if p["shape"] == "Wedge":
            bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.y > 0 and v.co.z < 0], context="VERTS")
            bm.free()
            bm = bmesh.new()
            v = [bm.verts.new((sx * x / 2, sy * y / 2, sz * z / 2)) for sx in (-1, 1) for sy, sz in ((-1, -1), (-1, 1), (1, 1))]
            for face in ((0, 1, 2), (5, 4, 3), (0, 3, 4, 1), (1, 4, 5, 2), (2, 5, 3, 0)):
                bm.faces.new([v[i] for i in face])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    width = min(bevel, min(p["size"]) * 0.3)
    if width > 0.02:
        edges = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > 0.6]
        bmesh.ops.bevel(bm, geom=edges, offset=width, segments=segments, affect="EDGES", profile=0.6)
    bm.transform(matrix(p))
    return bm

def boulder(p, cuts, rough):
    """chunky stone from a box"""
    bm = solid(p, min(p["size"]) * 0.22)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    longest = max(p["size"]) / cuts
    for _ in range(3):
        long = [e for e in bm.edges if e.calc_length() > longest]
        if not long:
            break
        bmesh.ops.subdivide_edges(bm, edges=long, cuts=1)
        bmesh.ops.triangulate(bm, faces=bm.faces)
    bm.normal_update()
    moved = [(v, v.co + v.normal * noise.noise(v.co * 0.45) * rough) for v in bm.verts]
    for v, co in moved:
        v.co = co
    return bm

def blend(parts, melt, step=0.11):
    """one skin over several ellipsoids, flowing together where they meet"""
    lows, highs, items = [], [], []
    for p in parts:
        m = matrix(p)
        r = np.array(p["size"]) / 2
        rot = np.array(m.to_3x3())
        c = np.array(m.translation)
        reach = np.sqrt(((rot * r) ** 2).sum(1))
        lows.append(c - reach); highs.append(c + reach); items.append((c, rot, r))
    low, high = np.min(lows, 0) - 0.4, np.max(highs, 0) + 0.4
    axes = [np.arange(a, b, step) for a, b in zip(low, high)]
    grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1)
    field = None
    for c, rot, r in items:
        q = (grid - c) @ rot
        k0 = np.linalg.norm(q / r, axis=-1)
        k1 = np.linalg.norm(q / (r * r), axis=-1)
        d = k0 * (k0 - 1) / np.maximum(k1, 1e-6)
        if field is None:
            field = d
        else:
            h = np.clip(0.5 + 0.5 * (field - d) / melt, 0, 1)
            field = field * (1 - h) + d * h - melt * h * (1 - h)
    verts, faces, _, _ = marching_cubes(field, 0, spacing=(step,) * 3)
    bm = bmesh.new()
    vs = [bm.verts.new(v + low) for v in verts]
    for f in faces:
        bm.faces.new([vs[i] for i in f])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for _ in range(3):
        bmesh.ops.smooth_vert(bm, verts=bm.verts, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    return bm

def decimate(bm, target):
    if len(bm.faces) <= target:
        return bm
    me = bpy.data.meshes.new("d")
    bm.to_mesh(me)
    ob = bpy.data.objects.new("d", me)
    bpy.context.collection.objects.link(ob)
    mod = ob.modifiers.new("d", "DECIMATE")
    mod.ratio = target / len(bm.faces)
    out = bmesh.new()
    out.from_object(ob, bpy.context.evaluated_depsgraph_get())
    bm.free()
    bpy.data.objects.remove(ob)
    bpy.data.meshes.remove(me)
    return out

def mixc(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))

def house(parts):
    out = {"Main": Sculpt(), "Roof": Sculpt(), "Trim": Sculpt(), "Glow": Sculpt()}
    for p in parts:
        r, g, b = p["color"]
        dyed = r > 0.6 and b > 0.6 and g < 0.55 and abs(r - b) < 0.02
        target = out["Glow"] if p["material"] == "Neon" else out["Roof" if g < 0.01 and r > 0.9 else "Trim"] if dyed else out["Main"]
        rgb = (1, 1, 1) if dyed else p["color"]  # the game colours roof and trim itself
        if p["shape"] in ("Ball", "Egg"):
            target.add(ball(p, 1), rgb, True)
        elif p["material"] in ("Slate", "Brick"):
            target.add(boulder(p, 4, 0.12) if p["shape"] == "Block" else solid(p, 0.1), rgb, False)
        else:
            target.add(solid(p, 0.14), rgb, False)
    return {k: v for k, v in out.items() if len(v.bm.faces)}

# nature, sculpted directly ------------------------------------------------

def lump(center, size, detail, rough, seed):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=detail, radius=0.5)
    for v in bm.verts:
        v.co *= 1 + noise.noise(v.co * 3.1 + Vector((seed, 0, 0))) * rough
    bm.transform(Matrix.Translation(center) @ Matrix.Diagonal((*size, 1)))
    return bm

def trunk(s, height, r1, r2, rgb, bend=0.0):
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=9, radius1=r1, radius2=r2, depth=height)
    bm.transform(SWAP.inverted() @ Matrix.Translation((0, 0, height / 2)))
    bmesh.ops.subdivide_edges(bm, edges=[e for e in bm.edges if abs(e.verts[0].co.y - e.verts[1].co.y) > height / 2], cuts=4)
    for v in bm.verts:
        h = v.co.y / height
        flare = 1 + 0.7 * max(0, 0.22 - h) / 0.22
        v.co.x = v.co.x * flare + math.sin(h * 2.6) * bend
        v.co.z *= flare
    s.add(bm, rgb, False, lambda c, n: mixc(rgb, (0, 0, 0), 0.18 if noise.noise(c * 1.7) > 0 else 0))

def leafy(blobs, low, high, seed, bend):
    s = Sculpt()
    trunk(s, 9, 0.95, 0.6, (0.44, 0.3, 0.21), bend)
    for i, (x, y, z, w) in enumerate(blobs):
        s.add(lump((x + bend * 0.6, y, z), (w, w * 0.84, w), 3 if w > 7 else 2, 0.32, seed + i * 9), low, False,
              lambda c, n: mixc(low, high, round(max(0, min(1, (n.y * 0.55 + (c.y - 7) / 12))) * 5) / 5))
    return {"Main": s}

def pine():
    s = Sculpt()
    trunk(s, 6, 0.85, 0.6, (0.42, 0.28, 0.2))
    for i in range(5):
        w, y = 9.4 - i * 1.75, 4 + i * 2.5
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=14, radius1=w / 2, radius2=w * 0.09, depth=4.4)
        bm.transform(Matrix.Translation((0, y + 1.6, 0)) @ Matrix.Rotation(i * 0.7, 4, "Y") @ SWAP.inverted())
        for k, v in enumerate(sorted((v for v in bm.verts if v.co.y < y), key=lambda v: math.atan2(v.co.z, v.co.x))):
            out = 1.1 if k % 2 else 0.84
            v.co.x *= out; v.co.z *= out; v.co.y -= 0.5 if k % 2 else 0
        low, high = mixc((0.13, 0.38, 0.32), (0.3, 0.6, 0.4), i / 4), (0.62, 0.82, 0.5)
        s.add(bm, low, False, lambda c, n, low=low, y=y: mixc(low, high, round(max(0, (c.y - y) / 4) * 3) / 3 * 0.35))
    return {"Main": s}

def rock(seed, rgb):
    s = Sculpt()
    s.add(lump((0, 0.25, 0), (1.35, 1.05, 1.05), 2, 0.75, seed), rgb, False, lambda c, n: mixc(rgb, (0.78, 0.8, 0.86), round(max(0, n.y) * 3) / 3 * 0.45))
    return {"Main": s}

def mountain(seed, low, high, snow):
    """unit-sized, stretched in game; ridged peak with snow"""
    s = Sculpt()
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=34, y_segments=34, size=0.5)
    bm.transform(SWAP.inverted())
    for v in bm.verts:
        r = min(1, math.hypot(v.co.x, v.co.z) * 2)
        q = v.co * 5.5 + Vector((seed, 0, seed))
        ridge = 1 - abs(noise.noise(q)) * 1.7 - abs(noise.noise(q * 2.3)) * 0.55
        v.co.y = max(0, (1 - r) ** 1.25 * (0.55 + 0.55 * ridge))
    top = max(v.co.y for v in bm.verts)
    for v in bm.verts:
        v.co.y /= top
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if max(v.co.y for v in f.verts) <= 0.002], context="FACES")
    bmesh.ops.triangulate(bm, faces=bm.faces)
    def shade(c, n):
        if snow and c.y > 0.56 + noise.noise(c * 14) * 0.12:
            return (0.95, 0.97, 1) if n.y > 0.35 else (0.8, 0.87, 0.97)
        return mixc(low, high, round(min(1, c.y * 1.5) * 4) / 4)
    s.add(bm, low, False, shade)
    return {"Main": s}

def cloud(seed):
    s = Sculpt()
    parts = [{"shape": "Egg", "size": (w, w * 0.62, w * 0.8), "cf": [x, y, z, 1, 0, 0, 0, 1, 0, 0, 0, 1]} for x, y, z, w in
             ((0, 0, 0, 5), (3, -0.5, 0.4 * seed, 3.8), (-3, -0.4, 0.5, 4), (1.2, 1.1, -0.4, 3.4), (-1.5, 1, 0.3 * seed, 3), (5, -0.8, 0, 2.4), (-5.1, -0.8, 0, 2.6))]
    s.add(decimate(blend(parts, 0.9, 0.25), 500), (1, 1, 1), True)
    return {"Main": s}

def cave(cap=((0.4, 0.62, 0.32), (0.6, 0.78, 0.4)), dark=(0.36, 0.36, 0.45), stone=(0.5, 0.5, 0.58)):
    s = Sculpt()
    def shade(c, n):
        if n.y > 0.45 and c.y > 13:
            return mixc(*cap, round(n.y * 2) / 2 * 0.5)
        return mixc(dark, stone, round(max(0, min(1, c.y / 26 + n.y * 0.4)) * 4) / 4)
    for i, (x, y, z, sx, sy, sz) in enumerate(((0, 9, -17, 40, 26, 13), (-17.5, 8, -4, 13, 24, 30), (17.5, 8, -4, 13, 24, 30), (0, 21.5, -4, 44, 13, 34), (-19, 4, 11, 12, 15, 13), (19.5, 3, 11, 13, 12, 12), (-6, 26, -8, 22, 9, 18), (10, 25.5, -3, 17, 8, 15))):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=3, radius=0.5)
        for v in bm.verts:  # squarer than a ball
            v.co = v.co.normalized() * 0.5 / max(abs(c) for c in v.co.normalized()) ** 0.55
            v.co *= 1 + noise.noise(v.co * 4 + Vector((i * 7, 0, 0))) * 0.22
        bm.transform(Matrix.Translation((x, y, z)) @ Matrix.Diagonal((sx * 0.86, sy * 0.86, sz * 0.86, 1)))
        s.add(bm, dark, False, shade)
    return {"Main": s}

def cone(s, base, tip, r1, r2, rgb, sides=6, shade=None):
    base, tip = Vector(base), Vector(tip)
    bm = bmesh.new()
    bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r1, radius2=r2, depth=(tip - base).length)
    bm.transform(Matrix.Translation((base + tip) / 2) @ (tip - base).to_track_quat("Z", "Y").to_matrix().to_4x4())
    s.add(bm, rgb, False, shade or (lambda c, n: mixc(rgb, (0, 0, 0), 0.25 * (0.5 - n.y / 2))))

def box(s, center, size, rgb, turn=0, bevel=0.12):
    p = {"shape": "Block", "size": size, "cf": [*center, math.cos(turn), 0, math.sin(turn), 0, 1, 0, -math.sin(turn), 0, math.cos(turn)]}
    s.add(solid(p, bevel), rgb, False, lambda c, n: mixc(rgb, (0, 0, 0), 0.22 * (0.5 - n.y / 2)))

def snowpine():
    s = pine()["Main"]
    for i in range(5):  # snow lying on each ring of branches
        w, y = 9.4 - i * 1.75, 4 + i * 2.5
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=14, radius1=w * 0.4, radius2=w * 0.06, depth=3.1)
        bm.transform(Matrix.Translation((0, y + 2.45, 0)) @ Matrix.Rotation(i * 0.7, 4, "Y") @ SWAP.inverted())
        for k, v in enumerate(sorted((v for v in bm.verts if v.co.y < y + 1.5), key=lambda v: math.atan2(v.co.z, v.co.x))):
            v.co.x *= 1.14 if k % 2 else 0.8; v.co.z *= 1.14 if k % 2 else 0.8
        s.add(bm, (0.93, 0.96, 1), False, lambda c, n: (0.95, 0.98, 1) if n.y > 0.3 else (0.76, 0.85, 0.96))
    return {"Main": s}

def willow():
    s = Sculpt()
    trunk(s, 9, 1.1, 0.6, (0.33, 0.27, 0.2), 1.0)
    low, high = (0.2, 0.36, 0.22), (0.5, 0.62, 0.3)
    s.add(lump((0.6, 11, 0), (8.5, 4.6, 8.5), 2, 0.3, 5), low, False, lambda c, n: mixc(low, high, round(max(0, n.y) * 4) / 4))
    for i in range(22):
        a, r = i * 2.4, 2.4 + (i * 7 % 5) * 0.42
        x, z = 0.6 + math.cos(a) * r, math.sin(a) * r
        tone = mixc(low, high, (i * 3 % 5) / 6)
        drop = 5.2 - (i * 5 % 4) * 1.1
        cone(s, (x, 11, z), (x * 1.16, 10.6 - drop, z * 1.2), 0.75, 0.12, tone, 4)
    return {"Main": s}

def mushroom():
    s, g = Sculpt(), Sculpt()
    for x, z, h, w in ((0, 0, 5.5, 5), (2.6, 1, 2.8, 2.7), (-2.1, 1.6, 2, 2)):
        cone(s, (x, -0.4, z), (x + 0.2, h, z), w * 0.14, w * 0.09, (0.78, 0.72, 0.8), 8)
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
        for v in bm.verts:
            v.co.y = max(v.co.y, -0.06)
        bm.transform(Matrix.Translation((x + 0.2, h - 0.2, z)) @ Matrix.Diagonal((w, w * 0.85, w, 1)))
        s.add(bm, (0.4, 0.2, 0.55), False, lambda c, n: mixc((0.3, 0.14, 0.45), (0.62, 0.32, 0.75), round(max(0, n.y) * 4) / 4))
        for k in range(7):
            a = k * 2.4
            out, up = (0.2 + (k % 3) * 0.12) * w, 0
            up = math.sqrt(max(0, 1 - (out / (w * 0.5)) ** 2)) * w * 0.425
            g.add(lump((x + 0.2 + math.cos(a) * out, h - 0.2 + up, z + math.sin(a) * out), (w * 0.14, w * 0.09, w * 0.14), 1, 0, 0), (1, 1, 1), False)
        for k in range(10):  # glowing gills
            a = k / 10 * math.pi * 2
            cone(g, (x + 0.2 + math.cos(a) * w * 0.12, h - 0.45, z + math.sin(a) * w * 0.12), (x + 0.2 + math.cos(a) * w * 0.42, h - 0.3, z + math.sin(a) * w * 0.42), 0.07 * w ** 0.5, 0.03, (1, 1, 1), 3)
    return {"Main": s, "Glow": g}

def reeds():
    s = Sculpt()
    for i in range(15):
        a, r = i * 2.4, 0.25 + (i * 7 % 6) * 0.24
        x, z, h = math.cos(a) * r, math.sin(a) * r, 3 + (i * 5 % 4) * 0.8
        cone(s, (x, -0.6, z), (x * 1.5, h, z * 1.5), 0.13, 0.02, mixc((0.3, 0.42, 0.18), (0.6, 0.62, 0.28), (i % 4) / 3), 3)
        if i % 3 == 0:
            cone(s, (x * 1.36, h * 0.72, z * 1.36), (x * 1.5, h + 0.1, z * 1.5), 0.2, 0.17, (0.38, 0.22, 0.12), 6)
    return {"Main": s}

def lily():
    s = Sculpt()
    for x, z, w, t in ((0, 0, 2.1, 0), (2.4, 0.8, 1.5, 2), (0.6, 2.2, 1.2, 4)):
        bm = bmesh.new()
        ring = [bm.verts.new((x + math.cos(t + k / 12 * 5.7) * w, 0.04 + 0.05 * (k % 2), z + math.sin(t + k / 12 * 5.7) * w)) for k in range(13)]
        mid = bm.verts.new((x, 0, z))
        for k in range(12):
            bm.faces.new((mid, ring[k + 1], ring[k]))
        bmesh.ops.solidify(bm, geom=bm.faces[:], thickness=0.1)
        s.add(bm, (0.24, 0.5, 0.26), False, lambda c, n: mixc((0.18, 0.42, 0.24), (0.42, 0.66, 0.3), 0.8 * (noise.noise(c * 1.4) > 0)))
    for k in range(9):
        a = k * 2.4
        cone(s, (0.2, 0.1, 0), (0.2 + math.cos(a) * 0.7, 0.75 - (k % 3) * 0.12, math.sin(a) * 0.7), 0.2, 0.03, mixc((1, 0.62, 0.78), (1, 0.92, 0.95), (k % 3) / 2), 4)
    return {"Main": s}

def shards(rgb_low, rgb_high, glow):
    s, g = Sculpt(), Sculpt()
    for i in range(9):
        a, r = i * 2.4, 0 if i == 0 else 0.9 + (i % 3) * 0.55
        h = 8.5 if i == 0 else 5.6 - (i * 3 % 5) * 0.85
        base, tip = Vector((math.cos(a) * r, -0.5, math.sin(a) * r)), Vector((math.cos(a) * r * 2.3, h, math.sin(a) * r * 2.3))
        w = 1.15 if i == 0 else 0.72
        target = g if glow and i % 3 == 1 else s
        shade = lambda c, n, h=h: mixc(rgb_low, rgb_high, round(max(0, min(1, c.y / h * 0.6 + n.y * 0.5 + n.x * 0.25)) * 5) / 5)
        cone(target, base, base.lerp(tip, 0.78), w * 0.8, w, rgb_low, 6, shade)
        cone(target, base.lerp(tip, 0.78), tip, w, 0.05, rgb_high, 6, shade)
    return {"Main": s, "Glow": g} if glow else {"Main": s}

def lavarock():
    s, g = Sculpt(), Sculpt()
    dark = (0.16, 0.13, 0.15)
    for i, (x, y, z, w, h) in enumerate(((0, 1.6, 0, 5, 5.4), (2.6, 0.7, 1.2, 3.2, 3), (-2.3, 0.6, 0.9, 2.8, 2.6), (0.4, 0.4, -2.6, 2.6, 2.2))):
        s.add(lump((x, y, z), (w, h, w * 0.9), 2, 0.9, i * 7 + 3), dark, False, lambda c, n: mixc(dark, (0.36, 0.28, 0.3), round(max(0, n.y) * 3) / 3 * 0.7))
        g.add(lump((x, y - 0.1, z), (w * 0.86, h * 0.86, w * 0.78), 2, 0.5, i * 7 + 60), (1, 1, 1), False)
    return {"Main": s, "Glow": g}

def ruin():
    s = Sculpt()
    stone = (0.5, 0.49, 0.56)
    for side, height in ((-1, 5), (1, 4)):
        for i in range(height):
            box(s, (side * 5 + (i % 2) * 0.16, 1 + i * 2, (i % 3) * 0.12), (3.1 - i * 0.08, 1.94, 3 - i * 0.08), mixc(stone, (0.62, 0.62, 0.68), (i * 3 % 4) / 6), i * 0.07, 0.24)
    for k in range(5):  # what is left of the arch
        a = math.pi * (0.94 - k * 0.12)
        box(s, (math.cos(a) * 5, 10.6 + math.sin(a) * 3.2, 0.1), (2.1, 1.9, 2.7), mixc(stone, (0.4, 0.4, 0.5), (k % 2) * 0.5), 0, 0.24)
    box(s, (2.4, 0.5, 2.8), (2.6, 1.6, 2), stone, 0.6, 0.24)
    box(s, (6.9, 0.5, 2.2), (2, 1.5, 2), mixc(stone, (0.4, 0.4, 0.5), 0.5), 1.1, 0.24)
    for x, y, z, w in ((-5, 10.6, 0, 3), (5, 8.6, 0, 2.6), (2.4, 1.3, 2.8, 2)):
        s.add(lump((x, y, z), (w, 0.7, w), 2, 0.6, x), (0.35, 0.52, 0.28), False)
    return {"Main": s}

def tuft(blade, tip, petals=None):
    s = Sculpt()
    for i in range(9):
        a, h = i * 2.4, 1.1 + (i * 5 % 4) * 0.28
        cone(s, (math.cos(a) * 0.2, -0.3, math.sin(a) * 0.2), (math.cos(a) * 0.85, h, math.sin(a) * 0.85), 0.15, 0.02, mixc(blade, tip, (i % 3) / 2), 3)
    for i in range(3 if petals else 0):
        a = i * 2.1 + 0.5
        x, z, h = math.cos(a) * 0.65, math.sin(a) * 0.65, 1.6 + i * 0.35
        cone(s, (x * 0.4, 0, z * 0.4), (x, h, z), 0.06, 0.05, blade, 3)
        for k in range(5):
            t = k / 5 * math.pi * 2
            cone(s, (x, h, z), (x + math.cos(t) * 0.46, h + 0.16, z + math.sin(t) * 0.46), 0.2, 0.08, petals[i % len(petals)], 4)
        s.add(lump((x, h + 0.1, z), (0.28, 0.24, 0.28), 1, 0, 0), (1, 0.85, 0.35), False)
    return {"Main": s}

def log():
    s = Sculpt()
    bark = (0.36, 0.26, 0.19)
    cone(s, (-4.4, 0.9, 0), (4.2, 1.05, 0.5), 1.15, 0.95, bark, 10, lambda c, n: (0.72, 0.56, 0.38) if abs(n.x) > 0.9 else mixc(bark, (0.24, 0.17, 0.13), 0.6 * (noise.noise(c * 1.5) > 0)))
    cone(s, (1.5, 1.5, 0.3), (2.4, 3.2, 1.1), 0.36, 0.2, bark, 6)
    s.add(lump((-1.6, 1.9, 0), (3.6, 0.8, 1.8), 2, 0.6, 4), (0.36, 0.55, 0.26), False)
    for x, y, z in ((3, 1.1, -0.8), (2.3, 0.8, -1), (-3.4, 1, -1)):
        cone(s, (x, y, z), (x, y + 0.12, z - 0.7), 0.5, 0.56, (0.85, 0.55, 0.3), 8)
    return {"Main": s}

def lantern():
    s, g = Sculpt(), Sculpt()
    iron, wood = (0.2, 0.2, 0.27), (0.4, 0.27, 0.19)
    box(s, (0, 0.4, 0), (2, 1.2, 2), (0.45, 0.45, 0.52), 0, 0.25)
    box(s, (0, 5.4, 0), (0.7, 9.4, 0.7), wood, 0.1, 0.14)
    box(s, (0, 9.4, -0.9), (0.5, 0.5, 3.4), wood, 0, 0.12)
    cone(s, (0, 7.6, 0), (0, 9.2, -1.6), 0.18, 0.18, wood, 5)
    box(s, (0, 8.75, -2.2), (0.12, 0.9, 0.12), iron, 0, 0)
    cone(s, (0, 7.75, -2.2), (0, 8.6, -2.2), 1.15, 0.2, iron, 6)
    cone(s, (0, 5.9, -2.2), (0, 6.15, -2.2), 0.7, 0.8, iron, 6)
    for k in range(6):
        a = k / 6 * math.pi * 2
        cone(s, (math.cos(a) * 0.7, 6.1, -2.2 + math.sin(a) * 0.7), (math.cos(a) * 0.82, 7.85, -2.2 + math.sin(a) * 0.82), 0.09, 0.09, iron, 4)
    g.add(lump((0, 6.95, -2.2), (1.25, 1.6, 1.25), 2, 0, 0), (1, 1, 1), False)
    return {"Main": s, "Glow": g}

def podium():
    """three pillars for the best players: middle 1st, left 2nd, right 3rd (seen from the front, -Z)"""
    s, g = Sculpt(), Sculpt()
    stone, dark = (0.42, 0.42, 0.52), (0.24, 0.23, 0.33)
    for x, h, w, metal in ((0, 6, 9.6, (1, 0.8, 0.3)), (10.4, 4, 9, (0.82, 0.87, 0.93)), (-10.4, 2.8, 9, (0.83, 0.52, 0.3))):
        cone(s, (x, -0.3, 0), (x, 0.9, 0), w * 0.6, w * 0.56, dark, 8)
        cone(s, (x, 0.9, 0), (x, h - 0.9, 0), w * 0.49, w * 0.45, stone, 8, lambda c, n: mixc(dark, stone, 0.55 + 0.45 * n.y + 0.2 * (noise.noise(c) > 0)))
        cone(s, (x, h - 0.9, 0), (x, h - 0.45, 0), w * 0.5, w * 0.54, metal, 8)
        cone(s, (x, h - 0.45, 0), (x, h, 0), w * 0.54, w * 0.52, dark, 8)
        cone(g, (x, h - 1.12, 0), (x, h - 0.92, 0), w * 0.49, w * 0.49, (1, 1, 1), 8)
        for k in range(8):  # claws gripping the rim
            a = (k + 0.5) / 8 * math.pi * 2
            p = Vector((math.cos(a), 0, math.sin(a)))
            c = Vector((x, 0, 0))
            cone(s, c + p * w * 0.5 + Vector((0, h - 1.9, 0)), c + p * w * 0.61 + Vector((0, h - 0.6, 0)), 0.34, 0.26, metal, 5)
            cone(s, c + p * w * 0.61 + Vector((0, h - 0.7, 0)), c + p * w * 0.5 + Vector((0, h + 0.55, 0)), 0.27, 0.03, metal, 5)
    return {"Main": s, "Glow": g}

def scoreboard():
    """horned frame; the screen in the middle is 26 x 13, centred 11 above the ground, on both faces"""
    s, g = Sculpt(), Sculpt()
    wood, dark, bone, iron = (0.36, 0.24, 0.18), (0.2, 0.14, 0.13), (0.88, 0.82, 0.7), (0.26, 0.26, 0.34)
    box(s, (0, 11, 0), (26.6, 13.6, 0.7), (0.1, 0.1, 0.17), 0, 0.05)
    for side in (-1, 1):
        box(s, (side * 14.2, 9.4, 0), (2.2, 19.4, 2.2), wood, 0, 0.3)
        box(s, (side * 14.2, 0.8, 0), (3.6, 2.2, 3.6), (0.42, 0.42, 0.5), 0, 0.35)
        for y in (5, 11, 17):
            box(s, (side * 14.2, y, 0), (2.5, 0.8, 2.5), iron, 0, 0.12)
        pts = [Vector(p) for p in ((side * 14.2, 18.8, 0), (side * 16.6, 21.4, 0), (side * 16.8, 24.4, 0), (side * 14.8, 26.8, 0))]
        for i in range(3):
            cone(s, pts[i], pts[i + 1], 1.1 - i * 0.36, max(0.05, 0.74 - i * 0.36), bone, 7)
        g.add(lump((side * 14.2, 19.6, -1.2), (1, 1, 1), 2, 0, 0), (1, 1, 1), False)
        g.add(lump((side * 14.2, 19.6, 1.2), (1, 1, 1), 2, 0, 0), (1, 1, 1), False)
    box(s, (0, 3.9, 0), (28, 1.2, 1.6), wood, 0, 0.25)
    box(s, (0, 18.3, 0), (28, 1.6, 1.9), wood, 0, 0.3)
    for k in range(-5, 6):  # teeth along the top
        cone(s, (k * 2.3, 18.9, 0), (k * 2.4, 21.6 - abs(k) * 0.28, 0), 0.62, 0.04, bone if k % 2 else dark, 5)
    return {"Main": s, "Glow": g}

def flagpole():
    s = Sculpt()
    box(s, (0, 0.3, 0), (1.8, 1, 1.8), (0.45, 0.45, 0.52), 0, 0.2)
    cone(s, (0, 0, 0), (0, 16, 0), 0.24, 0.17, (0.86, 0.86, 0.9), 8)
    s.add(lump((0, 16.2, 0), (0.8, 0.8, 0.8), 2, 0, 0), (1, 0.8, 0.3), False)
    return {"Main": s}

def thorn():
    """one curved spike, one stud tall; the game colours and stretches it"""
    s = Sculpt()
    at = [Vector((0, t - 0.1, 0.22 * t * t)) for t in (0, 0.3, 0.6, 0.85, 1.1)]
    for a, b, r1, r2 in zip(at, at[1:], (0.15, 0.125, 0.085, 0.045), (0.125, 0.085, 0.045, 0.004)):
        cone(s, a, b, r1, r2, (1, 1, 1), 7)
    return {"Trim": s}

def waystone():
    """a carved standing stone on two steps, with a crystal floating over it; the front is -Z"""
    s, g = Sculpt(), Sculpt()
    stone, dark = (0.55, 0.54, 0.62), (0.34, 0.33, 0.42)
    cone(s, (0, -0.4, 0), (0, 0.6, 0), 5.4, 5.1, dark, 8)
    cone(s, (0, 0.6, 0), (0, 1.4, 0), 3.9, 3.6, stone, 8)
    for y, w, d, turn in ((3.2, 3.9, 2.5, 0.03), (6.3, 3.5, 2.25, -0.04), (9.1, 3.0, 2.0, 0.05)):
        box(s, (0, y, 0), (w, 3.2, d), mixc(stone, dark, 0.12 * (y > 5)), turn, 0.34)
    for side in (-1, 1):  # horns holding the crystal
        tube(s, ((side * 1.1, 10.3, 0), (side * 2.0, 11.8, 0), (side * 2.1, 13.5, 0), (side * 1.4, 14.9, 0)), (0.6, 0.46, 0.3, 0.05), dark, 6)
    cone(g, (0, 11.3, 0), (0, 13, 0), 0.05, 0.95, (1, 1, 1), 5)
    cone(g, (0, 13, 0), (0, 15.4, 0), 0.95, 0.04, (1, 1, 1), 5)
    for face in (-1, 1):
        z = face * 1.34
        for k in range(10):  # a ring of light and a mark inside it
            a = k / 10 * math.tau
            box(g, (math.cos(a) * 1.05, 6 + math.sin(a) * 1.05, z * 0.9), (0.42, 0.42, 0.3), (1, 1, 1), 0, 0)
        box(g, (0, 6, z * 0.9), (0.34, 1.3, 0.3), (1, 1, 1), 0, 0)
        box(g, (0, 2.9, z), (1.7, 0.3, 0.16), (1, 1, 1), 0, 0)
        box(g, (0, 9.1, z * 0.8), (1.1, 0.26, 0.16), (1, 1, 1), 0, 0)
    for k in range(8):
        a = (k + 0.5) / 8 * math.tau
        box(g, (math.cos(a) * 4.4, 0.62, math.sin(a) * 4.4), (0.5, 0.14, 0.5), (1, 1, 1), -a, 0)
    return {"Main": s, "Glow": g}

def tent():
    """canvas over crossed poles, open toward -Z; the game colours the canvas (Trim)"""
    s, c = Sculpt(), Sculpt()
    wood = (0.42, 0.29, 0.2)
    for z in (-5.6, 5.6):
        for side in (-1, 1):
            cone(s, (side * 5.3, -0.3, z), (-side * 0.9, 9.6, z), 0.24, 0.18, wood, 6)
    cone(s, (0, 8.3, -6.6), (0, 8.3, 6.6), 0.22, 0.22, wood, 6)
    bm = bmesh.new()
    rows = 7
    for side in (-1, 1):  # cloth sagging between the poles
        grid = []
        for i in range(rows):
            t = i / (rows - 1)
            line = []
            for k in range(7):
                u = k / 6
                sag = math.sin(t * math.pi) * 0.45 + math.sin(u * math.pi) * 0.35 * (0.4 + t)
                line.append(bm.verts.new((side * (0.16 + t * 5.2 - sag * 0.8), 8.5 - t * 8.3 - sag * 0.35, -5.4 + u * 10.8)))
            grid.append(line)
        for i in range(rows - 1):
            for k in range(6):
                f = (grid[i][k], grid[i][k + 1], grid[i + 1][k + 1], grid[i + 1][k])
                bm.faces.new(f if side < 0 else f[::-1])
    back = [bm.verts.new(p) for p in ((-5, 0.2, 5.3), (5, 0.2, 5.3), (0, 8.3, 5.3))]
    bm.faces.new(back)
    solidify = bmesh.ops.solidify(bm, geom=list(bm.faces), thickness=0.14)
    c.add(bm, (1, 1, 1), False, lambda q, n: (1, 1, 1) if int((q.z + 20) / 1.8) % 2 else (0.82, 0.8, 0.78))
    box(s, (-2.5, 0.5, 1.4), (3, 0.9, 6.2), (0.5, 0.36, 0.3), 0, 0.3)  # a bedroll
    box(s, (-2.5, 1.05, 3.9), (2.4, 0.6, 1.2), (0.85, 0.8, 0.7), 0, 0.25)
    box(s, (2.7, 0.9, 3), (2.1, 1.8, 2.1), wood, 0.3, 0.14)
    return {"Main": s, "Trim": c}

def firepit():
    s, g = Sculpt(), Sculpt()
    for k in range(11):
        a = k / 11 * math.tau
        s.add(lump((math.cos(a) * 2.9, 0.3, math.sin(a) * 2.9), (1.5, 1.2 + k % 3 * 0.2, 1.4), 1, 0.3, k), (0.48, 0.47, 0.54), False)
    for k in range(5):
        a = k / 5 * math.tau + 0.3
        cone(s, (math.cos(a) * 1.9, 0.2, math.sin(a) * 1.9), (-math.cos(a) * 0.3, 2.3, -math.sin(a) * 0.3), 0.34, 0.24, (0.33, 0.22, 0.16), 6)
    for k in range(7):  # embers, and tongues of fire
        a = k * 2.4
        g.add(lump((math.cos(a) * (0.3 + k * 0.18), 0.35, math.sin(a) * (0.3 + k * 0.18)), (0.6, 0.35, 0.6), 1, 0.2, k), (1, 1, 1), False)
    for k, (x, z, h) in enumerate(((0, 0, 4), (0.7, 0.4, 2.9), (-0.7, 0.3, 3.1), (0.1, -0.8, 2.6))):
        tube(g, ((x, 0.3, z), (x * 1.2, h * 0.36, z * 1.2), (x * 0.9 + 0.2, h * 0.7, z), (x * 0.6, h, z)), (0.5, 0.62, 0.34, 0.02), (1, 1, 1), 5)
    return {"Main": s, "Glow": g}

def signpost():
    s = Sculpt()
    wood = (0.44, 0.31, 0.21)
    for k in range(4):
        s.add(lump((math.cos(k * 1.7) * 0.9, 0.2, math.sin(k * 1.7) * 0.9), (1.3, 1, 1.2), 1, 0.3, k), (0.48, 0.47, 0.54), False)
    cone(s, (0, -0.6, 0), (0.1, 10.4, 0), 0.5, 0.38, wood, 7)
    cone(s, (0.1, 10.4, 0), (0.1, 11.3, 0), 0.56, 0.05, mixc(wood, (0, 0, 0), 0.3), 7)
    return {"Main": s}

def signboard():
    """an arrow plank; it points to +X and both faces can be written on"""
    s = Sculpt()
    wood = (0.62, 0.45, 0.29)
    bm = bmesh.new()
    line = ((-3.9, -0.72), (-3.5, 0), (-3.9, 0.78), (2.9, 0.84), (4.2, 0.02), (2.9, -0.8))
    front = [bm.verts.new((x, y, -0.17)) for x, y in line]
    rear = [bm.verts.new((x, y, 0.17)) for x, y in line]
    bm.faces.new(front); bm.faces.new(rear[::-1])
    for i in range(6):
        bm.faces.new((front[i], rear[i], rear[(i + 1) % 6], front[(i + 1) % 6]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    s.add(bm, wood, False)
    for z in (-0.2, 0.2):
        s.add(lump((0, 0, z), (0.3, 0.3, 0.16), 1, 0, 0), (0.25, 0.25, 0.3), False)
    return {"Main": s}

def bones():
    """what is left of something enormous: it lies along Z, the skull at -Z, about 60 long"""
    s = Sculpt()
    bone, old = (0.86, 0.82, 0.7), (0.6, 0.55, 0.45)
    tone = lambda c, n: mixc(old, bone, max(0, min(1, 0.35 + 0.5 * n.y + 0.5 * noise.noise(c * 0.5))))
    spine = [(math.sin(i * 0.35) * 1.2, 15 - abs(i - 4) ** 1.7 * 0.5, -14 + i * 4.2) for i in range(11)]
    for i, p in enumerate(spine):
        w = 3 - abs(i - 4) * 0.2
        s.add(lump(p, (w * 1.1, w, 2.9), 2, 0.25, i), bone, False, tone)
        cone(s, (p[0], p[1] + 0.8, p[2]), (p[0], p[1] + w * 1.25, p[2] + 1.2), w * 0.28, 0.1, bone, 5, tone)
    for i in range(1, 8):  # ribs, two of them broken
        x, y, z = spine[i]
        reach = 10.5 - abs(i - 3.5) * 1.15
        for side in (-1, 1):
            stop = 3 if (i, side) in ((3, 1), (6, -1)) else 5
            pts = [(x + side * reach * math.sin(t * 2.5), y * (0.52 + 0.48 * math.cos(t * 2.9)) - 0.8 * t, z + 1.5 * t) for t in (0.06, 0.24, 0.45, 0.68, 0.9, 1.05)]
            tube(s, pts[:stop + 1], (0.95, 0.9, 0.8, 0.68, 0.5, 0.16), bone, 7, tone)
    y0, z0 = spine[0][1], spine[0][2]
    tube(s, ((0, y0, z0), (0.5, y0 * 0.62, z0 - 4), (0.9, 5.4, z0 - 7)), (1.5, 1.35, 1.3), bone, 7, tone)
    k = Vector((1, 4.2, z0 - 13))
    s.add(lump(k, (9, 7.4, 9.5), 2, 0.5, 3), bone, False, tone)
    s.add(lump(k + Vector((0, -0.9, -6.4)), (6, 4.6, 7.5), 2, 0.4, 5), bone, False, tone)
    for side in (-1, 1):
        s.add(lump(k + Vector((side * 2.05, 0.95, -2.95)), (2.5, 2.3, 2.5), 2, 0.1, 0), (0.1, 0.07, 0.1), False)
        tube(s, [k + Vector(p) for p in ((side * 0.7, 1.5, -4.5), (side * 1.9, 2.5, -4.1), (side * 3.5, 2.3, -2.9), (side * 4.3, 1, -1.7))], (0.4, 0.62, 0.62, 0.35), bone, 6, tone)
        s.add(lump(k + Vector((side * 0.75, -0.2, -9.5)), (0.75, 1.1, 1.2), 1, 0, 0), (0.1, 0.07, 0.1), False)
        tube(s, [k + Vector(p) for p in ((side * 3.4, 2, 1.5), (side * 7, 4.5, 3), (side * 9.4, 8.6, 1), (side * 9, 12.4, -3.4))], (1.5, 1.2, 0.8, 0.08), old, 7, tone)
        for t in range(5):
            at = k + Vector((side * (2.5 - t * t * 0.1), -1.9, -4.4 - t * 1.05))
            cone(s, at, at + Vector((0, -1.9 if t != 3 else -2.8, 0)), 0.48, 0.04, bone, 5, tone)
    for i in range(3):  # the tail sinks into the ground
        cone(s, (spine[-1][0] + i * 0.8, 3.4 - i * 1.5, 29 + i * 3.4), (spine[-1][0] + 0.8 + i * 0.8, 1.9 - i * 1.5, 32.4 + i * 3.4), 1.3 - i * 0.3, 1 - i * 0.3, bone, 6, tone)
    return {"Main": s}

def great(low, high, seed, weep=False):
    """a tree many times older than the rest, 24 tall here and three times that in the game"""
    s = Sculpt()
    bark = (0.36, 0.27, 0.2)
    grain = lambda c, n: mixc(bark, (0.16, 0.11, 0.1), 0.5 + 0.5 * math.sin(math.atan2(c.z, c.x) * 9 + c.y))
    tube(s, ((0, -0.5, 0), (0.2, 3, 0.1), (-0.2, 7, 0.2), (0.3, 11, 0)), (2.5, 1.7, 1.4, 1.1), bark, 11, grain)
    for k in range(7):  # roots
        a = k / 7 * math.tau + 0.3
        tube(s, [(math.cos(a) * r, y, math.sin(a) * r) for r, y in ((1.3, 2.3), (2.6, 0.8), (4.2, 0.15), (5.6, -0.5))], (0.75, 0.6, 0.4, 0.12), bark, 6, grain)
    blobs = [(0.2, 17.5, 0, 8.6)]
    for k in range(6):
        a = k / 6 * math.tau + seed
        r, y = 6.4 + k % 2 * 1.3, 12.6 + k % 3 * 1.2
        tube(s, ((0, 9.4, 0), (math.cos(a) * r * 0.5, y - 1.9, math.sin(a) * r * 0.5), (math.cos(a) * r, y, math.sin(a) * r)), (0.8, 0.55, 0.3), bark, 6, grain)
        blobs.append((math.cos(a) * r, y + 0.8, math.sin(a) * r, 7 - k % 2))
        blobs.append((math.cos(a + 0.5) * 3.7, 17.6 + k % 2 * 1.2, math.sin(a + 0.5) * 3.7, 5.8))
    for i, (x, y, z, w) in enumerate(blobs):
        s.add(lump((x, y, z), (w, w * 0.74, w), 2, 0.5, seed + i), low, False, lambda c, n: mixc(low, high, round(max(0, min(1, 0.25 + n.y * 0.6 + noise.noise(c * 0.6) * 0.3)) * 5) / 5))
    for k in range(40 if weep else 0):  # long curtains of leaves
        a, r = k * 2.4, 5.4 + k * 7 % 5 * 0.85
        x, z, drop = math.cos(a) * r, math.sin(a) * r, 6.5 + k * 5 % 4 * 1.3
        cone(s, (x, 13, z), (x * 1.13, 13 - drop, z * 1.13), 0.95, 0.14, mixc(low, high, (k * 3 % 5) / 5), 4)
    return {"Main": s}

# hats for beasts: the head's top is at 0, the opening is about 1 wide, the front is -Z ----

def tube(s, pts, radii, rgb, sides=7, shade=None):
    pts = [Vector(p) for p in pts]
    for a, b, r1, r2 in zip(pts, pts[1:], radii, radii[1:]):
        cone(s, a, b, r1, r2, rgb, sides, shade)

def hoop(s, radius, y, thick, rgb, sides=24, tilt=0.0, shade=None, wide=1.0):
    pts = [(math.cos(k / sides * math.tau) * radius, y + math.cos(k / sides * math.tau) * tilt, math.sin(k / sides * math.tau) * radius * wide) for k in range(sides + 1)]
    tube(s, pts, [thick] * (sides + 1), rgb, 6, shade)

def lathe(s, profile, rgb, sides=20, shade=None):
    """profile: (radius, y) from bottom to top, turned around the middle"""
    bm = bmesh.new()
    rings = [[bm.verts.new((math.cos(k / sides * math.tau) * r, y, math.sin(k / sides * math.tau) * r)) for k in range(sides)] for r, y in profile]
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], b[k], b[(k + 1) % sides], a[(k + 1) % sides]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    s.add(bm, rgb, True, shade)

def party_hat():
    s = Sculpt()
    reds = ((0.95, 0.3, 0.42), (1, 0.85, 0.3), (0.3, 0.7, 0.95), (0.98, 0.96, 0.92))
    turn = lambda c: reds[int(((math.atan2(c.z, c.x) / math.tau) + c.y * 0.55) * 8) % 4]
    lathe(s, [(0.5 * (1 - t) + 0.02, 1.25 * t) for t in [i / 14 for i in range(15)]], reds[0], 32, lambda c, n: turn(c))
    for k in range(16):
        a = k / 16 * math.tau
        s.add(lump((math.cos(a) * 0.5, 0.02, math.sin(a) * 0.5), (0.2, 0.15, 0.2), 2, 0.3, k), reds[3], True)
    for k in range(18):
        v = Vector((math.sin(k * 2.4) * math.cos(k), math.cos(k * 2.4) * 0.8, math.sin(k * 2.4) * math.sin(k))) * 0.15
        cone(s, (0, 1.28, 0), Vector((0, 1.28, 0)) + v * 1.5, 0.07, 0.015, reds[1], 5)
    return {"Main": s}

def flower_crown():
    s = Sculpt()
    green, petals = (0.3, 0.58, 0.26), ((1, 0.55, 0.68), (1, 0.93, 0.6), (0.75, 0.6, 1), (1, 0.8, 0.86))
    for j in range(3):
        pts = [(math.cos(k / 24 * math.tau) * (0.52 + 0.03 * math.sin(k * 1.5 + j * 2.1)), 0.06 + 0.05 * math.cos(k * 1.5 + j * 2.1), math.sin(k / 24 * math.tau) * (0.52 + 0.03 * math.sin(k * 1.5 + j * 2.1))) for k in range(25)]
        tube(s, pts, [0.035] * 25, mixc(green, (0.4, 0.26, 0.16), 0.3 * j), 5)
    for k in range(22):
        a = k * 2.4
        o = Vector((math.cos(a), 0, math.sin(a)))
        cone(s, o * 0.52 + Vector((0, 0.08, 0)), o * 0.72 + Vector((o.z * 0.12, 0.1 + 0.12 * (k % 3), -o.x * 0.12)), 0.07, 0.01, mixc(green, (0.75, 0.85, 0.35), 0.2 * (k % 3)), 4)
    for k in range(9):
        a = k / 9 * math.tau - math.pi / 2
        o, big = Vector((math.cos(a), 0, math.sin(a))), 1.35 if k == 0 else 0.85 + 0.15 * (k % 2)
        c, up = o * 0.56 + Vector((0, 0.12, 0)), (o * 0.75 + Vector((0, 0.66, 0))).normalized()
        across = up.cross(Vector((0, 1, 0.01))).normalized()
        other = up.cross(across)
        rgb = petals[k % 4]
        for j in range(6):
            w = across * math.cos(j / 6 * math.tau) + other * math.sin(j / 6 * math.tau)
            bm = bmesh.new()
            bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
            m = Matrix((w, up, w.cross(up))).transposed().to_4x4()
            bm.transform(Matrix.Translation(c + w * 0.09 * big + up * 0.03) @ m @ Matrix.Diagonal((0.16 * big, 0.05, 0.12 * big, 1)))
            s.add(bm, rgb, True, lambda q, n, c=c, rgb=rgb: mixc((1, 1, 0.92), rgb, min(1, round((q - c).length / (0.13 * big) * 4) / 4)))
        s.add(lump(c + up * 0.055, (0.1 * big, 0.1 * big, 0.1 * big), 2, 0.1, k), (1, 0.78, 0.25), True)
    return {"Main": s}

def horn_helm():
    s = Sculpt()
    iron, brass, bone = (0.42, 0.44, 0.52), (0.92, 0.68, 0.3), (0.9, 0.84, 0.7)
    lathe(s, [(0.56 * math.cos(t), 0.6 * math.sin(t) - 0.02) for t in [i / 9 * 1.5 for i in range(10)]], iron, 24)
    hoop(s, 0.56, 0.02, 0.06, brass)
    for turn in (0, math.pi / 2):
        pts = [Vector((0.585 * math.cos(t), 0.62 * math.sin(t), 0)) for t in [i / 12 * math.pi for i in range(13)]]
        tube(s, [(p.x * math.cos(turn), p.y, p.x * math.sin(turn)) for p in pts], [0.045] * 13, brass, 6)
    for k in range(12):
        a = (k + 0.5) / 12 * math.tau
        s.add(lump((math.cos(a) * 0.61, 0.02, math.sin(a) * 0.61), (0.08, 0.08, 0.08), 1, 0, 0), mixc(brass, (1, 1, 1), 0.35), True)
    cone(s, (0, 0.05, -0.6), (0, -0.28, -0.64), 0.09, 0.05, brass, 5)
    for side in (-1, 1):
        cone(s, (side * 0.44, 0.2, 0), (side * 0.66, 0.28, 0), 0.2, 0.17, brass, 10)
        t = [i / 7 for i in range(8)]
        pts = [(side * (0.6 + 0.62 * math.sin(k * 1.75)), 0.26 + 0.95 * k ** 1.7, -0.22 * k * k) for k in t]
        tube(s, pts, [0.16 * (1 - k) ** 0.8 + 0.008 for k in t], bone, 9, lambda c, n: mixc(bone, (0.35, 0.26, 0.24), max(0, min(1, round((c.y - 0.55) * 5) / 5)) if c.y > 0.55 else 0))
    return {"Main": s}

def crown():
    s, g = Sculpt(), Sculpt()
    gold, deep, red = (1, 0.77, 0.24), (0.85, 0.52, 0.14), (0.62, 0.1, 0.2)
    lathe(s, [(0.5, 0), (0.52, 0.02), (0.55, 0.3), (0.5, 0.31), (0.47, 0.05)], gold, 28)
    hoop(s, 0.53, 0.03, 0.05, deep, 28); hoop(s, 0.555, 0.28, 0.035, deep, 28)
    s.add(lump((0, 0.24, 0), (0.92, 0.52, 0.92), 3, 0.06, 2), red, True)
    for k in range(8):
        a = k / 8 * math.tau - math.pi / 2
        o, tall = Vector((math.cos(a), 0, math.sin(a))), 0.5 if k % 2 == 0 else 0.3
        side = Vector((-o.z, 0, o.x))
        root = o * 0.54 + Vector((0, 0.28, 0))
        for w in (-1, 1):
            cone(s, root + side * w * 0.13, o * 0.62 + Vector((0, 0.28 + tall, 0)), 0.055, 0.04, gold, 6)
        cone(s, root, o * 0.62 + Vector((0, 0.28 + tall * 0.95, 0)), 0.12, 0.03, gold, 4)
        tip = o * 0.62 + Vector((0, 0.32 + tall, 0))
        s.add(lump(tip, (0.13, 0.13, 0.13), 2, 0, 0), mixc(gold, (1, 1, 1), 0.3), True)
        gem = o * 0.585 + Vector((0, 0.165, 0))
        r = 0.085 if k % 2 == 0 else 0.055
        cone(s, gem - o * 0.06, gem - o * 0.01, r * 1.35, r * 1.3, deep, 8)
        cone(g, gem - o * 0.02, gem + o * 0.05, r, r * 0.5, (1, 1, 1), 6)
    return {"Main": s, "Glow": g}

def wizard_hat():
    s, g = Sculpt(), Sculpt()
    cloth, light, band = (0.3, 0.2, 0.62), (0.48, 0.34, 0.86), (0.96, 0.74, 0.3)
    shade = lambda c, n: mixc(cloth, light, max(0, min(1, round((0.45 + 0.4 * n.y + 0.3 * noise.noise(c * 3)) * 6) / 6)))
    bm = bmesh.new(); sides, rings = 28, []
    for r, y in ((0.4, 0.05), (0.7, 0.0), (0.98, -0.05), (1.0, -0.01), (0.7, 0.07), (0.5, 0.12)):
        rings.append([bm.verts.new((math.cos(k / sides * math.tau) * r, y + (0.09 * math.sin(k / sides * math.tau * 2 + 0.6) * max(0, r - 0.5) * 2), math.sin(k / sides * math.tau) * r)) for k in range(sides)])
    for a, b in zip(rings, rings[1:]):
        for k in range(sides):
            bm.faces.new((a[k], b[k], b[(k + 1) % sides], a[(k + 1) % sides]))
    bm.faces.new(rings[0])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    s.add(bm, cloth, True, shade)
    t = [i / 9 for i in range(10)]
    pts = [Vector((0.28 * k ** 3, 0.08 + 1.35 * k - 0.22 * k ** 4, 0.42 * k ** 2.6)) for k in t]
    radii = [0.5 * (1 - k) ** 0.9 * (1 + 0.07 * math.sin(i * 2.2)) + 0.02 for i, k in enumerate(t)]
    tube(s, pts, radii, cloth, 16, shade)
    lathe(s, [(0.52, 0.08), (0.53, 0.1), (0.5, 0.24), (0.47, 0.25)], band, 24)
    box(s, (0, 0.17, -0.53), (0.22, 0.2, 0.07), mixc(band, (1, 1, 1), 0.4), 0, 0.02)
    for k in range(7):
        a, h = k * 2.4 + 0.9, 0.36 + (k % 4) * 0.17
        r = 0.5 * (1 - (h - 0.08) / 1.35) ** 0.9 + 0.02
        o = Vector((math.cos(a), 0.3, math.sin(a))).normalized()
        c = Vector((math.cos(a) * r, h, math.sin(a) * r + 0.42 * ((h - 0.08) / 1.35) ** 2.6))
        side = o.cross(Vector((0, 1, 0))).normalized(); up = side.cross(o)
        for j in range(5):
            b = j / 5 * math.tau
            cone(g, c, c + (side * math.sin(b) + up * math.cos(b)) * 0.085 + o * 0.015, 0.035, 0.004, (1, 1, 1), 4)
    g.add(lump(pts[-1], (0.13, 0.13, 0.13), 2, 0, 0), (1, 1, 1), True)
    return {"Main": s, "Glow": g}

def pirate_hat():
    s = Sculpt()
    felt, trim, bone = (0.17, 0.15, 0.21), (0.95, 0.72, 0.28), (0.95, 0.93, 0.86)
    lathe(s, [(0.52, 0), (0.53, 0.2), (0.44, 0.42), (0.2, 0.5), (0.02, 0.5)], felt, 24)
    bm, n = bmesh.new(), 40
    low, high = [], []
    for k in range(n):
        a = k / n * math.tau
        x, z = math.cos(a), math.sin(a)
        lift = 0.26 + 0.44 * max(0, -z) ** 1.5 + 0.26 * max(0, z) ** 2 - 0.12 * abs(x) ** 8
        low.append(((x * 0.55, -0.03, z * 0.52), (x * 0.5, 0.0, z * 0.48)))
        high.append(((x * (0.66 + 0.4 * abs(x) ** 5), lift, z * 0.68), (x * (0.6 + 0.4 * abs(x) ** 5), lift, z * 0.62)))
    outer = [[bm.verts.new(q[i]) for q in low] for i in (0, 1)] + [[bm.verts.new(q[i]) for q in high] for i in (0, 1)]
    lo, li, ho, hi = outer
    for k in range(n):
        j = (k + 1) % n
        for a, b in ((lo, ho), (hi, li), (ho, hi), (li, lo)):
            bm.faces.new((a[k], b[k], b[j], a[j]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    s.add(bm, felt, True)
    rim = [Vector(q[0]) for q in high]
    tube(s, rim + rim[:1], [0.032] * (n + 1), trim, 5)
    s.add(lump((0, 0.4, -0.67), (0.3, 0.28, 0.12), 2, 0, 0), bone, True)
    box(s, (0, 0.27, -0.665), (0.17, 0.1, 0.09), bone, 0, 0.02)
    for side in (-1, 1):
        s.add(lump((side * 0.065, 0.4, -0.725), (0.085, 0.09, 0.05), 1, 0, 0), (0.08, 0.06, 0.1), True)
        cone(s, (side * -0.23, 0.17, -0.62), (side * 0.23, 0.31, -0.63), 0.03, 0.03, bone, 6)
        for d in (-0.025, 0.025):
            s.add(lump((side * 0.24, 0.31 + d, -0.63), (0.07, 0.07, 0.07), 1, 0, 0), bone, True)
    for k in range(9):  # a feather
        t = k / 8
        c = Vector((0.5 + 0.38 * t, 0.42 + 0.62 * t - 0.2 * t * t, 0.12 + 0.34 * t))
        for side in (-1, 1):
            cone(s, c, c + Vector((0.12 * side * (1.2 - t), 0.13, 0.1 * side)), 0.05, 0.01, mixc((0.9, 0.22, 0.25), (1, 0.6, 0.4), t), 4)
    return {"Main": s}

def halo():
    s, g = Sculpt(), Sculpt()
    hoop(g, 0.62, 0.62, 0.065, (1, 1, 1), 32)
    hoop(s, 0.74, 0.62, 0.028, (1, 0.8, 0.3), 32)
    for k in range(8):
        a = k / 8 * math.tau - math.pi / 2
        o = Vector((math.cos(a), 0, math.sin(a)))
        c = o * 0.74 + Vector((0, 0.62, 0))
        cone(s, c, c + o * (0.24 if k % 2 == 0 else 0.14), 0.05, 0.004, (1, 0.84, 0.36), 5)
        cone(s, c, o * 0.66 + Vector((0, 0.62, 0)), 0.03, 0.03, (1, 0.8, 0.3), 5)
    return {"Main": s, "Glow": g}

def laurel():
    """golden leaves, open at the front: only for duel champions"""
    s, g = Sculpt(), Sculpt()
    gold, deep = (1, 0.86, 0.36), (0.95, 0.66, 0.2)
    for side in (-1, 1):
        ring = [math.pi / 2 + side * (0.04 + k / 14 * 2.75) for k in range(15)]
        pts = [Vector((math.cos(a) * 0.54, 0.05 + 0.1 * k / 14, math.sin(a) * 0.54)) for k, a in enumerate(ring)]
        tube(s, pts, [0.035 * (1 - k / 20) for k in range(15)], deep, 6)
        for k in range(1, 15, 2):
            c = pts[k]
            o = Vector((c.x, 0, c.z)).normalized()
            ahead = (pts[k] - pts[k - 1]).normalized()
            for lift, spread in ((0.75, 0.45), (-0.1, 0.8)):
                way = (ahead * 0.8 + Vector((0, lift, 0)) + o * spread).normalized()
                size = 0.44 - 0.009 * k
                flat_ = way.cross(o).normalized()
                bm = bmesh.new()
                bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
                for v in bm.verts:  # pointed at the end
                    v.co.x *= 1 - 0.75 * max(0, v.co.z * 2) ** 2
                m = Matrix((flat_, flat_.cross(way), way)).transposed().to_4x4()
                bm.transform(Matrix.Translation(c + way * size * 0.5) @ m @ Matrix.Diagonal((0.2, 0.05, size, 1)))
                s.add(bm, gold, True, lambda q, n, lift=lift: mixc(deep, gold, max(0, min(1, round((0.55 + 0.5 * n.y + 0.2 * lift) * 5) / 5))))
    s.add(lump((0, 0.06, 0.55), (0.16, 0.16, 0.1), 2, 0, 0), deep, True)
    g.add(lump((0, 0.17, -0.56), (0.17, 0.2, 0.1), 2, 0, 0), (1, 1, 1), True)
    hoop(s, 0.53, 0.05, 0.025, deep)
    return {"Main": s, "Glow": g}

HATS = {"HatLaurel": laurel, "HatParty": party_hat, "HatFlower": flower_crown, "HatHorns": horn_helm, "HatCrown": crown, "HatWizard": wizard_hat, "HatPirate": pirate_hat, "HatHalo": halo}

NATURE = {
    **HATS,
    "Thorn": thorn,
    "Waystone": waystone, "Tent": tent, "Firepit": firepit, "Signpost": signpost, "SignBoard": signboard, "Bones": bones,
    "GreatOak": lambda: great((0.22, 0.5, 0.25), (0.74, 0.88, 0.38), 1),
    "GreatBlossom": lambda: great((0.9, 0.52, 0.74), (1, 0.86, 0.93), 30),
    "GreatWillow": lambda: great((0.18, 0.36, 0.26), (0.52, 0.68, 0.36), 60, True),
    "SnowPine": snowpine, "Willow": willow, "Mushroom": mushroom, "Reeds": reeds, "Lily": lily, "Ruin": ruin, "Log": log,
    "IceShard": lambda: shards((0.5, 0.7, 0.9), (0.92, 0.98, 1), False),
    "CrystalA": lambda: shards((0.32, 0.18, 0.5), (0.85, 0.6, 1), True),
    "LavaRock": lavarock, "Lantern": lantern, "Podium": podium, "Scoreboard": scoreboard, "Flagpole": flagpole,
    "Tuft": lambda: tuft((0.28, 0.52, 0.2), (0.62, 0.78, 0.32)),
    "TuftFlower": lambda: tuft((0.3, 0.55, 0.24), (0.55, 0.75, 0.35), ((1, 0.5, 0.6), (1, 0.98, 0.95), (0.7, 0.55, 1))),
    "TuftDead": lambda: tuft((0.3, 0.22, 0.3), (0.55, 0.42, 0.5)),
    "TreeA": lambda: leafy(((0, 11, 0, 8.6), (2.8, 9.3, 1.2, 6), (-2.7, 9.8, -1.4, 6.4), (0.5, 14.3, 0.4, 5.8), (0.4, 9, -2.8, 5)), (0.24, 0.55, 0.27), (0.72, 0.88, 0.38), 1, 0.5),
    "TreeB": lambda: leafy(((0, 12, 0, 7.6), (-1.6, 9.2, 2.2, 6.2), (2.2, 10.4, -1.6, 6), (0, 15.6, 0, 5)), (0.3, 0.6, 0.25), (0.83, 0.92, 0.42), 40, -0.6),
    "TreeC": lambda: leafy(((0, 11, 0, 8.4), (2.8, 9.6, -1.2, 6.2), (-2.6, 9.4, 1.4, 6), (-0.4, 14.4, 0, 5.4)), (0.5, 0.3, 0.66), (0.98, 0.7, 0.85), 80, 0.7),
    "Pine": pine,
    "RockA": lambda: rock(3, (0.48, 0.48, 0.55)),
    "RockB": lambda: rock(17, (0.55, 0.49, 0.62)),
    "MountainA": lambda: mountain(2, (0.36, 0.58, 0.44), (0.5, 0.58, 0.62), True),
    "MountainB": lambda: mountain(9, (0.42, 0.62, 0.45), (0.6, 0.72, 0.5), False),
    "CloudA": lambda: cloud(1),
    "CloudB": lambda: cloud(-2),
    "Cave": cave,
    "CaveFrost": lambda: cave(((0.86, 0.92, 1), (1, 1, 1)), (0.38, 0.45, 0.58), (0.56, 0.66, 0.8)),
    "CaveCanyon": lambda: cave(((0.75, 0.5, 0.55), (0.9, 0.66, 0.62)), (0.4, 0.26, 0.36), (0.66, 0.42, 0.48)),
}

def sprout(s, name):
    """real leaves standing out of a crown, so its outline isn't smooth: solid shapes, because
    see-through pictures of leaves are slow on phones"""
    rng = np.random.default_rng(len(name) * 7 + 3)
    needles = "Pine" in name
    s.bm.faces.ensure_lookup_table()
    s.bm.normal_update()
    def leaf_color(f):
        r, g, b = s.colors[f.material_index]
        return not (r > g * 1.12 and g > b * 1.05 and r < 0.75)
    from mathutils.bvhtree import BVHTree
    faces = [f for f in s.bm.faces if leaf_color(f)]
    tree = BVHTree.FromBMesh(s.bm)
    chance = np.array([f.calc_area() for f in faces]); chance /= chance.sum()
    out, made = {}, 0
    for i in rng.choice(len(faces), 1400, p=chance):
        if made >= (130 if needles else 210):
            break
        f = faces[i]
        a, b = sorted(rng.random(2))
        v = [x.co for x in f.verts]
        p = v[0] * float(a) + v[1] * float(b - a) + v[2] * float(1 - b)
        n = f.normal
        if n.y < -0.75 or tree.ray_cast(p + n * 0.05, n, 1.6)[0] is not None:
            continue
        side = n.cross(Vector(rng.normal(size=3))).normalized()
        point = (n * (0.35 if needles else 0.6) + side * (0.9 if not needles else 0.4) + Vector((0, -0.55 if needles or name == "Willow" else 0.12, 0))).normalized()
        across = point.cross(n).normalized()
        long, wide = float(rng.uniform(0.9, 1.7)), float(rng.uniform(0.3, 0.5)) * (0.55 if needles else 1)
        root = p - n * 0.12
        middle = root + point * long * 0.5 + n * 0.12
        corners = [root, middle + across * wide, root + point * long, middle - across * wide]
        light = float(rng.uniform(-0.08, 0.26))
        rgb = mixc(s.colors[f.material_index], (0.98, 0.95, 0.6) if light > 0 else (0.05, 0.12, 0.12), round(abs(light) * 12) / 12)
        out.setdefault(rgb, []).append(corners)
        made += 1
    s.leaves = len(s.colors)
    for rgb, leaves in out.items():
        bm = bmesh.new()
        for c in leaves:
            for order in ((0, 1, 2), (0, 2, 3), (2, 1, 0), (3, 2, 0)):
                bm.faces.new([bm.verts.new(c[k]) for k in order])
        s.add(bm, rgb, False)

def export(name, pieces, path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stats = {}
    ob, pixels = paint(name, pieces)
    image = bpy.data.images.new(f"{name}Paint", pixels.shape[1], pixels.shape[0])
    image.pixels.foreach_set(pixels.ravel())
    image.pack()
    mat = bpy.data.materials.new(f"{name}Paint")
    mat.use_nodes = True
    shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
    tex.image = image
    mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
    shader.inputs["Roughness"].default_value = 0.8
    for n, piece in enumerate(pieces):
        bm = bmesh.new()
        bm.from_mesh(ob.data)
        tag = bm.faces.layers.int["piece"]
        bmesh.ops.delete(bm, geom=[f for f in bm.faces if f[tag] != n], context="FACES")
        for layer in ("piece", "shade"):
            bm.faces.layers.int.remove(bm.faces.layers.int[layer])
        bm.transform(SWAP)
        me = bpy.data.meshes.new(piece)
        bm.to_mesh(me)
        bm.free()
        me.validate()
        me.materials.append(mat)
        made = bpy.data.objects.new(piece, me)
        bpy.context.collection.objects.link(made)
        me.calc_loop_triangles()
        stats[piece] = len(me.loop_triangles)
    bpy.data.objects.remove(ob)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print("MESH", name, stats, flush=True)

def save_rigs(path, made):
    """skeletons for src/shared/Motion.luau; beasts not rebuilt this time keep theirs"""
    lock = open("/tmp/rigs.lock", "w")  # several builds may run side by side
    fcntl.flock(lock, fcntl.LOCK_EX)
    old = dict(re.findall(r"^\t(\w+) = (\{.*\}),$", open(path).read(), re.M)) if os.path.exists(path) else {}
    v = lambda p: "v(%s)" % ", ".join(f"{c:g}" for c in p)
    for name, b in made.items():
        bones = ", ".join(f'{{ "{n}", {json.dumps(up) if up else "false"}, {v(a)} }}' for n, up, a, _ in b.bones)
        legs = ", ".join(f'{{ "{n}", "{side}", {v(h)}, {v(k)}, {v(f)}, {str(toe).lower()} }}' for n, side, h, k, f, toe in b.legs)
        old[name] = f"{{ bones = {{ {bones} }}, legs = {{ {legs} }} }}"
    with open(path, "w") as f:
        f.write("-- Written by tools/make_meshes.py: bones { name, parent, joint } and legs { name, side, hip, knee, foot, has foot bone }\nlocal v = Vector3.new\nreturn {\n")
        f.writelines(f"\t{n} = {old[n]},\n" for n in sorted(old))
        f.write("}\n")

if __name__ == "__main__":
    NATURE.update(weapons(sys.modules[__name__]))
    plans = json.load(open(sys.argv[1])) if os.path.exists(sys.argv[1]) else {}
    out = os.path.abspath(sys.argv[2])
    os.makedirs(out, exist_ok=True)
    names = sys.argv[3:] or list(plans) + list(NATURE) + list(BEASTS)
    rigs = {}
    for name in names:
        if name in NATURE:
            pieces = NATURE[name]()
        elif name in BEASTS:
            b = Beast(Sculpt, decimate)
            BEASTS[name](b)
            pieces = b.pieces
            if b.bones:
                rigs[name] = b
                missing = {n for n, *_ in b.bones} - set(pieces)
                assert not missing, f"{name}: nothing sculpted on {missing}"
        else:
            pieces = house(plans[name])
        if name in LEAFY:
            sprout(pieces["Main"], name)
        export(name, pieces, f"{out}/{name}.glb")
    save_rigs(os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "src/shared/Rigs.luau"), rigs)
