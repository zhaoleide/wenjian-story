"""Three celestial schools cut for the 57 joint Songfeng rig.
Use Blender 4.3 headless. Each quality adds a real layer of embroidery,
changes the silhouette and sets stones in the colour of the drop.
"""

import sys
from math import sin, cos, pi, tau
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from heirlooms import build, tracery
from wardrobe import (
    GRIP,
    GRADES,
    PEARL,
    HONEY,
    GOLD,
    bead,
    stone,
    feather,
    chain,
    sashbind,
    colors,
    clamp,
    SIDES,
)
from weave import mix

# Ink, enamel, silk, metal, stone. Sun-gilt cloud, ice blade and violet lightning.
PALETTES = [
    (0xA04527, 0xFFB755, 0xFFF6CC, 0xFFD578, 0x44EDD3),
    (0x24245F, 0x8188EA, 0xE7F7FF, 0xA5E1FF, 0xA7FDFF),
    (0x132348, 0x325899, 0x72ECFF, 0xCCC6FF, 0xBC76FF),
]


def dyes(f, t):
    a, b, c, m, j = PALETTES[f - 10]
    ink, accent, lustre = GRADES[t]
    return colors(a, ink, 0.18), colors(b, accent, 0.15), colors(c, lustre, 0.09), m, j, accent


def rosette(p, center, r, tone, edge, bone, count, phase=0.0, face=1):
    x, y, z = center
    for j in range(count):
        a = tau * j / count + phase

        def petal(u, v):
            h = sin(v * pi)
            size = r * (0.1 + v * 0.97)
            s = (2 * u - 1) * (0.31 * h + 0.003) * r
            return (
                (
                    x + cos(a) * size - sin(a) * s,
                    y + sin(a) * size + cos(a) * s,
                    z + face * r * (0.32 * h - 0.13 * abs(2 * u - 1)),
                ),
                colors(tone, edge, max(v, abs(2 * u - 1) ** 4)),
                bone,
            )

        p.grid(4, 6, petal, flip=face > 0)
    bead(p, (x, y, z + 0.009 * face), 0.26 * r, edge, bone)


def blade(p, f, t):
    ink, dye, glow, m, j, flame = dyes(f, t)

    def loc(x, y, z):
        return tuple(u + v for u, v in zip(GRIP, (x, y, z)))

    def bar(path, color, depth=0.72, steps=2, n=6):
        p.strand([(*loc(x, y, z), w) for x, y, z, w in path], color, "Blade", n, steps, depth)

    bar(
        [
            (0, 0, -0.27, 0.0002),
            (0, 0, -0.212, 0.041),
            (0, 0, -0.153, 0.028),
            (0, 0, 0.15, 0.025),
            (0, 0, 0.205, 0.047),
        ],
        ink,
    )
    for i in range(11):
        z = -0.151 + i * 0.027
        bar([(0, 0, z, 0.031), (0, 0, z + 0.011, 0.032)], m if i % 3 else flame)
    bead(p, loc(0, 0, -0.211), 0.041, j, "Blade")
    length = [1.59, 1.69, 1.54][f - 10] + t * 0.075
    width = [0.067, 0.047, 0.078][f - 10] * (0.86 + t * 0.071)

    def shape(u, v, d, raise_y=0.0):
        s = u * 2 - 1
        crest = sin(v * pi)
        width0 = width * clamp((1 - v) * [6.0, 8.0, 4.6][f - 10])
        width0 *= [1 - 0.25 * v + 0.13 * sin(3 * pi * v), 1.08 - 0.12 * v, 1 + 0.22 * cos(6 * pi * v)][
            f - 10
        ]
        bend = [0.055 * crest, 0.0, 0.032 * crest * sin(5 * pi * v)][f - 10]
        height = (1.0 - abs(s)) ** 0.82 * 0.024 * clamp((1 - v) * 6)
        return loc(s * width0 + bend, d * (height + raise_y), mix(0.161, length, v))

    for d in (-1, 1):

        def forge(u, v):
            a = abs(u - 0.5) * 2.0
            base = colors(ink, glow, 0.24 + 0.39 * v + 0.27 * (u > 0.5))
            if a > 0.79:
                base = PEARL
            if a < 0.08:
                base = j
            if 0.36 < a < 0.47:
                base = m
            return shape(u, v, d), base, "Blade"

        p.grid(14, 28, forge, flip=d < 0)
        for k in [-1, 1]:
            thread = []
            for n in range(25):
                v = n / 24
                warp = [
                    0.11 * sin(tau * v * 3) * sin(pi * v),
                    0.052 * cos(tau * v * 2),
                    0.102 * (1 if n % 6 < 3 else -1),
                ][f - 10]
                thread.append(shape(0.5 + k * (0.164 + warp), 0.042 + v * 0.739, d, 0.003))
            p.line(thread, 0.0034, m, "Blade", 4)
        bead(p, loc(0, d * 0.032, 0.19), 0.041, j, "Blade")
        bead(p, loc(0, d * 0.049, 0.18), 0.032, flame, "Blade")
        for i in range(2 + t):
            z = 0.285 + i * 0.077
            bar(
                [
                    (0, d * 0.025, z, 0.001),
                    (0, d * 0.026, z + 0.033, 0.013),
                    (0, d * 0.024, z + 0.061, 0.0003),
                ],
                j,
                0.48,
                1,
            )
    for sign in (-1, 1):
        # Openwork guards, one continuous silhouette at all viewing angles.
        w = (0.164 + 0.014 * t) * sign
        if f == 10:
            bar(
                [
                    (0, 0, 0.2, 0.04),
                    (0.52 * w, 0, 0.112, 0.024),
                    (0.92 * w, 0, 0.194, 0.019),
                    (w, 0, 0.299, 0.002),
                ],
                m,
            )
            for k in range(3 + t // 2):
                bar(
                    [
                        (0, 0, 0.178, 0.023),
                        (0.47 * w, 0, 0.226, 0.034),
                        ((0.92 - 0.09 * k) * w, 0, 0.304 + 0.058 * k, 0.001),
                    ],
                    dye if k % 2 else glow,
                )
            bead(p, loc(w * 0.57, 0, 0.176), 0.025, j, "Blade")
        elif f == 11:
            bar([(0, 0, 0.216, 0.031), (w, 0, 0.122, 0.026), (w * 1.22, 0, 0.162, 0.0001)], m, 0.58, 1)
            bar(
                [
                    (w * 0.82, 0, 0.133, 0.0002),
                    (w * 0.62, 0, 0.34, 0.034),
                    (w * 0.47, 0, 0.602 + t * 0.045, 0.0003),
                ],
                glow,
                0.44,
                1,
                4,
            )
            bar([(w * 0.62, 0.012, 0.291, 0.016), (w * 0.47, 0.012, 0.616, 0.0003)], j, 0.36, 1, 4)
            bead(p, loc(w * 0.69, 0, 0.195), 0.026, flame, "Blade")
        else:
            for k in range(2):
                bar(
                    [
                        (0, 0, 0.162, 0.027),
                        (0.86 * w, 0, 0.088 + k * 0.092, 0.018),
                        (w * 0.54, 0, 0.266, 0.032),
                        (w * 1.09, 0, 0.241, 0.021),
                        (0.5 * w, 0, 0.561 + 0.091 * k, 0.0001),
                    ],
                    m if k == 0 else j,
                    0.62,
                    1,
                    5,
                )
            for i in range(t + 1):
                z = 0.55 + 0.173 * i
                bar(
                    [
                        (w * 0.68, 0, z, 0.0001),
                        (w * 0.55, 0.0, z + 0.064, 0.019),
                        (0.36 * w, 0, z + 0.108, 0.0001),
                    ],
                    glow,
                    0.56,
                    1,
                    4,
                )
    # Plaited silk knot hanging from the pommel.
    for side in [-1, 1]:
        bar(
            [
                (0, 0, -0.223, 0.009),
                (0.029 * side, 0.012, -0.292, 0.008),
                (0.0, 0.0, -0.347, 0.006),
                (0.012 * side, 0.026, -0.433, 0.001),
            ],
            flame,
        )
    bead(p, loc(0, 0, -0.347), 0.023, m, "Blade")


def ring(p, f, t):
    ink, dye, glow, m, j, flame = dyes(f, t)
    for d, k in SIDES:
        joint = "Forearm" + k
        for i in range(3 + t // 2):
            x = d * (0.371 - i * 0.012)
            y = 1.127 + i * 0.046
            z = 0.058 - 0.015 * i
            r = 0.061 + 0.007 * i
            pts = []
            for n in range(25):
                a = n * tau / 24
                pts.append(
                    (x + r * cos(a), y + 0.18 * r * d * cos(a) + 0.008 * sin(a * 4 + f), z + r * sin(a))
                )
            p.line(pts, 0.013 if i % 2 else 0.007, dye if i % 2 else m, joint, 6)
        at = (0.411 * d, 1.186, 0.118)
        tracery(p, at, 0.078, m, joint, [9, 4, 6][f - 10], 1.26, pi * 0.25 if f == 11 else 0, 0.0061)
        if f == 10:
            rosette(p, at, 0.059, dye, glow, joint, 6)
        stone(p, (at[0], at[1], 0.131), 0.75, flame, joint)
        bead(p, (0.403 * d, 1.019, 0.081), 0.018, j, "Hand" + k)
        for i in range(2 + t):
            s = i / (t + 1)
            b = (0.447 * d, 1.128, 0.072 - 0.068 * s)
            end = (
                d * (0.515 - 0.018 * s + 0.025 * sin(s * pi)),
                1.29 + 0.082 * s + 0.033 * sin(s * f),
                0.113 - 0.241 * s,
            )
            if f == 11:
                p.strand(
                    [(*b, 0.008), (0.477 * d, 1.239, 0.05 - 0.149 * s, 0.028), (*end, 0.0002)],
                    glow if i % 2 else m,
                    joint,
                    4,
                    1,
                    0.56,
                )
            elif f == 12:
                tracery(
                    p,
                    ((0.444 + 0.048 * s) * d, 1.235 + 0.149 * s, 0.055 - 0.163 * s),
                    0.047,
                    j if i % 2 else m,
                    joint,
                    4,
                    1.33,
                    s * pi * 0.5,
                )
                bead(p, end, 0.012, glow, joint)
            else:
                feather(p, b, end, 0.033, dye, glow if i % 2 else m, joint, -d * 0.013, 0.01)


def fabric(p, point, bind, d, ink, dye, glow, m, f, t, panels):
    def color(u, v):
        wave = sin(pi * u * panels + 0.93 * v)
        base = colors(ink, dye, 0.147 + 0.63 * v**0.82 + 0.126 * wave)
        # Gilt scallops, frost creases or a double thunder fret at the hem.
        line = v + 0.071 * abs(wave)
        border = 1.0 - u if u > 0.5 else u
        if border < 0.025 or 0.891 < line < 0.923:
            base = m
        elif line > 0.95:
            base = colors(glow, dye, 0.36 + 0.294 * wave)
        elif 0.059 < border < 0.103:
            base = glow
        return point(u, v), base, bind(v)

    p.grid(24, 27, color, flip=d > 0)
    for i in range(2 + t // 2):
        pts = []
        for a in range(26):
            v = a / 25.0
            u = 0.5 + 0.35 * cos(i * pi + 0.5 + v * pi * (3 + f % 3)) * (sin(pi * v)) ** 0.74
            if i >= 2:
                u = 0.5 + (1 if i == 2 else -1) * (0.34 + 0.066 * cos(v * tau * 3))
            x, y, z = point(u, v)
            pts.append((x * 1.013, y, z * 1.013))
        p.line(pts, 0.0034 if i % 2 else 0.0025, m if i % 2 else glow, bind, 4)
    for s in [0, 1]:
        p.line([point(s, i / 23) for i in range(24)], 0.004, m, bind, 4)


def jade(p, f, t):
    ink, dye, glow, m, j, flame = dyes(f, t)
    for d, k in SIDES:
        for layer in range(1 + int(t >= 2) + int(t == 4)):

            def end(u, v):
                bend = (-0.041 + 0.107 * sin(v * 5.0 + f * 0.84)) * v
                width = (0.034 + 0.024 * sin(pi * v) + 0.011 * (f == 10)) * (1.0 - layer * 0.19)
                hem = (u * 2 - 1) * width
                length = [1.067, 0.874, 0.963][f - 10] - 0.156 * layer + 0.016 * t
                flutter = sin((v * 2 + f * 0.43) * pi)
                radius = 0.136 + (0.313 + 0.067 * layer) * v + 0.097 * sin(v * pi) + bend
                x = d * (radius + hem * cos(v * 2.359))
                z = -0.031 - (0.652 + 0.064 * layer) * v + 0.09 * v * flutter + hem * sin(v * 2.359)
                y = 1.399 - length * v + 0.168 * hem + 0.121 * v * flutter
                return x, y, z

            fabric(
                p, end, lambda v: sashbind(k, v), d, ink, dye if layer != 1 else glow, glow, m, f, t, 4
            )
            x, y, z = end(0.5, 1.0)
            joint = "Sash3" + k
            tracery(p, (x, y - 0.025, z), 0.043, m, joint, 4 if f != 10 else 7, 1.49, pi * 0.25)
            stone(p, (x, y - 0.029, z), 0.661, flame, joint)
            for i in range(-1, 2):
                tip = (x + i * 0.038, y - 0.161 + abs(i) * 0.035, z - 0.052)
                p.line([(x, y - 0.047, z), tip], 0.006, j if i == 0 else m, joint, 5)
                bead(p, tip, 0.0095, glow, joint)
        # Waist chain, repoussé clasp and pendants.
        for i in range(2 + t // 2):
            chain0 = []
            for v in range(17):
                a = pi * 0.5 * v / 16
                chain0.append(
                    (
                        d * (0.209 + 0.009 * i) * sin(a),
                        1.388 - 0.038 * i - sin(a * 2) * 0.092,
                        0.181 * cos(a) + 0.013 * i,
                    )
                )
            p.line(chain0, 0.0048, m, "Hips", 4)
            for n in [4, 7, 10, 13]:
                bead(p, chain0[n], 0.011, glow, "Hips")
    center = (0, 1.363, 0.195)
    if f == 10:
        rosette(p, center, 0.083, ink, glow, "Hips", 8)
    tracery(p, center, 0.077, m, "Hips", [12, 4, 6][f - 10], 1.073, pi * 0.25, 0.008)
    stone(p, (0, 1.362, 0.206), 0.95, j, "Hips")


def shawl(p, f, t):
    ink, dye, glow, m, j, flame = dyes(f, t)
    for d, k in SIDES:

        def bind(v):
            return chain(v, (0.0, "Hips"), (0.28, "Hem1" + k), (0.87, "Hem2" + k))

        for layer in range(1 + int(t >= 2)):

            def skirt(u, v):
                a = 0.271 + 2.477 * u + 0.182 * v + 0.092 * layer
                spread = [0.235, 0.173, 0.216][f - 10] + 0.052 * layer
                r = 0.169 + 0.066 * clamp(6 * v) + 0.036 * sin(pi * v) + spread * v * v
                r += 0.019 * sin(u * pi * 10 + v * 1.77) * v + 0.011 * layer
                petal = [
                    0.078 * sin(5 * pi * u),
                    0.125 * abs(sin(4 * pi * u)),
                    0.096 * sin(7 * pi * u + 0.6 * d),
                ][f - 10]
                height = (
                    [0.796, 0.851, 0.724][f - 10]
                    + 0.031 * t
                    + petal
                    + 0.056 * sin(pi * u)
                    - 0.254 * layer
                )
                return d * r * sin(a), 1.392 - height * v, 0.868 * r * cos(a) - 0.051 * v

            fabric(
                p,
                skirt,
                bind,
                d,
                ink if not layer else dye,
                dye if not layer else glow,
                glow,
                m,
                f,
                t,
                5,
            )
        arm = "Arm" + k
        for i in range(4 + t):
            v = i / (3.0 + t)
            a = (0.141 * d, 1.833, -0.044)
            b = (
                d * (0.343 + 0.068 * sin(pi * v) + 0.011 * t),
                1.766 + 0.039 * cos(pi * v * f * 0.24) + 0.019 * t,
                0.178 - 0.43 * v,
            )
            if f == 11:
                p.strand(
                    [(*a, 0.018), (0.291 * d, 1.845, 0.098 - 0.22 * v, 0.053), (*b, 0.0001)],
                    m if i % 3 == 0 else glow if i % 2 else dye,
                    arm,
                    5,
                    1,
                    0.47,
                )
            else:
                feather(p, a, b, 0.047, ink, glow if i % 2 else dye, arm, -0.02 * d, 0.04)
        clasp = (d * 0.268, 1.786, 0.128)
        tracery(p, clasp, 0.071, m, arm, [9, 4, 6][f - 10], 1.0, pi * 0.25, 0.0061)
        if f == 10:
            rosette(p, clasp, 0.061, dye, glow, arm, 5)
        stone(p, (clasp[0], clasp[1], 0.143), 0.74, flame, arm)
        for i in range(1 + t // 2):
            start = (d * (0.275 + i * 0.023), 1.769, 0.127)
            to = (d * (0.357 + i * 0.032), 1.669 - i * 0.057, -0.065)
            p.line([start, (0.323 * d, to[1] - 0.032, 0.119), to], 0.004, m, arm, 5, 5)
            bead(p, to, 0.013, glow, arm)

        # Split stole sweeps down behind the ponytail. Short blades or
        # broken thunder motifs ornament the two long ribbons.
        def train(u, v):
            s = 2 * u - 1
            width = [0.128, 0.102, 0.108][f - 10] * (0.37 + sin(pi * 0.81 * v))
            fold = 0.032 * cos(u * pi * 4 + v * 5)
            reach = [0.914, 1.073, 0.947][f - 10] + 0.016 * t + 0.079 * cos(pi * u * 5)
            return (
                d * (0.185 + 0.244 * v + width * s + 0.087 * sin(pi * v)),
                1.766 - reach * v + 0.059 * s,
                -0.162 - 0.474 * v + fold - 0.091 * sin(pi * v),
            )

        def fasten(v):
            return chain(v, (0.0, "Chest"), (0.32, "Spine"), (0.66, "Sash1" + k), (0.97, "Sash2" + k))

        fabric(p, train, fasten, d, ink, dye, glow, m, f, t, 6)
        crest = (0.324 * d, 1.596, -0.421)
        if f == 10:
            rosette(p, crest, 0.121, dye, glow, "Spine", 8, pi * 0.13, -1)
        elif f == 11:
            for a in range(1 + t // 2):
                x = 0.351 + 0.053 * a
                p.strand(
                    [
                        (d * (x - 0.045), 1.826, -0.397, 0.0001),
                        (d * x, 1.513, -0.502, 0.032),
                        (d * (x + 0.126), 1.104 + a * 0.094, -0.62, 0.0002),
                    ],
                    glow if a % 2 == 0 else m,
                    "Spine",
                    4,
                    1,
                    0.43,
                )
        else:
            for x in range(2):
                tracery(
                    p,
                    (crest[0], crest[1], crest[2] - 0.012 * x),
                    0.121 - 0.015 * x,
                    j if x else glow,
                    "Spine",
                    6,
                    1.26,
                    pi * 0.166 * x,
                    0.0052,
                )
        stone(p, (crest[0], crest[1], crest[2] - 0.049), 0.991, j, "Spine")
        if t > 2:
            for i in range(3):
                a = (0.281 * d, 1.731, -0.184)
                b = ((0.435 + 0.043 * i) * d, 1.538 - 0.064 * i, -0.527)
                p.line(
                    [a, ((0.411 + i * 0.011) * d, 1.605 - i * 0.057, -0.218), b], 0.004, m, "Chest", 4, 5
                )
                bead(p, b, 0.014, glow, "Chest")


if __name__ == "__main__":
    for school in range(10, 13):
        build(school, [("Blade", blade), ("Ring", ring), ("Shawl", shawl), ("Jade", jade)])
