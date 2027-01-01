"""Twenty-four more beasts, three for every tier, each its own species. Same rules as beasts.py:
face along -Z, feet on y = -1.6, "Glow" pieces take their colour in game. Moved by src/shared/Herd.luau."""
import math
from beasts import chain, mirror, mixc, BLACK, BONE, G

WHITE = (1, 1, 1)
SIDES = ((-1, "L"), (1, "R"))

def m(side, v):
    return (v[0] * side, v[1], v[2])

def ring(n, turn=0.0):
    return [i / n * math.tau + turn for i in range(n)]

def feathers(b, side, arm, tips, r, tones, flat=0.3, **kw):
    """blades from along an arm to their tips, each a little over the last"""
    n = len(tips)
    for k, tip in enumerate(tips):
        t = k / max(n - 1, 1) * (len(arm) - 1)
        i = min(int(t), len(arm) - 2)
        base = [p + (q - p) * (t - i) for p, q in zip(arm[i], arm[i + 1])]
        b.spike(m(side, base), m(side, tip), r, tones[k % len(tones)], flat=flat, broad=True, sides=4, dark=0.2, **kw)

def skinwing(b, side, root, wrist, tip, f1, f2, f3, skin, bone):
    hand = "L" if side < 0 else "R"
    root, wrist, tip, f1, f2, f3 = [m(side, v) for v in (root, wrist, tip, f1, f2, f3)]
    mid = lambda p, q, k: tuple(a + (c - a) * k for a, c in zip(p, q))
    with b.on("Wing2" + hand):
        b.sheet([wrist, tip, mid(mid(tip, f1, 0.5), wrist, 0.18), f1, mid(mid(f1, f2, 0.5), wrist, 0.2), f2], skin)
        b.horn([wrist, mid(wrist, tip, 0.5), tip], 0.13, bone)
        b.horn([wrist, mid(wrist, f1, 0.55), f1], 0.1, bone)
    with b.on("Wing1" + hand):
        b.sheet([wrist, f2, mid(mid(f2, f3, 0.5), wrist, 0.2), f3, mid(f3, root, 0.5), root], skin)
        b.horn([wrist, mid(wrist, f2, 0.55), f2], 0.1, bone)
        b.horn([wrist, mid(wrist, f3, 0.55), f3], 0.09, bone)
        b.horn([root, mid(root, wrist, 0.5), mid(root, wrist, 1.08)], 0.2, bone)

def teeth(b, x, y, z, n, gap, drop, r=0.055, rgb=BONE):
    for k in range(n):
        b.both(b.spike, (x, y, z - k * gap), (x, y - drop, z - 0.03 - k * gap), r, rgb)

# Common ------------------------------------------------------------------------------------------

def pebblit(b):
    """turtle pup with a garden of crystals on its shell"""
    low, high, shell, cream = (0.25, 0.5, 0.38), (0.55, 0.82, 0.58), (0.45, 0.33, 0.24), (0.98, 0.92, 0.7)
    b.bone("Body", None, (0, -0.5, 0.2), (0, -0.45, 0.7))
    b.bone("Head", "Body", (0, -0.5, -0.75), (0, 0.1, -1.4))
    b.bone("Tail1", "Body", (0, -0.85, 1.35), (0, -0.95, 1.9))
    b.limb("Fore", "Body", (0.7, -0.75, -0.35), (1.0, -0.95, -0.4), (1.02, -1.42, -0.5))
    b.limb("Hind", "Body", (0.7, -0.8, 0.9), (1.0, -0.95, 0.95), (1.02, -1.42, 0.9))
    b.flesh(chain([(0, -0.75, -0.3), (0, -0.75, 0.8)], [0.72, 0.72]) + chain([(0, -0.45, -0.8), (0, -0.2, -1.2)], [0.4, 0.5]) + chain([(0, 0.08, -1.35), (0, 0.06, -1.45)], [0.62, 0.6])
            + chain([(0, -0.9, 1.35), (0, -0.98, 1.85)], [0.22, 0.05])
            + mirror(chain([(0.7, -0.75, -0.35), (1.0, -0.95, -0.4), (1.02, -1.36, -0.5)], [0.34, 0.32, 0.27]) + chain([(0.7, -0.8, 0.9), (1.0, -0.95, 0.95), (1.02, -1.36, 0.9)], [0.34, 0.32, 0.27])), low, high, 1000, melt=0.16, step=0.08)
    with b.on("Body"):
        b.ball((0, -0.35, 0.35), (2.35, 1.95, 2.55), shell)
        b.ball((0, -0.55, 0.35), (2.66, 0.5, 2.86), cream)
        for r, n, y in ((0.0, 1, 0.66), (0.72, 6, 0.44), (1.08, 10, 0.02)):
            for a in ring(n, 0.3):
                x, z = math.cos(a) * r, math.sin(a) * r * 1.08 + 0.35
                b.spike((x * 0.9, y - 0.16, 0.35 + (z - 0.35) * 0.9), (x * 1.12, y + 0.07 + (0.06 if r == 0 else 0), 0.35 + (z - 0.35) * 1.12), 0.36 if r else 0.42, mixc(shell, cream, 0.35), sides=6)
        for x, z, h, r in ((0, 0.3, 0.95, 0.2), (0.3, 0.55, 0.62, 0.15), (-0.32, 0.45, 0.7, 0.16), (0.12, -0.05, 0.5, 0.13), (-0.22, 0.05, 0.42, 0.12), (0.05, 0.85, 0.45, 0.13)):
            b.spike((x, 0.5, z), (x * 2.1, 0.6 + h, z + (z - 0.35) * 0.7), r, WHITE, **G)
        for x, z in ((-0.62, 0.7), (0.66, 0.1)):  # two small toadstools
            b.spike((x, 0.3, z), (x * 1.1, 0.75, z), 0.08, cream)
            b.ball((x * 1.1, 0.72, z), (0.42, 0.26, 0.42), (0.9, 0.35, 0.3))
    with b.on("Head"):
        b.bright(0.36, 0.2, -1.85, 0.46)
        b.both(b.ball, (0.56, -0.1, -1.78), (0.22, 0.14, 0.1), (1.0, 0.6, 0.5))
        b.horn([(-0.14, -0.14, -2.0), (0, -0.19, -2.03), (0.14, -0.14, -2.0)], 0.035, low)
        b.horn([(0, 0.62, -1.3), (0.06, 0.95, -1.25), (0.28, 1.05, -1.2)], 0.06, low)  # a sprout
        b.spike((0.2, 1.0, -1.2), (0.62, 1.2, -1.15), 0.17, (0.55, 0.9, 0.35), flat=0.4)
        b.spike((0.06, 0.95, -1.25), (-0.36, 1.2, -1.2), 0.15, (0.55, 0.9, 0.35), flat=0.4)

def hootlet(b):
    """a ball of an owl chick with a starry mask"""
    low, high, cream, dark, gold = (0.3, 0.36, 0.62), (0.58, 0.68, 0.92), (1, 0.96, 0.86), (0.18, 0.2, 0.38), (1, 0.72, 0.25)
    b.bone("Body", None, (0, -0.6, 0.1), (0, -0.1, 0))
    b.bone("Head", "Body", (0, 0.2, 0), (0, 0.8, -0.1))
    b.pair("Ear", "Head", (0.48, 1.25, -0.05), (0.85, 1.75, 0))
    b.pair("ArmU", "Body", (0.78, 0.05, 0.1), (1.15, -0.7, 0.25))
    b.bone("Tail1", "Body", (0, -0.8, 0.7), (0, -0.95, 1.25))
    b.limb("Leg", "Body", (0.34, -0.9, 0), (0.38, -1.15, -0.14), (0.38, -1.48, -0.02))
    b.flesh(chain([(0, -0.55, 0.08), (0, -0.15, 0.02)], [0.82, 0.78]) + chain([(0, 0.62, -0.02), (0, 0.72, -0.05)], [0.84, 0.82]) + mirror(chain([(0.34, -0.95, 0), (0.38, -1.15, -0.1)], [0.2, 0.16]) + chain([(0.38, -1.2, -0.12), (0.38, -1.48, -0.02)], [0.11, 0.1])), low, high, 800, melt=0.25, step=0.085)
    for i, a in enumerate(ring(10)):  # downy skirt
        with b.on("Body"):
            b.spike((math.cos(a) * 0.55, -0.95, math.sin(a) * 0.55 + 0.05), (math.cos(a) * 0.72, -1.3 + 0.07 * (i % 2), math.sin(a) * 0.72 + 0.05), 0.24, high, dark=0.15)
    b.ball((0, -0.5, -0.42), (1.12, 1.2, 0.85), cream)
    with b.on("Body"):
        for y, xs in ((-0.3, (-0.22, 0.22)), (-0.55, (-0.34, 0, 0.34)), (-0.8, (-0.2, 0.2))):
            for x in xs:
                b.spike((x, y + 0.1, -0.84 + abs(x) * 0.25), (x, y - 0.1, -0.87 + abs(x) * 0.25), 0.1, mixc(high, cream, 0.3), flat=0.5, broad=True, sides=4)
    with b.on("Head"):
        b.both(b.ball, (0.36, 0.72, -0.66), (0.86, 0.9, 0.34), cream)
        b.bright(0.35, 0.72, -0.86, 0.6)
        b.spike((0, 0.62, -0.84), (0, 0.38, -1.08), 0.14, gold, sides=4)
        for k in (-1, 0, 1):
            b.spike((k * 0.16, 1.3, -0.5), (k * 0.24, 1.62 - abs(k) * 0.08, -0.62), 0.08, WHITE, **G)
        b.both(b.ball, (0.72, 0.42, -0.62), (0.2, 0.14, 0.1), (1, 0.6, 0.62))
    b.both(b.spike, (0.45, 1.2, -0.05), (1.0, 1.95, 0.05), 0.3, dark, flat=0.5, broad=True, hold="Ear")
    b.both(b.spike, (0.48, 1.25, -0.16), (0.9, 1.75, -0.07), 0.17, high, flat=0.4, broad=True, hold="Ear")
    for side, hand in SIDES:
        with b.on("ArmU" + hand):
            for k in range(4):
                b.spike(m(side, (0.74, 0.12 - 0.1 * k, -0.12 + 0.16 * k)), m(side, (1.24 - 0.05 * k, -0.95 + 0.1 * k, 0.05 + 0.24 * k)), 0.25, (low, high, dark, low)[k], flat=0.45, sides=5)
        with b.on("LegD" + hand):
            for k in (-1, 0, 1):
                b.spike(m(side, (0.38, -1.42, -0.05)), m(side, (0.38 + k * 0.2, -1.56, -0.4)), 0.1, gold)
    with b.on("Tail1"):
        for k in (-1, 0, 1):
            b.spike((k * 0.16, -0.75, 0.6), (k * 0.36, -1.0, 1.35), 0.17, dark if k else low, flat=0.4, broad=True)

def bubblup(b):
    """frog under a lily leaf, blowing bubbles"""
    low, high, cream, pink = (0.16, 0.5, 0.52), (0.4, 0.86, 0.74), (0.95, 1, 0.84), (1, 0.55, 0.66)
    b.bone("Body", None, (0, -0.8, 0.35), (0, -0.5, -0.3))
    b.bone("Head", "Body", (0, -0.25, -0.4), (0, 0.15, -0.7))
    b.bone("Belly", "Head", (0, -0.45, -0.95), (0, -0.55, -1.15))
    b.limb("Fore", "Body", (0.5, -0.75, -0.45), (0.78, -1.05, -0.4), (0.62, -1.48, -0.62))
    b.limb("Hind", "Body", (0.55, -0.85, 0.55), (1.15, -0.7, 0.0), (0.98, -1.46, 0.45), (0.98, -1.5, -0.05))
    b.flesh(chain([(0, -0.85, 0.5), (0, -0.6, -0.2)], [0.62, 0.7]) + chain([(0, 0.0, -0.55), (0, 0.0, -0.75)], [0.72, 0.68]) + mirror(chain([(0.42, 0.52, -0.62), (0.44, 0.55, -0.62)], [0.34, 0.34]))
            + mirror(chain([(0.5, -0.75, -0.45), (0.78, -1.05, -0.4), (0.62, -1.42, -0.62)], [0.22, 0.17, 0.14])
                     + chain([(0.55, -0.85, 0.55), (1.15, -0.7, 0.0)], [0.42, 0.34]) + chain([(1.15, -0.7, 0.0), (0.98, -1.4, 0.45)], [0.28, 0.16]) + chain([(0.98, -1.46, 0.4), (0.98, -1.5, 0.0)], [0.16, 0.15])), low, high, 1100, melt=0.15, step=0.075)
    for side, hand in SIDES:
        for bone, x, y, z in (("ForeD", 0.62, -1.5, -0.66), ("HindF", 0.98, -1.5, -0.05)):
            with b.on(bone + hand):
                for k in (-1, 0, 1):
                    b.spike(m(side, (x, y, z)), m(side, (x + k * 0.2, y - 0.03, z - 0.28)), 0.07, high)
                    b.ball(m(side, (x + k * 0.21, y - 0.03, z - 0.3)), (0.17, 0.12, 0.17), pink)
    with b.on("Belly"):
        b.ball((0, -0.52, -0.78), (0.95, 0.62, 0.62), cream)
    with b.on("Head"):
        b.bright(0.44, 0.6, -0.88, 0.5)
        b.horn([(-0.5, -0.02, -1.22), (-0.2, -0.12, -1.42), (0.2, -0.12, -1.42), (0.5, -0.02, -1.22)], 0.05, low)
        b.both(b.ball, (0.58, 0.08, -1.1), (0.26, 0.17, 0.14), pink)
        leaf = (0.42, 0.78, 0.3)  # its hat
        pts = [(math.cos(a) * 0.82, 1.08 + 0.05 * math.sin(a * 3), math.sin(a) * 0.82 - 0.45) for a in [0.25 + i / 11 * 5.7 for i in range(12)]]
        b.sheet([(0, 0.92, -0.45), *pts], leaf, thick=0.08)
        for k, a in enumerate(ring(6)):
            b.spike((0.3, 1.02, -0.3), (0.3 + math.cos(a) * 0.3, 1.34, -0.3 + math.sin(a) * 0.3), 0.12, pink if k % 2 else (1, 0.85, 0.92))
        b.ball((0.3, 1.16, -0.3), (0.2, 0.2, 0.2), (1, 0.85, 0.3))
    with b.on("Body"):
        for x, y, z, r in ((0.3, -0.02, 0.4, 0.26), (-0.32, -0.12, 0.62, 0.2), (0.02, -0.2, 0.95, 0.24), (-0.2, 0.06, 0.2, 0.15), (0.45, -0.36, 0.8, 0.15)):
            b.ball((x, y, z), (r, r, r), WHITE, "Glow")

# Uncommon ----------------------------------------------------------------------------------------

def tuskit(b):
    """a charging boar with a burning bristle mane"""
    low, high, dark, snout = (0.32, 0.17, 0.14), (0.68, 0.4, 0.28), (0.17, 0.1, 0.1), (0.9, 0.56, 0.5)
    b.bone("Body", None, (0, -0.3, 0.3), (0, -0.3, 0.9))
    b.bone("Chest", "Body", (0, -0.25, 0.1), (0, -0.2, -0.5))
    b.bone("Head", "Chest", (0, -0.2, -0.85), (0, -0.35, -1.9))
    b.pair("Ear", "Head", (0.38, 0.3, -1.05), (0.75, 0.6, -0.9))
    b.bone("Tail1", "Body", (0, -0.1, 1.45), (0, 0.15, 1.8))
    b.limb("Fore", "Chest", (0.42, -0.55, -0.45), (0.48, -1.0, -0.4), (0.48, -1.46, -0.5))
    b.limb("Hind", "Body", (0.4, -0.55, 1.0), (0.48, -1.0, 0.85), (0.46, -1.46, 1.05))
    b.flesh(chain([(0, -0.22, -0.55), (0, -0.25, 0.1)], [0.86, 0.8]) + chain([(0, -0.3, 0.2), (0, -0.35, 1.0)], [0.78, 0.64]) + chain([(0, -0.15, -1.0), (0, -0.28, -1.45)], [0.68, 0.56]) + chain([(0, -0.4, -1.5), (0, -0.48, -2.0)], [0.4, 0.33])
            + mirror(chain([(0.42, -0.55, -0.45), (0.48, -1.0, -0.4), (0.48, -1.4, -0.5)], [0.36, 0.23, 0.2]) + chain([(0.4, -0.55, 1.0), (0.48, -1.0, 0.85), (0.46, -1.4, 1.05)], [0.4, 0.25, 0.19])), low, high, 1200, melt=0.18, stripe=dark)
    for side, hand in SIDES:
        for leg, x, z in (("ForeD", 0.48, -0.55), ("HindD", 0.46, 1.0)):
            with b.on(leg + hand):
                for k in (-1, 1):
                    b.spike(m(side, (x + k * 0.1, -1.36, z + 0.05)), m(side, (x + k * 0.12, -1.6, z - 0.14)), 0.13, dark)
    with b.on("Head"):
        b.ball((0, -0.46, -2.06), (0.66, 0.54, 0.26), snout)
        b.both(b.ball, (0.14, -0.44, -2.19), (0.13, 0.19, 0.06), dark)
        b.both(b.horn, [(0.34, -0.62, -1.78), (0.66, -0.56, -2.1), (0.74, -0.16, -2.3), (0.62, 0.18, -2.3)], 0.15, BONE)
        b.both(b.horn, [(0.38, -0.5, -1.55), (0.66, -0.42, -1.72), (0.72, -0.14, -1.8)], 0.1, BONE)
        b.bright(0.36, 0.08, -1.7, 0.36)
        b.both(b.horn, [(0.12, 0.24, -1.86), (0.34, 0.33, -1.82), (0.6, 0.4, -1.55)], 0.1, dark)
    b.both(b.spike, (0.36, 0.26, -1.05), (0.95, 0.72, -0.9), 0.26, low, flat=0.45, broad=True, hold="Ear")
    for i in range(8):
        t = i / 7
        z, y = -1.25 + t * 2.3, [0.42, 0.6, 0.66, 0.62, 0.52, 0.42, 0.32, 0.22][i]
        with b.on("Head" if i == 0 else "Chest" if z < 0 else "Body"):
            b.spike((0, y - 0.2, z), (0, y + 0.52 - t * 0.22, z + 0.4), 0.2, WHITE, flat=0.4, **G)
            b.both(b.spike, (0.16, y - 0.24, z + 0.1), (0.3, y + 0.24 - t * 0.12, z + 0.48), 0.17, dark, flat=0.5)
    b.horn([(0, -0.12, 1.5), (0.12, 0.1, 1.72), (-0.05, 0.25, 1.85), (0.05, 0.42, 1.8)], 0.07, high)

def clawdle(b):
    """a crab with one giant claw and a coral crown"""
    low, high, cream, coral = (0.55, 0.16, 0.2), (0.98, 0.45, 0.32), (1, 0.86, 0.68), (1, 0.58, 0.66)
    b.bone("Body", None, (0, -0.6, 0.1), (0, -0.4, 0))
    b.bone("Head", "Body", (0, -0.2, 0.1), (0, -0.3, -0.75))
    b.pair("Eye", "Head", (0.32, -0.1, -0.7), (0.36, 0.45, -0.8))
    b.pair("ArmU", "Body", (0.95, -0.55, -0.5), (1.55, -0.3, -0.85))
    b.pair("ArmD", "ArmU*", (1.55, -0.3, -0.85), (1.25, -0.2, -1.9))
    b.pair("Claw", "ArmD*", (1.5, 0.05, -1.25), (1.1, 0.25, -2.0))
    legs = []
    for k, (z0, zk, zt) in enumerate(((-0.15, -0.35, -0.5), (0.25, 0.3, 0.35), (0.6, 0.95, 1.25))):
        b.limb(f"Leg{k + 1}", "Body", (0.9, -0.6, z0), (1.55, -0.15 - 0.08 * k, zk), (2.0, -1.55, zt))
        legs += chain([(0.9, -0.6, z0), (1.55, -0.15 - 0.08 * k, zk), (2.0, -1.5, zt)], [0.2, 0.17, 0.05])
    b.flesh(chain([(-0.45, -0.5, 0.1), (0.45, -0.5, 0.1)], [0.78, 0.78]) + mirror(legs + chain([(0.95, -0.55, -0.5), (1.5, -0.3, -0.85)], [0.24, 0.24])), low, high, 1300, melt=0.14, step=0.075)
    for side, hand in SIDES:
        k = 1.3 if side > 0 else 0.85
        at = lambda x, y, z: (side * (1.5 + (x - 1.5) * k), -0.25 + (y + 0.25) * k, -1.0 + (z + 1.0) * k)
        with b.on("ArmD" + hand):
            b.flesh(chain([at(1.5, -0.3, -1.05), at(1.3, -0.25, -1.45)], [0.42 * k, 0.4 * k]), low, high, 180, step=0.09)
            b.horn([at(1.42, -0.42, -1.45), at(1.4, -0.5, -1.95), at(1.1, -0.3, -2.4)], 0.32 * k, high)
            for q in range(3):
                b.spike(at(1.36 - q * 0.05, -0.34, -1.7 - q * 0.2), at(1.34 - q * 0.05, -0.1, -1.72 - q * 0.2), 0.07 * k, cream)
        with b.on("Claw" + hand):
            b.horn([at(1.42, 0.0, -1.4), at(1.45, 0.28, -1.95), at(1.12, 0.02, -2.42)], 0.34 * k, high)
            b.spike(at(1.5, 0.2, -1.5), at(1.6, 0.6, -1.3), 0.13 * k, cream)
        with b.on("Eye" + hand):
            b.spike(m(side, (0.32, -0.1, -0.68)), m(side, (0.37, 0.5, -0.8)), 0.1, high)
            b.ball(m(side, (0.37, 0.5, -0.82)), (0.44, 0.48, 0.42), (0.08, 0.05, 0.1))
            b.ball(m(side, (0.30, 0.6, -1.0)), (0.16, 0.17, 0.1), WHITE)
            b.ball(m(side, (0.45, 0.4, -1.01)), (0.08, 0.08, 0.06), WHITE)
    with b.on("Body"):
        b.ball((0, -0.72, -0.05), (2.0, 0.62, 1.55), cream)
    with b.on("Head"):
        b.horn([(-0.24, -0.5, -0.76), (0, -0.58, -0.82), (0.24, -0.5, -0.76)], 0.045, low)
        b.both(b.ball, (0.55, -0.42, -0.68), (0.22, 0.14, 0.1), coral)
        for x, z, h, lean in ((0, 0.3, 1.0, 0.0), (0.45, 0.35, 0.75, 0.3), (-0.45, 0.25, 0.8, -0.3), (0.2, 0.65, 0.6, 0.15), (-0.25, 0.65, 0.55, -0.15)):  # coral
            b.horn([(x, 0.12, z), (x + lean * 0.4, 0.12 + h * 0.55, z + 0.05), (x + lean, 0.12 + h, z + 0.12)], 0.15, coral)
            for s in (-1, 1):
                b.spike((x + lean * 0.45, 0.12 + h * 0.5, z + 0.05), (x + lean * 0.45 + s * 0.26, 0.2 + h * 0.85, z + 0.1), 0.085, coral)
            b.ball((x + lean, 0.14 + h, z + 0.12), (0.17, 0.17, 0.17), WHITE, "Glow")
        for a in (0.5, 1.1, 1.57, 2.04, 2.64):
            b.spike((math.cos(a) * 1.1, -0.4, 0.1 + math.sin(a) * 0.68), (math.cos(a) * 1.5, -0.3, 0.1 + math.sin(a) * 1.0), 0.15, cream)

def gloombat(b):
    """a fanged bat, mostly ears and wings"""
    low, high, dark, skin = (0.18, 0.12, 0.28), (0.44, 0.32, 0.6), (0.11, 0.07, 0.17), (0.62, 0.25, 0.5)
    b.bone("Body", None, (0, -0.3, 0.1), (0, 0.1, 0))
    b.bone("Head", "Body", (0, 0.35, -0.15), (0, 0.8, -0.35))
    b.pair("Ear", "Head", (0.34, 1.1, -0.2), (0.75, 2.0, -0.1))
    b.pair("Wing1", "Body", (0.35, 0.2, 0.1), (1.5, 1.05, 0.25))
    b.pair("Wing2", "Wing1*", (1.5, 1.05, 0.25), (3.0, 1.1, 0.5))
    b.pair("Paw", "Body", (0.22, -0.75, 0.05), (0.26, -1.15, -0.05))
    b.flesh(chain([(0, -0.35, 0.1), (0, 0.1, 0)], [0.5, 0.52]) + chain([(0, 0.68, -0.28), (0, 0.68, -0.36)], [0.6, 0.6]) + chain([(0, 0.5, -0.75), (0, 0.5, -0.9)], [0.3, 0.24])
            + mirror(chain([(0.22, -0.75, 0.05), (0.26, -1.1, -0.05)], [0.15, 0.1])), low, high, 800, melt=0.16, step=0.075)
    for i, a in enumerate(ring(11)):
        with b.on("Body"):
            b.spike((math.cos(a) * 0.38, 0.12 + math.sin(a) * 0.2, -0.1), (math.cos(a) * 0.72, -0.05 + math.sin(a) * 0.45, -0.34), 0.2, high if i % 2 else mixc(high, WHITE, 0.3), dark=0.2)
    for side in (-1, 1):
        skinwing(b, side, (0.35, 0.2, 0.15), (1.5, 1.05, 0.25), (3.1, 1.25, 0.5), (3.15, 0.0, 0.7), (2.0, -0.75, 0.65), (0.95, -0.85, 0.5), skin, dark)
        with b.on("Wing1" + ("L" if side < 0 else "R")):
            b.spike(m(side, (1.5, 1.05, 0.25)), m(side, (1.42, 1.5, 0.1)), 0.1, BONE)
    b.both(b.spike, (0.3, 1.0, -0.22), (0.85, 2.3, -0.1), 0.42, low, flat=0.4, broad=True, sides=6, hold="Ear")
    b.both(b.spike, (0.33, 1.06, -0.36), (0.78, 2.0, -0.22), 0.26, skin, flat=0.35, broad=True, sides=6, hold="Ear")
    with b.on("Head"):
        b.ball((0, 0.6, -1.12), (0.26, 0.2, 0.14), skin)
        b.both(b.spike, (0.05, 0.64, -1.12), (0.2, 0.84, -1.1), 0.07, skin)
        b.both(b.spike, (0.13, 0.36, -1.02), (0.14, 0.02, -1.06), 0.075, WHITE)
        b.both(b.spike, (0.02, 1.15, -0.5), (0.12, 1.5, -0.55), 0.12, high)
    b.eyes(0.29, 0.86, -0.82, 0.34, 0.2, 0.35)
    for k in (-1, 0, 1):
        b.both(b.spike, (0.26 + k * 0.07, -1.1, -0.05), (0.26 + k * 0.12, -1.34, -0.22), 0.045, BONE, hold="Paw")
    with b.on("Body"):
        b.spike((0, 0.0, -0.5), (0, -0.42, -0.5), 0.17, WHITE, sides=4, **G)

# Rare --------------------------------------------------------------------------------------------

def frosthorn(b):
    """winter stag with antlers of ice"""
    low, high, dark, snow = (0.28, 0.4, 0.58), (0.78, 0.88, 0.98), (0.13, 0.18, 0.32), (0.96, 0.98, 1)
    b.bone("Body", None, (0, 0.45, 0.3), (0, 0.45, 1.1))
    b.bone("Chest", "Body", (0, 0.45, 0.1), (0, 0.5, -0.6))
    b.bone("Neck", "Chest", (0, 0.75, -0.85), (0, 1.75, -1.3))
    b.bone("Head", "Neck", (0, 1.95, -1.35), (0, 1.7, -2.25))
    b.pair("Ear", "Head", (0.24, 2.15, -1.3), (0.7, 2.25, -1.15))
    b.bone("Tail1", "Body", (0, 0.75, 1.5), (0, 0.85, 1.9))
    b.limb("Fore", "Chest", (0.32, 0.25, -0.65), (0.36, -0.55, -0.62), (0.36, -1.44, -0.68))
    b.limb("Hind", "Body", (0.34, 0.3, 1.15), (0.44, -0.3, 0.95), (0.38, -1.44, 1.2))
    b.flesh(chain([(0, 0.48, -0.6), (0, 0.42, 0.2), (0, 0.48, 1.1)], [0.62, 0.52, 0.55]) + chain([(0, 0.75, -0.85), (0, 1.35, -1.15), (0, 1.9, -1.35)], [0.5, 0.36, 0.3]) + chain([(0, 1.95, -1.45), (0, 1.68, -2.2)], [0.33, 0.17])
            + mirror(chain([(0.32, 0.25, -0.65), (0.36, -0.55, -0.62), (0.36, -1.36, -0.68)], [0.32, 0.15, 0.11]) + chain([(0.34, 0.3, 1.15), (0.44, -0.3, 0.95)], [0.42, 0.24]) + chain([(0.44, -0.3, 0.95), (0.4, -0.75, 1.32), (0.38, -1.36, 1.2)], [0.2, 0.13, 0.11])), low, high, 1500, melt=0.17, step=0.08)
    for side, hand in SIDES:
        for bone, x, z in (("ForeD", 0.36, -0.68), ("HindD", 0.38, 1.2)):
            with b.on(bone + hand):
                b.spike(m(side, (x, -1.28, z + 0.02)), m(side, (x, -1.62, z - 0.12)), 0.17, dark, sides=6)
                b.spike(m(side, (x, -1.25, z)), m(side, (x * 1.05, -0.9, z + 0.06)), 0.18, snow, sides=6)
        with b.on("Head"):
            low_ = lambda v: m(side, (v[0], 2.2 + (v[1] - 2.2) * 0.62, v[2]))  # wide rather than tall: a Rare stays below its owner
            beam = [low_(v) for v in ((0.16, 2.2, -1.38), (0.5, 2.75, -1.1), (1.0, 3.2, -0.85), (1.2, 3.9, -0.9), (1.05, 4.55, -1.1))]
            b.horn(beam, 0.16, WHITE, **G)
            for p, q in (((0.42, 2.62, -1.16), (0.5, 3.0, -1.9)), ((0.78, 3.0, -0.95), (0.55, 3.75, -1.2)), ((1.08, 3.45, -0.86), (1.75, 3.95, -0.6)), ((1.18, 3.85, -0.9), (0.7, 4.4, -0.8)), ((1.17, 4.0, -0.93), (1.65, 4.6, -1.0))):
                b.spike(low_(p), low_(q), 0.1, WHITE, **G)
    b.both(b.spike, (0.2, 2.12, -1.3), (0.82, 2.3, -1.1), 0.17, high, flat=0.45, hold="Ear")
    for i, a in enumerate((-1.2, -0.7, -0.25, 0.25, 0.7, 1.2)):  # winter ruff
        for row in range(3):
            with b.on("Neck"):
                x = math.sin(a) * (0.4 + 0.06 * row)
                b.spike((x * 0.7, 1.45 - row * 0.3, -1.3 + row * 0.16 + abs(a) * 0.22), (x * 1.35, 0.95 - row * 0.34, -1.62 + row * 0.2 + abs(a) * 0.34), 0.2, snow if (i + row) % 2 else high, dark=0.18)
    with b.on("Body"):
        for i in range(5):
            b.spike((0, 0.88, -0.3 + i * 0.36), (0, 1.3 - abs(i - 1) * 0.07, 0.0 + i * 0.38), 0.13, WHITE, flat=0.5, **G)
    b.spike((0, 0.75, 1.5), (0, 1.2, 2.0), 0.24, snow)
    with b.on("Head"):
        b.ball((0, 1.68, -2.36), (0.2, 0.17, 0.14), dark)
        b.spike((0, 2.1, -1.72), (0, 2.45, -1.9), 0.1, WHITE, sides=4, **G)
    b.eyes(0.2, 1.98, -1.8, 0.24, 0.13, 0.3)

def emberwing(b):
    """a hawk made of embers, long tail burning behind it"""
    low, high, gold, dark = (0.55, 0.1, 0.06), (0.95, 0.36, 0.1), (1, 0.78, 0.28), (0.25, 0.07, 0.07)
    b.bone("Body", None, (0, 0.1, 0.5), (0, 0.45, -0.5))
    b.bone("Neck", "Body", (0, 0.55, -0.6), (0, 1.05, -0.95))
    b.bone("Head", "Neck", (0, 1.2, -1.0), (0, 1.15, -1.9))
    b.pair("Wing1", "Body", (0.4, 0.5, -0.1), (1.7, 1.15, 0.0))
    b.pair("Wing2", "Wing1*", (1.7, 1.15, 0.0), (3.6, 1.2, 0.5))
    b.bone("Tail1", "Body", (0, 0.05, 0.95), (0, -0.1, 2.2))
    b.bone("Tail2", "Tail1", (0, -0.1, 2.2), (0, -0.2, 3.8))
    b.pair("Paw", "Body", (0.25, -0.35, 0.3), (0.32, -1.1, 0.35))
    b.flesh(chain([(0, 0.05, 0.8), (0, 0.15, 0.3), (0, 0.45, -0.45)], [0.34, 0.5, 0.54]) + chain([(0, 0.55, -0.6), (0, 1.1, -0.95)], [0.44, 0.34]) + chain([(0, 1.22, -1.05), (0, 1.2, -1.3)], [0.38, 0.34])
            + mirror(chain([(0.4, 0.5, -0.1), (1.7, 1.15, 0.0)], [0.27, 0.16]) + chain([(1.7, 1.15, 0.0), (2.6, 1.15, 0.2)], [0.16, 0.07]) + chain([(0.25, -0.3, 0.3), (0.32, -0.75, 0.32)], [0.26, 0.12])), low, high, 1100, melt=0.16, step=0.08)
    for side, hand in SIDES:
        with b.on("Wing1" + hand):
            feathers(b, side, [(0.5, 0.5, 0.05), (1.7, 1.12, 0.1)], [(0.75, -0.55, 0.95), (1.1, -0.6, 1.05), (1.45, -0.55, 1.1), (1.85, -0.4, 1.1)], 0.24, [high, low])
            feathers(b, side, [(0.5, 0.58, -0.06), (1.7, 1.2, 0.02)], [(0.8, 0.05, 0.5), (1.2, 0.2, 0.55), (1.65, 0.38, 0.55)], 0.22, [gold])
        with b.on("Wing2" + hand):
            feathers(b, side, [(1.75, 1.15, 0.1), (2.7, 1.15, 0.3)], [(2.35, -0.3, 1.1), (2.95, -0.05, 1.15), (3.5, 0.35, 1.1), (3.95, 0.85, 1.0), (4.2, 1.45, 0.85)], 0.23, [low, high])
            feathers(b, side, [(1.7, 1.2, 0.05), (2.7, 1.2, 0.22)], [(2.25, 0.35, 0.6), (2.8, 0.55, 0.65), (3.3, 0.95, 0.6)], 0.17, [WHITE], piece="Glow")
        with b.on("Paw" + hand):
            b.spike(m(side, (0.32, -0.7, 0.32)), m(side, (0.33, -1.2, 0.3)), 0.09, gold)
            for k in (-1, 0, 1):
                b.horn([m(side, (0.33, -1.15, 0.28)), m(side, (0.33 + k * 0.16, -1.2, 0.02)), m(side, (0.33 + k * 0.18, -1.45, -0.08))], 0.07, dark)
    for k in range(5):
        x = (k - 2) * 0.16
        with b.on("Tail1"):
            b.spike((x * 0.6, 0.05, 0.8), (x * 3.2, -0.15 + abs(k - 2) * 0.08, 2.5), 0.22, high if k % 2 else low, flat=0.3, broad=True, sides=4)
    for k in (-1, 0, 1):
        with b.on("Tail2"):
            b.spike((k * 0.16, -0.08, 2.0), (k * 0.75, -0.2, 3.9 - abs(k) * 0.3), 0.16, gold, flat=0.35, broad=True, sides=4)
            b.ball((k * 0.68, -0.18, 3.55 - abs(k) * 0.28), (0.36, 0.16, 0.5), WHITE, "Glow")
    with b.on("Head"):
        b.horn([(0, 1.22, -1.5), (0, 1.18, -1.95), (0, 0.88, -2.12)], 0.22, gold)
        b.spike((0, 1.05, -1.5), (0, 0.92, -1.9), 0.13, dark)
        for k in range(4):
            b.spike((0, 1.5 - k * 0.04, -1.2 + k * 0.12), (0, 2.15 - k * 0.2, -0.75 + k * 0.28), 0.13, WHITE, flat=0.4, **G)
    b.eyes(0.25, 1.36, -1.42, 0.26, 0.12)
    for a in (-0.9, -0.45, 0, 0.45, 0.9):
        with b.on("Body"):
            b.spike((math.sin(a) * 0.36, 0.5, -0.78 + abs(a) * 0.12), (math.sin(a) * 0.5, 0.0, -0.95 + abs(a) * 0.2), 0.18, gold, dark=0.2)

def stingrax(b):
    """desert scorpion with a venom lantern on its tail"""
    low, high, dark, pale = (0.3, 0.2, 0.08), (0.74, 0.55, 0.2), (0.14, 0.09, 0.07), (0.95, 0.85, 0.5)
    b.bone("Body", None, (0, -0.55, -0.3), (0, -0.55, 0.6))
    b.bone("Head", "Body", (0, -0.5, -0.9), (0, -0.5, -1.35))
    path = [(0, -0.45, 1.0), (0, -0.15, 1.75), (0, 0.65, 2.25), (0, 1.55, 2.2), (0, 2.25, 1.6)]
    for i in range(4):
        b.bone(f"Tail{i + 1}", "Body" if i == 0 else f"Tail{i}", path[i], path[i + 1])
    b.bone("Sting", "Tail4", path[4], (0, 2.2, 0.6))
    b.pair("ArmU", "Body", (0.5, -0.55, -0.9), (1.35, -0.3, -1.25))
    b.pair("ArmD", "ArmU*", (1.35, -0.3, -1.25), (1.15, -0.4, -2.3))
    b.pair("Claw", "ArmD*", (1.0, -0.3, -2.1), (0.85, -0.25, -2.9))
    legs = []
    for k, (z0, zk, zt) in enumerate(((-0.7, -1.1, -1.5), (-0.3, -0.4, -0.5), (0.1, 0.35, 0.5), (0.5, 1.05, 1.5))):
        b.limb(f"Leg{k + 1}", "Body", (0.45, -0.6, z0), (1.25, 0.0 - 0.06 * k, zk), (1.9, -1.55, zt))
        legs += chain([(0.45, -0.6, z0), (1.25, 0.0 - 0.06 * k, zk), (1.9, -1.5, zt)], [0.17, 0.13, 0.05])
    b.flesh(chain([(0, -0.5, -0.8), (0, -0.48, 0.1), (0, -0.5, 1.0)], [0.55, 0.62, 0.4]) + chain([(0, -0.5, -1.0), (0, -0.5, -1.25)], [0.46, 0.4]) + chain(path, [0.34, 0.3, 0.27, 0.25, 0.27])
            + mirror(legs + chain([(0.5, -0.55, -0.9), (1.35, -0.3, -1.25), (1.2, -0.38, -1.8)], [0.2, 0.2, 0.3])), low, high, 1900, melt=0.1, step=0.07, stripe=dark)
    for i in range(6):  # armour bands
        z = -0.75 + i * 0.33
        with b.on("Body"):
            b.spike((0, -0.12, z), (0, 0.24 - abs(i - 2) * 0.02, z + 0.3), 0.34, dark if i % 2 else high, sides=5)
            b.both(b.spike, (0.42, -0.28, z), (0.72, -0.05, z + 0.28), 0.17, pale)
    for i in range(1, 5):
        x, y, z = path[i]
        with b.on(f"Tail{i}"):
            b.both(b.spike, (0.18, y, z), (0.48, y + 0.05 + 0.1 * i, z + 0.2), 0.13, pale)
    with b.on("Sting"):
        b.ball((0, 2.35, 1.25), (0.72, 0.72, 0.85), WHITE, "Glow")
        b.horn([(0, 2.5, 1.0), (0, 2.45, 0.35), (0, 1.95, -0.1), (0, 1.45, -0.15)], 0.24, dark)
        for a in ring(3, 0.5):
            b.spike((math.cos(a) * 0.25, 2.35 + math.sin(a) * 0.25, 1.6), (math.cos(a) * 0.42, 2.35 + math.sin(a) * 0.42, 0.95), 0.1, dark)
    for side, hand in SIDES:
        with b.on("ArmD" + hand):
            b.horn([m(side, v) for v in ((1.2, -0.45, -1.75), (1.45, -0.45, -2.4), (1.1, -0.4, -3.1))], 0.3, high)
            b.spike(m(side, (1.4, -0.3, -1.7)), m(side, (1.7, 0.05, -1.5)), 0.14, pale)
        with b.on("Claw" + hand):
            b.horn([m(side, v) for v in ((1.0, -0.35, -1.85), (0.75, -0.3, -2.45), (0.92, -0.35, -3.0))], 0.22, pale)
    with b.on("Head"):
        b.both(b.horn, [(0.16, -0.6, -1.5), (0.26, -0.72, -1.78), (0.1, -0.85, -1.9)], 0.11, BONE)
    b.eyes(0.2, -0.3, -1.58, 0.28, 0.14)
    b.both(b.ball, (0.34, -0.16, -1.42), (0.12, 0.12, 0.12), WHITE, **G)

# Epic --------------------------------------------------------------------------------------------

def grimhorn(b):
    """minotaur with a broken axe and a temper"""
    low, high, dark, iron = (0.2, 0.09, 0.08), (0.58, 0.28, 0.2), (0.11, 0.07, 0.08), (0.42, 0.42, 0.5)
    b.bone("Body", None, (0, 0.6, 0.15), (0, 2.1, -0.1))
    b.bone("Head", "Body", (0, 2.7, -0.55), (0, 2.6, -1.6))
    b.bone("Jaw", "Head", (0, 2.45, -0.95), (0, 2.2, -1.6))
    b.pair("ArmU", "Body", (1.1, 2.3, -0.05), (1.75, 1.2, 0.05))
    b.pair("ArmD", "ArmU*", (1.75, 1.2, 0.05), (1.6, 0.35, -0.75))
    b.bone("Tail1", "Body", (0, 0.4, 0.75), (0, -0.4, 1.5))
    b.limb("Leg", "Body", (0.5, 0.4, 0.15), (0.72, -0.4, -0.25), (0.7, -1.38, 0.15))
    b.flesh(chain([(0, 0.5, 0.15), (0, 1.3, 0.0), (0, 2.1, -0.05)], [0.62, 0.66, 0.9]) + chain([(0, 2.5, -0.3), (0, 2.75, -0.7)], [0.62, 0.52]) + chain([(0, 2.75, -0.8), (0, 2.5, -1.55)], [0.46, 0.3]) + chain([(0, 2.45, -0.95), (0, 2.22, -1.5)], [0.3, 0.2])
            + chain([(0, 0.4, 0.75), (0, -0.4, 1.5)], [0.14, 0.07])
            + mirror(chain([(0.7, 2.3, -0.05), (1.15, 2.3, -0.05)], [0.62, 0.6]) + chain([(1.15, 2.2, -0.05), (1.75, 1.2, 0.05), (1.6, 0.35, -0.75)], [0.5, 0.38, 0.32]) + chain([(1.6, 0.3, -0.8), (1.58, 0.2, -0.95)], [0.34, 0.3])
                     + chain([(0.5, 0.4, 0.15), (0.72, -0.4, -0.25)], [0.58, 0.4]) + chain([(0.72, -0.4, -0.25), (0.7, -0.85, 0.35), (0.7, -1.3, 0.15)], [0.34, 0.22, 0.2])), low, high, 1700, melt=0.18, step=0.09)
    for side, hand in SIDES:
        with b.on("LegD" + hand):
            b.spike(m(side, (0.7, -1.12, 0.15)), m(side, (0.7, -1.66, -0.12)), 0.32, dark, sides=6)
            for k in range(5):
                a = k / 5 * math.tau
                b.spike(m(side, (0.7 + math.cos(a) * 0.16, -0.75, 0.28 + math.sin(a) * 0.16)), m(side, (0.7 + math.cos(a) * 0.36, -1.28, 0.2 + math.sin(a) * 0.36)), 0.15, high)
        with b.on("Head"):
            b.horn([m(side, v) for v in ((0.38, 3.05, -0.62), (1.1, 3.25, -0.5), (1.7, 3.35, -0.95), (1.85, 3.75, -1.55), (1.65, 4.2, -1.9))], 0.26, BONE)
            b.horn([m(side, v) for v in ((0.95, 3.2, -0.52), (1.15, 3.27, -0.52), (1.35, 3.3, -0.66))], 0.31, iron)
            b.spike(m(side, (0.42, 2.85, -0.5)), m(side, (1.1, 2.7, -0.25)), 0.19, low, flat=0.5)
        with b.on("Body"):
            b.ball(m(side, (1.25, 2.62, -0.05)), (1.25, 0.75, 1.15), iron)
            for k in (-1, 0, 1):
                b.spike(m(side, (1.3, 2.8, k * 0.34)), m(side, (1.75, 3.5 - abs(k) * 0.2, k * 0.55)), 0.16, dark)
        with b.on("ArmD" + hand):
            for t in (0.25, 0.55):
                b.ball(m(side, (1.75 - 0.15 * t, 1.2 - 0.85 * t, 0.05 - 0.8 * t)), (0.86, 0.34, 0.86), iron)
    for k in range(10):  # mane
        a = -1.5 + (k % 5) * 0.75
        with b.on("Head" if k < 5 else "Body"):
            y, z = (3.1, -0.35) if k < 5 else (2.75, 0.25)
            b.spike((math.sin(a) * 0.36, y, z), (math.sin(a) * 0.75, y + 0.35 - abs(a) * 0.35, z + 0.85), 0.24, WHITE if k % 2 else dark, piece="Glow" if k % 2 else "Main", flat=0.6)
    with b.on("Body"):
        b.ball((0, 0.62, 0.1), (1.5, 0.34, 1.45), iron)
        b.spike((0, 0.6, -0.55), (0, -0.55, -0.66), 0.42, (0.45, 0.12, 0.12), flat=0.3, broad=True, sides=4)
        b.ball((0, 0.62, -0.68), (0.42, 0.42, 0.2), WHITE, "Glow")
        b.both(b.spike, (0.2, 1.9, -0.92), (0.72, 1.35, -0.62), 0.1, WHITE, sides=4, **G)
    with b.on("Head"):
        b.ball((0, 2.52, -1.78), (0.56, 0.42, 0.24), dark)
        for k, a in enumerate(ring(8)):  # nose ring
            c = (math.cos(a) * 0.2, 2.3 + math.sin(a) * 0.2, -1.94)
            d = (math.cos(a + 0.8) * 0.2, 2.3 + math.sin(a + 0.8) * 0.2, -1.94)
            b.spike(c, d, 0.05, (1, 0.8, 0.3))
    b.eyes(0.3, 2.95, -1.22, 0.36, 0.15)
    with b.on("ArmDR"):  # the axe
        b.horn([(1.58, 0.2, 0.9), (1.58, 0.25, -0.9), (1.58, 0.35, -3.0)], 0.14, (0.3, 0.2, 0.14))
        b.spike((1.58, 0.32, -2.5), (1.58, 1.85, -2.75), 0.62, iron, flat=0.16, sides=4)
        b.spike((1.58, 0.32, -2.5), (1.58, -1.0, -2.75), 0.55, iron, flat=0.16, sides=4)
        b.spike((1.58, 1.3, -2.95), (1.58, 2.15, -2.5), 0.24, WHITE, flat=0.25, **G)
        b.spike((1.58, 0.34, -2.9), (1.58, 0.36, -3.7), 0.16, dark)
    b.spike((0, -0.25, 1.4), (0, -0.85, 1.85), 0.2, dark)

def thornmaw(b):
    """a man-eating flower that pulled up its own roots"""
    low, high, leaf, petal, throat = (0.12, 0.26, 0.1), (0.4, 0.66, 0.24), (0.3, 0.6, 0.2), (0.72, 0.12, 0.36), (0.3, 0.03, 0.14)
    b.bone("Body", None, (0, -0.7, 0.2), (0, 0.3, 0.3))
    b.bone("Rise", "Body", (0, 0.4, 0.35), (0, 1.5, 0.35))
    b.bone("Neck", "Rise", (0, 1.5, 0.35), (0, 2.5, -0.3))
    b.bone("Head", "Neck", (0, 2.6, -0.4), (0, 3.1, -1.6))
    b.bone("Jaw", "Head", (0, 2.5, -0.6), (0, 1.95, -1.7))
    roots = []
    for k, a in enumerate(ring(6, 0.5)):
        c, s = math.cos(a), math.sin(a)
        p, q, r = (c * 0.55, -0.75, s * 0.55 + 0.2), (c * 1.45, -0.85 + 0.25 * (k % 2), s * 1.45 + 0.2), (c * 2.3, -1.5, s * 2.3 + 0.2)
        b.bone(f"Ten{k + 1}", "Body", p, q)
        b.bone(f"Tip{k + 1}", f"Ten{k + 1}", q, r)
        roots += chain([p, q, r], [0.34, 0.24, 0.05])
    b.pair("ArmU", "Rise", (0.3, 1.1, 0.35), (1.45, 1.9, 0.0))
    b.pair("ArmD", "ArmU*", (1.45, 1.9, 0.0), (2.2, 1.35, -1.3))
    b.flesh(chain([(0, -0.7, 0.2), (0, 0.0, 0.3)], [0.75, 0.55]) + chain([(0, 0.0, 0.3), (0.12, 0.9, 0.45), (0, 1.6, 0.3), (0, 2.45, -0.25)], [0.5, 0.36, 0.32, 0.34]) + roots
            + mirror(chain([(0.25, 1.1, 0.35), (1.45, 1.9, 0.0), (2.2, 1.35, -1.3)], [0.2, 0.15, 0.1])), low, high, 1500, melt=0.15, step=0.085)
    for bone, sgn, y0 in (("Head", 1, 2.72), ("Jaw", -1, 2.5)):  # the trap: two toothed shells
        with b.on(bone):
            pts = [(-1.0, y0, -0.7), (-1.15, y0 + sgn * 0.2, -1.5), (-0.75, y0 + sgn * 0.3, -2.3), (0, y0 + sgn * 0.34, -2.6), (0.75, y0 + sgn * 0.3, -2.3), (1.15, y0 + sgn * 0.2, -1.5), (1.0, y0, -0.7)]
            top = [(-0.6, y0 + sgn * 0.5, -0.65), (-0.68, y0 + sgn * 0.8, -1.35), (-0.4, y0 + sgn * 0.75, -1.95), (0, y0 + sgn * 0.78, -2.15), (0.4, y0 + sgn * 0.75, -1.95), (0.68, y0 + sgn * 0.8, -1.35), (0.6, y0 + sgn * 0.5, -0.65)]
            b.flesh(chain([(0, y0 + sgn * 0.12, -0.5), (0, y0 + sgn * 0.48, -1.35)], [0.42, 0.6]) + mirror(chain([(0.1, y0 + sgn * 0.3, -0.7), (0.62, y0 + sgn * 0.32, -1.35), (0.4, y0 + sgn * 0.36, -2.0)], [0.36, 0.46, 0.38])) + chain([(0, y0 + sgn * 0.38, -1.6), (0, y0 + sgn * 0.36, -2.25)], [0.52, 0.32]),
                    mixc(petal, BLACK, 0.45), petal, 420, melt=0.2, step=0.09)
            for p, q in zip(pts[1:-1], top[1:-1]):
                b.spike((p[0] * 0.92, p[1], p[2] * 0.97), (p[0] * 1.02, p[1] - sgn * 0.62, p[2] - 0.1), 0.11, BONE)
            for p, q in zip(pts, pts[1:]):
                c = [(u + v) / 2 * 0.95 for u, v in zip(p, q)]
                b.spike((c[0], (p[1] + q[1]) / 2, c[2]), (c[0], (p[1] + q[1]) / 2 - sgn * 0.42, c[2] - 0.08), 0.085, BONE)
    with b.on("Jaw"):
        b.ball((0, 2.42, -1.5), (1.35, 0.4, 1.5), throat)
        b.horn([(0, 2.5, -1.2), (0.1, 2.5, -2.0), (0.0, 2.3, -2.7), (0.25, 2.1, -3.1)], 0.18, WHITE, **G)
    with b.on("Neck"):
        for k, a in enumerate(ring(9, 0.2)):  # petals
            c, s = math.cos(a), math.sin(a)
            b.spike((c * 0.4, 2.62 + s * 0.4, -0.45), (c * 1.55, 2.7 + s * 1.5, 0.15 + 0.2 * (k % 2)), 0.42, petal if k % 2 else mixc(petal, (1, 0.7, 0.3), 0.45), flat=0.28, broad=True, sides=5, dark=0.25)
    b.eyes(0.42, 3.38, -1.72, 0.4, 0.17)
    b.both(b.ball, (0.78, 3.22, -1.25), (0.2, 0.2, 0.2), WHITE, **G)
    for side, hand in SIDES:  # leaf blades for hands
        with b.on("ArmD" + hand):
            b.spike(m(side, (2.1, 1.45, -1.1)), m(side, (2.35, 0.7, -2.9)), 0.42, leaf, flat=0.25, sides=4)
            b.spike(m(side, (2.15, 1.35, -1.3)), m(side, (2.35, 0.75, -2.7)), 0.12, WHITE, flat=0.6, **G)
            for k in range(3):
                b.spike(m(side, (1.7 + k * 0.17, 1.75 - k * 0.12, -0.4 - k * 0.3)), m(side, (1.95 + k * 0.17, 2.25 - k * 0.14, -0.35 - k * 0.3)), 0.09, BONE)
    for k in range(6):
        a = k * 2.4
        with b.on("Rise"):
            y = 0.55 + k * 0.19
            b.spike((math.cos(a) * 0.3, y, 0.38 + math.sin(a) * 0.3), (math.cos(a) * 0.72, y + 0.25, 0.38 + math.sin(a) * 0.72), 0.1, BONE)
    with b.on("Body"):
        for k, a in enumerate(ring(7)):
            b.spike((math.cos(a) * 0.4, 0.05, 0.25 + math.sin(a) * 0.4), (math.cos(a) * 1.35, 0.3 + 0.15 * (k % 2), 0.25 + math.sin(a) * 1.35), 0.34, leaf if k % 2 else high, flat=0.3, broad=True, sides=4)
        for a in (4.1, 4.75, 5.4):
            b.ball((math.cos(a) * 0.66, -0.35, 0.2 + math.sin(a) * 0.62), (0.3, 0.3, 0.3), WHITE, "Glow")

def ironhide(b):
    """a three-horned siege beast in plates of living iron"""
    low, high, iron, dark = (0.2, 0.22, 0.3), (0.52, 0.55, 0.66), (0.66, 0.68, 0.78), (0.12, 0.13, 0.19)
    b.bone("Body", None, (0, 0.35, 0.4), (0, 0.35, 1.4))
    b.bone("Chest", "Body", (0, 0.35, 0.2), (0, 0.3, -0.7))
    b.bone("Head", "Chest", (0, 0.35, -1.25), (0, 0.1, -2.6))
    b.bone("Jaw", "Head", (0, -0.1, -1.7), (0, -0.35, -2.5))
    b.bone("Tail1", "Body", (0, 0.25, 1.95), (0, -0.15, 2.9))
    b.bone("Tail2", "Tail1", (0, -0.15, 2.9), (0, -0.05, 3.9))
    b.limb("Fore", "Chest", (0.7, 0.0, -0.65), (0.88, -0.65, -0.55), (0.85, -1.35, -0.7))
    b.limb("Hind", "Body", (0.7, 0.05, 1.3), (0.9, -0.6, 1.05), (0.85, -1.35, 1.35))
    b.flesh(chain([(0, 0.35, -0.7), (0, 0.5, 0.2), (0, 0.4, 1.4)], [0.98, 1.1, 0.95]) + chain([(0, 0.35, -1.4), (0, 0.2, -2.0)], [0.66, 0.52]) + chain([(0, 0.15, -2.1), (0, 0.0, -2.65)], [0.42, 0.24]) + chain([(0, -0.1, -1.7), (0, -0.28, -2.4)], [0.36, 0.18])
            + chain([(0, 0.25, 1.95), (0, -0.15, 2.9), (0, -0.05, 3.9)], [0.6, 0.34, 0.1])
            + mirror(chain([(0.7, 0.0, -0.65), (0.88, -0.65, -0.55), (0.85, -1.25, -0.7)], [0.52, 0.4, 0.36]) + chain([(0.7, 0.05, 1.3), (0.9, -0.6, 1.05), (0.85, -1.25, 1.35)], [0.62, 0.42, 0.36])), low, high, 1500, melt=0.2, step=0.1)
    with b.on("Head"):  # the shield
        rim = [(math.cos(a) * 1.5, 0.85 + math.sin(a) * 1.25, -0.85 - 0.1 * math.sin(a)) for a in [-0.35 + i / 10 * 3.84 for i in range(11)]]
        b.sheet([(0, 0.45, -1.5), *rim], iron, thick=0.24)
        for i, p in enumerate(rim):
            b.spike((p[0] * 0.95, 0.85 + (p[1] - 0.85) * 0.95, p[2]), (p[0] * 1.28, 0.85 + (p[1] - 0.85) * 1.3, p[2] - 0.12), 0.18, WHITE if i % 2 else dark, piece="Glow" if i % 2 else "Main")
        b.both(b.horn, [(0.38, 0.72, -1.75), (0.55, 1.15, -2.3), (0.6, 1.35, -3.0), (0.55, 1.75, -3.6)], 0.24, BONE)
        b.horn([(0, 0.32, -2.35), (0, 0.72, -2.75), (0, 1.2, -2.85)], 0.24, BONE)
        b.horn([(0, 0.06, -2.55), (0, -0.05, -2.85), (0, -0.32, -2.9)], 0.24, dark)
        for z in (-1.75, -2.05):
            b.both(b.spike, (0.45, 0.1, z), (0.85, -0.12, z + 0.2), 0.13, iron)
    b.eyes(0.42, 0.42, -2.08, 0.3, 0.14)
    for i in range(6):  # plates down the back
        z = -0.55 + i * 0.44
        with b.on("Chest" if z < 0 else "Body"):
            y = [1.2, 1.42, 1.5, 1.46, 1.32, 1.1][i]
            b.spike((0, y - 0.18, z), (0, y + 0.62 - abs(i - 2) * 0.07, z + 0.35), 0.3, WHITE, flat=0.35, **G)
            for x, lift in ((0.5, 0.05), (0.92, -0.3)):
                b.both(b.spike, (x, y - 0.22 + lift, z), (x * 1.42, y + 0.24 + lift, z + 0.35), 0.36, iron if (i + int(x * 2)) % 2 else dark, sides=5, flat=0.7)
    for side, hand in SIDES:
        for bone, x, z in (("ForeD", 0.85, -0.8), ("HindD", 0.85, 1.25)):
            with b.on(bone + hand):
                for k in (-1, 0, 1):
                    b.spike(m(side, (x + k * 0.2, -1.4, z - 0.1)), m(side, (x + k * 0.24, -1.6, z - 0.42)), 0.14, BONE)
                b.ball(m(side, (x, -0.95, z + 0.12)), (0.92, 0.38, 0.92), iron)
    with b.on("Tail2"):
        b.ball((0, -0.05, 3.95), (0.8, 0.62, 0.95), iron)
        for a in ring(6):
            b.spike((math.cos(a) * 0.25, -0.05 + math.sin(a) * 0.2, 3.95), (math.cos(a) * 0.85, -0.05 + math.sin(a) * 0.7, 4.15), 0.17, dark)

# Legendary ---------------------------------------------------------------------------------------

def cerbervex(b):
    """three-headed hound of the lower gate"""
    low, high, dark, chain_ = (0.1, 0.07, 0.1), (0.36, 0.22, 0.26), (0.07, 0.05, 0.08), (0.6, 0.55, 0.5)
    b.bone("Body", None, (0, 0.7, 0.4), (0, 0.65, 1.5))
    b.bone("Chest", "Body", (0, 0.75, 0.2), (0, 0.85, -0.7))
    heads = (("", 0, 1.0), ("L", -1, 0.86), ("R", 1, 0.86))
    for tag, k, s in heads:
        b.bone("Neck" + tag, "Chest", (k * 0.6, 1.15, -0.9 + abs(k) * 0.15), (k * 1.05, 1.9 - abs(k) * 0.35, -1.5 + abs(k) * 0.2))
        b.bone("Head" + tag, "Neck" + tag, (k * 1.1, 2.1 - abs(k) * 0.4, -1.6 + abs(k) * 0.2), (k * 1.55, 1.9 - abs(k) * 0.45, -2.9 + abs(k) * 0.35))
        b.bone("Jaw" + tag, "Head" + tag, (k * 1.15, 1.8 - abs(k) * 0.4, -1.9 + abs(k) * 0.2), (k * 1.5, 1.5 - abs(k) * 0.42, -2.65 + abs(k) * 0.35))
    b.bone("Tail1", "Body", (0, 0.85, 1.95), (0, 1.5, 2.8))
    b.bone("Tail2", "Tail1", (0, 1.5, 2.8), (0, 2.4, 3.1))
    b.limb("Fore", "Chest", (0.65, 0.5, -0.7), (0.88, -0.4, -0.55), (0.85, -1.36, -0.85), (0.85, -1.45, -1.2))
    b.limb("Hind", "Body", (0.55, 0.5, 1.4), (0.85, -0.2, 1.1), (0.8, -1.38, 1.5), (0.8, -1.46, 1.15))
    body = chain([(0, 0.8, -0.7), (0, 0.65, 0.3), (0, 0.65, 1.5)], [1.0, 0.72, 0.7]) + chain([(0, 0.85, 1.95), (0, 1.5, 2.8), (0, 2.4, 3.1)], [0.26, 0.17, 0.08])
    for tag, k, s in heads:
        u = lambda x, y, z: (k * (1.1 + (x + 0.45) * 0) + x, y - abs(k) * 0.4, z + abs(k) * (0.2 + 0.05))
        d = k * 0.42
        body += chain([(k * 0.6, 1.1, -0.85), u(0, 2.05, -1.55)], [0.56 * s, 0.44 * s]) + chain([u(0, 2.15, -1.65), u(d, 1.9, -2.85)], [0.46 * s, 0.2 * s]) + chain([u(d * 0.2, 1.8, -1.9), u(d * 0.9, 1.52, -2.65)], [0.27 * s, 0.13 * s])
    b.flesh(body + mirror(chain([(0.65, 0.5, -0.7), (0.88, -0.4, -0.55), (0.85, -1.34, -0.85)], [0.55, 0.3, 0.22]) + chain([(0.85, -1.4, -0.85), (0.85, -1.45, -1.2)], [0.25, 0.19])
                          + chain([(0.55, 0.5, 1.4), (0.85, -0.2, 1.1), (0.8, -0.75, 1.75), (0.8, -1.36, 1.5)], [0.6, 0.36, 0.2, 0.18]) + chain([(0.8, -1.4, 1.5), (0.8, -1.46, 1.15)], [0.22, 0.17])), low, high, 2300, melt=0.17, step=0.085)
    for tag, k, s in heads:
        u = lambda x, y, z: (k * 1.1 + x, y - abs(k) * 0.4, z + abs(k) * 0.25)
        d = k * 0.42
        with b.on("Head" + tag):
            for e in (-1, 1):
                b.spike(u(e * 0.3, 2.45, -1.55), u(e * 0.58, 3.25, -1.05), 0.2 * s, dark, flat=0.5)
                b.horn([u(e * 0.16, 2.5, -1.75), u(e * 0.3, 2.95, -1.75), u(e * 0.28, 3.25, -2.1)], 0.11 * s, BONE)
                b.spike(u(e * 0.3 + d * 0.3, 2.24, -2.0), u(e * 0.1 + d * 0.45, 2.1, -2.36), 0.13, WHITE, sides=4, **G)
                for q in range(3):
                    b.spike(u(e * 0.15 + d * (0.6 + q * 0.13), 1.82, -2.3 - q * 0.17), u(e * 0.15 + d * (0.6 + q * 0.13), 1.5, -2.33 - q * 0.17), 0.06, BONE)
            b.ball(u(d * 1.02, 2.0, -3.02), (0.24, 0.2, 0.16), dark)
        with b.on("Neck" + tag):
            for q in range(4):
                t = q / 3
                b.spike((k * (0.6 + 0.5 * t), 1.55 + 0.75 * t - abs(k) * 0.3 * t, -0.7 - 0.7 * t + abs(k) * 0.15), (k * (0.75 + 0.6 * t), 2.15 + 0.75 * t - abs(k) * 0.35 * t, -0.15 - 0.7 * t), 0.2, WHITE if q % 2 else dark, piece="Glow" if q % 2 else "Main", flat=0.45)
            for a in ring(8):  # a spiked collar
                c = (k * 0.82, 1.48 - abs(k) * 0.12, -1.15 + abs(k) * 0.17)
                b.spike((c[0] + math.cos(a) * 0.46 * s, c[1] + math.sin(a) * 0.3, c[2] + math.sin(a) * 0.3), (c[0] + math.cos(a) * 0.78 * s, c[1] + math.sin(a) * 0.52, c[2] + math.sin(a) * 0.5), 0.12, chain_)
    with b.on("Body"):
        for i in range(5):
            b.spike((0, 1.3 - i * 0.02, -0.1 + i * 0.4), (0, 1.95 - i * 0.1, 0.35 + i * 0.42), 0.2, WHITE, flat=0.35, **G)
    with b.on("Chest"):
        b.both(b.spike, (0.9, 1.2, -0.45), (1.7, 1.85, 0.2), 0.24, dark, flat=0.5)
        b.both(b.spike, (0.35, 0.5, -1.55), (0.85, 0.15, -1.2), 0.12, WHITE, sides=4, **G)
    with b.on("Tail2"):
        b.spike((0, 2.3, 3.05), (0, 3.2, 2.75), 0.26, WHITE, flat=0.5, **G)
    b.claws(0.85, -1.46, -1.25, BONE, 0.34)
    b.claws(0.8, -1.46, 1.12, BONE, 0.34)

def tempestrix(b):
    """griffin that carries the storm on its wings"""
    low, high, cream, gold, dark = (0.34, 0.25, 0.18), (0.76, 0.6, 0.4), (0.96, 0.94, 0.9), (1, 0.76, 0.28), (0.2, 0.22, 0.36)
    b.bone("Body", None, (0, 0.55, 0.3), (0, 0.55, 1.3))
    b.bone("Chest", "Body", (0, 0.6, 0.15), (0, 0.7, -0.6))
    b.bone("Neck", "Chest", (0, 1.0, -0.8), (0, 1.75, -1.2))
    b.bone("Head", "Neck", (0, 2.0, -1.25), (0, 1.9, -2.5))
    b.bone("Jaw", "Head", (0, 1.78, -1.7), (0, 1.6, -2.2))
    b.pair("Wing1", "Chest", (0.5, 1.15, -0.15), (1.8, 2.7, 0.3))
    b.pair("Wing2", "Wing1*", (1.8, 2.7, 0.3), (3.7, 3.2, 0.9))
    b.bone("Tail1", "Body", (0, 0.7, 1.75), (0, 0.5, 2.8))
    b.bone("Tail2", "Tail1", (0, 0.5, 2.8), (0, 1.2, 3.6))
    b.limb("Fore", "Chest", (0.5, 0.4, -0.65), (0.62, -0.45, -0.5), (0.62, -1.35, -0.8), (0.62, -1.45, -1.1))
    b.limb("Hind", "Body", (0.48, 0.4, 1.25), (0.72, -0.25, 1.0), (0.68, -1.38, 1.35), (0.68, -1.46, 1.05))
    b.flesh(chain([(0, 0.65, -0.6), (0, 0.5, 0.3), (0, 0.55, 1.3)], [0.82, 0.6, 0.62]) + chain([(0, 0.7, 1.75), (0, 0.5, 2.8), (0, 1.2, 3.6)], [0.18, 0.13, 0.1])
            + mirror(chain([(0.48, 0.4, 1.25), (0.72, -0.25, 1.0), (0.68, -0.8, 1.6), (0.68, -1.36, 1.35)], [0.54, 0.34, 0.18, 0.16]) + chain([(0.68, -1.4, 1.35), (0.68, -1.46, 1.05)], [0.2, 0.17])), low, high, 1000, melt=0.18, step=0.09)
    b.flesh(chain([(0, 0.95, -0.75), (0, 1.75, -1.2), (0, 2.05, -1.35)], [0.64, 0.44, 0.45]) + chain([(0, 2.1, -1.4), (0, 2.0, -1.85)], [0.45, 0.34]) + mirror(chain([(0.5, 0.4, -0.65), (0.62, -0.45, -0.5)], [0.46, 0.25])), (0.66, 0.64, 0.68), cream, 700, melt=0.16, step=0.085)
    b.flesh(mirror(chain([(0.62, -0.45, -0.5), (0.62, -1.32, -0.8)], [0.17, 0.13])), (0.75, 0.5, 0.15), gold, 160, step=0.07)
    for side, hand in SIDES:
        with b.on("ForeF" + hand):
            for k in (-1, 0, 1):
                b.horn([m(side, (0.62, -1.38, -0.82)), m(side, (0.62 + k * 0.22, -1.36, -1.2)), m(side, (0.62 + k * 0.26, -1.6, -1.42))], 0.12, gold)
        with b.on("Wing1" + hand):
            b.horn([m(side, (0.45, 1.1, -0.1)), m(side, (1.15, 1.95, 0.05)), m(side, (1.95, 2.85, 0.33))], 0.26, cream)
            feathers(b, side, [(0.6, 1.2, 0.05), (1.8, 2.65, 0.4)], [(0.95, -0.15, 1.5), (1.4, 0.0, 1.65), (1.85, 0.25, 1.75), (2.3, 0.6, 1.8)], 0.32, [dark, high])
            feathers(b, side, [(0.6, 1.35, -0.1), (1.8, 2.75, 0.25)], [(1.05, 0.75, 0.75), (1.5, 1.15, 0.9), (2.05, 1.55, 1.05)], 0.28, [cream])
        with b.on("Wing2" + hand):
            b.horn([m(side, (1.8, 2.7, 0.3)), m(side, (2.8, 3.1, 0.6)), m(side, (3.7, 3.2, 0.9))], 0.18, cream)
            feathers(b, side, [(1.85, 2.7, 0.4), (3.5, 3.15, 0.85)], [(2.75, 0.75, 1.85), (3.25, 1.15, 1.9), (3.75, 1.6, 1.9), (4.2, 2.15, 1.85), (4.6, 2.8, 1.75), (4.75, 3.5, 1.6)], 0.3, [dark, high])
            feathers(b, side, [(1.85, 2.78, 0.25), (3.5, 3.2, 0.7)], [(2.45, 1.8, 1.1), (2.95, 2.1, 1.2), (3.45, 2.45, 1.25), (3.95, 2.9, 1.25)], 0.2, [WHITE], piece="Glow")
    with b.on("Head"):
        b.horn([(0, 2.02, -1.9), (0, 1.98, -2.45), (0, 1.55, -2.72)], 0.27, gold)
        for k in range(5):
            b.spike((0, 2.45 - k * 0.1, -1.45 + k * 0.1), (0, 3.15 - k * 0.24, -0.85 + k * 0.2), 0.17, WHITE if k % 2 == 0 else dark, piece="Glow" if k % 2 == 0 else "Main", flat=0.4)
        b.both(b.spike, (0.3, 2.35, -1.35), (0.62, 3.05, -0.95), 0.18, cream, flat=0.5)
    with b.on("Jaw"):
        b.spike((0, 1.78, -1.8), (0, 1.62, -2.4), 0.17, mixc(gold, BLACK, 0.3))
    b.eyes(0.31, 2.22, -1.82, 0.32, 0.14)
    for row in range(3):
        for a in (-1.0, -0.5, 0, 0.5, 1.0):
            with b.on("Neck" if row == 0 else "Chest"):
                b.spike((math.sin(a) * 0.4, 1.6 - row * 0.38, -1.4 + row * 0.1 + abs(a) * 0.2), (math.sin(a) * 0.72, 1.0 - row * 0.42, -1.62 + row * 0.12 + abs(a) * 0.3), 0.24, cream if (row + int(a * 2)) % 2 else (0.82, 0.82, 0.88), dark=0.18)
    with b.on("Tail2"):
        for a in ring(5):
            b.spike((0, 1.05, 3.4), (math.cos(a) * 0.3, 1.7 + math.sin(a) * 0.3, 4.1), 0.2, dark)
        b.spike((0, 1.2, 3.6), (0, 1.95, 4.35), 0.15, WHITE, **G)
    b.claws(0.68, -1.46, 1.05, BONE, 0.28)

def krakenox(b):
    """a drowned king: all beak, eyes and arms"""
    low, high, dark, pale = (0.16, 0.07, 0.28), (0.52, 0.26, 0.66), (0.09, 0.05, 0.16), (0.94, 0.66, 0.82)
    b.bone("Body", None, (0, 0.9, 0.0), (0, 1.3, 0.1))
    b.bone("Head", "Body", (0, 1.5, 0.15), (0, 3.4, 0.9))
    b.pair("Fin", "Head", (0.6, 2.9, 0.75), (1.7, 3.5, 1.1))
    limbs = []
    for k, a in enumerate(ring(8, math.pi / 8)):
        c, s = math.cos(a), math.sin(a)
        reach = 1.0 if s < 0 else 1.15
        p = (c * 0.62, 0.5, s * 0.62)
        q = (c * 1.75 * reach, 0.1 - 0.2 * (k % 2), s * 1.75 * reach)
        r = (c * 2.35 * reach, -0.85, s * 2.35 * reach)
        e = (c * 2.9 * reach, -0.35 + 0.35 * (k % 2), s * 2.9 * reach)
        b.bone(f"Ten{k + 1}", "Body", p, q)
        b.bone(f"Tip{k + 1}", f"Ten{k + 1}", q, e)
        limbs += chain([p, q, r, e], [0.42, 0.28, 0.19, 0.05])
        with b.on(f"Ten{k + 1}"):
            for t in (0.3, 0.6, 0.9):
                x = [u + (v - u) * t for u, v in zip(p, q)]
                b.ball((x[0], x[1] - 0.3 + t * 0.05, x[2]), (0.26, 0.14, 0.26), pale)
        with b.on(f"Tip{k + 1}"):
            x = [(u + v) / 2 for u, v in zip(q, r)]
            b.ball((x[0], x[1] + 0.2, x[2]), (0.2, 0.2, 0.2), WHITE, "Glow")
    b.flesh(chain([(0, 0.8, 0.0), (0, 1.35, 0.05)], [0.85, 0.95]) + chain([(0, 1.5, 0.15), (0, 2.5, 0.55), (0, 3.4, 1.0), (0, 4.1, 1.45)], [0.95, 0.98, 0.68, 0.1]) + mirror(chain([(0.62, 1.55, -0.5), (0.64, 1.6, -0.5)], [0.44, 0.44])) + limbs, low, high, 2500, melt=0.2, step=0.1, stripe=dark)
    for side, hand in SIDES:
        with b.on("Fin" + hand):
            b.sheet([m(side, v) for v in ((0.55, 2.5, 0.6), (1.5, 2.7, 0.95), (2.0, 3.45, 1.25), (1.4, 3.9, 1.35), (0.5, 3.8, 1.25))], high, thick=0.12)
            for y, x2 in ((2.75, 1.75), (3.15, 1.95), (3.55, 1.6)):
                b.spike(m(side, (0.6, y, 0.75)), m(side, (x2, y + 0.3, 1.12)), 0.09, dark)
    for i in range(6):  # crown of the deep
        a = -1.1 + i * 0.44
        with b.on("Head"):
            b.horn([(math.sin(a) * 0.75, 2.45 - abs(a) * 0.2, -0.3 + abs(a) * 0.35), (math.sin(a) * 1.05, 2.95 - abs(a) * 0.2, -0.55 + abs(a) * 0.4), (math.sin(a) * 1.1, 3.5 - abs(a) * 0.25, -0.5 + abs(a) * 0.45)], 0.17, BONE)
    with b.on("Head"):
        b.both(b.ball, (0.62, 1.62, -0.82), (0.55, 0.5, 0.32), dark)
        b.both(b.horn, [(0.2, 1.82, -1.0), (0.62, 2.05, -1.0), (1.05, 2.05, -0.7)], 0.16, dark)
        for x, y, z, r in ((0.35, 2.75, -0.28, 0.24), (-0.4, 2.95, -0.1, 0.2), (0.05, 3.2, 0.08, 0.17), (0.72, 2.3, -0.12, 0.17), (-0.75, 2.4, -0.05, 0.2)):
            b.ball((x, y, z), (r, r, r * 0.8), WHITE, "Glow")
    b.eyes(0.62, 1.64, -1.0, 0.52, 0.24, 0.35)
    with b.on("Body"):  # beak
        b.horn([(0, 1.05, -0.75), (0, 0.95, -1.35), (0, 0.5, -1.55)], 0.36, BONE)
        b.horn([(0, 0.65, -0.72), (0, 0.45, -1.15), (0, 0.6, -1.32)], 0.26, mixc(BONE, BLACK, 0.3))
        for a in (-1, -0.5, 0.5, 1):
            b.horn([(a * 0.45, 0.85, -0.75), (a * 0.6, 0.3, -1.1), (a * 0.55, -0.35, -1.0), (a * 0.75, -0.75, -1.15)], 0.13, high)

# Mythical ----------------------------------------------------------------------------------------

def hydravorn(b):
    """five-headed swamp hydra"""
    low, high, belly, dark = (0.06, 0.2, 0.14), (0.24, 0.56, 0.34), (0.76, 0.8, 0.5), (0.05, 0.12, 0.1)
    b.bone("Body", None, (0, 0.1, 0.4), (0, 0.1, 1.5))
    b.bone("Chest", "Body", (0, 0.2, 0.2), (0, 0.5, -0.6))
    spots = [("", 0, 4.0, -1.6, 0), ("BL", -1.35, 3.3, -1.75, -0.35), ("BR", 1.35, 3.3, -1.75, 0.35), ("CL", -2.3, 2.2, -1.9, -0.6), ("CR", 2.3, 2.2, -1.9, 0.6)]
    limbs = []
    for tag, x, y, z, turn in spots:
        root, mid = (x * 0.25, 0.85, -0.7), (x * 0.85, y * 0.55 + 0.2, -0.35 if not tag else -0.75)
        top = (x, y, z + 0.65)
        b.bone("Neck" + tag, "Chest", root, mid)
        b.bone("Crook" + tag, "Neck" + tag, mid, top)
        nose = (x + math.sin(turn) * 1.2, y - 0.35, z + 0.65 - math.cos(turn) * 1.45)
        b.bone("Head" + tag, "Crook" + tag, top, nose)
        limbs += chain([root, mid, top], [0.48, 0.32, 0.27])
        k = 1.1 if not tag else 0.95
        limbs += chain([top, nose], [0.38 * k, 0.17 * k])
        jaw = (x + math.sin(turn) * 1.0, y - 0.85, z + 0.65 - math.cos(turn) * 1.1)
        limbs += [(tuple(u + v for u, v in zip(top, (0, -0.15, 0))), jaw, 0.26 * k, 0.1 * k)]
    b.bone("Tail1", "Body", (0, 0.0, 2.0), (0.3, -0.7, 3.0))
    b.bone("Tail2", "Tail1", (0.3, -0.7, 3.0), (-0.5, -1.0, 4.4))
    b.limb("Fore", "Chest", (0.85, 0.0, -0.45), (1.35, -0.6, -0.4), (1.3, -1.38, -0.7))
    b.limb("Hind", "Body", (0.85, -0.1, 1.5), (1.4, -0.6, 1.3), (1.35, -1.38, 1.4))
    b.flesh(chain([(0, 0.45, -0.55), (0, 0.15, 0.4), (0, 0.05, 1.5)], [1.0, 1.1, 0.95]) + chain([(0, 0.0, 2.0), (0.3, -0.7, 3.0), (-0.1, -1.05, 3.8), (-0.5, -1.0, 4.4)], [0.7, 0.45, 0.25, 0.08]) + limbs
            + mirror(chain([(0.85, 0.0, -0.45), (1.35, -0.6, -0.4), (1.3, -1.3, -0.7)], [0.52, 0.38, 0.3]) + chain([(0.85, -0.1, 1.5), (1.4, -0.6, 1.3), (1.35, -1.3, 1.4)], [0.58, 0.42, 0.32])), low, high, 3000, melt=0.16, step=0.095, stripe=dark)
    for tag, x, y, z, turn in spots:
        c, s = math.cos(turn), math.sin(turn)
        u = lambda a, h, f: (x + a * c + s * f, y + h, z + 0.65 + a * s - c * f)
        with b.on("Head" + tag):
            for e in (-1, 1):
                b.horn([u(e * 0.2, 0.28, -0.05), u(e * 0.42, 0.6, -0.5), u(e * 0.4, 0.95, -0.85)], 0.13, BONE)
                b.spike(u(e * 0.26, 0.05, 0.5), u(e * 0.1, -0.08, 0.95), 0.14, WHITE, sides=4, **G)
                b.spike(u(e * 0.3, 0.0, -0.1), u(e * 0.85, 0.15, -0.55), 0.17, dark, flat=0.5)
                for q in range(3):
                    b.spike(u(e * 0.14, -0.3, 0.75 + q * 0.22), u(e * 0.14, -0.62, 0.77 + q * 0.22), 0.055, BONE)
            b.ball(u(0, -0.42, 0.55), (0.3, 0.2, 0.5), WHITE, "Glow")
        for bone, n in (("Crook", 3), ("Neck", 2)):
            with b.on(bone + tag):
                a, e = ((x * 0.85, y * 0.55 + 0.2, -0.35 if not tag else -0.75), (x, y, z + 0.65)) if n == 3 else ((x * 0.25, 0.85, -0.7), (x * 0.85, y * 0.55 + 0.2, -0.35 if not tag else -0.75))
                for q in range(n):
                    p = [v + (w - v) * (q + 0.5) / n for v, w in zip(a, e)]
                    b.spike((p[0], p[1] + 0.12, p[2] + 0.2), (p[0] * 1.02, p[1] + 0.5, p[2] + 0.72), 0.17, WHITE if q % 2 else dark, piece="Glow" if q % 2 else "Main", flat=0.35)
    for i in range(6):
        t = i / 5
        with b.on("Body" if i < 4 else "Tail1"):
            y = 1.15 - t * 0.95
            b.spike((0, y, 0.2 + t * 2.3), (0, y + 0.72, 0.75 + t * 2.4), 0.26, WHITE if i % 2 else dark, piece="Glow" if i % 2 else "Main", flat=0.35)
            b.both(b.spike, (0.65, y - 0.3, 0.2 + t * 1.9), (1.15, y + 0.15, 0.6 + t * 2.0), 0.24, dark, flat=0.5)
    b.claws(1.3, -1.45, -0.85, BONE, 0.38, 0.22)
    b.claws(1.35, -1.45, 1.25, BONE, 0.38, 0.22)

def obsidior(b):
    """a golem of black glass around a storm heart"""
    low, high, dark = (0.05, 0.12, 0.15), (0.26, 0.47, 0.5), (0.03, 0.06, 0.08)
    b.bone("Body", None, (0, 0.5, 0.1), (0, 2.2, 0.0))
    b.bone("Head", "Body", (0, 3.0, -0.35), (0, 3.4, -0.6))
    b.pair("ArmU", "Body", (1.45, 2.7, 0.0), (2.3, 1.5, 0.1))
    b.pair("ArmD", "ArmU*", (2.3, 1.5, 0.1), (2.35, -0.3, -0.5))
    b.limb("Leg", "Body", (0.65, 0.3, 0.1), (0.85, -0.5, -0.1), (0.85, -1.2, 0.1))
    def rocks(points, r, tone=1.0, seed=0):
        """shards packed around a point"""
        for i, (x, y, z, h) in enumerate(points):
            n = math.sin(i * 12.9 + seed) * 0.5
            b.spike((x, y, z), (x + n * 0.3, y + h, z + n * 0.25), r * (0.85 + 0.25 * abs(n)), mixc(low, high, (0.25 + 0.5 * abs(n) * 1.6) * tone), sides=5)
    b.flesh(chain([(0, 0.5, 0.1), (0, 1.4, 0.05), (0, 2.35, 0)], [0.62, 0.72, 1.05]) + chain([(0, 3.15, -0.45), (0, 3.25, -0.55)], [0.5, 0.48])
            + mirror(chain([(0.9, 2.6, 0), (1.5, 2.6, 0)], [0.8, 0.8]) + chain([(1.6, 2.4, 0), (2.3, 1.5, 0.1)], [0.5, 0.42]) + chain([(2.3, 1.3, 0.05), (2.35, 0.0, -0.4)], [0.48, 0.72]) + chain([(2.35, -0.2, -0.5), (2.35, -0.45, -0.6)], [0.72, 0.6])
                     + chain([(0.65, 0.3, 0.1), (0.85, -0.5, -0.1)], [0.5, 0.48]) + chain([(0.85, -0.6, -0.1), (0.88, -1.15, 0.0)], [0.5, 0.56])), low, high, 900, melt=0.07, step=0.13)
    with b.on("Body"):
        b.ball((0, 1.95, -0.72), (1.0, 1.0, 0.7), WHITE, "Glow")
        for a in ring(8):
            b.spike((math.cos(a) * 0.95, 1.95 + math.sin(a) * 0.95, -0.55), (math.cos(a) * 0.42, 1.95 + math.sin(a) * 0.42, -1.12), 0.26, dark, sides=4)
        for i, (x, z, h) in enumerate(((0, 0.75, 1.9), (0.55, 0.6, 1.6), (-0.55, 0.65, 1.7), (1.1, 0.35, 1.2), (-1.1, 0.4, 1.3), (0.25, 1.0, 1.1), (-0.3, 1.0, 1.0))):
            b.spike((x, 2.5, z), (x * 1.7, 2.8 + h, z + 0.75), 0.34, WHITE if i in (0, 3, 4) else high, sides=5, piece="Glow" if i in (0, 3, 4) else "Main")
        b.both(b.spike, (0.35, 1.1, -0.68), (0.8, 0.6, -0.5), 0.13, WHITE, sides=4, **G)
    for side, hand in SIDES:
        with b.on("ArmU" + hand):
            for i, (x, z, h) in enumerate(((1.5, 0, 1.15), (1.85, 0.25, 0.9), (1.25, 0.3, 0.9), (1.75, -0.35, 0.75))):
                b.spike(m(side, (x, 2.85, z)), m(side, (x * 1.22, 3.15 + h, z * 1.5)), 0.36, high if i % 2 else mixc(low, high, 0.5), sides=5)
            b.spike(m(side, (1.7, 2.2, -0.5)), m(side, (2.15, 1.6, -0.35)), 0.13, WHITE, sides=4, **G)
        with b.on("ArmD" + hand):
            for i, (y, z) in enumerate(((1.1, 0.25), (0.55, 0.15), (0.0, 0.05))):
                b.spike(m(side, (2.55, y, z)), m(side, (3.3 + 0.1 * i, y + 0.75, z + 0.35)), 0.32, high if i != 1 else WHITE, sides=5, piece="Glow" if i == 1 else "Main")
            for k in range(3):
                b.spike(m(side, (2.1 + k * 0.28, -0.55, -0.85)), m(side, (2.08 + k * 0.3, -0.9, -1.45)), 0.19, dark)
            b.spike(m(side, (2.2, 0.3, -1.0)), m(side, (2.45, -0.45, -1.2)), 0.14, WHITE, sides=4, **G)
        with b.on("LegD" + hand):
            for k in (-1, 0, 1):
                b.spike(m(side, (0.88 + k * 0.28, -1.3, -0.3)), m(side, (0.9 + k * 0.34, -1.6, -0.8)), 0.24, dark)
            b.spike(m(side, (0.95, -0.6, -0.35)), m(side, (1.15, 0.25, -0.75)), 0.28, high)
    with b.on("Head"):
        for k, (x, h) in enumerate(((0, 1.25), (0.3, 0.95), (-0.3, 0.95), (0.52, 0.6), (-0.52, 0.6))):
            b.spike((x, 3.45, -0.4), (x * 1.8, 3.6 + h, -0.1), 0.2, high if k else WHITE, sides=5, piece="Main" if k else "Glow")
        b.both(b.horn, [(0.08, 3.28, -1.02), (0.35, 3.42, -1.0), (0.62, 3.6, -0.7)], 0.16, dark)
        b.spike((0, 3.0, -0.85), (0, 2.6, -1.0), 0.3, dark, sides=5)
    b.eyes(0.25, 3.22, -1.02, 0.36, 0.13)

def nightmane(b):
    """a war horse from a bad dream, mane and hooves on fire"""
    low, high, dark, plate = (0.06, 0.05, 0.1), (0.26, 0.22, 0.36), (0.04, 0.03, 0.06), (0.42, 0.38, 0.52)
    b.bone("Body", None, (0, 0.95, 0.3), (0, 0.95, 1.4))
    b.bone("Chest", "Body", (0, 0.95, 0.1), (0, 1.0, -0.8))
    b.bone("Neck", "Chest", (0, 1.4, -1.0), (0, 2.6, -1.7))
    b.bone("Head", "Neck", (0, 2.85, -1.8), (0, 2.2, -3.0))
    b.bone("Jaw", "Head", (0, 2.5, -1.95), (0, 2.0, -2.8))
    b.bone("Tail1", "Body", (0, 1.25, 1.95), (0, 1.0, 2.9))
    b.bone("Tail2", "Tail1", (0, 1.0, 2.9), (0, 0.0, 3.6))
    b.limb("Fore", "Chest", (0.42, 0.7, -0.85), (0.5, -0.3, -0.8), (0.5, -1.35, -0.85))
    b.limb("Hind", "Body", (0.45, 0.8, 1.45), (0.58, -0.05, 1.2), (0.52, -1.35, 1.5))
    b.flesh(chain([(0, 0.98, -0.8), (0, 0.9, 0.3), (0, 1.0, 1.4)], [0.78, 0.68, 0.74]) + chain([(0, 1.4, -1.0), (0, 2.1, -1.45), (0, 2.75, -1.75)], [0.66, 0.46, 0.36]) + chain([(0, 2.8, -1.9), (0, 2.2, -2.95)], [0.4, 0.2]) + chain([(0, 2.5, -1.95), (0, 2.02, -2.75)], [0.3, 0.14])
            + mirror(chain([(0.42, 0.7, -0.85), (0.5, -0.3, -0.8), (0.5, -1.25, -0.85)], [0.42, 0.2, 0.15]) + chain([(0.45, 0.8, 1.45), (0.58, -0.05, 1.2), (0.54, -0.6, 1.62), (0.52, -1.25, 1.5)], [0.56, 0.32, 0.17, 0.15])), low, high, 1700, melt=0.17, step=0.085)
    for i in range(9):  # burning mane
        t = i / 8
        p = (0, 3.15 - t * 1.75, -1.75 + t * 1.05)
        with b.on("Head" if i == 0 else "Neck" if i < 7 else "Chest"):
            b.spike(p, (0.12 * (-1) ** i, p[1] + 0.75 - t * 0.2, p[2] + 1.0), 0.24, WHITE, flat=0.35, **G)
            b.both(b.spike, (0.12, p[1] - 0.08, p[2] + 0.02), (0.36, p[1] + 0.3, p[2] + 0.8), 0.18, dark, flat=0.5)
    for i, (x, y) in enumerate(((0, 0), (0.22, -0.05), (-0.22, -0.05), (0.1, 0.18), (-0.1, 0.18))):
        with b.on("Tail1"):
            b.spike((x * 0.5, 1.3 + y, 1.85), (x * 1.6, 1.0 + y, 3.1), 0.2, dark if i % 2 else WHITE, piece="Main" if i % 2 else "Glow", flat=0.6)
        with b.on("Tail2"):
            b.spike((x * 1.4, 1.1 + y, 2.8), (x * 2.6, -0.3 + y, 3.9), 0.22, dark if i % 2 else WHITE, piece="Main" if i % 2 else "Glow", flat=0.6)
    for side, hand in SIDES:
        for bone, x, z in (("ForeD", 0.5, -0.85), ("HindD", 0.52, 1.5)):
            with b.on(bone + hand):
                b.spike(m(side, (x, -1.1, z + 0.02)), m(side, (x, -1.66, z - 0.1)), 0.25, dark, sides=6)
                for a in ring(5, 0.4):
                    b.spike(m(side, (x + math.cos(a) * 0.14, -1.2, z + math.sin(a) * 0.14)), m(side, (x + math.cos(a) * 0.36, -0.65, z + 0.15 + math.sin(a) * 0.36)), 0.11, WHITE, **G)
        with b.on("Head"):
            b.horn([m(side, v) for v in ((0.2, 3.1, -1.85), (0.5, 3.6, -1.6), (0.55, 4.15, -1.75), (0.35, 4.6, -2.15))], 0.17, BONE)
            b.spike(m(side, (0.24, 3.05, -1.65)), m(side, (0.5, 3.5, -1.35)), 0.14, low, flat=0.5)
        with b.on("Chest"):
            b.spike(m(side, (0.62, 1.35, -0.75)), m(side, (1.25, 1.85, -0.2)), 0.3, plate, flat=0.5)
            b.spike(m(side, (0.7, 1.0, -0.8)), m(side, (1.25, 1.2, -0.15)), 0.26, plate, flat=0.5)
    with b.on("Head"):  # champron
        b.spike((0, 2.75, -2.5), (0, 3.05, -1.75), 0.3, plate, flat=0.9, sides=5)
        b.horn([(0, 2.85, -2.35), (0, 3.4, -2.95), (0, 3.75, -3.6)], 0.16, WHITE, **G)
    b.eyes(0.29, 2.7, -2.3, 0.32, 0.14)
    teeth(b, 0.13, 2.2, -2.5, 3, 0.16, 0.24, 0.05)
    with b.on("Chest"):
        b.ball((0, 1.05, -1.52), (0.42, 0.55, 0.25), WHITE, "Glow")
    with b.on("Body"):
        for k in range(3):
            b.both(b.horn, [(0.5, 1.35, 0.15 + k * 0.3), (0.76, 0.9, 0.1 + k * 0.3), (0.55, 0.42, 0.05 + k * 0.3)], 0.08, plate)

# Demigod -----------------------------------------------------------------------------------------

def leviathorn(b):
    """a sky serpent that swims through the clouds"""
    low, high, belly, gold = (0.04, 0.2, 0.34), (0.16, 0.58, 0.7), (0.9, 0.95, 0.85), (1, 0.82, 0.4)
    path = [(0, 1.9, -1.0), (0, 1.0, 0.1), (0.5, 0.15, 1.0), (1.1, 0.1, 2.1), (0.7, 0.7, 3.2), (-0.3, 1.2, 3.9), (-1.2, 1.1, 4.7), (-1.5, 0.5, 5.8)]
    b.bone("Body", None, path[1], path[0])
    b.bone("Neck", "Body", path[0], (0, 2.9, -1.4))
    b.bone("Head", "Neck", (0, 3.1, -1.55), (0, 2.9, -3.1))
    b.bone("Jaw", "Head", (0, 2.85, -1.8), (0, 2.4, -2.8))
    for i in range(1, 7):
        b.bone(f"S{i}", "Body" if i == 1 else f"S{i - 1}", path[i], path[i + 1])
    b.pair("Fin", "Body", (0.45, 1.3, -0.3), (2.0, 1.9, 0.5))
    b.pair("Beard", "Head", (0.25, 2.75, -2.7), (0.9, 2.1, -2.9))
    b.flesh(chain(path, [0.58, 0.62, 0.6, 0.55, 0.47, 0.38, 0.27, 0.12]) + chain([path[0], (0, 2.6, -1.25), (0, 3.1, -1.6)], [0.58, 0.48, 0.5]) + chain([(0, 3.15, -1.75), (0, 2.9, -3.05)], [0.5, 0.25]) + chain([(0, 2.85, -1.8), (0, 2.42, -2.75)], [0.32, 0.13]), low, high, 1900, melt=0.16, step=0.1)
    names = ["Body"] + [f"S{i}" for i in range(1, 7)]
    for i in range(20):  # crest and belly plates follow the body
        t = i / 19 * 6.9
        k = int(t)
        p, q = path[k], path[min(k + 1, 7)]
        c = [u + (v - u) * (t - k) for u, v in zip(p, q)]
        r = 0.6 * (1 - t / 9)
        d = [v - u for u, v in zip(p, q)]
        with b.on(names[min(k, 6)]):
            b.spike((c[0], c[1] + r * 0.7, c[2]), (c[0] + d[0] * 0.35, c[1] + r + 0.72 - t * 0.05, c[2] + d[2] * 0.3 + 0.25), 0.24, WHITE if i % 2 else gold, piece="Glow" if i % 2 else "Main", flat=0.3)
            b.ball((c[0], c[1] - r * 0.52, c[2] - 0.05), (r * 1.35, r * 1.05, 0.42), belly)
    for side, hand in SIDES:
        with b.on("Fin" + hand):
            pts = [(0.4, 1.5, -0.45), (1.3, 2.4, -0.2), (2.4, 2.75, 0.35), (2.35, 1.9, 0.75), (1.9, 1.1, 0.95), (1.15, 0.75, 0.7), (0.45, 0.9, 0.2)]
            b.sheet([m(side, v) for v in pts], (0.35, 0.8, 0.85), thick=0.08)
            for v in (pts[1], pts[2], pts[4]):
                b.spike(m(side, (0.42, 1.25, -0.2)), m(side, (v[0] * 1.08, v[1] * 1.04, v[2])), 0.12, gold)
        with b.on("Head"):
            b.horn([m(side, v) for v in ((0.28, 3.5, -1.6), (0.7, 4.0, -1.2), (0.9, 4.55, -0.6), (0.7, 5.05, -0.3))], 0.2, gold)
            b.spike(m(side, (0.55, 3.85, -1.3)), m(side, (1.15, 4.3, -1.55)), 0.11, gold)
            b.spike(m(side, (0.76, 4.2, -0.95)), m(side, (1.4, 4.75, -1.0)), 0.1, gold)
            for k in range(3):
                b.spike(m(side, (0.42, 3.25 - 0.25 * k, -1.5)), m(side, (1.25 - 0.1 * k, 3.45 - 0.42 * k, -0.8)), 0.2, WHITE if k == 1 else high, piece="Glow" if k == 1 else "Main", flat=0.35)
        with b.on("Beard" + hand):
            b.horn([m(side, v) for v in ((0.22, 2.78, -2.75), (0.7, 2.6, -3.15), (1.15, 2.1, -3.0), (1.3, 1.45, -2.5))], 0.07, gold)
    with b.on("Head"):
        b.ball((0, 3.08, -3.15), (0.42, 0.3, 0.28), gold)
        b.spike((0, 3.45, -2.1), (0, 4.0, -2.25), 0.16, WHITE, sides=4, **G)
    with b.on("S6"):
        for a in ring(6):
            b.spike((-1.5, 0.55, 5.6), (-1.5 + math.cos(a) * 0.85, 0.35 + math.sin(a) * 0.85, 6.8), 0.24, WHITE if int(a * 2) % 2 else high, piece="Glow" if int(a * 2) % 2 else "Main", flat=0.35)
    b.eyes(0.35, 3.35, -2.25, 0.4, 0.17)
    teeth(b, 0.2, 2.82, -2.15, 5, 0.2, 0.28, 0.06)
    with b.on("Body"):
        b.ball((0, 1.45, -1.25), (0.5, 0.5, 0.35), WHITE, "Glow")

def seraphex(b):
    """six wings, one mask and a halo of blades"""
    low, high, gold, pearl, dark = (0.5, 0.48, 0.62), (0.96, 0.95, 1), (1, 0.78, 0.32), (0.9, 0.9, 1), (0.16, 0.14, 0.26)
    b.bone("Body", None, (0, 0.9, 0.0), (0, 2.3, 0))
    b.bone("Skirt", "Body", (0, 0.8, 0.05), (0, -1.1, 0.25))
    b.bone("Head", "Body", (0, 2.9, -0.05), (0, 3.6, -0.15))
    b.bone("Halo", "Head", (0, 3.5, 0.55), (0, 4.6, 0.6))
    b.pair("ArmU", "Body", (0.62, 2.35, 0), (1.15, 1.45, -0.3))
    b.pair("ArmD", "ArmU*", (1.15, 1.45, -0.3), (0.7, 1.5, -1.15))
    for n, root, mid, end in (("WingA", (0.3, 2.5, 0.4), (1.8, 3.9, 0.7), (3.3, 5.1, 0.9)), ("WingB", (0.35, 2.2, 0.45), (2.2, 2.6, 0.8), (4.2, 2.7, 1.1)), ("WingC", (0.3, 1.8, 0.45), (1.6, 1.0, 0.75), (2.9, -0.4, 1.0))):
        b.pair(n, "Body", root, mid)
        for side, hand in SIDES:
            with b.on(n + hand):
                up = {"WingA": 1, "WingB": 0.25, "WingC": -1}[n]
                b.horn([m(side, root), m(side, mid), m(side, [u + (v - u) * 0.6 for u, v in zip(mid, end)])], 0.2, gold)
                arm = [root, mid, [u + (v - u) * 0.5 for u, v in zip(mid, end)]]
                tips = []
                for k in range(8):
                    t = k / 7
                    bx, by, bz = [u + (v - u) * t for u, v in zip(root, end)]
                    tips.append((bx + 0.55 + 0.35 * t, by - (1.55 - 0.9 * t) * (1 if up > -1 else 0.55) - (0 if up > -1 else 0.5), bz + 0.35))
                feathers(b, side, arm, tips, 0.3, [pearl, (0.78, 0.8, 0.95)], flat=0.22)
                feathers(b, side, arm, [[u + (v - u) * 0.58 for u, v in zip((arm[0][0] + (end[0] - root[0]) * k / 4 * 0.8, arm[0][1] + (end[1] - root[1]) * k / 4 * 0.8, root[2] - 0.1), tips[min(k * 2, 7)])] for k in range(5)], 0.17, [WHITE], flat=0.3, piece="Glow")
    b.flesh(chain([(0, 1.0, 0.0), (0, 1.6, 0), (0, 2.3, 0)], [0.42, 0.4, 0.58]) + chain([(0, 2.7, 0), (0, 3.1, -0.05)], [0.2, 0.22]) + chain([(0, 3.35, -0.08), (0, 3.45, -0.1)], [0.42, 0.42])
            + mirror(chain([(0.62, 2.35, 0), (1.15, 1.45, -0.3), (0.72, 1.5, -1.1)], [0.25, 0.17, 0.13])), low, high, 900, melt=0.13, step=0.075)
    with b.on("Skirt"):
        b.flesh(chain([(0, 0.85, 0.05), (0, -0.5, 0.2)], [0.45, 0.85]), low, high, 260, step=0.1)
        for i, a in enumerate(ring(12)):
            b.spike((math.cos(a) * 0.6, 0.1, 0.15 + math.sin(a) * 0.6), (math.cos(a) * 0.95, -1.5 - 0.25 * (i % 2), 0.25 + math.sin(a) * 0.95), 0.3, pearl if i % 2 else gold, flat=0.35, sides=4)
        b.spike((0, 0.75, -0.55), (0, -1.1, -0.85), 0.24, WHITE, flat=0.3, broad=True, sides=4, **G)
    with b.on("Body"):
        b.both(b.spike, (0.35, 2.35, -0.1), (1.25, 2.95, 0.05), 0.34, gold, flat=0.55)
        b.both(b.spike, (0.3, 2.2, -0.35), (0.1, 1.35, -0.5), 0.27, gold, flat=0.5)
        b.ball((0, 2.05, -0.55), (0.34, 0.5, 0.24), WHITE, "Glow")
    with b.on("Head"):  # the mask has no mouth
        b.ball((0, 3.4, -0.35), (0.66, 0.86, 0.5), (1, 0.97, 0.92))
        b.spike((0, 3.15, -0.5), (0, 2.75, -0.48), 0.2, gold, sides=4)
        b.spike((0, 3.62, -0.56), (0, 3.95, -0.5), 0.09, WHITE, sides=4, **G)
        for k in (-2, -1, 0, 1, 2):
            b.spike((k * 0.17, 3.72 - abs(k) * 0.05, -0.2), (k * 0.34, 4.4 - abs(k) * 0.2, -0.15), 0.1, gold)
    b.eyes(0.17, 3.42, -0.58, 0.26, 0.1, 0.25)
    with b.on("Halo"):
        for k, a in enumerate(ring(16)):
            c, s = math.cos(a), math.sin(a)
            n = a + math.tau / 16
            b.spike((c * 1.05, 3.55 + s * 1.05, 0.55), (math.cos(n) * 1.05, 3.55 + math.sin(n) * 1.05, 0.55), 0.09, WHITE, **G)
            b.spike((c * 1.15, 3.55 + s * 1.15, 0.55), (c * (1.85 if k % 2 == 0 else 1.45), 3.55 + s * (1.85 if k % 2 == 0 else 1.45), 0.58), 0.12, gold, flat=0.5)
    b.ball((0, 1.55, -1.25), (0.55, 0.55, 0.55), WHITE, "Glow")
    with b.on("ArmDL"):
        b.spike((-0.7, 1.5, -1.1), (-0.3, 1.5, -1.4), 0.12, high)
    with b.on("ArmDR"):
        b.spike((0.7, 1.5, -1.1), (0.3, 1.5, -1.4), 0.12, high)

def anubrax(b):
    """the jackal judge, robed in gold"""
    low, high, gold, blue, cloth = (0.04, 0.07, 0.15), (0.18, 0.28, 0.46), (1, 0.75, 0.28), (0.12, 0.4, 0.62), (0.92, 0.88, 0.78)
    b.bone("Body", None, (0, 0.8, 0.1), (0, 2.5, 0))
    b.bone("Neck", "Body", (0, 2.9, -0.05), (0, 3.4, -0.2))
    b.bone("Head", "Neck", (0, 3.6, -0.25), (0, 3.45, -1.6))
    b.bone("Jaw", "Head", (0, 3.4, -0.6), (0, 3.15, -1.4))
    b.pair("Ear", "Head", (0.28, 4.0, -0.15), (0.45, 5.2, 0.05))
    b.pair("ArmU", "Body", (0.95, 2.55, 0), (1.5, 1.5, 0.1))
    b.pair("ArmD", "ArmU*", (1.5, 1.5, 0.1), (1.6, 0.9, -0.95))
    b.bone("Skirt", "Body", (0, 0.75, 0.05), (0, -0.6, 0))
    b.bone("Tail1", "Body", (0, 0.7, 0.5), (0, 0.0, 1.5))
    b.bone("Tail2", "Tail1", (0, 0.0, 1.5), (0, 0.5, 2.4))
    b.limb("Leg", "Body", (0.38, 0.5, 0.1), (0.55, -0.35, -0.25), (0.55, -1.38, 0.15), (0.55, -1.48, -0.25))
    b.flesh(chain([(0, 0.75, 0.1), (0, 1.5, 0.02), (0, 2.4, 0)], [0.48, 0.45, 0.74]) + chain([(0, 2.8, -0.05), (0, 3.55, -0.22)], [0.32, 0.3]) + chain([(0, 3.7, -0.3), (0, 3.45, -1.6)], [0.4, 0.14]) + chain([(0, 3.4, -0.6), (0, 3.17, -1.35)], [0.22, 0.09]) + chain([(0, 0.7, 0.5), (0, 0.0, 1.5), (0, 0.5, 2.4)], [0.14, 0.1, 0.05])
            + mirror(chain([(0.6, 2.55, 0), (1.0, 2.5, 0)], [0.48, 0.42]) + chain([(1.0, 2.45, 0), (1.5, 1.5, 0.1), (1.6, 0.9, -0.95)], [0.34, 0.25, 0.2])
                     + chain([(0.38, 0.5, 0.1), (0.55, -0.35, -0.25)], [0.4, 0.27]) + chain([(0.55, -0.35, -0.25), (0.55, -0.85, 0.4), (0.55, -1.36, 0.15)], [0.24, 0.15, 0.13]) + chain([(0.55, -1.44, 0.1), (0.55, -1.5, -0.25)], [0.15, 0.13])), low, high, 1500, melt=0.14, step=0.08)
    b.both(b.spike, (0.26, 3.9, -0.2), (0.55, 5.55, 0.05), 0.25, low, flat=0.45, broad=True, hold="Ear")
    b.both(b.spike, (0.28, 4.0, -0.3), (0.5, 5.2, -0.06), 0.13, gold, flat=0.4, broad=True, hold="Ear")
    for side, hand in SIDES:
        with b.on("Head"):  # nemes cloth in bands
            for k in range(5):
                b.ball(m(side, (0.45 + k * 0.05, 3.85 - k * 0.3, 0.0 + k * 0.02)), (0.42, 0.34, 0.6), gold if k % 2 == 0 else blue)
        with b.on("Body"):
            for k in range(3):
                b.spike(m(side, (0.95, 2.75, (k - 1) * 0.3)), m(side, (1.75, 3.25 - abs(k - 1) * 0.15, (k - 1) * 0.5)), 0.27, gold if k != 1 else blue, flat=0.6)
        with b.on("ArmD" + hand):
            b.ball(m(side, (1.54, 1.25, -0.4)), (0.66, 0.5, 0.7), gold)
        with b.on("ArmU" + hand):
            b.ball(m(side, (1.28, 1.95, 0.05)), (0.72, 0.28, 0.72), gold)
        with b.on("LegD" + hand):
            b.ball(m(side, (0.55, -0.55, 0.0)), (0.55, 0.45, 0.6), gold)
    with b.on("Body"):
        for r, tone, y in ((0.95, gold, 2.72), (0.74, blue, 2.86), (0.52, gold, 2.98)):  # broad collar
            b.ball((0, y, -0.1), (r * 1.75, 0.24, r * 1.6), tone)
        for k in (-2, -1, 0, 1, 2):
            b.spike((k * 0.2, 2.6, -0.72 + abs(k) * 0.07), (k * 0.3, 2.0 + abs(k) * 0.12, -0.82 + abs(k) * 0.09), 0.13, gold if k % 2 == 0 else blue, flat=0.5, broad=True)
        b.ball((0, 2.45, -0.78), (0.36, 0.36, 0.22), WHITE, "Glow")
    with b.on("Skirt"):
        b.ball((0, 0.78, 0.08), (1.2, 0.34, 1.15), gold)
        for i, a in enumerate(ring(10)):
            b.spike((math.cos(a) * 0.42, 0.72, 0.08 + math.sin(a) * 0.42), (math.cos(a) * 0.72, -0.35, 0.08 + math.sin(a) * 0.72), 0.27, cloth if i % 2 else (0.78, 0.72, 0.6), flat=0.4, sides=4)
        b.spike((0, 0.75, -0.52), (0, -0.85, -0.72), 0.34, blue, flat=0.3, broad=True, sides=4)
        b.spike((0, 0.6, -0.62), (0, -0.55, -0.78), 0.12, WHITE, flat=0.4, broad=True, sides=4, **G)
    b.eyes(0.24, 3.78, -0.85, 0.32, 0.12)
    teeth(b, 0.11, 3.42, -1.05, 3, 0.17, 0.2, 0.045)
    with b.on("ArmDR"):  # sun staff
        b.horn([(1.62, -1.2, -1.0), (1.62, 0.9, -1.02), (1.62, 3.6, -1.04)], 0.12, gold)
        b.ball((1.62, 4.1, -1.04), (0.62, 0.62, 0.3), WHITE, "Glow")
        for k, a in enumerate(ring(12)):
            b.spike((1.62 + math.cos(a) * 0.38, 4.1 + math.sin(a) * 0.38, -1.04), (1.62 + math.cos(a) * (0.85 if k % 2 else 0.68), 4.1 + math.sin(a) * (0.85 if k % 2 else 0.68), -1.04), 0.11, gold, flat=0.5)
        for s in (-1, 1):
            b.horn([(1.62, 3.45, -1.04), (1.62 + s * 0.5, 3.7, -1.04), (1.62 + s * 0.95, 4.35, -1.04), (1.62 + s * 0.8, 5.0, -1.04)], 0.13, gold)
    with b.on("ArmDL"):  # the heart he weighs
        b.ball((-1.6, 1.25, -1.35), (0.5, 0.5, 0.5), WHITE, "Glow")
    b.claws(0.55, -1.5, -0.25, gold, 0.3, 0.13)
    b.claws(1.6, 0.85, -1.05, gold, 0.26, 0.1)

# God ---------------------------------------------------------------------------------------------

def voidmaw(b):
    """the thing between the stars: an eye, and a great many teeth"""
    low, high, dark, pale = (0.07, 0.03, 0.14), (0.3, 0.14, 0.46), (0.03, 0.02, 0.06), (0.86, 0.8, 0.95)
    b.bone("Body", None, (0, 2.2, 0.3), (0, 2.6, 0.3))
    b.bone("Head", "Body", (0, 2.9, -0.2), (0, 3.2, -1.5))  # the eye turns by itself
    b.bone("Jaw", "Body", (0, 1.6, -0.2), (0, 0.9, -1.3))
    b.bone("Halo", "Body", (0, 2.6, 0.3), (0, 2.6, 3.0))
    limbs = []
    for k, a in enumerate(ring(8, 0.39)):
        c, s = math.cos(a), math.sin(a)
        p, q, r, e = (c * 0.85, 1.0, 0.45 + s * 0.8), (c * 1.55, -0.1, 0.45 + s * 1.5), (c * 1.95, -1.0, 0.45 + s * 1.9), (c * 2.65, -1.2 + 0.5 * (k % 2), 0.45 + s * 2.6)
        b.bone(f"Ten{k + 1}", "Body", p, q)
        b.bone(f"Tip{k + 1}", f"Ten{k + 1}", q, e)
        limbs += chain([p, q, r, e], [0.4, 0.28, 0.17, 0.04])
        with b.on(f"Tip{k + 1}"):
            b.spike((r[0], r[1], r[2]), (r[0] * 1.1 + c * 0.2, r[1] + 0.55, r[2] * 1.1), 0.12, WHITE, **G)
        with b.on(f"Ten{k + 1}"):
            b.spike((q[0], q[1], q[2]), (q[0] + c * 0.5, q[1] + 0.5, q[2] + s * 0.5), 0.15, dark)
    for k in range(6):  # eye stalks
        a = -1.25 + k * 0.5
        p, q, e = (math.sin(a) * 1.1, 3.6 - abs(a) * 0.35, 0.5), (math.sin(a) * 2.0, 4.7 - abs(a) * 0.55, 0.7), (math.sin(a) * 2.45, 5.2 - abs(a) * 0.7, 0.0)
        b.bone(f"Stalk{k + 1}", "Body", p, e)
        limbs += chain([p, q, e], [0.3, 0.17, 0.2])
        with b.on(f"Stalk{k + 1}"):
            b.ball((e[0], e[1], e[2] - 0.15), (0.62, 0.62, 0.62), pale)
            b.ball((e[0], e[1], e[2] - 0.36), (0.36, 0.36, 0.26), WHITE, "Glow")
            b.spike((e[0], e[1] + 0.2, e[2]), (e[0] * 1.05, e[1] + 0.75, e[2] + 0.25), 0.15, dark)
    b.flesh(chain([(0, 2.4, 0.35), (0, 2.75, 0.3)], [1.45, 1.45]) + limbs, low, high, 2300, melt=0.2, step=0.11, stripe=dark)
    with b.on("Head"):
        b.ball((0, 3.05, -0.72), (1.75, 1.75, 1.35), pale)
        b.ball((0, 3.05, -1.2), (1.15, 1.15, 0.55), WHITE, "Glow")
        b.spike((0, 3.45, -1.42), (0, 2.5, -1.45), 0.15, dark, sides=4)
        b.spike((0, 2.65, -1.42), (0, 3.6, -1.45), 0.15, dark, sides=4)
    with b.on("Body"):
        for k in range(9):  # lids with horns for lashes
            a = 0.15 + k / 8 * 2.84
            b.spike((math.cos(a) * 0.95, 3.1 + math.sin(a) * 0.85, -0.85), (math.cos(a) * 1.55, 3.3 + math.sin(a) * 1.35, -1.25), 0.22, dark)
        for k in range(9):
            x = -0.96 + k * 0.24
            b.spike((x, 1.95 - 0.12 * (1 - abs(x)), -0.98 + abs(x) * 0.28), (x * 1.0, 1.35 + 0.1 * abs(x), -1.12 + abs(x) * 0.28), 0.12, BONE)
        b.ball((0, 1.65, -0.55), (1.9, 0.75, 1.0), dark)
        b.ball((0, 1.55, -0.72), (1.3, 0.4, 0.7), WHITE, "Glow")
    with b.on("Jaw"):
        b.flesh(mirror(chain([(1.05, 1.55, -0.1), (0.75, 0.95, -0.85), (0.1, 0.8, -1.15)], [0.36, 0.33, 0.33])), low, high, 260, step=0.1)
        for k in range(8):
            x = -0.84 + k * 0.24
            b.spike((x, 1.0 + 0.08 * abs(x), -1.2 + abs(x) * 0.42), (x * 1.0, 1.62, -1.25 + abs(x) * 0.42), 0.11, BONE)
    with b.on("Halo"):  # a broken ring of moons
        for k, a in enumerate(ring(18)):
            if k % 6 == 5:
                continue
            c, s = math.cos(a), math.sin(a)
            n = a + math.tau / 18
            b.spike((c * 3.1, 2.9 + s * 3.1, 1.3), (math.cos(n) * 3.1, 2.9 + math.sin(n) * 3.1, 1.3), 0.15, WHITE, sides=4, **G)
        for a, r in ((1.7, 0.55), (3.8, 0.4), (5.9, 0.48)):
            b.ball((math.cos(a) * 3.1, 2.9 + math.sin(a) * 3.1, 1.3), (r, r, r), pale)

def solarion(b):
    """the sun, when it walks: a lion with a burning disc for a mane"""
    low, high, gold, white, dark = (0.6, 0.34, 0.1), (1, 0.84, 0.46), (1, 0.76, 0.24), (1, 0.98, 0.9), (0.4, 0.14, 0.08)
    b.bone("Body", None, (0, 1.0, 0.4), (0, 1.0, 1.6))
    b.bone("Chest", "Body", (0, 1.05, 0.2), (0, 1.15, -0.9))
    b.bone("Neck", "Chest", (0, 1.6, -1.1), (0, 2.5, -1.5))
    b.bone("Head", "Neck", (0, 2.7, -1.6), (0, 2.45, -3.0))
    b.bone("Jaw", "Head", (0, 2.3, -2.0), (0, 2.0, -2.8))
    b.bone("Halo", "Neck", (0, 2.7, -1.15), (0, 4.9, -1.0))
    b.bone("Tail1", "Body", (0, 1.25, 2.2), (0, 1.3, 3.2))
    b.bone("Tail2", "Tail1", (0, 1.3, 3.2), (0, 2.5, 3.9))
    b.limb("Fore", "Chest", (0.62, 0.8, -0.95), (0.8, -0.2, -0.8), (0.78, -1.28, -1.05), (0.78, -1.42, -1.45))
    b.limb("Hind", "Body", (0.58, 0.8, 1.6), (0.85, 0.0, 1.3), (0.78, -1.3, 1.75), (0.78, -1.42, 1.35))
    b.flesh(chain([(0, 1.1, -0.9), (0, 0.95, 0.4), (0, 1.05, 1.6)], [0.98, 0.76, 0.78]) + chain([(0, 1.6, -1.1), (0, 2.55, -1.55)], [0.75, 0.6]) + chain([(0, 2.7, -1.75), (0, 2.65, -2.1)], [0.64, 0.56]) + chain([(0, 2.45, -2.3), (0, 2.4, -2.85)], [0.4, 0.3]) + chain([(0, 2.3, -2.0), (0, 2.05, -2.7)], [0.34, 0.2])
            + chain([(0, 1.25, 2.2), (0, 1.3, 3.2), (0, 2.5, 3.9)], [0.2, 0.14, 0.1])
            + mirror(chain([(0.62, 0.8, -0.95), (0.8, -0.2, -0.8), (0.78, -1.24, -1.05)], [0.58, 0.34, 0.27]) + chain([(0.78, -1.34, -1.05), (0.78, -1.42, -1.45)], [0.3, 0.25])
                     + chain([(0.58, 0.8, 1.6), (0.85, 0.0, 1.3), (0.8, -0.6, 2.0), (0.78, -1.26, 1.75)], [0.66, 0.42, 0.24, 0.22]) + chain([(0.78, -1.34, 1.7), (0.78, -1.42, 1.35)], [0.27, 0.23])), low, high, 2000, melt=0.18, step=0.095)
    with b.on("Halo"):
        for row, (n, r1, r2, z, tone) in enumerate(((18, 0.6, 2.35, -1.05, gold), (18, 0.6, 1.85, -1.3, white), (14, 0.5, 1.4, -1.55, (1, 0.6, 0.16)))):
            for k, a in enumerate(ring(n, row * 0.17)):
                c, s = math.cos(a), math.sin(a)
                far = r2 * (1 if k % 2 == 0 else 0.82)
                b.spike((c * r1, 2.65 + s * r1, z), (c * far, 2.65 + s * far, z + 0.55), 0.3, tone, flat=0.4, broad=True, sides=4, dark=0.15)
        for k, a in enumerate(ring(24)):  # the ring of the sun behind it
            n = a + math.tau / 24
            b.spike((math.cos(a) * 2.45, 2.65 + math.sin(a) * 2.45, -0.45), (math.cos(n) * 2.45, 2.65 + math.sin(n) * 2.45, -0.45), 0.12, WHITE, **G)
            if k % 3 == 0:
                b.spike((math.cos(a) * 2.5, 2.65 + math.sin(a) * 2.5, -0.45), (math.cos(a) * 3.3, 2.65 + math.sin(a) * 3.3, -0.35), 0.22, WHITE, flat=0.5, **G)
    with b.on("Head"):
        b.ball((0, 2.62, -2.98), (0.42, 0.28, 0.22), dark)
        for k in (-2, -1, 0, 1, 2):  # crown
            b.spike((k * 0.2, 3.2 - abs(k) * 0.04, -2.0), (k * 0.36, 3.95 - abs(k) * 0.2, -1.95), 0.13, WHITE if k == 0 else gold, piece="Glow" if k == 0 else "Main")
        b.spike((0, 3.0, -2.45), (0, 3.25, -2.3), 0.12, WHITE, sides=4, **G)
        b.both(b.spike, (0.42, 3.1, -1.85), (0.72, 3.6, -1.7), 0.2, high, flat=0.5)
    b.eyes(0.3, 2.92, -2.62, 0.38, 0.16)
    teeth(b, 0.2, 2.25, -2.45, 3, 0.17, 0.3, 0.07, WHITE)
    with b.on("Jaw"):
        b.spike((0, 2.05, -2.5), (0, 1.3, -2.45), 0.26, white)
    for side, hand in SIDES:
        with b.on("Chest"):
            for k in range(3):
                b.spike(m(side, (0.7, 1.55 - k * 0.3, -0.75)), m(side, (1.55, 2.25 - k * 0.42, 0.0)), 0.3, gold if k % 2 == 0 else white, flat=0.5)
        for bone, x, z in (("ForeD", 0.78, -0.95), ("HindD", 0.78, 1.8)):
            with b.on(bone + hand):
                b.ball(m(side, (x, -0.85, z)), (0.8, 0.45, 0.8), gold)
                b.spike(m(side, (x + 0.25, -0.8, z + 0.1)), m(side, (x + 0.5, -0.1, z + 0.55)), 0.17, WHITE, flat=0.5, **G)
    with b.on("Body"):
        for k in range(3):
            b.both(b.spike, (0.66, 1.25 - k * 0.1, 0.3 + k * 0.5), (0.82, 0.7 - k * 0.05, 0.1 + k * 0.5), 0.1, WHITE, sides=4, **G)
        for k in range(5):
            b.spike((0, 1.65, -0.2 + k * 0.45), (0, 2.25 - k * 0.1, 0.25 + k * 0.48), 0.22, gold, flat=0.4)
    with b.on("Tail2"):
        for a in ring(6):
            b.spike((0, 2.4, 3.85), (math.cos(a) * 0.5, 3.3 + math.sin(a) * 0.4, 4.1 + math.sin(a) * 0.4), 0.24, WHITE if int(a) % 2 else gold, piece="Glow" if int(a) % 2 else "Main")
    b.claws(0.78, -1.44, -1.5, white, 0.38, 0.18)
    b.claws(0.78, -1.44, 1.3, white, 0.38, 0.18)

def ragnaroth(b):
    """the last king: four arms, a crown of horns and a storm in his chest"""
    low, high, iron, gold, cape = (0.22, 0.04, 0.06), (0.64, 0.19, 0.17), (0.2, 0.2, 0.28), (1, 0.76, 0.32), (0.2, 0.08, 0.3)
    b.bone("Body", None, (0, 0.8, 0.1), (0, 2.8, 0))
    b.bone("Head", "Body", (0, 3.6, -0.35), (0, 4.1, -0.7))
    b.bone("Jaw", "Head", (0, 3.6, -0.6), (0, 3.35, -0.95))
    b.pair("ArmU", "Body", (1.35, 3.1, 0), (2.25, 2.3, 0.1))
    b.pair("ArmD", "ArmU*", (2.25, 2.3, 0.1), (2.45, 1.7, -1.1))
    b.pair("HandU", "Body", (1.0, 2.05, 0.05), (1.75, 1.15, 0.1))
    b.pair("HandD", "HandU*", (1.75, 1.15, 0.1), (1.4, 0.75, -0.9))
    b.bone("Skirt", "Body", (0, 2.9, 0.8), (0, 0.0, 1.4))
    b.limb("Leg", "Body", (0.55, 0.6, 0.1), (0.8, -0.3, -0.25), (0.82, -1.3, 0.1))
    b.flesh(chain([(0, 0.75, 0.1), (0, 1.6, 0.0), (0, 2.75, 0.0)], [0.66, 0.68, 1.08]) + chain([(0, 3.3, -0.2), (0, 3.9, -0.5)], [0.48, 0.48]) + chain([(0, 3.65, -0.6), (0, 3.45, -0.85)], [0.34, 0.24])
            + mirror(chain([(0.9, 3.05, 0), (1.45, 3.0, 0)], [0.66, 0.6]) + chain([(1.45, 3.0, 0), (2.25, 2.3, 0.1), (2.45, 1.7, -1.1)], [0.52, 0.36, 0.3]) + chain([(2.45, 1.65, -1.15), (2.45, 1.6, -1.3)], [0.32, 0.28])
                     + chain([(0.95, 2.05, 0.05), (1.75, 1.15, 0.1), (1.4, 0.75, -0.9)], [0.42, 0.3, 0.26]) + chain([(1.38, 0.73, -0.95), (1.36, 0.7, -1.05)], [0.27, 0.24])
                     + chain([(0.55, 0.6, 0.1), (0.8, -0.3, -0.25), (0.82, -1.2, 0.1)], [0.58, 0.44, 0.34]) + chain([(0.82, -1.35, 0.0), (0.84, -1.42, -0.35)], [0.34, 0.26])), low, high, 2200, melt=0.17, step=0.1)
    with b.on("Body"):
        b.ball((0, 2.55, -0.92), (0.8, 0.95, 0.5), WHITE, "Glow")
        for a in ring(8, 0.2):
            b.spike((math.cos(a) * 0.72, 2.55 + math.sin(a) * 0.78, -0.85), (math.cos(a) * 0.34, 2.55 + math.sin(a) * 0.38, -1.22), 0.2, gold, sides=4)
        b.ball((0, 0.85, 0.08), (1.6, 0.4, 1.5), gold)
        b.spike((0, 0.8, -0.65), (0, -0.7, -0.8), 0.46, cape, flat=0.28, broad=True, sides=4)
        b.both(b.spike, (0.5, 0.8, -0.45), (0.95, -0.35, -0.6), 0.4, iron, flat=0.4, broad=True, sides=4)
        for k in range(3):
            b.both(b.spike, (0.25, 1.75 - k * 0.28, -0.66), (0.62, 1.6 - k * 0.28, -0.5), 0.1, WHITE, sides=4, **G)
    for side, hand in SIDES:
        with b.on("ArmU" + hand):
            b.ball(m(side, (1.55, 3.3, 0.0)), (1.55, 0.95, 1.45), iron)
            for k, (z, h) in enumerate(((-0.45, 0.85), (0.0, 1.35), (0.45, 0.95))):
                b.horn([m(side, (1.6, 3.55, z)), m(side, (2.1, 3.85 + h * 0.35, z * 1.3)), m(side, (2.2, 3.75 + h, z * 1.4))], 0.24, BONE if k == 1 else gold)
        with b.on("ArmD" + hand):
            b.ball(m(side, (2.36, 1.98, -0.55)), (0.82, 0.66, 0.9), gold)
        with b.on("HandD" + hand):
            b.ball(m(side, (1.58, 0.95, -0.4)), (0.7, 0.55, 0.75), iron)
            for k in range(3):
                b.horn([m(side, (1.26 + k * 0.13, 0.72, -1.15)), m(side, (1.2 + k * 0.17, 0.75, -1.55)), m(side, (1.18 + k * 0.18, 0.4, -1.8))], 0.1, BONE)
            b.ball(m(side, (1.32, 1.05, -1.6)), (0.42, 0.42, 0.42), WHITE, "Glow")
        with b.on("LegD" + hand):
            b.spike(m(side, (0.82, -0.9, -0.2)), m(side, (0.86, 0.15, -0.6)), 0.4, iron, flat=0.8)
            b.spike(m(side, (0.82, -1.1, -0.42)), m(side, (0.82, -0.45, -0.55)), 0.12, WHITE, sides=4, **G)
            for k in (-1, 0, 1):
                b.spike(m(side, (0.84 + k * 0.2, -1.42, -0.45)), m(side, (0.86 + k * 0.24, -1.6, -0.85)), 0.15, BONE)
        with b.on("Head"):
            b.horn([m(side, v) for v in ((0.4, 4.2, -0.45), (1.0, 4.5, -0.3), (1.45, 5.1, -0.45), (1.4, 5.8, -0.9), (1.05, 6.3, -1.25))], 0.26, BONE)
            b.horn([m(side, v) for v in ((0.45, 3.95, -0.4), (0.95, 3.85, -0.35), (1.15, 4.1, -0.75))], 0.17, BONE)
    with b.on("Head"):  # crown
        for k in (-2, -1, 0, 1, 2):
            b.spike((k * 0.2, 4.25 - abs(k) * 0.04, -0.72 + abs(k) * 0.1), (k * 0.33, 5.2 - abs(k) * 0.27, -0.72 + abs(k) * 0.14), 0.16, gold if k else WHITE, piece="Main" if k else "Glow")
        b.both(b.horn, [(0.06, 4.05, -1.0), (0.3, 4.15, -0.98), (0.52, 4.3, -0.72)], 0.12, low)
        teeth(b, 0.16, 3.68, -0.95, 1, 0.1, 0.25, 0.06)
    with b.on("Jaw"):
        for k in (-2, -1, 0, 1, 2):
            b.spike((k * 0.13, 3.38, -0.98 + abs(k) * 0.05), (k * 0.17, 2.6 + abs(k) * 0.16, -1.1 + abs(k) * 0.05), 0.13, WHITE if k % 2 else iron, piece="Glow" if k % 2 else "Main")
        b.both(b.horn, [(0.22, 3.4, -0.95), (0.32, 3.62, -1.15), (0.28, 3.95, -1.14)], 0.09, BONE)
    b.eyes(0.24, 3.95, -0.98, 0.34, 0.14)
    with b.on("Skirt"):  # torn cape
        pts = [(-1.15, 2.95, 0.6), (-1.5, 1.5, 1.15), (-1.7, 0.0, 1.45), (-1.25, -0.5, 1.6), (-0.9, 0.0, 1.55), (-0.4, -0.75, 1.75), (0, -0.1, 1.6), (0.45, -0.8, 1.75), (0.9, 0.0, 1.55), (1.3, -0.5, 1.6), (1.7, 0.0, 1.45), (1.5, 1.5, 1.15), (1.15, 2.95, 0.6)]
        b.sheet([(0, 2.9, 0.85), *pts], cape, thick=0.12)
    for side, hand in SIDES:  # twin greatswords, one of lightning, one of iron
        with b.on("ArmD" + hand):
            x = 2.45 * side
            b.horn([(x, 1.25, -1.2), (x, 1.7, -1.25), (x, 2.3, -1.3)], 0.13, cape)
            b.spike((x - 0.55, 2.35, -1.3), (x + 0.55, 2.35, -1.3), 0.16, gold)
            b.spike((x + 0.55, 2.35, -1.3), (x - 0.55, 2.35, -1.3), 0.16, gold)
            b.spike((x, 2.35, -1.3), (x + 0.15 * side, 5.6, -1.75), 0.4, WHITE if side > 0 else iron, piece="Glow" if side > 0 else "Main", flat=0.3, broad=True, sides=4)
            if side < 0:
                b.spike((x, 2.5, -1.34), (x - 0.13, 5.1, -1.72), 0.13, WHITE, flat=0.9, sides=4, **G)

HERD = {"Pebblit": pebblit, "Hootlet": hootlet, "Bubblup": bubblup, "Tuskit": tuskit, "Clawdle": clawdle, "Gloombat": gloombat,
        "Frosthorn": frosthorn, "Emberwing": emberwing, "Stingrax": stingrax, "Grimhorn": grimhorn, "Thornmaw": thornmaw, "Ironhide": ironhide,
        "Cerbervex": cerbervex, "Tempestrix": tempestrix, "Krakenox": krakenox, "Hydravorn": hydravorn, "Obsidior": obsidior, "Nightmane": nightmane,
        "Leviathorn": leviathorn, "Seraphex": seraphex, "Anubrax": anubrax, "Voidmaw": voidmaw, "Solarion": solarion, "Ragnaroth": ragnaroth}
CUTE = {"Pebblit", "Hootlet", "Bubblup"}
SCALY = {"Pebblit", "Bubblup", "Clawdle", "Stingrax", "Thornmaw", "Ironhide", "Krakenox", "Hydravorn", "Obsidior", "Leviathorn", "Voidmaw"}
