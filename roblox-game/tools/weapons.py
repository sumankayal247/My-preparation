"""The weapons: two for each of the eight tiers. Grip at the origin, blade up +Y, axe heads toward +X.
Glow pieces are white here; the game gives them the colour of the weapon."""
import math
import bmesh
from mathutils import Vector

def weapons(M):
    Sculpt, cone, tube, lump, box, lathe, mixc = M.Sculpt, M.cone, M.tube, M.lump, M.box, M.lathe, M.mixc
    WHITE, BLACK = (1, 1, 1), (0, 0, 0)
    LEATHER, WOOD, STEEL, GOLD = (0.36, 0.22, 0.15), (0.5, 0.34, 0.2), (0.7, 0.74, 0.82), (1, 0.76, 0.26)

    def blade(s, rows, thick, flat, edge, bevel=0.3):
        """rows: pairs of points (x, y), one on each edge, from the guard to the tip; bright ground edges"""
        bm = bmesh.new()
        rings = []
        for i, ((ax, ay), (bx, by)) in enumerate(rows):
            at = lambda t, z: bm.verts.new((ax + (bx - ax) * t, ay + (by - ay) * t, z))
            z = thick / 2 * (0.35 if i == len(rows) - 1 else 1)
            rings.append([at(0, 0), at(bevel, z), at(1 - bevel, z), at(1, 0), at(1 - bevel, -z), at(bevel, -z)])
        kinds = {}
        for a, b in zip(rings, rings[1:]):
            for k in range(6):
                f = bm.faces.new((a[k], a[(k + 1) % 6], b[(k + 1) % 6], b[k]))
                f.tag = k in (1, 4)
        bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        flats = {tuple(round(c, 4) for c in f.calc_center_median()) for f in bm.faces if f.tag}
        s.add(bm, flat, False, lambda c, n: mixc(flat, BLACK, 0.12 * (c.y % 0.5 < 0.06)) if tuple(round(v, 4) for v in c) in flats else edge)

    def line(points, width):
        """rows for a blade along a curve: points (x, y), width(t) across it"""
        rows = []
        for i, p in enumerate(points):
            a, b = points[max(i - 1, 0)], points[min(i + 1, len(points) - 1)]
            d = Vector((b[0] - a[0], b[1] - a[1])).normalized()
            w = width(i / (len(points) - 1)) / 2
            rows.append(((p[0] - d.y * w, p[1] + d.x * w), (p[0] + d.y * w, p[1] - d.x * w)))
        return rows

    def grip(s, low, high, r, rgb, band=None):
        cone(s, (0, low, 0), (0, high, 0), r, r, rgb, 10)
        n = int((high - low) / 0.17)
        for k in range(n):  # wrapped
            y = low + (k + 0.5) * (high - low) / n
            pts = [(math.cos(a) * r * 1.02, y + 0.05 * math.sin(a), math.sin(a) * r * 1.02) for a in [j / 10 * math.tau for j in range(11)]]
            tube(s, pts, [0.035] * 11, band or mixc(rgb, WHITE, 0.14), 5)

    def ring(s, y, r, thick, rgb, n=14):
        tube(s, [(math.cos(j / n * math.tau) * r, y, math.sin(j / n * math.tau) * r) for j in range(n + 1)], [thick] * (n + 1), rgb, 6)

    def gem(g, c, r, flat=0.6):
        for side in (-1, 1):
            cone(g, c, (c[0], c[1], c[2] + side * r * flat), r, r * 0.45, WHITE, 8)

    def orb(s, c, r, rgb):
        s.add(lump(c, (r * 2,) * 3, 2, 0, 0), rgb, True)

    def wood_sword():
        s = Sculpt()
        grip(s, -0.45, 0.45, 0.13, LEATHER)
        orb(s, (0, -0.55, 0), 0.19, mixc(WOOD, BLACK, 0.3))
        box(s, (0, 0.55, 0), (1.15, 0.24, 0.3), mixc(WOOD, BLACK, 0.25), 0, 0.07)
        blade(s, [((-0.25, 0.6), (0.25, 0.6)), ((-0.27, 1.5), (0.24, 1.5)), ((-0.24, 2.4), (0.27, 2.4)), ((-0.22, 3), (0.22, 3)), ((-0.06, 3.35), (0.06, 3.35))], 0.24, (0.72, 0.52, 0.32), (0.84, 0.66, 0.43), 0.24)
        for y in (0.78, 0.9):
            box(s, (0, y, 0), (0.56, 0.07, 0.29), (0.85, 0.78, 0.62), 0.03, 0.02)
        return {"Main": s}

    def stone_hammer():
        s = Sculpt()
        tube(s, [(0, -0.9, 0), (0.05, 0.4, 0.02), (-0.03, 1.6, 0), (0, 2.9, 0)], [0.13, 0.15, 0.13, 0.15], WOOD, 8)
        grip(s, -0.5, 0.45, 0.155, LEATHER)
        s.add(lump((0, 2.45, 0), (1.75, 0.95, 0.95), 3, 0.28, 4), (0.55, 0.56, 0.62), False, lambda c, n: mixc((0.55, 0.56, 0.62), (0.36, 0.5, 0.3) if n.y > 0.75 else BLACK, 0.45 if n.y > 0.75 else 0.3 * (0.5 - n.y / 2)))
        for k in (-1, 1):  # rope crossed over the stone
            tube(s, [(k * 0.3 * math.cos(a), 2.45 + math.sin(a) * 0.53, math.cos(a) * 0.53) for a in [j / 14 * math.tau for j in range(15)]], [0.055] * 15, (0.82, 0.72, 0.5), 6)
        ring(s, 1.95, 0.19, 0.05, (0.82, 0.72, 0.5))
        return {"Main": s}

    def iron_sword():
        s = Sculpt()
        grip(s, -0.5, 0.45, 0.12, (0.2, 0.28, 0.42))
        orb(s, (0, -0.62, 0), 0.2, GOLD)
        for side in (-1, 1):
            tube(s, [(0, 0.52, 0), (side * 0.45, 0.55, 0), (side * 0.72, 0.75, 0)], [0.14, 0.1, 0.07], GOLD, 8)
            orb(s, (side * 0.74, 0.78, 0), 0.11, GOLD)
        blade(s, [((-0.27, 0.58), (0.27, 0.58)), ((-0.23, 1.2), (0.23, 1.2)), ((-0.24, 2.8), (0.24, 2.8)), ((-0.18, 3.35), (0.18, 3.35)), ((-0.01, 3.85), (0.01, 3.85))], 0.16, STEEL, (0.93, 0.96, 1))
        box(s, (0, 1.6, 0), (0.09, 1.9, 0.19), mixc(STEEL, BLACK, 0.3), 0, 0.02)
        return {"Main": s}

    def hunter_axe():
        s = Sculpt()
        tube(s, [(0, -1, 0), (0.07, 0.3, 0), (-0.04, 1.6, 0), (0, 3.1, 0)], [0.14, 0.12, 0.12, 0.13], (0.42, 0.26, 0.17), 8)
        grip(s, -0.5, 0.45, 0.14, (0.28, 0.42, 0.25))
        blade(s, [((0.05, 2.2), (0.05, 2.9)), ((0.5, 2.1), (0.5, 3.0)), ((1.0, 1.6), (0.98, 3.4)), ((1.22, 1.5), (1.18, 3.5))], 0.3, STEEL, mixc(STEEL, BLACK, 0.18), 0.12)
        blade(s, [((1.12, 1.5), (1.1, 3.5)), ((1.36, 1.85), (1.34, 3.15)), ((1.42, 2.3), (1.42, 2.7))], 0.12, (0.93, 0.96, 1), WHITE, 0.2)
        cone(s, (-0.05, 2.55, 0), (-0.7, 2.6, 0), 0.24, 0.04, STEEL, 6)
        for y in (2.12, 2.98):
            ring(s, y, 0.17, 0.06, GOLD)
        for k in range(3):  # feathers of earlier hunts
            tube(s, [(-0.1, 1.9, 0.1), (-0.3 - 0.1 * k, 1.5 - 0.1 * k, 0.12 * (k - 1)), (-0.32 - 0.12 * k, 1.05 - 0.12 * k, 0.16 * (k - 1))], [0.02, 0.1, 0.01], ((0.85, 0.3, 0.25), (0.95, 0.9, 0.8), (0.3, 0.65, 0.5))[k], 4)
        return {"Main": s}

    def frost_saber():
        s, g = Sculpt(), Sculpt()
        ice, pale = (0.35, 0.66, 0.95), (0.84, 0.96, 1)
        grip(s, -0.5, 0.45, 0.12, (0.16, 0.22, 0.45), (0.6, 0.75, 0.95))
        tube(s, [(0.1, 0.52, 0), (0.55, 0.42, 0), (0.62, -0.1, 0), (0.25, -0.58, 0), (0, -0.6, 0)], [0.1, 0.08, 0.07, 0.08, 0.13], (0.75, 0.82, 0.95), 7)
        cone(s, (0, 0.45, 0), (0, 0.64, 0), 0.32, 0.22, (0.75, 0.82, 0.95), 8)
        pts = [(0.62 * (i / 9) ** 2 * -1 + 0.05, 0.6 + 3.5 * i / 9) for i in range(10)]
        blade(s, line(pts, lambda t: 0.5 + 0.16 * math.sin(t * 3) if t < 0.85 else 0.48 * (1 - t) / 0.15 + 0.02), 0.15, ice, pale)
        for k in range(5):  # icicles growing from the back
            x, y = pts[2 + k]
            cone(g, (x - 0.22, y, 0), (x - 0.58 + 0.03 * k, y + 0.42, 0), 0.09, 0.01, WHITE, 5)
        gem(g, (0, 0.53, 0), 0.15, 2.2)
        return {"Main": s, "Glow": g}

    def tide_spear():
        s, g = Sculpt(), Sculpt()
        teal, sea = (0.1, 0.5, 0.58), (0.7, 0.97, 0.95)
        cone(s, (0, -2.3, 0), (0, 3, 0), 0.11, 0.11, (0.22, 0.27, 0.42), 9)
        grip(s, -0.5, 0.5, 0.125, LEATHER)
        cone(s, (0, -2.3, 0), (0, -2.75, 0), 0.15, 0.02, GOLD, 8)
        for y in (-1.6, 1.3, 2.6):
            ring(s, y, 0.14, 0.05, GOLD)
        blade(s, [((-0.13, 2.9), (0.13, 2.9)), ((-0.42, 3.35), (0.42, 3.35)), ((-0.3, 3.9), (0.3, 3.9)), ((-0.01, 4.9), (0.01, 4.9))], 0.2, teal, sea, 0.28)
        for side in (-1, 1):
            tube(s, [(0, 2.85, 0), (side * 0.5, 2.8, 0), (side * 0.72, 3.15, 0), (side * 0.6, 3.5, 0)], [0.11, 0.1, 0.08, 0.01], GOLD, 7)
        gem(g, (0, 3.35, 0), 0.15, 1.1)
        pts = [(math.cos(a) * 0.15, 1.35 + a * 0.095, math.sin(a) * 0.15) for a in [j / 30 * 12.5 for j in range(31)]]
        tube(g, pts, [0.03] * 31, WHITE, 5)
        return {"Main": s, "Glow": g}

    def crystal_blade():
        s, g = Sculpt(), Sculpt()
        dark, violet = (0.2, 0.14, 0.34), (0.56, 0.3, 0.86)
        grip(s, -0.55, 0.45, 0.13, dark, (0.55, 0.45, 0.8))
        cone(s, (0, -0.5, 0), (0, -0.85, 0), 0.2, 0.03, violet, 6)
        for side in (-1, 1):
            for k in range(3):
                cone(s, (side * 0.1, 0.55, 0), (side * (0.95 - 0.18 * k), 0.5 + 0.34 * k, (k - 1) * 0.12), 0.16, 0.02, mixc(violet, dark, 0.25 * k), 5)
        blade(s, [((-0.2, 0.6), (0.2, 0.6)), ((-0.42, 1.25), (0.3, 1.1)), ((-0.3, 1.9), (0.4, 2.1)), ((-0.42, 2.7), (0.26, 2.6)), ((-0.2, 3.4), (0.3, 3.3)), ((-0.02, 4.25), (0.03, 4.25))], 0.3, violet, (0.86, 0.7, 1), 0.34)
        for k, (x, y, r, t) in enumerate(((0, 0.8, 0.13, 1.5), (0.06, 1.9, 0.11, 1.2), (-0.04, 2.75, 0.09, 1))):  # light inside
            cone(g, (x, y, 0), (x + 0.03, y + t, 0), r + 0.09, 0.02, WHITE, 5)
        return {"Main": s, "Glow": g}

    def shadow_scythe():
        s, g = Sculpt(), Sculpt()
        ink, bone = (0.16, 0.12, 0.24), (0.85, 0.8, 0.9)
        tube(s, [(0.1, -2, 0), (-0.06, -0.6, 0), (0, 0.6, 0), (0.1, 2, 0), (0, 3.5, 0)], [0.1, 0.12, 0.12, 0.12, 0.13], ink, 8)
        grip(s, -0.5, 0.5, 0.14, (0.4, 0.2, 0.5))
        arc = lambda r, n, lift: [(0.1 + r * math.sin(a), 3.3 + lift * math.cos(a) - lift + 0.1, 0) for a in [i / n * 1.75 for i in range(n + 1)]]
        pts = [(p[0], p[1]) for p in arc(2.15, 10, 1.35)]
        blade(s, line(pts, lambda t: 0.72 * (1 - t) ** 0.7 + 0.03), 0.16, (0.34, 0.24, 0.5), (0.8, 0.7, 0.95), 0.25)
        tube(g, [(x, y + 0.02, 0) for x, y in pts[:-1]], [0.1 * (1 - i / 10) + 0.1 for i in range(10)], WHITE, 5)
        s.add(lump((0, 3.45, 0), (0.6, 0.66, 0.6), 2, 0.1, 1), bone, True)  # a little skull
        box(s, (0.14, 3.12, 0), (0.3, 0.22, 0.34), bone, 0, 0.05)
        for z in (-1, 1):
            orb(g, (0.24, 3.47, z * 0.14), 0.085, WHITE)
        for k in range(3):
            cone(s, (-0.12, 3.3 + 0.2 * k, 0), (-0.7 + 0.1 * k, 3.6 + 0.3 * k, 0), 0.1, 0.01, ink, 5)
        return {"Main": s, "Glow": g}

    def sun_sword():
        s, g = Sculpt(), Sculpt()
        deep = (0.85, 0.42, 0.12)
        grip(s, -0.8, 0.5, 0.14, (0.5, 0.12, 0.14), GOLD)
        orb(s, (0, -0.95, 0), 0.24, GOLD)
        for k in range(12):  # a sun for a guard
            a = k / 12 * math.tau
            r = 0.88 if k % 2 == 0 else 0.68
            cone(s, (math.cos(a) * 0.3, 0.78 + math.sin(a) * 0.3, 0), (math.cos(a) * r, 0.78 + math.sin(a) * r, 0), 0.13, 0.01, GOLD if k % 2 == 0 else deep, 5)
        for z in (-1, 1):
            cone(s, (0, 0.78, 0), (0, 0.78, z * 0.2), 0.46, 0.38, GOLD, 16)
        gem(g, (0, 0.78, 0), 0.26, 1.1)
        blade(s, [((-0.36, 1.1), (0.36, 1.1)), ((-0.42, 1.8), (0.42, 1.8)), ((-0.36, 3.4), (0.36, 3.4)), ((-0.46, 3.8), (0.46, 3.8)), ((-0.01, 4.9), (0.01, 4.9))], 0.2, GOLD, (1, 0.95, 0.72), 0.24)
        blade(g, [((-0.1, 1.15), (0.1, 1.15)), ((-0.12, 2.6), (0.12, 2.6)), ((-0.01, 4.1), (0.01, 4.1))], 0.26, WHITE, WHITE)
        return {"Main": s, "Glow": g}

    def thunder_hammer():
        s, g = Sculpt(), Sculpt()
        iron, navy = (0.5, 0.54, 0.68), (0.18, 0.22, 0.42)
        cone(s, (0, -1.1, 0), (0, 3, 0), 0.14, 0.14, navy, 9)
        grip(s, -0.6, 0.5, 0.15, LEATHER, GOLD)
        orb(s, (0, -1.2, 0), 0.22, GOLD)
        box(s, (0, 2.75, 0), (1.5, 1.05, 1.05), iron, 0, 0.16)
        for side in (-1, 1):
            box(s, (side * 0.92, 2.75, 0), (0.42, 1.3, 1.3), mixc(iron, WHITE, 0.2), 0, 0.14)
            box(s, (side * 0.66, 2.75, 0), (0.14, 1.2, 1.2), GOLD, 0, 0.04)
            box(s, (side * 1.16, 2.75, 0), (0.1, 0.85, 0.85), navy, 0, 0.04)
            for p, q in (((-0.38, 0.32), (0.02, 0.1)), ((0.02, 0.1), (-0.12, -0.04)), ((-0.12, -0.04), (0.34, -0.34))):  # lightning on each face
                for z in (-1, 1):
                    cone(g, (p[0], 2.75 + p[1], z * 0.53), (q[0], 2.75 + q[1], z * 0.53), 0.085, 0.06, WHITE, 5)
            gem(g, (0, 0, 0), 0.001)
            cone(g, (side * 1.18, 2.75, 0), (side * 1.27, 2.75, 0), 0.28, 0.2, WHITE, 6)
        cone(s, (0, 3.25, 0), (0, 3.75, 0), 0.22, 0.03, GOLD, 8)
        ring(s, 2.15, 0.2, 0.08, GOLD)
        return {"Main": s, "Glow": g}

    def dragon_axe():
        s, g = Sculpt(), Sculpt()
        scale, horn = (0.42, 0.1, 0.13), (0.92, 0.82, 0.66)
        tube(s, [(0, -1.5, 0), (0.06, 0, 0), (-0.03, 1.5, 0), (0, 3.3, 0)], [0.14, 0.14, 0.15, 0.17], (0.2, 0.13, 0.16), 9)
        grip(s, -0.6, 0.55, 0.16, scale, horn)
        cone(s, (0, -1.4, 0), (0.12, -2, 0), 0.18, 0.02, horn, 7)
        for side, size in ((1, 1), (-1, 0.72)):  # wings of a dragon for blades
            f = lambda x, y: (side * x * size, 2.75 + y * size)
            blade(s, [(f(0.05, -0.4), f(0.05, 0.45)), (f(0.55, -0.55), f(0.55, 0.65)), (f(1.05, -1.15), f(1.1, 1.35)), (f(1.35, -1.25), f(1.45, 1.5))], 0.34, scale, mixc(scale, BLACK, 0.3), 0.14)
            blade(s, [(f(1.25, -1.25), f(1.35, 1.5)), (f(1.55, -0.75), f(1.62, 0.95)), (f(1.66, -0.2), f(1.7, 0.35))], 0.15, (0.95, 0.85, 0.8), WHITE, 0.2)
            for k in range(3):
                a = f(1.05 - 0.1 * k, 1.25 - 0.3 * k); b = f(0.85 - 0.2 * k, 1.85 - 0.28 * k)
                cone(s, (*a, 0), (*b, 0), 0.1, 0.01, horn, 5)
            for k in range(3):  # fire in the cracks
                a, b = f(0.3, -0.05 + 0.1 * k), f(1.15, -0.75 + 0.75 * k)
                for z in (-1, 1):
                    cone(g, (*a, z * 0.16), (*b, z * 0.14), 0.05, 0.02, WHITE, 4)
        for z in (-1, 1):
            orb(g, (0, 2.8, z * 0.2), 0.19, WHITE)
        cone(s, (0, 3.2, 0), (0, 4.1, 0), 0.2, 0.01, horn, 7)
        return {"Main": s, "Glow": g}

    def blood_reaver():
        s, g = Sculpt(), Sculpt()
        dark, red = (0.17, 0.12, 0.16), (0.66, 0.08, 0.16)
        grip(s, -0.75, 0.45, 0.13, dark, red)
        cone(s, (0, -0.7, 0), (0.1, -1.15, 0), 0.17, 0.02, red, 6)
        for side in (-1, 1):
            tube(s, [(0, 0.5, 0), (side * 0.5, 0.45, 0), (side * 0.9, 0.75, 0), (side * 0.98, 1.3, 0)], [0.17, 0.15, 0.1, 0.01], dark, 7)
        left, right = [], []
        for i in range(8):  # teeth along both edges
            y = 0.6 + i * 0.46
            w = 0.42 - 0.018 * i
            left += [(-w, y), (-w * 0.62, y + 0.3)]
            right += [(w * 0.62, y + 0.12), (w, y + 0.34)]
        blade(s, list(zip(left, right)) + [((-0.01, 4.85), (0.01, 4.85))], 0.2, dark, red, 0.3)
        blade(g, [((-0.06, 0.7), (0.06, 0.7)), ((-0.1, 2.4), (0.1, 2.4)), ((-0.01, 4.2), (0.01, 4.2))], 0.27, WHITE, WHITE)
        gem(g, (0, 0.5, 0), 0.17, 1.4)
        return {"Main": s, "Glow": g}

    def storm_trident():
        s, g = Sculpt(), Sculpt()
        silver, blue = (0.82, 0.9, 0.98), (0.14, 0.4, 0.56)
        cone(s, (0, -2.4, 0), (0, 3, 0), 0.12, 0.12, blue, 10)
        grip(s, -0.55, 0.55, 0.14, (0.1, 0.2, 0.34), silver)
        cone(s, (0, -2.4, 0), (0, -3, 0), 0.17, 0.01, silver, 7)
        for y in (-1.5, 1.2, 2.4, 2.75):
            ring(s, y, 0.16, 0.06, GOLD)
        for side in (-1, 1):
            tube(s, [(0, 2.9, 0), (side * 0.55, 2.95, 0), (side * 0.86, 3.35, 0), (side * 0.8, 3.9, 0)], [0.15, 0.14, 0.12, 0.1], silver, 8)
            blade(s, [((side * 0.8 - 0.13, 3.8), (side * 0.8 + 0.13, 3.8)), ((side * 0.8 - 0.24, 4.05), (side * 0.8 + 0.24, 4.05)), ((side * 0.72 - 0.01, 4.95), (side * 0.72 + 0.01, 4.95))], 0.16, silver, WHITE)
            tube(s, [(side * 0.5, 2.95, 0), (side * 1.0, 2.75, 0), (side * 1.25, 3.05, 0)], [0.1, 0.08, 0.01], GOLD, 6)
        blade(s, [((-0.14, 2.95), (0.14, 2.95)), ((-0.17, 3.9), (0.17, 3.9)), ((-0.32, 4.2), (0.32, 4.2)), ((-0.01, 5.4), (0.01, 5.4))], 0.2, silver, WHITE)
        for turn in (0, math.pi):  # lightning twisting up the shaft
            pts = [(math.cos(a + turn) * (0.2 + 0.07 * (j % 2)), 0.75 + a * 0.17, math.sin(a + turn) * (0.2 + 0.07 * (j % 2))) for j, a in enumerate([k / 22 * 11 for k in range(23)])]
            tube(g, pts, [0.035] * 23, WHITE, 4)
        gem(g, (0, 3.1, 0), 0.24, 1.1)
        return {"Main": s, "Glow": g}

    def moon_glaive():
        s, g = Sculpt(), Sculpt()
        night, silver = (0.16, 0.17, 0.4), (0.8, 0.86, 1)
        cone(s, (0, -2.1, 0), (0, 2.5, 0), 0.12, 0.12, night, 10)
        grip(s, -0.55, 0.55, 0.14, (0.35, 0.25, 0.55), silver)
        for end, base, size in ((1, 2.6, 1), (-1, -2.2, 0.62)):  # a crescent at each end
            pts = [(size * (1.15 * math.cos(a) - 0.55), base + end * size * (0.95 + 1.35 * math.sin(a))) for a in [-1.05 + i / 12 * 2.6 for i in range(13)]]
            blade(s, line(pts, lambda t, size=size: size * (0.66 * math.sin(math.pi * min(t * 0.9 + 0.1, 1)) ** 0.8 + 0.02)), 0.18, silver, WHITE, 0.3)
            tube(g, [(x, y, 0) for x, y in pts[2:-2]], [0.115 * size] * 9, WHITE, 5)
            ring(s, base - end * 0.25, 0.16, 0.07, GOLD)
            cone(s, (0, base - end * 0.3, 0), (0.05 * size, base + end * 0.35 * size, 0), 0.19 * size + 0.04, 0.12, GOLD, 8)
        for k in range(5):  # a star held in the crescent
            a = k / 5 * math.tau + math.pi / 2
            c = Vector((-0.38, 3.75, 0))
            cone(g, c, c + Vector((math.cos(a) * 0.36, math.sin(a) * 0.36, 0)), 0.11, 0.01, WHITE, 4)
        return {"Main": s, "Glow": g}

    def dawn_sword():
        s, g = Sculpt(), Sculpt()
        pearl, gold = (0.96, 0.95, 1), (1, 0.82, 0.38)
        grip(s, -0.85, 0.5, 0.14, (0.92, 0.9, 1), gold)
        orb(s, (0, -1.02, 0), 0.25, gold)
        for side in (-1, 1):  # wings for a guard
            for k in range(6):
                tip = (side * (1.75 - 0.16 * k), 0.75 + 0.3 * k, 0)
                mid = (side * (0.95 - 0.07 * k), 0.5 + 0.22 * k, 0)
                tube(s, [(side * 0.08, 0.55 + 0.05 * k, 0), mid, tip], [0.13, 0.12, 0.01], pearl if k % 2 else gold, 6)
        for z in (-1, 1):
            cone(s, (0, 0.72, 0), (0, 0.72, z * 0.24), 0.4, 0.3, gold, 14)
        gem(g, (0, 0.72, 0), 0.23, 1.5)
        blade(s, [((-0.26, 1), (0.26, 1)), ((-0.4, 1.5), (0.4, 1.5)), ((-0.3, 3.3), (0.3, 3.3)), ((-0.42, 4), (0.42, 4)), ((-0.01, 5.5), (0.01, 5.5))], 0.2, pearl, gold, 0.22)
        blade(g, [((-0.13, 1.1), (0.13, 1.1)), ((-0.1, 3.3), (0.1, 3.3)), ((-0.16, 4), (0.16, 4)), ((-0.01, 4.9), (0.01, 4.9))], 0.27, WHITE, WHITE)
        for k in range(10):  # a halo round the blade
            a, b = k / 10 * math.tau, (k + 0.72) / 10 * math.tau
            cone(g, (math.cos(a) * 0.78, 2.45 + 0.12 * math.cos(a), math.sin(a) * 0.78), (math.cos(b) * 0.78, 2.45 + 0.12 * math.cos(b), math.sin(b) * 0.78), 0.05, 0.05, WHITE, 5)
        return {"Main": s, "Glow": g}

    def world_hammer():
        s, g = Sculpt(), Sculpt()
        rock, gold = (0.2, 0.18, 0.3), (1, 0.8, 0.34)
        cone(s, (0, -1.4, 0), (0, 3.2, 0), 0.15, 0.15, (0.32, 0.26, 0.46), 10)
        grip(s, -0.6, 0.55, 0.16, (0.5, 0.2, 0.3), gold)
        cone(s, (0, -1.3, 0), (0, -1.9, 0), 0.24, 0.02, gold, 8)
        orb(g, (0, 3, 0), 0.66, WHITE)  # a small burning world, held by broken stone
        for side in (-1, 1):
            s.add(M.solid({"shape": "Block", "size": (1.05, 1.7, 1.7), "cf": [side * 1.02, 3, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1]}, 0.3), rock, False, lambda c, n: mixc(rock, WHITE, 0.16 * max(n.y, 0)))
            for y in (-1, 1):
                for z in (-1, 1):
                    cone(s, (side * 0.6, 3 + y * 0.72, z * 0.72), (side * 1.66, 3 + y * 0.72, z * 0.72), 0.13, 0.13, gold, 7)
                    cone(s, (side * 1.62, 3 + y * 0.72, z * 0.72), (side * 1.95, 3 + y * 0.95, z * 0.95), 0.14, 0.01, gold, 6)
            cone(g, (side * 1.53, 3, 0), (side * 1.64, 3, 0), 0.5, 0.36, WHITE, 8)
            for z in (-1, 1):
                for p, q in (((0.62, 0.55), (1.0, 0.1)), ((1.0, 0.1), (0.8, -0.2)), ((1.0, 0.1), (1.5, -0.45))):
                    cone(g, (side * p[0], 3 + p[1], z * 0.86), (side * q[0], 3 + q[1], z * 0.86), 0.06, 0.045, WHITE, 4)
        for z in (-1, 1):
            tube(s, [(-0.6, 3.72, z * 0.72), (0, 3.95, z * 0.66), (0.6, 3.72, z * 0.72)], [0.1] * 3, gold, 7)
        cone(s, (0, 3.5, 0), (0, 4.6, 0), 0.24, 0.01, gold, 8)
        return {"Main": s, "Glow": g}

    # the second sixteen -----------------------------------------------------------------------

    def halo(g, c, r, thick, n=12, full=1.0, flat=False):
        for k in range(int(n * full)):
            a, b = k / n * math.tau, (k + 0.8) / n * math.tau
            at = (lambda t: (c[0] + math.cos(t) * r, c[1] + math.sin(t) * r, c[2])) if flat else (lambda t: (c[0] + math.cos(t) * r, c[1], c[2] + math.sin(t) * r))
            cone(g, at(a), at(b), thick, thick, WHITE, 5)

    def star(g, c, r, n=5, thick=0.3):
        for k in range(n):
            a = k / n * math.tau + math.pi / 2
            cone(g, c, (c[0] + math.cos(a) * r, c[1] + math.sin(a) * r, c[2]), r * thick, 0.01, WHITE, 4)

    def katana(s, g, base, top, bend, flat, edge, wide=0.42):
        pts = [(-bend * (i / 9) ** 2, base + (top - base) * i / 9) for i in range(10)]
        blade(s, line(pts, lambda t: wide if t < 0.88 else wide * (1 - t) / 0.12 + 0.02), 0.15, flat, edge)
        if g:
            tube(g, [(x + wide * 0.42, y, 0) for x, y in pts[:-1]], [0.05] * 9, WHITE, 5)
        return pts

    def bone_club():
        s = Sculpt()
        bone = (0.9, 0.85, 0.72)
        tube(s, [(0, -0.9, 0), (0.05, 0.4, 0), (-0.04, 1.6, 0), (0, 2.6, 0)], [0.16, 0.14, 0.2, 0.3], bone, 9)
        for x in (-1, 1):
            orb(s, (x * 0.16, -0.98, 0), 0.2, bone)
            s.add(lump((x * 0.3, 2.85, 0), (0.78, 0.85, 0.72), 2, 0.08, 3 + x), bone, True)
        grip(s, -0.5, 0.45, 0.17, LEATHER)
        for k in range(7):  # somebody's teeth
            a = k * 2.4
            cone(s, (math.cos(a) * 0.25, 2.0 + k * 0.13, math.sin(a) * 0.25), (math.cos(a) * 0.72, 2.12 + k * 0.14, math.sin(a) * 0.66), 0.1, 0.01, (1, 0.97, 0.9), 5)
        ring(s, 1.7, 0.22, 0.05, (0.75, 0.3, 0.25))
        return {"Main": s}

    def wood_spear():
        s = Sculpt()
        tube(s, [(0, -2.1, 0), (0.05, -0.6, 0), (-0.05, 1, 0), (0, 2.8, 0)], [0.1, 0.12, 0.11, 0.1], WOOD, 8)
        grip(s, -0.5, 0.45, 0.13, LEATHER)
        flint = (0.45, 0.47, 0.55)
        blade(s, [((-0.12, 2.6), (0.12, 2.6)), ((-0.36, 3.05), (0.34, 3.0)), ((-0.26, 3.5), (0.28, 3.55)), ((-0.01, 4.15), (0.01, 4.15))], 0.24, flint, mixc(flint, WHITE, 0.45), 0.34)
        for y in (2.45, 2.57, 2.69):
            ring(s, y, 0.13, 0.05, (0.85, 0.78, 0.62))
        for k, c in enumerate(((0.9, 0.35, 0.25), (0.98, 0.85, 0.35))):
            tube(s, [(0.1, 2.4, 0), (0.35, 2.0 - 0.1 * k, 0.1 * k), (0.42, 1.5 - 0.15 * k, 0.15 * k)], [0.02, 0.1, 0.01], c, 4)
        return {"Main": s}

    def cutlass():
        s = Sculpt()
        brass = (0.95, 0.7, 0.3)
        grip(s, -0.5, 0.45, 0.12, (0.5, 0.12, 0.14), brass)
        orb(s, (0, -0.6, 0), 0.18, brass)
        for z in (-0.12, 0, 0.12):  # basket
            tube(s, [(0.12, 0.55, z), (0.52, 0.4, z * 1.8), (0.6, -0.05, z * 2), (0.35, -0.5, z), (0, -0.6, 0)], [0.07] * 5, brass, 6)
        cone(s, (0, 0.44, 0), (0, 0.6, 0), 0.4, 0.3, brass, 12)
        pts = [(0.1 - 0.75 * (i / 8) ** 2, 0.55 + 3.0 * i / 8) for i in range(9)]
        blade(s, line(pts, lambda t: 0.4 + 0.3 * t if t < 0.75 else 0.63 * (1 - t) / 0.25 + 0.02), 0.15, STEEL, (0.95, 0.97, 1), 0.28)
        return {"Main": s}

    def bronze_mace():
        s = Sculpt()
        bronze = (0.72, 0.46, 0.24)
        cone(s, (0, -1, 0), (0, 2.5, 0), 0.13, 0.13, (0.3, 0.2, 0.17), 9)
        grip(s, -0.55, 0.45, 0.145, (0.2, 0.34, 0.3))
        orb(s, (0, -1.05, 0), 0.2, bronze)
        s.add(lump((0, 2.75, 0), (0.85, 1.05, 0.85), 2, 0, 0), bronze, True)
        for k in range(8):  # flanges
            a = k / 8 * math.tau
            d = Vector((math.cos(a), 0, math.sin(a)))
            for p, q, w in (((0.3, 2.2), (0.85, 2.7), 0.2), ((0.3, 3.3), (0.85, 2.7), 0.2)):
                cone(s, d * p[0] + Vector((0, p[1], 0)), d * q[0] + Vector((0, q[1], 0)), w, 0.07, mixc(bronze, WHITE, 0.25 * (k % 2)), 4)
        cone(s, (0, 3.2, 0), (0, 3.8, 0), 0.22, 0.01, bronze, 7)
        for y in (1.9, 2.1):
            ring(s, y, 0.18, 0.06, GOLD)
        return {"Main": s}

    def ember_katana():
        s, g = Sculpt(), Sculpt()
        grip(s, -0.85, 0.45, 0.12, (0.14, 0.1, 0.12), (0.9, 0.3, 0.15))
        cone(s, (0, 0.44, 0), (0, 0.56, 0), 0.42, 0.42, (0.3, 0.26, 0.28), 10)
        ring(s, 0.5, 0.42, 0.05, GOLD, 16)
        katana(s, g, 0.55, 4.2, 0.55, (0.3, 0.24, 0.27), (1, 0.55, 0.25), 0.36)
        for k in range(3):
            cone(g, (-0.24 - 0.05 * k, 1.3 + 0.8 * k, 0), (-0.5 - 0.12 * k, 1.75 + 0.85 * k, 0), 0.09, 0.01, WHITE, 5)
        return {"Main": s, "Glow": g}

    def thorn_mace():
        s, g = Sculpt(), Sculpt()
        vine, bark = (0.3, 0.55, 0.22), (0.36, 0.25, 0.16)
        tube(s, [(0, -1.1, 0), (0.1, 0.1, 0.03), (-0.06, 1.3, -0.03), (0, 2.5, 0)], [0.14, 0.13, 0.15, 0.2], bark, 8)
        grip(s, -0.5, 0.45, 0.16, (0.42, 0.55, 0.25))
        tube(s, [(math.cos(a) * 0.2, -0.9 + a * 0.26, math.sin(a) * 0.2) for a in [k / 24 * 12.5 for k in range(25)]], [0.05] * 25, vine, 5)
        s.add(lump((0, 2.9, 0), (1.15, 1.25, 1.15), 2, 0.12, 2), mixc(vine, BLACK, 0.25), False)
        for k in range(16):
            y = 1 - 2 * (k + 0.5) / 16
            r, a = math.sqrt(1 - y * y), k * 2.4
            d = Vector((math.cos(a) * r, y, math.sin(a) * r))
            cone(s if k % 4 else g, Vector((0, 2.9, 0)) + d * 0.48, Vector((0, 2.9, 0)) + d * 1.08, 0.13, 0.01, (0.9, 0.86, 0.62) if k % 4 else WHITE, 5)
        return {"Main": s, "Glow": g}

    def venom_fang():
        s, g = Sculpt(), Sculpt()
        bone, green = (0.88, 0.9, 0.72), (0.14, 0.3, 0.2)
        grip(s, -0.55, 0.45, 0.13, green, (0.5, 0.8, 0.4))
        for z in (-1, 1):  # a snake's head bites the blade
            cone(s, (0, 0.5, 0), (0.1, 0.85, z * 0.16), 0.3, 0.16, green, 7)
            orb(g, (0.2, 0.78, z * 0.24), 0.085, WHITE)
        tube(s, [(0, -0.55, 0), (-0.3, -0.85, 0), (-0.6, -0.65, 0), (-0.5, -0.35, 0)], [0.14, 0.12, 0.08, 0.01], green, 7)
        pts = [(1.0 * math.sin(i / 10 * 2.2) * 0.75, 0.75 + 3.2 * i / 10) for i in range(11)]
        blade(s, line(pts, lambda t: 0.62 * (1 - t) ** 0.6 + 0.02), 0.22, bone, WHITE, 0.3)
        tube(g, [(x - 0.02, y, 0) for x, y in pts[:-2]], [0.13 * (1 - i / 10) + 0.02 for i in range(9)], WHITE, 5)
        for k in range(3):
            orb(g, (0.45 - 0.05 * k, 1.2 + 0.55 * k, 0.1), 0.1 - 0.02 * k, WHITE)
        return {"Main": s, "Glow": g}

    def magma_maul():
        s, g = Sculpt(), Sculpt()
        rock = (0.24, 0.17, 0.17)
        cone(s, (0, -1.3, 0), (0, 2.6, 0), 0.14, 0.15, (0.34, 0.2, 0.15), 9)
        grip(s, -0.6, 0.5, 0.16, (0.45, 0.18, 0.12))
        orb(g, (0, 2.75, 0), 0.62, WHITE)
        for k in range(11):  # cooled rock with fire between
            y = 1 - 2 * (k + 0.5) / 11
            r, a = math.sqrt(1 - y * y), k * 2.4
            s.add(lump((math.cos(a) * r * 0.72, 2.75 + y * 0.55, math.sin(a) * r * 0.55), (0.72, 0.62, 0.62), 1, 0.2, k), mixc(rock, WHITE, 0.08 * (k % 3)), False)
        for side in (-1, 1):
            s.add(lump((side * 1.0, 2.75, 0), (0.55, 1.1, 1.0), 2, 0.16, 5 + side), rock, False)
            cone(s, (side * 1.1, 3.1, 0), (side * 1.45, 3.6, 0), 0.2, 0.01, rock, 5)
            cone(g, (side * 1.22, 2.75, 0), (side * 1.34, 2.75, 0), 0.3, 0.2, WHITE, 6)
        for y in (1.9, 2.1):
            ring(s, y, 0.19, 0.06, (0.6, 0.35, 0.2))
        return {"Main": s, "Glow": g}

    def phoenix_spear():
        s, g = Sculpt(), Sculpt()
        red, gold = (0.8, 0.2, 0.1), (1, 0.75, 0.3)
        cone(s, (0, -2.3, 0), (0, 2.8, 0), 0.11, 0.11, (0.42, 0.1, 0.1), 9)
        grip(s, -0.5, 0.5, 0.13, (0.2, 0.08, 0.08), gold)
        cone(s, (0, -2.3, 0), (0, -2.8, 0), 0.16, 0.01, gold, 7)
        for side in (-1, 1):  # wings open around the blade
            for k in range(5):
                tube(s, [(0, 2.55 + 0.05 * k, 0), (side * (0.75 - 0.08 * k), 2.55 + 0.25 * k, 0), (side * (1.2 - 0.14 * k), 3.05 + 0.34 * k, 0)], [0.11, 0.11, 0.01], red if k % 2 else gold, 5)
        blade(s, [((-0.14, 2.8), (0.14, 2.8)), ((-0.36, 3.4), (0.36, 3.4)), ((-0.22, 4.2), (0.22, 4.2)), ((-0.01, 5.1), (0.01, 5.1))], 0.18, gold, (1, 0.96, 0.8), 0.26)
        blade(g, [((-0.06, 2.9), (0.06, 2.9)), ((-0.14, 3.5), (0.14, 3.5)), ((-0.01, 4.6), (0.01, 4.6))], 0.24, WHITE, WHITE)
        for k in range(3):  # tail feathers stream from the neck
            tube(g, [(0, 2.5, 0), (-0.3 - 0.12 * k, 2.0, 0.12 * (k - 1)), (-0.35 - 0.2 * k, 1.35 - 0.12 * k, 0.2 * (k - 1))], [0.03, 0.09, 0.01], WHITE, 4)
        return {"Main": s, "Glow": g}

    def glacier_axe():
        s, g = Sculpt(), Sculpt()
        ice, deep, pale = (0.5, 0.78, 0.98), (0.18, 0.34, 0.62), (0.92, 0.98, 1)
        cone(s, (0, -1.4, 0), (0, 3.3, 0), 0.13, 0.14, deep, 8)
        grip(s, -0.55, 0.5, 0.155, (0.85, 0.9, 0.98), deep)
        for side in (-1, 1):
            f = lambda x, y: (side * x, 2.7 + y)
            blade(s, [(f(0.05, -0.35), f(0.05, 0.4)), (f(0.5, -0.6), f(0.45, 0.75)), (f(0.95, -1.35), f(0.85, 1.35))], 0.32, ice, mixc(ice, deep, 0.4), 0.16)
            blade(s, [(f(0.85, -1.3), f(0.78, 1.35)), (f(1.3, -0.85), f(1.25, 1.0)), (f(1.45, -0.1), f(1.45, 0.3))], 0.15, pale, WHITE, 0.25)
            for k in range(3):
                cone(g, (*f(0.35 + 0.1 * k, -0.25 + 0.28 * k), 0), (*f(1.0, -0.75 + 0.75 * k), 0), 0.22, 0.05, WHITE, 4)
            for k in range(3):
                cone(s, (*f(0.5 + 0.2 * k, -0.75 - 0.2 * k), 0), (*f(0.48 + 0.2 * k, -1.35 - 0.25 * k), 0), 0.1, 0.01, pale, 5)
        for x, h in ((0, 1.1), (0.2, 0.7), (-0.2, 0.75)):
            cone(s, (x, 3.1, 0), (x * 2, 3.3 + h, 0), 0.16, 0.01, ice, 5)
        return {"Main": s, "Glow": g}

    def demon_scythe():
        s, g = Sculpt(), Sculpt()
        iron, red = (0.18, 0.12, 0.15), (0.7, 0.1, 0.14)
        tube(s, [(0.12, -2.2, 0), (-0.08, -0.6, 0), (0, 0.7, 0), (0.12, 2.1, 0), (0, 3.6, 0)], [0.1, 0.13, 0.13, 0.13, 0.15], iron, 8)
        grip(s, -0.5, 0.5, 0.15, red, iron)
        for size, up, tone in ((1, 0, red), (0.62, -0.75, iron)):  # two blades, one under the other
            pts = [(0.05 + size * 2.4 * math.sin(a), 3.5 + up + size * 1.5 * (math.cos(a) - 1) + 0.1, 0) for a in [i / 10 * 1.8 for i in range(11)]]
            pts = [(p[0], p[1]) for p in pts]
            blade(s, line(pts, lambda t, size=size: size * (0.85 * (1 - t) ** 0.7) + 0.03), 0.18, tone, mixc(tone, WHITE, 0.55), 0.25)
            tube(g, [(x, y + 0.03, 0) for x, y in pts[:-1]], [size * 0.13 * (1 - i / 10) + 0.07 for i in range(10)], WHITE, 5)
        for side in (-1, 1):  # horned skull
            tube(s, [(-0.1, 3.75, side * 0.2), (-0.35, 4.1, side * 0.45), (-0.2, 4.55, side * 0.55)], [0.13, 0.1, 0.01], (0.85, 0.78, 0.7), 6)
            orb(g, (0.22, 3.62, side * 0.17), 0.09, WHITE)
        s.add(lump((0, 3.6, 0), (0.7, 0.72, 0.66), 2, 0.08, 1), (0.85, 0.78, 0.7), True)
        for k in range(4):
            cone(s, (-0.1, 2.0 + 0.35 * k, 0), (-0.6, 2.3 + 0.38 * k, 0), 0.11, 0.01, red, 5)
        return {"Main": s, "Glow": g}

    def prism_saber():
        s, g = Sculpt(), Sculpt()
        white = (0.9, 0.92, 1)
        grip(s, -0.75, 0.45, 0.13, (0.25, 0.22, 0.4), white)
        cone(s, (0, -0.72, 0), (0, -1.15, 0), 0.19, 0.01, (0.6, 0.9, 1), 6)
        tones = ((1, 0.5, 0.6), (1, 0.82, 0.45), (0.6, 0.95, 0.6), (0.5, 0.8, 1), (0.8, 0.6, 1))
        for side in (-1, 1):
            tube(s, [(0, 0.5, 0), (side * 0.5, 0.6, 0), (side * 0.85, 0.45, 0), (side * 1.0, 0.85, 0)], [0.14, 0.12, 0.09, 0.01], white, 7)
        for k, tone in enumerate(tones):  # five shards, floating in a line
            y = 0.75 + k * 0.78
            w = 0.46 - 0.04 * k
            blade(s, [((-w * 0.5, y), (w * 0.5, y)), ((-w, y + 0.3), (w, y + 0.42)), ((-w * 0.6, y + 0.72), (w * 0.2, y + 0.9 + (0.55 if k == 4 else 0)))], 0.22, tone, WHITE, 0.32)
        blade(g, [((-0.07, 0.6), (0.07, 0.6)), ((-0.09, 2.5), (0.09, 2.5)), ((-0.01, 4.9), (0.01, 4.9))], 0.3, WHITE, WHITE)
        gem(g, (0, 0.5, 0), 0.17, 1.4)
        return {"Main": s, "Glow": g}

    def star_maul():
        s, g = Sculpt(), Sculpt()
        night, silver = (0.14, 0.14, 0.34), (0.82, 0.86, 1)
        cone(s, (0, -1.5, 0), (0, 2.6, 0), 0.14, 0.14, night, 10)
        grip(s, -0.6, 0.55, 0.16, (0.36, 0.3, 0.62), silver)
        orb(s, (0, -1.55, 0), 0.22, silver)
        s.add(lump((0, 3.1, 0), (1.2, 1.2, 1.2), 2, 0, 0), night, True)
        for d in ((1, 0, 0), (-1, 0, 0), (0, 1, 0), (0, 0, 1), (0, 0, -1)):  # a great star
            d = Vector(d)
            c = Vector((0, 3.1, 0))
            cone(s, c + d * 0.4, c + d * (1.75 if d.x else 1.3), 0.46, 0.02, silver, 4)
            cone(g, c + d * 0.55, c + d * 0.72, 0.5, 0.42, WHITE, 8)
        for x in (-1, 1):
            for y in (-1, 1):
                for z in (-1, 1):
                    d = Vector((x, y, z)).normalized()
                    cone(s, Vector((0, 3.1, 0)) + d * 0.5, Vector((0, 3.1, 0)) + d * 1.02, 0.2, 0.01, GOLD, 4)
        halo(g, (0, 3.1, 0), 1.5, 0.045, 18)
        for y in (1.9, 2.15):
            ring(s, y, 0.19, 0.06, GOLD)
        return {"Main": s, "Glow": g}

    def void_katana():
        s, g = Sculpt(), Sculpt()
        black, violet = (0.08, 0.06, 0.14), (0.5, 0.3, 0.8)
        grip(s, -1.0, 0.45, 0.12, black, violet)
        for k in range(6):  # a guard of claws
            a = k / 6 * math.tau
            tube(s, [(0, 0.5, 0), (math.cos(a) * 0.45, 0.52, math.sin(a) * 0.45), (math.cos(a + 0.4) * 0.66, 0.8, math.sin(a + 0.4) * 0.66)], [0.1, 0.09, 0.01], violet, 5)
        pts = katana(s, g, 0.55, 4.9, 0.75, black, violet, 0.44)
        for k in range(5):  # pieces of the blade are falling into somewhere else
            x, y = pts[3 + k]
            cone(s, (x - 0.35 - 0.05 * k, y, 0.05), (x - 0.5 - 0.1 * k, y + 0.3, 0.1), 0.1, 0.01, black, 4)
            cone(g, (x - 0.55 - 0.08 * k, y + 0.25, -0.05), (x - 0.66 - 0.1 * k, y + 0.5, -0.1), 0.06, 0.01, WHITE, 4)
        halo(g, (-0.1, 2.0, 0), 0.62, 0.04, 14, 0.75)
        halo(g, (-0.3, 3.2, 0), 0.5, 0.035, 14, 0.75)
        return {"Main": s, "Glow": g}

    def galaxy_scythe():
        s, g = Sculpt(), Sculpt()
        deep, rose, gold = (0.16, 0.1, 0.36), (0.72, 0.36, 0.8), (1, 0.84, 0.45)
        tube(s, [(0.1, -2.4, 0), (-0.08, -0.7, 0), (0, 0.7, 0), (0.1, 2.1, 0), (0, 3.7, 0)], [0.1, 0.13, 0.13, 0.13, 0.14], deep, 9)
        grip(s, -0.55, 0.55, 0.155, (0.9, 0.86, 1), gold)
        cone(s, (0.1, -2.4, 0), (0.16, -3.0, 0), 0.17, 0.01, gold, 7)
        pts = [(2.9 * math.sin(a), 3.75 + 1.75 * (math.cos(a) - 1)) for a in [i / 13 * 2.0 for i in range(14)]]
        blade(s, line(pts, lambda t: 0.95 * (1 - t) ** 0.65 + 0.03), 0.2, deep, rose, 0.24)
        tube(g, [(x, y + 0.03, 0) for x, y in pts[:-1]], [0.15 * (1 - i / 13) + 0.07 for i in range(13)], WHITE, 5)
        pts2 = [(-1.3 * math.sin(a), 3.75 + 1.0 * (math.cos(a) - 1)) for a in [i / 8 * 1.8 for i in range(9)]]
        blade(s, line(pts2, lambda t: 0.5 * (1 - t) ** 0.65 + 0.02), 0.18, deep, rose, 0.24)
        for z in (-1, 1):  # a spiral galaxy turns where the blades meet
            for arm in range(3):
                tube(g, [(math.cos(arm * 2.094 + a) * (0.12 + a * 0.17), 3.75 + math.sin(arm * 2.094 + a) * (0.12 + a * 0.17), z * 0.22) for a in [k / 8 * 3.2 for k in range(9)]], [0.07 - 0.006 * k for k in range(9)], WHITE, 5)
        orb(g, (0, 3.75, 0), 0.3, WHITE)
        ring(s, 3.2, 0.2, 0.07, gold)
        for k, (x, y, r) in enumerate(((1.5, 4.25, 0.2), (2.4, 3.3, 0.16), (0.7, 4.6, 0.15), (-1.0, 4.3, 0.15))):
            star(g, (x, y, 0), r, 4, 0.35)
        return {"Main": s, "Glow": g}

    def infinity_edge():
        s, g = Sculpt(), Sculpt()
        pearl, gold, sky = (0.95, 0.97, 1), (1, 0.8, 0.36), (0.45, 0.66, 1)
        grip(s, -0.95, 0.5, 0.14, (0.16, 0.2, 0.42), gold)
        cone(s, (0, -0.95, 0), (0, -1.4, 0), 0.22, 0.01, gold, 6)
        n = 26  # the guard is the endless sign
        at = lambda k: (1.15 * math.cos(k / n * math.tau) / (1 + math.sin(k / n * math.tau) ** 2), 0.85 + 1.25 * math.sin(k / n * math.tau) * math.cos(k / n * math.tau) / (1 + math.sin(k / n * math.tau) ** 2), 0.1 * math.sin(k / n * math.tau))
        tube(s, [at(k) for k in range(n + 1)], [0.13] * (n + 1), gold, 7)
        gem(g, (0, 0.85, 0), 0.24, 1.6)
        for side in (-1, 1):  # two blades that never touch
            blade(s, [((side * 0.1, 1.2), (side * 0.42, 1.2)), ((side * 0.12, 2.0), (side * 0.56, 2.1)), ((side * 0.1, 4.2), (side * 0.44, 4.0)), ((side * 0.09, 5.7), (side * 0.12, 5.7))][::1], 0.2, pearl if side > 0 else sky, WHITE, 0.28)
            tube(s, [(side * 0.45, 1.25, 0), (side * 0.8, 1.7, 0), (side * 0.72, 2.3, 0)], [0.12, 0.09, 0.01], gold, 6)
        blade(g, [((-0.07, 1.15), (0.07, 1.15)), ((-0.08, 4.0), (0.08, 4.0)), ((-0.01, 5.9), (0.01, 5.9))], 0.24, WHITE, WHITE)
        for k, r in enumerate((0.85, 0.7, 0.55)):
            halo(g, (0, 2.5 + k * 1.0, 0), r, 0.045, 14, 0.86)
        return {"Main": s, "Glow": g}

    more = {"BoneClub": bone_club, "WoodSpear": wood_spear, "Cutlass": cutlass, "BronzeMace": bronze_mace, "EmberKatana": ember_katana, "ThornMace": thorn_mace,
            "VenomFang": venom_fang, "MagmaMaul": magma_maul, "PhoenixSpear": phoenix_spear, "GlacierAxe": glacier_axe, "DemonScythe": demon_scythe, "PrismSaber": prism_saber,
            "StarMaul": star_maul, "VoidKatana": void_katana, "GalaxyScythe": galaxy_scythe, "InfinityEdge": infinity_edge}
    return more | {"WoodSword": wood_sword, "StoneHammer": stone_hammer, "IronSword": iron_sword, "HunterAxe": hunter_axe, "FrostSaber": frost_saber, "TideSpear": tide_spear,
            "CrystalBlade": crystal_blade, "ShadowScythe": shadow_scythe, "SunSword": sun_sword, "ThunderHammer": thunder_hammer, "DragonAxe": dragon_axe, "BloodReaver": blood_reaver,
            "StormTrident": storm_trident, "MoonGlaive": moon_glaive, "DawnSword": dawn_sword, "WorldHammer": world_hammer}
