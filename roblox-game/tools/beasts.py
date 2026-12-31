"""The beasts, the Guardian and the eggs. Each has its own body plan.

Beasts carry a skeleton: every bone becomes its own closed piece ("Head", plus "Head_Glow"
for its neon bits) with rounded, overlapping joints, and src/shared/Motion.luau moves them.

Coordinates are Roblox studs: the face looks along -Z, beasts stand on y = -1.6 and the
Guardian on y = 0. "Glow" pieces are drawn as neon in game.
"""
import math
from contextlib import contextmanager
import numpy as np
import bpy  # provides bmesh and mathutils
import bmesh
from mathutils import Matrix, Vector, noise
from skimage.measure import marching_cubes

BLACK, BONE = (0.05, 0.04, 0.07), (0.86, 0.8, 0.68)

def mixc(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b))

def mirror(items):
    """adds the left-hand copy of everything with a right-hand side"""
    flip = lambda v: (-v[0], v[1], v[2])
    return items + [(flip(a), flip(b), *rest) for a, b, *rest in items]

def chain(points, radii):
    return [(points[i], points[i + 1], radii[i], radii[i + 1]) for i in range(len(points) - 1)]

class Beast:
    def __init__(self, Sculpt, decimate):
        self.Sculpt, self.decimate = Sculpt, decimate
        self.pieces = {}
        self.bones = []  # (name, parent, joint, end)
        self.legs = []  # (name, side, hip, knee, foot, has foot bone)
        self.current = None

    # skeleton ---------------------------------------------------------------

    def bone(self, name, parent, a, b):
        self.bones.append((name, parent, tuple(a), tuple(b)))

    def pair(self, name, parent, a, b):
        """one bone per side: L is -X, R is +X; a parent ending in * is paired too"""
        for side, k in (("L", -1), ("R", 1)):
            up = parent[:-1] + side if parent.endswith("*") else parent
            self.bone(name + side, up, (a[0] * k, *a[1:]), (b[0] * k, *b[1:]))

    def limb(self, name, parent, hip, knee, foot, toe=None):
        """a leg per side whose foot is planted by the game: U upper, D lower, F foot"""
        self.pair(name + "U", parent, hip, knee)
        self.pair(name + "D", name + "U*", knee, foot)
        if toe:
            self.pair(name + "F", name + "D*", foot, toe)
        for side, k in (("L", -1), ("R", 1)):
            self.legs.append((name, side, *[(v[0] * k, *v[1:]) for v in (hip, knee, foot)], toe is not None))

    @contextmanager
    def on(self, bone):
        """everything sculpted inside belongs to this bone"""
        self.current = bone
        yield
        self.current = None

    def nearest(self, point):
        if self.current:
            return self.current
        p, best = Vector(point), None
        for name, _, a, b in self.bones:
            a, b = Vector(a), Vector(b)
            t = max(0, min(1, (p - a).dot(b - a) / max((b - a).length_squared, 1e-6)))
            far = (p - a.lerp(b, t)).length
            if best is None or far < best[0] - 1e-4:
                best = far, name
        return best[1]

    def at(self, piece, point):
        if self.bones and piece in ("Main", "Glow"):
            piece = self.nearest(point) + ("_Glow" if piece == "Glow" else "")
        return self.piece(piece)

    def piece(self, name):
        if name not in self.pieces:
            self.pieces[name] = self.Sculpt()
        return self.pieces[name]

    def flesh(self, limbs, low, high, tris=1400, melt=0.22, step=0.09, stripe=None, piece="Main"):
        """muscle: tapered limbs melted together, then cut into hard facets"""
        ends = np.array([[*a, r] for a, _, r, _ in limbs] + [[*b, r] for _, b, _, r in limbs])
        lowc = (ends[:, :3] - ends[:, 3:]).min(0) - 0.4
        highc = (ends[:, :3] + ends[:, 3:]).max(0) + 0.4
        axes = [np.arange(a, b, step) for a, b in zip(lowc, highc)]
        grid = np.stack(np.meshgrid(*axes, indexing="ij"), -1).astype(np.float32)
        names = [self.nearest([(p + q) / 2 for p, q in zip(a, b)]) if self.bones and piece == "Main" else piece for a, b, _, _ in limbs]
        field, groups = None, {}
        for (a, b, ra, rb), name in zip(limbs, names):
            a, b = np.array(a, np.float32), np.array(b, np.float32)
            d = b - a
            t = np.clip(((grid - a) @ d) / max(float(d @ d), 1e-6), 0, 1)
            dist = np.linalg.norm(grid - a - t[..., None] * d, axis=-1) - (ra + (rb - ra) * t)
            groups[name] = np.minimum(groups[name], dist) if name in groups else dist
            if field is None:
                field = dist
            else:
                h = np.clip(0.5 + 0.5 * (field - dist) / melt, 0, 1)
                field = field * (1 - h) + dist * h - melt * h * (1 - h)
        top, bottom = highc[1], lowc[1]
        def shade(c, n):
            t = max(0, min(1, 0.25 + n.y * 0.4 + (c.y - bottom) / (top - bottom) * 0.35))
            rgb = mixc(low, high, round(t * 5) / 5)
            if stripe and noise.noise(Vector((c.x * 0.9, c.y * 1.1, c.z * 2.4))) > 0.12 and n.y > -0.2:
                rgb = mixc(rgb, stripe, 0.75)
            return rgb
        made = []
        for order, (name, group) in enumerate(groups.items()):
            # the shared skin, cut to the part around this bone; the cut hides inside its neighbour
            part = np.maximum(field + 0.01 * min(order, 1), group - melt * 0.55) if len(groups) > 1 else field
            verts, faces, _, _ = marching_cubes(part, 0, spacing=(step,) * 3)
            bm = bmesh.new()
            new = [bm.verts.new(v + lowc) for v in verts]
            for f in faces:
                bm.faces.new([new[i] for i in f])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            made.append((name, bm))
        total = sum(len(bm.faces) for _, bm in made)
        for name, bm in made:
            self.piece(name).add(self.decimate(bm, max(90, round(tris * len(bm.faces) / total))), low, False, shade)

    def spike(self, base, tip, r, color, piece="Main", sides=5, flat=1.0, dark=0.35, broad=False):
        """horn, claw, fang or plate; flat < 1 squashes it into a blade, seen from the side, or from the front when broad"""
        base, tip = Vector(base), Vector(tip)
        axis = tip - base
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=sides, radius1=r, radius2=0.012, depth=axis.length)
        up = Vector((1, 0, 0)) if abs(axis.normalized().x) < 0.9 else Vector((0, 1, 0))
        z = axis.normalized()
        y = z.cross(up).normalized()
        x = y.cross(z)
        turn = Matrix((x, y, z)).transposed().to_4x4()
        bm.transform(Matrix.Translation((base + tip) / 2) @ turn @ Matrix.Diagonal((1, flat, 1, 1) if broad else (flat, 1, 1, 1)))
        self.at(piece, base).add(bm, color, False, None if piece == "Glow" else lambda c, n: mixc(color, BLACK, dark * round(max(0, min(1, 0.5 - n.y * 0.5)) * 3) / 3))

    def horn(self, points, r, color, piece="Main"):
        """curved horn through several points"""
        count = len(points) - 1
        for i in range(count):
            a, b = Vector(points[i]), Vector(points[i + 1])
            ra, rb = r * (1 - i / count), max(0.015, r * (1 - (i + 1) / count))
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=ra, radius2=rb, depth=(b - a).length * 1.06)
            bm.transform(Matrix.Translation((a + b) / 2) @ (b - a).to_track_quat("Z", "Y").to_matrix().to_4x4())
            self.at(piece, points[0]).add(bm, color, False, None if piece == "Glow" else lambda c, n, i=i: mixc(color, BLACK, 0.3 * (1 - n.y) / 2 + 0.12 * (i % 2)))

    def slab(self, a, b, r, color, piece="Main"):
        """rounded-off bar between two corners, for brows and teeth"""
        low, high = [min(p, q) for p, q in zip(a, b)], [max(p, q) for p, q in zip(a, b)]
        bm = bmesh.new()
        bmesh.ops.create_cube(bm, size=1)
        middle = [(p + q) / 2 for p, q in zip(low, high)]
        bm.transform(Matrix.Translation(middle) @ Matrix.Diagonal((*[max(r, q - p) for p, q in zip(low, high)], 1)))
        self.at(piece, middle).add(bm, color, False)

    def both(self, method, *points, **kw):
        """call spike/horn/slab on both sides"""
        *where, size, color = points
        hold = kw.pop("hold", None)  # a paired bone, when the nearest one is wrong
        if hold:
            for k, side in ((1, "R"), (-1, "L")):
                with self.on(hold + side):
                    turned = [[(v[0] * k, *v[1:]) for v in p] if method == self.horn else (p[0] * k, *p[1:]) for p in where]
                    method(*turned, size, color, **kw)
            return
        flip = lambda v: (-v[0], v[1], v[2])
        if method == self.ball:
            method(where[0], size, color, **kw)
            method(flip(where[0]), size, color, **kw)
        elif method == self.horn:
            method(where[0], size, color, **kw)
            method([flip(p) for p in where[0]], size, color, **kw)
        else:
            method(*where, size, color, **kw)
            method(*[flip(p) for p in where], size, color, **kw)

    def eyes(self, x, y, z, w=0.36, h=0.15, tilt=0.45):
        """angry slits"""
        for side in (-1, 1):
            bm = bmesh.new()
            bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.5, radius2=0.12, depth=1)
            bm.transform(Matrix.Translation((x * side, y, z)) @ Matrix.Rotation(tilt * side, 4, "Z") @ Matrix.Rotation(-0.5 * side, 4, "Y") @ Matrix.Diagonal((w, h, 0.22, 1)) @ Matrix.Rotation(math.pi, 4, "Y"))
            self.at("Glow", (x * side, y, z)).add(bm, (1, 1, 1), False)

    def bright(self, x, y, z, size, color=(0.07, 0.05, 0.1)):
        """big round eyes with a shine, for the small friendly ones"""
        for side in (-1, 1):
            self.ball((x * side, y, z), (size * 0.8, size, size * 0.5), color)
            self.ball((x * side - size * 0.14, y + size * 0.24, z - size * 0.2), (size * 0.34, size * 0.36, size * 0.2), (1, 1, 1))
            self.ball((x * side + size * 0.16, y - size * 0.2, z - size * 0.2), (size * 0.16, size * 0.17, size * 0.12), (1, 1, 1))

    def sheet(self, points, color, piece="Main", thick=0.07):
        """thin membrane from a fan of points"""
        for i in range(1, len(points) - 1):
            a, b, c = Vector(points[0]), Vector(points[i]), Vector(points[i + 1])
            n = (b - a).cross(c - a).normalized() * thick / 2
            bm = bmesh.new()
            front = [bm.verts.new(v + n) for v in (a, b, c)]
            back = [bm.verts.new(v - n) for v in (a, b, c)]
            bm.faces.new(front)
            bm.faces.new(back[::-1])
            for k in range(3):
                j = (k + 1) % 3
                bm.faces.new((front[k], back[k], back[j], front[j]))
            tone = mixc(color, BLACK, 0.14 * (i % 2))
            self.at(piece, (a + b + c) / 3).add(bm, tone, False)

    def ball(self, center, size, color, piece="Main"):
        bm = bmesh.new()
        bmesh.ops.create_icosphere(bm, subdivisions=2, radius=0.5)
        bm.transform(Matrix.Translation(center) @ Matrix.Diagonal((*size, 1)))
        self.at(piece, center).add(bm, color, False)

    def claws(self, x, y, z, color, size=0.32, spread=0.16):
        for k in (-1, 0, 1):
            self.both(self.spike, (x + k * spread, y + 0.08, z), (x + k * spread * 1.4, y - 0.08, z - size), 0.075, color)

G = {"piece": "Glow"}

def voltfang(b):
    """lean storm wolf with a mane of lightning"""
    b.bone("Body", None, (0, 0.5, 0.2), (0, 0.5, 1.2))
    b.bone("Chest", "Body", (0, 0.5, 0.05), (0, 0.55, -0.8))
    b.bone("Neck", "Chest", (0, 0.8, -1.0), (0, 1.35, -1.5))
    b.bone("Head", "Neck", (0, 1.5, -1.6), (0, 1.35, -2.75))
    b.bone("Jaw", "Head", (0, 1.2, -1.9), (0, 1.02, -2.55))
    b.bone("Tail1", "Body", (0, 0.6, 1.5), (0, 1.1, 2.3))
    b.bone("Tail2", "Tail1", (0, 1.1, 2.3), (0, 1.9, 2.8))
    b.limb("Fore", "Chest", (0.45, 0.4, -0.85), (0.62, -0.45, -0.7), (0.6, -1.4, -0.95), (0.6, -1.5, -1.2))
    b.limb("Hind", "Body", (0.4, 0.4, 1.1), (0.62, -0.25, 0.85), (0.6, -1.42, 1.2), (0.6, -1.5, 0.92))
    low, high, dark = (0.13, 0.15, 0.3), (0.42, 0.47, 0.72), (0.08, 0.08, 0.16)
    b.flesh(
        chain([(0, 0.55, -0.8), (0, 0.45, 0.2), (0, 0.5, 1.2)], [0.72, 0.5, 0.52])
        + chain([(0, 0.8, -1.0), (0, 1.45, -1.55), (0, 1.55, -1.9), (0, 1.35, -2.75)], [0.55, 0.42, 0.42, 0.17])
        + chain([(0, 1.2, -1.9), (0, 1.02, -2.55)], [0.28, 0.1])
        + chain([(0, 0.6, 1.5), (0, 1.1, 2.3), (0, 1.9, 2.8)], [0.24, 0.26, 0.05])
        + mirror(chain([(0.45, 0.4, -0.85), (0.62, -0.45, -0.7), (0.6, -1.4, -0.95)], [0.38, 0.2, 0.14]) + chain([(0.6, -1.45, -0.95), (0.6, -1.5, -1.2)], [0.17, 0.13])
                 + chain([(0.4, 0.4, 1.1), (0.62, -0.25, 0.85), (0.6, -0.75, 1.45), (0.6, -1.42, 1.2)], [0.45, 0.27, 0.15, 0.14]) + chain([(0.6, -1.45, 1.2), (0.6, -1.5, 0.92)], [0.16, 0.12])),
        low, high, 1500, melt=0.18)
    b.both(b.spike, (0.26, 1.8, -1.75), (0.62, 3.0, -1.2), 0.2, dark, flat=0.5)
    b.both(b.spike, (0.27, 1.85, -1.82), (0.55, 2.6, -1.42), 0.1, (1, 1, 1), flat=0.5, **G)
    for i in range(7):
        z = -1.35 + i * 0.42
        tall = 1.0 - abs(i - 1.5) * 0.12
        b.spike((0, 1.5 - i * 0.12 if i < 4 else 0.95, z), (0.14 * (-1) ** i, 1.55 - i * 0.12 + tall, z + 0.75), 0.17, (1, 1, 1), flat=0.35, **G)
    with b.on("Chest"):
        b.both(b.spike, (0.62, 0.75, -0.7), (1.25, 1.35, 0.15), 0.17, (1, 1, 1), flat=0.4, **G)
    b.eyes(0.25, 1.62, -2.25)
    for z in (-2.6, -2.35):
        b.both(b.spike, (0.11, 1.25, z), (0.12, 0.92, z - 0.03), 0.055, BONE)
    b.claws(0.6, -1.5, -1.2, BONE)
    b.claws(0.6, -1.5, 0.95, BONE)

def razorclaw(b):
    """upright raptor with scythe arms"""
    b.bone("Body", None, (0, 0.75, 0.7), (0, 1.2, -0.45))
    b.bone("Neck", "Body", (0, 1.4, -0.55), (0, 2.4, -0.95))
    b.bone("Head", "Neck", (0, 2.6, -1.0), (0, 2.5, -2.3))
    b.bone("Jaw", "Head", (0, 2.4, -1.1), (0, 2.12, -2.05))
    b.bone("Tail1", "Body", (0, 0.75, 0.9), (0, 0.9, 2.2))
    b.bone("Tail2", "Tail1", (0, 0.9, 2.2), (0, 1.35, 3.6))
    b.pair("ArmU", "Body", (0.5, 1.35, -0.55), (1.0, 0.95, -0.6))
    b.pair("ArmD", "ArmU*", (1.0, 0.95, -0.6), (1.12, 1.15, -1.25))
    b.limb("Leg", "Body", (0.45, 0.6, 0.6), (0.78, -0.15, -0.15), (0.72, -1.45, 0.3), (0.72, -1.5, -0.1))
    low, high, dark = (0.4, 0.1, 0.05), (0.92, 0.38, 0.12), (0.14, 0.07, 0.07)
    b.flesh(
        chain([(0, 0.75, 0.7), (0, 1.2, -0.45), (0, 2.0, -0.85), (0, 2.65, -1.0)], [0.68, 0.62, 0.38, 0.4])
        + chain([(0, 2.7, -1.05), (0, 2.5, -2.3)], [0.4, 0.17]) + chain([(0, 2.4, -1.1), (0, 2.12, -2.05)], [0.24, 0.1])
        + chain([(0, 0.75, 0.9), (0, 0.9, 2.2), (0, 1.35, 3.6)], [0.5, 0.26, 0.05])
        + mirror(chain([(0.45, 0.6, 0.6), (0.78, -0.15, -0.15), (0.72, -0.8, 0.75), (0.72, -1.45, 0.3)], [0.55, 0.32, 0.18, 0.14]) + chain([(0.72, -1.45, 0.3), (0.72, -1.5, -0.1)], [0.17, 0.12])
                 + chain([(0.5, 1.35, -0.55), (1.0, 0.95, -0.6), (1.12, 1.15, -1.25)], [0.27, 0.18, 0.15])),
        low, high, 1500, melt=0.18, stripe=dark)
    b.both(b.horn, [(1.12, 1.1, -1.15), (1.2, 1.35, -2.0), (1.15, 0.95, -2.75), (1.0, 0.2, -3.05)], 0.24, (0.78, 0.8, 0.86))
    b.both(b.spike, (1.12, 1.35, -1.3), (1.2, 1.7, -2.05), 0.1, (1, 1, 1), flat=0.4, **G)
    b.both(b.horn, [(0.22, 2.95, -1.15), (0.42, 3.4, -0.5), (0.46, 3.55, 0.35)], 0.17, dark)
    for i in range(8):
        t = i / 7
        z = -0.55 + t * 3.4
        y = [2.35, 1.95, 1.6, 1.35, 1.2, 1.1, 1.15, 1.3][i]
        b.spike((0, y, z), (0, y + 0.75 - t * 0.35, z + 0.55), 0.2, dark if i % 2 else (1, 1, 1), flat=0.3, piece="Main" if i % 2 else "Glow")
    b.eyes(0.27, 2.78, -1.5)
    for k in range(4):
        b.both(b.spike, (0.17 - k * 0.012, 2.4, -1.5 - k * 0.2), (0.17 - k * 0.012, 2.18, -1.52 - k * 0.2), 0.05, BONE)
    b.claws(0.72, -1.5, -0.1, BONE, 0.42)

def infernyx(b):
    """rearing fire dragon, wings spread"""
    b.bone("Body", None, (0, 0.0, 0.9), (0, 1.5, -0.55))
    b.bone("Neck", "Body", (0, 1.6, -0.6), (0, 2.6, -0.8))
    b.bone("Head", "Neck", (0, 3.0, -0.95), (0, 2.85, -2.35))
    b.bone("Jaw", "Head", (0, 2.8, -1.1), (0, 2.42, -2.0))
    b.bone("Tail1", "Body", (0, -0.3, 1.2), (0.5, -0.95, 2.2))
    b.bone("Tail2", "Tail1", (0.5, -0.95, 2.2), (-0.7, -0.1, 3.6))
    b.pair("Wing1", "Body", (0.55, 1.5, 0.15), (1.9, 3.5, 0.6))
    b.pair("Wing2", "Wing1*", (1.9, 3.5, 0.6), (3.5, 3.9, 1.0))
    b.pair("ArmU", "Body", (0.65, 1.1, -0.45), (1.0, 0.2, -0.7))
    b.pair("ArmD", "ArmU*", (1.0, 0.2, -0.7), (0.9, -0.6, -1.15))
    b.limb("Leg", "Body", (0.6, -0.1, 0.9), (1.05, -0.55, 0.3), (0.95, -1.4, 0.55), (0.95, -1.45, 0.1))
    low, high, dark = (0.28, 0.02, 0.05), (0.8, 0.08, 0.1), (0.1, 0.03, 0.06)
    b.flesh(
        chain([(0, 0.0, 0.9), (0, 0.9, 0.0), (0, 1.5, -0.55), (0, 2.5, -0.75), (0, 3.1, -1.0)], [0.75, 0.85, 0.6, 0.38, 0.4])
        + chain([(0, 3.15, -1.1), (0, 2.85, -2.35)], [0.42, 0.18]) + chain([(0, 2.8, -1.1), (0, 2.42, -2.0)], [0.27, 0.11])
        + chain([(0, -0.3, 1.2), (0.5, -0.95, 2.2), (0.2, -0.75, 3.3), (-0.7, -0.1, 3.6)], [0.55, 0.36, 0.2, 0.08])
        + mirror(chain([(0.6, -0.1, 0.9), (1.05, -0.55, 0.3), (0.95, -1.4, 0.55)], [0.6, 0.38, 0.22]) + chain([(0.95, -1.42, 0.5), (0.95, -1.45, 0.1)], [0.22, 0.16])
                 + chain([(0.65, 1.1, -0.45), (1.0, 0.2, -0.7), (0.9, -0.6, -1.15)], [0.38, 0.24, 0.17])
                 + chain([(0.5, 1.6, 0.1), (1.9, 3.5, 0.6), (3.5, 3.9, 1.0)], [0.26, 0.15, 0.08])),
        low, high, 1700, melt=0.2)
    for side in (-1, 1):
        m = lambda *v: (v[0] * side, v[1], v[2])
        root, wrist, tip = m(0.55, 1.5, 0.3), m(1.9, 3.5, 0.65), m(3.5, 3.9, 1.0)
        f1, f2, f3 = m(4.0, 2.1, 1.5), m(2.9, 1.0, 1.5), m(1.7, 0.45, 1.25)
        skin = (0.95, 0.36, 0.08)
        hand = "L" if side < 0 else "R"
        with b.on("Wing2" + hand):
            b.sheet([wrist, tip, m(3.55, 2.75, 1.25), f1, m(3.2, 1.85, 1.4), f2], skin)
            b.spike(tip, m(4.35, 4.0, 1.25), 0.1, BONE)
        with b.on("Wing1" + hand):
            b.sheet([wrist, f2, m(2.2, 1.2, 1.3), f3, m(1.0, 0.9, 0.9), root], skin)
            b.spike(wrist, m(1.75, 4.25, 0.35), 0.14, BONE)
        for f, wing in ((f1, "Wing2"), (f2, "Wing1"), (f3, "Wing1")):
            with b.on(wing + hand):
                b.horn([wrist, tuple((p + q) / 2 + (0.12 if i == 1 else 0) for i, (p, q) in enumerate(zip(wrist, f))), f], 0.11, dark)
    b.both(b.horn, [(0.25, 3.45, -1.05), (0.6, 4.0, -0.6), (0.65, 4.55, 0.1), (0.4, 4.95, 0.35)], 0.2, dark)
    b.both(b.spike, (0.36, 3.1, -1.0), (0.95, 3.2, -0.45), 0.13, dark)
    for i in range(6):
        y, z = [3.3, 2.75, 2.15, 1.7, 1.05, 0.5][i], [-0.65, -0.4, -0.15, 0.5, 0.95, 1.5][i]
        with b.on("Neck" if i < 3 else "Body"):
            b.spike((0, y, z), (0, y + 0.6, z + 0.6), 0.2, (1, 1, 1), flat=0.3, **G)
    for i, y in enumerate((0.25, 0.75, 1.25)):
        with b.on("Body"):
            b.both(b.spike, (0.08, y, -0.72 - i * 0.18), (0.5, y + 0.3, -0.52 - i * 0.18), 0.1, (1, 1, 1), flat=0.6, **G)
    b.spike((-0.65, -0.12, 3.6), (-1.5, 0.75, 3.7), 0.3, (1, 1, 1), flat=0.3, **G)
    b.eyes(0.29, 3.25, -1.55, 0.4, 0.17)
    for k in range(4):
        b.both(b.spike, (0.18, 2.72, -1.5 - k * 0.22), (0.18, 2.46, -1.53 - k * 0.22), 0.055, BONE)
    b.claws(0.95, -1.45, 0.1, BONE, 0.42)
    b.claws(0.9, -0.7, -1.2, BONE, 0.42)

def cloak(b, low, high, height, width):
    b.flesh(chain([(0, height, 0), (0, height - 1.0, 0.1), (0, -0.5, 0.25)], [width * 0.55, width * 0.6, width]), low, high, 420, step=0.12)
    for i in range(13):
        a = i / 13 * math.pi * 2
        x, z = math.cos(a) * width * 0.83, math.sin(a) * width * 0.83 + 0.25
        b.spike((x, -0.35, z), (x * 1.12, -1.35 - (i * 7 % 5) * 0.09, z * 1.12 + 0.1), 0.33, mixc(low, high, 0.35), sides=4, flat=0.45)

def shade(b):
    """hooded wraith, all claws and no face"""
    b.bone("Body", None, (0, 0.8, 0.1), (0, 1.7, 0))
    b.bone("Skirt", "Body", (0, 0.55, 0.1), (0, -1.2, 0.25))
    b.bone("Head", "Body", (0, 1.95, 0), (0, 2.6, 0))
    b.pair("ArmU", "Body", (0.55, 1.6, 0), (1.35, 1.2, -0.35))
    b.pair("ArmD", "ArmU*", (1.35, 1.2, -0.35), (1.55, 0.7, -1.2))
    low, high = (0.09, 0.06, 0.18), (0.42, 0.27, 0.68)
    cloak(b, low, high, 1.55, 1.0)
    b.flesh(chain([(0, 1.7, 0), (0, 2.25, -0.1)], [0.6, 0.66]) + chain([(0, 2.5, 0.0), (0, 3.15, 0.35), (0, 3.45, 1.0)], [0.5, 0.26, 0.04])
            + mirror(chain([(0.55, 1.6, 0), (1.35, 1.2, -0.35), (1.55, 0.7, -1.2)], [0.42, 0.3, 0.34])), low, high, 700, melt=0.2)
    b.ball((0, 2.15, -0.47), (0.88, 1.0, 0.62), BLACK)
    b.eyes(0.2, 2.24, -0.78, 0.36, 0.15)
    b.both(b.spike, (0.62, 1.85, 0), (1.35, 2.75, 0.3), 0.24, (0.16, 0.11, 0.26), flat=0.5)
    b.both(b.spike, (0.95, 1.55, 0), (1.85, 2.05, 0.35), 0.18, (0.16, 0.11, 0.26), flat=0.5)
    for k in range(4):
        b.both(b.horn, [(1.35 + k * 0.13, 0.75, -1.35), (1.25 + k * 0.2, 0.7, -1.95), (1.2 + k * 0.18, 0.2, -2.4)], 0.1, (0.62, 0.58, 0.75))
    b.spike((0, 1.15, -0.72), (0, 0.45, -1.0), 0.2, (1, 1, 1), flat=1, sides=4, **G)

def wraithcoil(b):
    """spectral cobra rising from its coils"""
    b.bone("Body", None, (0, -0.9, 0.4), (0, 0.6, 0.65))
    b.bone("Tip", "Body", (0.45, -0.9, 1.9), (1.4, -1.2, 1.0))
    b.bone("Rise", "Body", (0, 0.95, 0.65), (0, 1.8, 0.1))
    b.bone("Hood", "Rise", (0, 1.8, 0.1), (0, 2.6, -0.35))
    b.bone("Head", "Hood", (0, 2.85, -0.65), (0, 2.8, -1.95))
    b.bone("Jaw", "Head", (0, 2.72, -0.9), (0, 2.35, -1.7))
    low, high, dark = (0.03, 0.17, 0.27), (0.18, 0.62, 0.78), (0.03, 0.08, 0.16)
    path, radii = [], []
    for i in range(19):
        a = i / 18 * math.pi * 3.1 + 0.4
        r = 1.55 - i * 0.028
        path.append((math.cos(a) * r, -1.2 + i * 0.05, math.sin(a) * r + 0.4))
        radii.append(0.08 + min(1, i / 7) * 0.36)
    path += [(-0.65, 0.35, 0.75), (0, 1.0, 0.65), (0, 1.8, 0.1), (0, 2.6, -0.35), (0, 3.0, -0.8)]
    radii += [0.46, 0.46, 0.42, 0.36, 0.38]
    coil = chain(path, radii)
    with b.on("Body"):
        b.flesh(coil[5:20], low, high, 900, melt=0.14, stripe=dark)
    with b.on("Tip"):
        b.flesh(coil[:6], low, high, 160, melt=0.14, stripe=dark)
    b.flesh(coil[20:] + chain([(0, 3.05, -0.85), (0, 2.8, -1.95)], [0.42, 0.2]) + chain([(0, 2.72, -0.9), (0, 2.35, -1.7)], [0.24, 0.1])
            + mirror(chain([(0.25, 2.65, -0.2), (0.85, 2.45, 0.0), (0.7, 1.55, 0.15)], [0.3, 0.2, 0.16])), low, high, 1000, melt=0.14, stripe=dark)
    for side in (-1, 1):
        for k, (y, x) in enumerate(((3.25, 1.15), (2.75, 1.65), (2.1, 1.6), (1.45, 1.15))):
            with b.on("Hood"):
                b.spike((0.45 * side, 2.7 - k * 0.32, 0.05), (x * side, y, 0.35), 0.24, dark if k % 2 else (1, 1, 1), piece="Main" if k % 2 else "Glow", flat=0.35)
    b.both(b.horn, [(0.25, 3.3, -0.85), (0.5, 3.8, -0.5), (0.45, 4.2, 0.05)], 0.15, dark)
    for i in range(6, 18, 2):
        x, y, z = path[i]
        with b.on("Body"):
            b.spike((x, y + 0.3, z), (x * 1.15, y + 0.85, z * 1.1), 0.15, (1, 1, 1), flat=0.4, **G)
    b.eyes(0.29, 3.12, -1.3, 0.4, 0.17)
    b.both(b.horn, [(0.16, 2.62, -1.65), (0.17, 2.25, -1.8), (0.16, 1.95, -1.72)], 0.075, BONE)

def dreadlich(b):
    """horned skeletal reaper with twin scythes"""
    b.bone("Body", None, (0, 0.75, 0.1), (0, 2.8, 0))
    b.bone("Skirt", "Body", (0, 0.7, 0.1), (0, -1.2, 0.25))
    b.bone("Head", "Body", (0, 3.0, 0), (0, 3.8, -0.2))
    b.pair("ArmU", "Body", (0.95, 2.35, 0.03), (1.75, 1.35, -0.45))
    b.pair("ArmD", "ArmU*", (1.75, 1.35, -0.45), (1.85, 1.35, -1.25))
    low, high, armor = (0.05, 0.03, 0.1), (0.2, 0.1, 0.36), (0.12, 0.1, 0.2)
    cloak(b, low, high, 1.0, 1.1)
    # ribs and spine
    b.flesh(chain([(0, 0.7, 0.1), (0, 1.5, 0.2), (0, 2.35, 0.1), (0, 2.9, -0.05)], [0.2, 0.22, 0.24, 0.18])
            + mirror([seg for k in range(4) for seg in chain([(0.1, 2.2 - k * 0.36, 0.2), (0.72 - k * 0.06, 2.1 - k * 0.36, 0.0), (0.55 - k * 0.05, 1.9 - k * 0.36, -0.55), (0.12, 1.85 - k * 0.36, -0.7)], [0.1, 0.1, 0.09, 0.07])]),
            (0.5, 0.44, 0.38), (0.9, 0.85, 0.74), 1000, melt=0.08, step=0.07)
    b.ball((0, 1.6, -0.15), (0.62, 0.85, 0.5), (1, 1, 1), "Glow")
    # skull
    b.flesh(chain([(0, 3.45, 0.0), (0, 3.4, -0.35)], [0.55, 0.5]) + chain([(0, 3.1, -0.45), (0, 2.85, -0.7)], [0.3, 0.2]), (0.55, 0.49, 0.42), (0.95, 0.9, 0.8), 420, melt=0.15)
    for side in (-1, 1):
        b.ball((0.23 * side, 3.42, -0.76), (0.32, 0.3, 0.22), BLACK)
    b.eyes(0.23, 3.42, -0.88, 0.26, 0.14)
    b.spike((0, 3.12, -0.84), (0, 3.32, -0.86), 0.09, BLACK, sides=3)
    for k in (-2, -1, 0, 1, 2):
        b.spike((k * 0.08, 2.86, -0.84), (k * 0.08, 2.64, -0.88), 0.045, BONE)
    b.both(b.horn, [(0.4, 3.7, -0.05), (1.05, 4.0, 0.2), (1.45, 4.6, 0.1), (1.35, 5.25, -0.25), (1.0, 5.6, -0.45)], 0.24, armor)
    for k in (-1, 0, 1):
        b.spike((k * 0.22, 3.9, -0.15), (k * 0.34, 4.65 - abs(k) * 0.2, -0.05), 0.11, (1, 1, 1), **G)
    # pauldrons and arms
    b.flesh(mirror(chain([(0.85, 2.35, 0.05), (1.3, 2.3, 0.0)], [0.4, 0.46]) + chain([(1.35, 2.1, 0), (1.75, 1.35, -0.45), (1.85, 1.35, -1.25)], [0.18, 0.15, 0.2])), armor, mixc(armor, (0.6, 0.5, 0.9), 0.35), 600)
    for k in range(3):
        b.both(b.spike, (1.05 + k * 0.25, 2.6 - k * 0.1, 0.05), (1.35 + k * 0.5, 3.35 - k * 0.38, 0.25), 0.18, armor)
    b.both(b.horn, [(1.85, 0.2, -1.35), (1.85, 1.4, -1.25), (1.85, 2.7, -1.15)], 0.13, (0.25, 0.2, 0.3), hold="ArmD")
    b.both(b.horn, [(1.85, 2.45, -1.15), (1.95, 2.9, -1.75), (1.95, 2.65, -2.55), (1.8, 1.9, -3.0)], 0.27, (0.8, 0.82, 0.9), hold="ArmD")
    b.both(b.horn, [(1.86, 2.4, -1.3), (1.96, 2.62, -1.8), (1.96, 2.4, -2.45)], 0.12, (1, 1, 1), **G, hold="ArmD")

def spineback(b):
    """stubby armoured lizard: still small, already spiky"""
    low, high, dark, cream = (0.16, 0.36, 0.14), (0.5, 0.78, 0.28), (0.2, 0.32, 0.16), (0.93, 0.9, 0.66)
    b.bone("Body", None, (0, -0.5, 0.3), (0, -0.5, 0.9))
    b.bone("Chest", "Body", (0, -0.5, 0.15), (0, -0.45, -0.5))
    b.bone("Head", "Chest", (0, -0.2, -0.95), (0, -0.05, -1.9))
    b.bone("Jaw", "Head", (0, -0.35, -1.25), (0, -0.48, -2.0))
    b.bone("Tail1", "Body", (0, -0.6, 1.1), (0, -0.75, 1.9))
    b.bone("Tail2", "Tail1", (0, -0.75, 1.9), (0, -0.5, 2.8))
    b.limb("Fore", "Chest", (0.55, -0.55, -0.45), (1.0, -0.75, -0.5), (1.02, -1.4, -0.65))
    b.limb("Hind", "Body", (0.55, -0.6, 0.85), (1.05, -0.75, 0.85), (1.08, -1.4, 0.7))
    b.flesh(chain([(0, -0.45, -0.5), (0, -0.42, 0.1)], [0.68, 0.82]) + chain([(0, -0.42, 0.2), (0, -0.5, 0.9)], [0.82, 0.68])
            + chain([(0, 0.0, -1.2), (0, -0.05, -1.45)], [0.66, 0.6]) + chain([(0, -0.1, -1.6), (0, -0.14, -1.95)], [0.46, 0.36])
            + chain([(0, -0.38, -1.35), (0, -0.44, -1.95)], [0.4, 0.28])
            + chain([(0, -0.6, 1.1), (0, -0.75, 1.9)], [0.5, 0.32]) + chain([(0, -0.75, 1.9), (0, -0.55, 2.6)], [0.32, 0.26])
            + mirror(chain([(0.55, -0.55, -0.45), (1.0, -0.75, -0.5), (1.02, -1.35, -0.65)], [0.34, 0.27, 0.24]) + chain([(0.55, -0.6, 0.85), (1.05, -0.75, 0.85), (1.08, -1.35, 0.7)], [0.38, 0.3, 0.25])),
            low, high, 1300, melt=0.2, stripe=dark)
    b.ball((0, -0.62, 0.15), (1.35, 1.05, 1.9), cream)
    for i in range(6):
        z = -0.65 + i * 0.4
        y = [0.12, 0.28, 0.32, 0.26, 0.16, 0.02][i]
        b.spike((0, y - 0.05, z), (0, y + 0.55, z + 0.32), 0.24, (1, 1, 1), flat=0.45, **G)
        b.both(b.spike, (0.45, y - 0.12, z + 0.1), (0.78, y + 0.3, z + 0.36), 0.22, dark, flat=0.55)
    for k, y, z in ((0, -0.35, 1.5), (1, -0.42, 2.0)):
        b.both(b.spike, (0.18, y - 0.1, z), (0.4, y + 0.28, z + 0.25), 0.15, dark, flat=0.6)
    b.ball((0, -0.5, 2.85), (0.85, 0.62, 0.8), dark)
    for a in range(5):
        t = a / 5 * math.pi * 2
        b.spike((math.cos(t) * 0.28, -0.5 + math.sin(t) * 0.2, 2.9), (math.cos(t) * 0.72, -0.5 + math.sin(t) * 0.55, 3.1), 0.15, cream)
    b.both(b.spike, (0.42, 0.42, -1.2), (0.82, 0.86, -0.75), 0.2, cream)
    b.spike((0, 0.2, -1.85), (0, 0.62, -2.15), 0.15, cream)
    b.bright(0.4, 0.16, -1.78, 0.46)
    b.both(b.horn, [(0.2, 0.28, -1.98), (0.42, 0.44, -1.86), (0.66, 0.46, -1.62)], 0.12, dark)  # a determined brow
    b.both(b.spike, (0.25, -0.34, -2.12), (0.25, -0.5, -2.14), 0.07, BONE)
    b.claws(1.02, -1.45, -0.8, BONE, 0.2, 0.14)
    b.claws(1.08, -1.45, 0.55, BONE, 0.2, 0.14)

def sparkit(b):
    """thunder fox kit: all ears, cheeks and tail"""
    low, high, cream, dark = (0.86, 0.5, 0.12), (1.0, 0.82, 0.32), (1.0, 0.95, 0.82), (0.3, 0.17, 0.14)
    b.bone("Body", None, (0, -0.55, 0.15), (0, -0.55, 0.6))
    b.bone("Chest", "Body", (0, -0.5, 0.1), (0, -0.45, -0.3))
    b.bone("Head", "Chest", (0, -0.1, -0.5), (0, 0.45, -0.9))
    b.pair("Ear", "Head", (0.42, 0.85, -0.62), (0.75, 1.8, -0.5))
    b.bone("Tail1", "Body", (0, -0.4, 0.85), (0, 0.0, 1.45))
    b.bone("Tail2", "Tail1", (0, 0.0, 1.45), (0, 1.0, 1.8))
    b.limb("Fore", "Chest", (0.25, -0.65, -0.3), (0.29, -1.02, -0.2), (0.28, -1.42, -0.32))
    b.limb("Hind", "Body", (0.28, -0.6, 0.55), (0.35, -1.0, 0.36), (0.3, -1.42, 0.56))
    b.flesh(chain([(0, -0.5, 0.15), (0, -0.55, 0.6)], [0.42, 0.44]) + chain([(0, -0.5, 0.1), (0, -0.4, -0.35)], [0.42, 0.42])
            + chain([(0, 0.35, -0.72), (0, 0.33, -0.82)], [0.76, 0.74]) + mirror(chain([(0.36, 0.14, -0.92), (0.4, 0.14, -0.9)], [0.42, 0.42]))
            + mirror(chain([(0.25, -0.65, -0.3), (0.29, -1.02, -0.2), (0.28, -1.38, -0.32)], [0.22, 0.17, 0.19]) + chain([(0.28, -0.6, 0.55), (0.35, -1.0, 0.36), (0.3, -1.38, 0.52)], [0.3, 0.2, 0.19])),
            low, high, 1100, melt=0.16, step=0.075)
    b.flesh(chain([(0, -0.4, 0.85), (0, 0.0, 1.45)], [0.17, 0.36]) + chain([(0, 0.05, 1.45), (0, 0.6, 1.75)], [0.38, 0.44]), low, high, 340, melt=0.14, step=0.08)
    b.flesh(chain([(0, 0.75, 1.76), (0, 1.35, 1.6)], [0.42, 0.06]), (0.94, 0.86, 0.7), cream, 160, step=0.08)
    with b.on("Head"):
        b.flesh(chain([(0, 0.08, -1.28), (0, 0.08, -1.52)], [0.33, 0.2]), (0.94, 0.86, 0.7), cream, 160, step=0.07)
        b.ball((0, 0.2, -1.7), (0.2, 0.14, 0.14), dark)
        b.horn([(0, -0.02, -1.66), (0, -0.09, -1.66)], 0.03, dark)
        b.both(b.spike, (0.12, 0.98, -1.0), (0.05, 1.45, -1.25), 0.13, cream)
        b.bright(0.4, 0.42, -1.4, 0.5)
        b.both(b.ball, (0.68, 0.08, -1.2), (0.2, 0.2, 0.14), (1, 1, 1), **G)
    b.ball((0, -0.32, -0.62), (0.62, 0.6, 0.36), cream)
    b.both(b.spike, (0.42, 0.8, -0.62), (0.8, 1.95, -0.5), 0.52, high, flat=0.4, broad=True, sides=6, hold="Ear")
    b.both(b.spike, (0.43, 0.84, -0.74), (0.74, 1.66, -0.62), 0.34, (1.0, 0.68, 0.6), flat=0.35, broad=True, sides=6, hold="Ear")
    b.both(b.spike, (0.68, 1.55, -0.53), (0.82, 2.02, -0.49), 0.2, dark, flat=0.5, broad=True, sides=6, hold="Ear")
    with b.on("Body"):  # little lightning saddle
        for z in (0.0, 0.35, 0.7):
            b.spike((0, -0.14, z), (0, 0.16, z + 0.2), 0.12, (1, 1, 1), flat=0.4, **G)

def nibbin(b):
    """leaf-tailed squirrel, always holding on to something"""
    low, high, cream, dark = (0.55, 0.24, 0.13), (0.86, 0.46, 0.24), (1.0, 0.9, 0.74), (0.25, 0.13, 0.1)
    b.bone("Body", None, (0, -0.85, 0.3), (0, -0.2, 0.05))
    b.bone("Head", "Body", (0, 0.1, -0.05), (0, 0.6, -0.4))
    b.pair("Ear", "Head", (0.38, 1.0, -0.15), (0.55, 1.6, -0.05))
    b.bone("Tail1", "Body", (0, -0.95, 0.75), (0, -0.4, 1.5))
    b.bone("Tail2", "Tail1", (0, -0.4, 1.5), (0, 0.6, 1.6))
    b.bone("Tail3", "Tail2", (0, 0.7, 1.6), (0, 1.5, 1.9))
    b.pair("ArmU", "Body", (0.36, -0.2, -0.15), (0.5, -0.5, -0.4))
    b.pair("ArmD", "ArmU*", (0.5, -0.5, -0.4), (0.24, -0.42, -0.72))
    b.limb("Hind", "Body", (0.42, -0.85, 0.4), (0.6, -0.95, -0.1), (0.52, -1.42, 0.2), (0.52, -1.46, -0.35))
    b.flesh(chain([(0, -0.85, 0.3), (0, -0.2, 0.05)], [0.56, 0.42]) + chain([(0, 0.55, -0.25), (0, 0.55, -0.3)], [0.66, 0.66]) + mirror(chain([(0.32, 0.36, -0.5), (0.36, 0.36, -0.48)], [0.36, 0.36]))
            + mirror(chain([(0.42, -0.85, 0.4), (0.6, -0.95, -0.1)], [0.4, 0.28]) + chain([(0.6, -0.95, -0.1), (0.52, -1.38, 0.2)], [0.24, 0.14]) + chain([(0.52, -1.44, 0.15), (0.52, -1.46, -0.3)], [0.15, 0.17])
                     + chain([(0.36, -0.2, -0.15), (0.5, -0.5, -0.4), (0.26, -0.42, -0.68)], [0.17, 0.13, 0.13])),
            low, high, 1100, melt=0.15, step=0.075)
    b.flesh(chain([(0, -0.95, 0.75), (0, -0.4, 1.5)], [0.24, 0.48]) + chain([(0, -0.4, 1.5), (0, 0.6, 1.6)], [0.48, 0.58]) + chain([(0, 0.7, 1.6), (0, 1.4, 1.75), (0, 1.55, 2.2)], [0.58, 0.46, 0.2]), low, high, 460, melt=0.2, step=0.09)
    for i, (y, z) in enumerate(((-0.2, 2.02), (0.35, 2.2), (0.9, 2.2), (1.4, 2.25))):
        b.both(b.spike, (0.1, y, z - 0.1), (0.42, y + 0.42, z + 0.42), 0.2, (1, 1, 1), flat=0.35, **G)
    b.ball((0, -0.55, -0.12), (0.7, 0.95, 0.5), cream)
    with b.on("Head"):
        b.flesh(chain([(0, 0.32, -0.82), (0, 0.32, -0.95)], [0.32, 0.24]), (0.94, 0.8, 0.62), cream, 150, step=0.07)
        b.ball((0, 0.45, -1.16), (0.2, 0.14, 0.14), dark)
        b.both(b.slab, (0.01, 0.0, -1.05), (0.12, 0.17, -1.12), 0.04, (1, 1, 1))
        b.bright(0.4, 0.66, -0.8, 0.46)
        b.both(b.ball, (0.62, 0.32, -0.76), (0.24, 0.17, 0.12), (1.0, 0.55, 0.45))
    b.both(b.spike, (0.38, 0.95, -0.15), (0.58, 1.72, -0.02), 0.36, high, flat=0.45, broad=True, sides=6, hold="Ear")
    b.both(b.spike, (0.38, 1.0, -0.25), (0.53, 1.5, -0.12), 0.22, (1.0, 0.72, 0.6), flat=0.35, broad=True, sides=6, hold="Ear")
    b.both(b.spike, (0.53, 1.5, -0.05), (0.72, 2.08, 0.05), 0.12, dark, hold="Ear")
    with b.on("ArmDR"):  # its acorn
        b.ball((0.02, -0.38, -0.9), (0.42, 0.48, 0.42), (0.8, 0.55, 0.25))
        b.ball((0.02, -0.2, -0.9), (0.5, 0.26, 0.5), (0.42, 0.26, 0.15))
        b.spike((0.02, -0.12, -0.9), (0.06, 0.08, -0.88), 0.05, dark)

def mothkin(b):
    """plush moon moth"""
    low, high, cream, wing, tip = (0.66, 0.56, 0.84), (0.95, 0.9, 1.0), (1.0, 0.97, 0.92), (0.72, 0.58, 0.95), (0.42, 0.32, 0.72)
    b.bone("Body", None, (0, -0.4, 0.3), (0, -0.2, 0.0))
    b.bone("Belly", "Body", (0, -0.4, 0.4), (0, -0.85, 1.1))
    b.bone("Head", "Body", (0, 0.05, -0.25), (0, 0.4, -0.7))
    b.pair("Horn", "Head", (0.24, 0.95, -0.6), (0.8, 1.7, -0.9))
    b.pair("WingA", "Body", (0.3, 0.05, 0.25), (2.2, 1.2, 0.5))
    b.pair("WingB", "Body", (0.3, -0.25, 0.35), (1.5, -1.0, 0.8))
    b.pair("Paw", "Body", (0.26, -0.6, -0.15), (0.3, -1.0, -0.3))
    b.flesh(chain([(0, -0.2, 0.0), (0, -0.25, 0.15)], [0.52, 0.52]) + chain([(0, -0.45, 0.5), (0, -0.85, 1.1)], [0.46, 0.2]) + chain([(0, 0.4, -0.5), (0, 0.4, -0.58)], [0.66, 0.66])
            + mirror(chain([(0.26, -0.6, -0.15), (0.3, -0.95, -0.3)], [0.14, 0.13])), low, high, 900, melt=0.14, step=0.075)
    for i in range(12):  # fluffy collar
        a = i / 12 * math.pi * 2
        with b.on("Body"):
            b.spike((math.cos(a) * 0.4, 0.02 + math.sin(a) * 0.3, -0.12), (math.cos(a) * 0.78, -0.08 + math.sin(a) * 0.62, -0.28), 0.22, cream, dark=0.15)
    with b.on("Head"):
        b.bright(0.34, 0.42, -1.08, 0.56)
        b.both(b.ball, (0.56, 0.12, -0.98), (0.24, 0.15, 0.1), (1.0, 0.62, 0.75))
        b.horn([(0, 0.13, -1.2), (0, 0.06, -1.22)], 0.035, tip)
    b.both(b.horn, [(0.24, 0.95, -0.6), (0.5, 1.45, -0.72), (0.95, 1.7, -0.95)], 0.07, tip, hold="Horn")
    for k in range(4):
        t = 0.3 + k * 0.2
        x, y, z = 0.24 + 0.7 * t, 0.95 + 0.85 * t, -0.6 - 0.32 * t
        b.both(b.spike, (x, y, z), (x - 0.24, y + 0.3, z - 0.05), 0.07, high, flat=0.5, hold="Horn")
        b.both(b.spike, (x, y, z), (x + 0.22, y - 0.18, z - 0.05), 0.07, high, flat=0.5, hold="Horn")
    for side, hand in ((-1, "L"), (1, "R")):
        m = lambda *v: (v[0] * side, v[1], v[2])
        with b.on("WingA" + hand):
            b.sheet([m(0.3, 0.05, 0.25), m(1.0, 1.35, 0.35), m(1.8, 1.85, 0.45), m(2.45, 1.75, 0.5), m(2.65, 1.15, 0.55), m(2.3, 0.4, 0.6), m(1.5, -0.15, 0.5)], wing, thick=0.09)
            b.sheet([m(1.5, 0.75, 0.34), m(1.8, 1.72, 0.39), m(2.38, 1.65, 0.44), m(2.55, 1.15, 0.48), m(2.2, 0.5, 0.52)], tip, thick=0.09)
            b.ball(m(1.75, 1.0, 0.4), (0.62, 0.62, 0.2), (1, 1, 1), "Glow")
            b.ball(m(1.75, 1.0, 0.38), (0.3, 0.3, 0.26), tip)
        with b.on("WingB" + hand):
            b.sheet([m(0.3, -0.2, 0.35), m(1.35, -0.1, 0.6), m(1.75, -0.6, 0.75), m(1.6, -1.2, 0.85), m(1.1, -1.35, 0.85), m(0.6, -0.95, 0.65)], cream, thick=0.08)
            b.ball(m(1.25, -0.72, 0.7), (0.36, 0.36, 0.18), (1, 1, 1), "Glow")

def venomire(b):
    """crystal-backed spider"""
    b.bone("Body", None, (0, 0.15, 0.3), (0, 0.2, -0.6))
    b.bone("Belly", "Body", (0, 0.35, 0.6), (0, 0.8, 2.0))
    b.bone("Head", "Body", (0, 0.1, -0.95), (0, 0.0, -1.4))
    b.pair("Fang", "Head", (0.22, -0.1, -1.55), (0.2, -1.05, -2.1))
    for k, (z0, zk, zt) in enumerate(((-0.75, -1.9, -3.0), (-0.4, -0.75, -1.15), (0.0, 0.55, 0.95), (0.3, 1.7, 2.8))):
        b.limb(f"Leg{k + 1}", "Body", (0.4, 0.15, z0), (1.6, 1.75 - (k % 3) * 0.12, zk), (2.75, -1.5, zt))
    low, high, dark = (0.04, 0.12, 0.13), (0.12, 0.42, 0.38), (0.03, 0.06, 0.08)
    legs = []
    for k, (z0, zk, zt) in enumerate(((-0.75, -1.9, -3.0), (-0.4, -0.75, -1.15), (0.0, 0.55, 0.95), (0.3, 1.7, 2.8))):
        legs += chain([(0.4, 0.15, z0), (1.6, 1.75 - (k % 3) * 0.12, zk), (2.35, 0.3, (zk + zt) / 2), (2.75, -1.5, zt)], [0.21, 0.18, 0.14, 0.085])
    b.flesh(chain([(0, 0.15, -0.6), (0, 0.2, 0.3)], [0.62, 0.5]) + chain([(0, 0.1, -1.0), (0, 0.0, -1.35)], [0.48, 0.42]) + chain([(0, 0.55, 1.2), (0, 0.8, 2.0)], [0.85, 0.95]) + mirror(legs),
            low, high, 2600, melt=0.13, step=0.06, stripe=dark)
    for i in range(4):
        for side in (-1, 0, 1):
            y, z = 1.5 - abs(side) * 0.3 + (i % 2) * 0.05, 0.85 + i * 0.5
            with b.on("Belly"):
                b.spike((side * 0.55, y - 0.15, z), (side * 1.05, y + 1.0 - abs(side) * 0.3 - abs(i - 1.5) * 0.15, z + 0.3), 0.2, (1, 1, 1) if (i + side) % 2 else dark, piece="Glow" if (i + side) % 2 else "Main", sides=5)
    b.eyes(0.2, 0.25, -1.72, 0.32, 0.17)
    for x, y in ((0.4, 0.42), (0.13, 0.5)):
        for side in (-1, 1):
            b.ball((x * side, y, -1.5), (0.15, 0.15, 0.15), (1, 1, 1), "Glow")
    b.both(b.horn, [(0.22, -0.15, -1.6), (0.34, -0.45, -2.05), (0.2, -1.05, -2.1)], 0.18, BONE)

def magmaw(b):
    """volcanic war-ape"""
    b.bone("Body", None, (0, 0.35, 0.5), (0, 1.6, -0.1))
    b.bone("Head", "Body", (0, 2.1, -0.75), (0, 2.15, -1.3))
    b.bone("Jaw", "Head", (0, 1.8, -1.05), (0, 1.62, -1.5))
    b.limb("Arm", "Body", (1.3, 1.85, -0.1), (2.1, 0.5, -0.4), (1.95, -0.95, -0.95))
    b.limb("Leg", "Body", (0.6, -0.1, 0.6), (0.85, -0.6, 0.3), (0.85, -1.25, 0.55))
    low, high, rock = (0.15, 0.1, 0.1), (0.5, 0.36, 0.34), (0.2, 0.15, 0.16)
    b.flesh(
        chain([(0, 0.35, 0.5), (0, 1.3, 0.1), (0, 1.75, -0.25)], [0.85, 1.05, 0.85])
        + chain([(0, 2.2, -0.85), (0, 2.15, -1.2)], [0.5, 0.46]) + chain([(0, 1.8, -1.05), (0, 1.62, -1.5)], [0.42, 0.34])
        + mirror(chain([(0.95, 1.9, -0.1), (1.5, 1.8, -0.1), (2.1, 0.5, -0.4), (1.95, -0.9, -0.95)], [0.75, 0.72, 0.5, 0.58]) + chain([(1.95, -0.95, -0.95), (1.95, -1.1, -1.15)], [0.6, 0.5])
                 + chain([(0.6, -0.1, 0.6), (0.85, -0.6, 0.3), (0.85, -1.25, 0.55)], [0.6, 0.45, 0.36])),
        low, high, 1500, melt=0.2, step=0.11)
    for i in range(5):
        for side in (-1, 1):
            b.spike((side * (0.3 + i % 2 * 0.45), 2.3 - i * 0.35, 0.35 + i * 0.2), (side * (0.6 + i % 2 * 0.75), 3.75 - i * 0.5, 1.1 + i * 0.28), 0.36, rock, sides=5)
        b.spike((0, 2.4 - i * 0.4, 0.4 + i * 0.2), (0, 3.4 - i * 0.45, 1.15 + i * 0.22), 0.24, (1, 1, 1), **G)
    b.both(b.spike, (1.4, 2.3, -0.1), (2.0, 3.35, 0.1), 0.36, rock)
    b.both(b.spike, (1.85, 2.05, -0.1), (2.75, 2.6, 0.1), 0.28, rock)
    for a, c, r in (((0.15, 1.7, -1.02), (0.6, 0.85, -0.98), 0.14), ((0.6, 1.95, -0.85), (1.05, 1.4, -0.75), 0.13), ((2.35, 1.0, -0.72), (2.5, 0.1, -0.85), 0.15), ((1.75, -0.45, -1.4), (2.25, -0.75, -1.45), 0.14), ((1.5, 2.2, -0.65), (1.95, 1.6, -0.7), 0.15)):
        b.both(b.spike, a, c, r, (1, 1, 1), sides=4, **G)
    b.both(b.horn, [(0.4, 2.45, -0.95), (1.0, 2.75, -1.1), (1.2, 3.2, -1.6), (1.0, 3.45, -2.05)], 0.22, BONE)
    b.eyes(0.24, 2.3, -1.62, 0.36, 0.16)
    b.ball((0, 1.85, -1.5), (0.6, 0.2, 0.35), (1, 1, 1), "Glow")
    b.both(b.horn, [(0.28, 1.6, -1.72), (0.36, 1.95, -1.92), (0.32, 2.3, -1.88)], 0.11, BONE)
    for k in range(3):
        b.both(b.spike, (1.7 + k * 0.25, -1.2, -1.45), (1.7 + k * 0.25, -1.45, -1.95), 0.15, rock)

def guardian(b):
    """the island's keeper: a horned stone demon, 20 studs tall"""
    low, high, rock = (0.09, 0.08, 0.12), (0.36, 0.33, 0.42), (0.15, 0.13, 0.19)
    b.flesh(
        chain([(0, 5.6, 0.6), (0, 8.2, 0), (0, 11.2, -0.4)], [2.3, 2.5, 3.6])
        + mirror(chain([(2.4, 12.2, 0), (4.6, 12.4, 0)], [2.3, 2.1])) + chain([(0, 14.0, -2.2), (0, 14.4, -3.4)], [1.7, 1.75]) + chain([(0, 12.9, -3.2), (0, 12.2, -4.8)], [1.4, 1.15]),
        low, high, 1500, melt=0.8, step=0.36, piece="Body")
    for i in range(6):
        for side in (-1, 1):
            b.spike((side * (1 + i % 2 * 1.4), 13.6 - i * 1.3, 1.8 + i * 0.12), (side * (1.7 + i % 2 * 2.4), 17.6 - i * 1.7, 5.2), 1.0, rock, piece="Body")
        b.spike((0, 13.8 - i * 1.3, 2.2), (0, 16.8 - i * 1.5, 5.0), 0.65, (1, 1, 1), **G)
    for k in range(3):
        b.both(b.spike, (3.6 + k, 13.6 - k * 0.4, 0), (4.4 + k * 2, 17 - k * 1.3, 0.6), 0.95, rock, piece="Body")
    b.both(b.horn, [(1.3, 15.4, -3.2), (3.4, 16.4, -3), (4.7, 18.6, -3.8), (4.3, 20.8, -5.4), (3.2, 21.8, -6.6)], 0.95, BONE, piece="Body")
    b.both(b.horn, [(1.6, 13.6, -3.8), (3, 13.2, -4.6), (3.3, 14, -6)], 0.5, BONE, piece="Body")
    for side in (-1, 1):
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=4, radius1=0.5, radius2=0.15, depth=1)
        bm.transform(Matrix.Translation((0.85 * side, 14.8, -5)) @ Matrix.Rotation(0.45 * side, 4, "Z") @ Matrix.Rotation(-0.4 * side, 4, "Y") @ Matrix.Diagonal((1.5, 0.65, 0.8, 1)) @ Matrix.Rotation(math.pi, 4, "Y"))
        b.piece("Glow").add(bm, (1, 1, 1), False)
    b.ball((0, 13.25, -4.7), (2.3, 0.8, 1.2), (1, 1, 1), "Glow")
    for k in range(-3, 4):
        b.spike((k * 0.36, 13.75, -5.25 + abs(k) * 0.12), (k * 0.36, 12.95, -5.4 + abs(k) * 0.12), 0.17, BONE, piece="Body")
        if k % 2 == 0:
            b.spike((k * 0.36, 12.6, -5.7 + abs(k) * 0.15), (k * 0.4, 13.7, -5.85 + abs(k) * 0.15), 0.2, BONE, piece="Body")
    for a, c in (((0.2, 11.6, -3.95), (2.0, 9.0, -2.9)), ((1.6, 12.6, -3.3), (3.3, 10.9, -2.5)), ((0.3, 9.2, -2.7), (1.7, 7.0, -2.2))):
        b.both(b.spike, a, c, 0.5, (1, 1, 1), sides=4, **G)
    for side, arm, leg in ((-1, "ArmL", "LegL"), (1, "ArmR", "LegR")):
        m = lambda *v: (v[0] * side, v[1], v[2])
        b.flesh(chain([m(5.6, 12, 0), m(7.2, 8.4, 0.2), m(7, 4.4, -1)], [1.7, 1.35, 1.75]) + chain([m(7, 4.2, -1), m(6.9, 3.2, -1.5)], [1.8, 1.5]), low, high, 420, melt=0.6, step=0.32, piece=arm)
        for k in range(4):
            b.horn([m(6 + k * 0.65, 3, -2.2), m(5.9 + k * 0.75, 1.9, -3.3), m(5.8 + k * 0.7, 0.6, -3.5)], 0.42, BONE, piece=arm)
        b.spike(m(7.9, 8.6, 0.6), m(9.6, 11, 1.8), 0.7, rock, piece=arm)
        b.flesh(chain([m(1.9, 5.8, 0.5), m(2.7, 3.6, -0.4), m(2.6, 1.2, 0.4)], [1.7, 1.35, 1.2]) + chain([m(2.6, 0.8, 0.2), m(2.6, 0.6, -1)], [0.95, 0.7]), low, high, 300, melt=0.5, step=0.32, piece=leg)
        for k in (-1, 0, 1):
            b.spike(m(2.6 + k * 0.65, 0.6, -1.4), m(2.6 + k * 0.8, 0.15, -2.7), 0.32, BONE, piece=leg)

def egg(b, shell, tip):
    """dragon egg: rows of pointed scales over a glowing core"""
    b.ball((0, 0, 0), (2.75, 3.65, 2.75), (1, 1, 1), "Glow")
    rows = 8
    for row in range(rows):
        up = -0.86 + row * 0.235
        flat = math.sqrt(max(0, 1 - up * up)) * (1 - max(0, up) * 0.12)
        count = max(4, round(11 * flat))
        for k in range(count):
            a = (k + row % 2 * 0.5) / count * math.pi * 2
            out = Vector((math.cos(a), 0, math.sin(a)))
            base = out * flat * 1.38 + Vector((0, up * 1.85, 0))
            point = out * (flat * 1.62 if row < 6 else flat * 1.1) + Vector((0, up * 1.85 + 0.85, 0))
            side = out.cross(Vector((0, 1, 0)))
            half = 0.92 * flat * math.pi * 1.38 / count
            bm = bmesh.new()
            v = [bm.verts.new(p) for p in (base - side * half, base + out * 0.16 - Vector((0, 0.3, 0)), base + side * half, point, base - out * 0.25 + Vector((0, 0.1, 0)))]
            for f in ((0, 1, 3), (1, 2, 3), (2, 4, 3), (4, 0, 3), (0, 4, 2, 1)):
                bm.faces.new([v[i] for i in f])
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            tone = mixc(shell, tip, row / (rows - 1) * 0.7)
            b.piece("Main").add(bm, tone, False, lambda c, n, tone=tone: mixc(tone, BLACK, 0.3 if n.dot(out) < 0.55 else 0.0))

BEASTS = {
    "Sparkit": sparkit, "Nibbin": nibbin, "Mothkin": mothkin,
    "Voltfang": voltfang, "Razorclaw": razorclaw, "Infernyx": infernyx,
    "Shade": shade, "Wraithcoil": wraithcoil, "Dreadlich": dreadlich,
    "Spineback": spineback, "Venomire": venomire, "Magmaw": magmaw,
    "Guardian": guardian,
    "MeadowEgg": lambda b: egg(b, (0.12, 0.26, 0.12), (0.45, 0.72, 0.28)),
    "CaveEgg": lambda b: egg(b, (0.08, 0.12, 0.3), (0.3, 0.5, 0.95)),
    "TowerEgg": lambda b: egg(b, (0.28, 0.07, 0.07), (0.95, 0.55, 0.15)),
}

def deadtree(b):
    """twisted tree for the deepest zone"""
    b.flesh(chain([(0, 0, 0), (0.5, 4, 0.3), (-0.4, 8, -0.2), (0.3, 11, 0.2)], [1.2, 0.8, 0.6, 0.3]) + chain([(0.4, 4.6, 0.2), (3, 7.5, 1), (3.6, 11, 0.6)], [0.5, 0.32, 0.08])
            + chain([(-0.2, 6.6, 0), (-3, 9, -1), (-4.4, 12.4, -0.8)], [0.45, 0.28, 0.07]) + chain([(-0.3, 8, 0), (0.6, 11, -2), (0.2, 14.5, -2.6)], [0.4, 0.25, 0.06])
            + chain([(-2.8, 8.9, -0.9), (-4.8, 9.6, 0.8)], [0.24, 0.05]) + chain([(3, 7.6, 1), (5.2, 9, 0)], [0.25, 0.05])
            + [((0, 0.6, 0), (math.cos(a) * 2.5, -0.2, math.sin(a) * 2.5), 0.6, 0.15) for a in (0.4, 1.7, 3, 4.3, 5.5)],
            (0.1, 0.08, 0.14), (0.3, 0.24, 0.36), 750, melt=0.35, step=0.22)

def spire(b):
    """jagged stone fang"""
    for x, z, h, r in ((0, 0, 15, 2.7), (2.2, 0.8, 9.5, 1.9), (-1.9, -0.9, 7.5, 1.7), (-0.5, 2.1, 6, 1.4), (0.9, -2.2, 5, 1.3)):
        b.horn([(x, -0.8, z), (x * 1.25 + 0.2, h * 0.45, z * 1.2), (x * 1.7, h, z * 1.6 + 0.5)], r, (0.27, 0.25, 0.34))

BEASTS |= {"DeadTree": deadtree, "Spire": spire}
