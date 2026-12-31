"""Sculpts game models in Blender: python3 tools/make_meshes.py <blueprints.json> <outdir> [name...]

Each model becomes one mesh coloured by a tiny shared palette image, so the game draws one
object instead of dozens of parts.
"""
import json, math, os, sys
import bpy  # must come first: it provides bmesh and mathutils
import bmesh
import numpy as np
from mathutils import Matrix, Vector, noise
from skimage.measure import marching_cubes

SWAP = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))  # Roblox Y-up to Blender Z-up

def matrix(p):
    c = p["cf"]
    return Matrix(((c[3], c[4], c[5], c[0]), (c[6], c[7], c[8], c[1]), (c[9], c[10], c[11], c[2]), (0, 0, 0, 1)))

class Sculpt:
    """collects coloured faces, in Roblox coordinates"""
    def __init__(self):
        self.bm = bmesh.new()
        self.colors = []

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

def critter(parts):
    s = Sculpt()
    groups = {}
    for p in parts:
        groups.setdefault(tuple(round(c, 3) for c in p["color"]), []).append(p)
    main = next(tuple(round(c, 3) for c in p["color"]) for p in parts if p["name"] == "Body")
    for rgb, group in groups.items():
        eggs = [p for p in group if p["shape"] == "Egg"]
        if rgb == main:
            low = min(p["cf"][1] - p["size"][1] / 2 for p in eggs)
            s.add(decimate(blend(eggs, 0.45), 1500), rgb, True)
        else:
            for p in eggs:
                s.add(ball(p, 3 if max(p["size"]) > 0.95 else 2 if max(p["size"]) > 0.45 else 1), rgb, True)
        for p in group:
            if p["shape"] != "Egg":
                s.add(solid(p, 0.06, sides=16), rgb, False)
    return {"Main": s}

def egg(parts):
    s = Sculpt()
    shell = next(p for p in parts if p["name"] == "Shell")
    bm = ball(shell, 4)
    for v in bm.verts:  # narrower at the top
        if v.co.y > 0:
            k = 1 - 0.13 * (v.co.y / (shell["size"][1] / 2)) ** 1.5
            v.co.x *= k; v.co.z *= k
    bm = decimate(bm, 1000)
    s.add(bm, shell["color"], True)
    for p in parts:
        if p is not shell:
            s.add(ball(p, 2), p["color"], True)
    return {"Main": s}

def guardian(parts):
    out = {}
    for p in parts:
        name = p["name"] if p["name"][:3] in ("Arm", "Leg") else "Body"
        s = out.setdefault(name, Sculpt())
        if p["material"] == "Neon":
            out.setdefault("Glow", Sculpt()).add(solid(p, 0.12), p["color"], False)
        elif p["material"] == "Grass":
            s.add(boulder(p, 5, 0.9), p["color"], False, lambda c, n, rgb=p["color"]: mixc(rgb, (0.75, 0.9, 0.45), max(0, n.y) * 0.35))
        elif p["material"] == "Slate":
            s.add(boulder(p, 3, 0.8), p["color"], False, lambda c, n, rgb=p["color"]: mixc(rgb, (0.7, 0.68, 0.8), round(max(0, n.y) * 3) / 3 * 0.35))
        else:
            s.add(solid(p, 0.35, 2), p["color"], False)
    return out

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

def cave():
    s = Sculpt()
    dark, stone, moss = (0.36, 0.36, 0.45), (0.5, 0.5, 0.58), (0.4, 0.62, 0.32)
    def shade(c, n):
        if n.y > 0.45 and c.y > 13:
            return mixc(moss, (0.6, 0.78, 0.4), round(n.y * 2) / 2 * 0.5)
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

NATURE = {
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
}

def export(name, pieces, path):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    stats = {}
    for piece, s in pieces.items():
        me = bpy.data.meshes.new(piece)
        colors = s.colors
        side = 8
        while side * side < len(colors):
            side *= 2
        image = bpy.data.images.new(f"{name}{piece}", side * 4, side * 4)
        px = np.zeros((side * 4, side * 4, 4), np.float32)
        for i, c in enumerate(colors):
            y, x = i // side * 4, i % side * 4
            px[y : y + 4, x : x + 4] = (*c, 1)
        image.pixels.foreach_set(px.ravel())
        image.pack()
        s.bm.transform(SWAP)
        uv = s.bm.loops.layers.uv.new("UVMap")
        for f in s.bm.faces:
            i = f.material_index
            for loop in f.loops:
                loop[uv].uv = ((i % side + 0.5) / side, (i // side + 0.5) / side)
            f.material_index = 0
        s.bm.to_mesh(me)
        s.bm.free()
        mat = bpy.data.materials.new(f"{name}{piece}")
        mat.use_nodes = True
        shader = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
        tex = mat.node_tree.nodes.new("ShaderNodeTexImage")
        tex.image = image
        mat.node_tree.links.new(tex.outputs["Color"], shader.inputs["Base Color"])
        shader.inputs["Roughness"].default_value = 0.8
        me.materials.append(mat)
        ob = bpy.data.objects.new(piece, me)
        bpy.context.collection.objects.link(ob)
        me.calc_loop_triangles()
        stats[piece] = len(me.loop_triangles)
    bpy.ops.export_scene.gltf(filepath=path, export_format="GLB", export_yup=True)
    print("MESH", name, stats, flush=True)

if __name__ == "__main__":
    plans = json.load(open(sys.argv[1]))
    out = os.path.abspath(sys.argv[2])
    os.makedirs(out, exist_ok=True)
    names = sys.argv[3:] or list(plans) + list(NATURE)
    for name in names:
        if name in NATURE:
            pieces = NATURE[name]()
        elif name == "Guardian":
            pieces = guardian(plans[name])
        elif name.startswith("House"):
            pieces = house(plans[name])
        elif name.endswith("Egg"):
            pieces = egg(plans[name])
        else:
            pieces = critter(plans[name])
        export(name, pieces, f"{out}/{name}.glb")
