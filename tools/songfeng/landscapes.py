"""Reusable scenery for the five outer wildernesses, authored in metres."""

from math import sin, cos, tau, pi, sqrt
from random import Random
from mathutils import Matrix
from forge import (
    Carving,
    V,
    X,
    Y,
    Z,
    polar,
    BOTH,
    ORIGIN,
    STONE,
    GOLD,
    TIMBER,
    GLASS,
    LIGHT,
    GRASS,
    colors,
    shade,
)
from timbers import lantern_body, tassel

SLATE = 0x354253
BLACK = 0x281F2D
BARK = 0x4D2B2E
COPPER = 0xA96232
BRASS = 0xDF9F4F
GILT = 0xFFDE81
CREAM = 0xFCE3B6
JADE = 0x53FFE4
BLUE = 0x62D0FF
VIOLET = 0xBC81FF
RED = 0xBD3422
FIRE = 0xFF6923


def wheel(m, p, r, gauge, c=BRASS, style=GOLD, n=48):
    with m.at(p, rotation=Matrix.Rotation(pi / 2, 3, "X")):
        m.ring(ORIGIN, r, gauge, c, style, n)


def medallion(m, p, r, c=JADE):
    with m.at(p, scale=r):
        m.tube(
            [(0, 0, -0.24), (0, 0, 0.11), (0, 0, 0.22)],
            [1, 0.96, 0.78],
            [COPPER, BRASS, SLATE],
            GOLD,
            12,
            axis=X,
            smooth=False,
        )
        wheel(m, (0, 0, 0.23), 0.78, 0.043, GILT, GOLD, 24)
        for i in range(6):
            with m.at(rotation=Matrix.Rotation(pi / 3 * i, 3, "Z")):
                m.tube(
                    [(0, 0.16, 0.32), (0, 0.4, 0.4), (0, 0.71, 0.25)],
                    [0.05, (0.153, 0.123), 0.01],
                    GILT,
                    GOLD,
                    5,
                    axis=X,
                )
        m.oval((0, 0, 0.42), (0.22, 0.22, 0.17), c, LIGHT, 10, 4)


def reliquary():
    m = Carving("Reliquary")
    m.block((0, 0.244, 0), (1.08, 0.444, 0.66), 0x21605D, TIMBER, 0.065)
    for sign in BOTH:
        m.block((0, 0.23, sign * 0.335), (0.9, 0.28, 0.027), 0x15424D, TIMBER, 0.008)
        m.block((0, 0.225, sign * 0.353), (0.87, 0.023, 0.023), COPPER, GOLD)
        for side in BOTH:
            m.block((sign * 0.436, 0.061, side * 0.231), (0.152, 0.122, 0.155), COPPER, GOLD)
            m.block((sign * 0.472, 0.258, side * 0.276), (0.152, 0.418, 0.128), BRASS, GOLD, 0.018)
    for y in [0.1, 0.402, 0.456]:
        m.block((0, y, 0), (1.12, 0.051, 0.713), BRASS if y != 0.456 else GILT, GOLD, 0.018)
    for i in range(12):
        a, b = i * pi / 12, (i + 1) * pi / 12
        point = lambda x, t: (x, 0.474 + 0.284 * sin(t), 0.332 * cos(t))
        m.panel(
            [point(-0.54, a), point(0.54, a), point(0.54, b), point(-0.54, b)],
            0x25635E if i % 2 else 0x2A7167,
            TIMBER,
        )
        for side in BOTH:
            m.panel([point(0.54 * side, a), point(0.54 * side, b), (0.54 * side, 0.474, 0)], BRASS, GOLD)
    for x in [-0.513, -0.356, 0, 0.356, 0.513]:
        m.tube(
            [(x, 0.474 + 0.288 * sin(i * pi / 16), 0.334 * cos(i * pi / 16)) for i in range(17)],
            (0.041, 0.02),
            BRASS,
            GOLD,
            6,
            axis=X,
        )
    for side in BOTH:
        for j in range(4):
            m.oval((side * (0.177 + 0.069 * j), 0.226, 0.372), 0.021, GILT, GOLD, 6, 4)
        with m.at((0, 0.413, 0.379 * side), 0 if side > 0 else pi):
            medallion(m, ORIGIN, 0.157)
            tassel(m, 0, -0.109, 0.036, 0.39)
    return [m]


def stockade():
    m = Carving("WolfStockade")
    g = Random(17)
    for j in range(-10, 11):
        y = 2.04 + g.random() * 0.66 + (0.996 if j % 5 == 0 else 0)
        x = j * 0.395
        z = g.uniform(-0.06, 0.06)
        m.tube(
            [(x, -1, z), (x, y - 0.49, z), (x, y, z)],
            [0.232, 0.209, 0.018],
            [BARK, 0x5D3830, 0xDA9649],
            TIMBER,
            7,
            smooth=False,
        )
        if j % 5 == 0:
            for h in [0.59, 1.9, y - 0.5]:
                m.lathe((x, h, z), [(-0.08, 0.241), (0.08, 0.241)], COPPER, GOLD, 9)
    for y in [0.71, 1.78]:
        m.block((0, y, 0.28), (8.66, 0.173, 0.194), 0x6C4535)
        for j in range(-4, 5):
            m.oval((j * 0.99, y, 0.367), 0.061, BRASS, GOLD, 6, 4)
    for s in BOTH:
        m.tube(
            [(s * 2.59, -0.76, 1.29), (s * 3.2, 2.5, 0.4), (s * 3.36, 3.02, 0.3)],
            [0.27, 0.22, 0.013],
            [BARK, 0x764234, CREAM],
            TIMBER,
            9,
        )
        m.tube([(s * 3.95, 1.98, 0), (s * 3.95, 6.01, 0)], [0.093, 0.062], BLACK, TIMBER, 8)
        m.lathe((s * 3.95, 6.0, 0), [(0, 0.14), (0.24, 0.174), (0.61, 0.008)], BRASS, GOLD, 6)
        m.block((s * 3.95, 5.86, 0), (1.44, 0.097, 0.103), BRASS, GOLD)
        with m.at((s * 3.95, 5.8, 0)):
            for i in range(12):

                def flag(u, j):
                    t = j / 12
                    return (
                        u + 0.2 * sin(3 * t),
                        -t * 2.54 + 0.36 * abs(u) * t,
                        0.15 * sin(7 * t + u * 2),
                    )

                m.panel(
                    [flag(-0.6, i), flag(0.6, i), flag(0.6, i + 1), flag(-0.6, i + 1)],
                    RED if 1 < i < 11 else BRASS,
                    TIMBER,
                )
            medallion(m, (0.17, -1.04, 0.135), 0.386, 0xFFA852)
    return [m]


def moon_drum():
    m = Carving("MoonDrum")
    for s in BOTH:
        for a in (-1, 1):
            m.beam((s * 2.58, 0.02, 1.31 * a), (s * 2.61, 4.21, 0), 0.41, BARK)
        m.lathe(
            (s * 2.61, 0, 0),
            [(-1, 0.47), (0.31, 0.49), (0.66, 0.27), (7.12, 0.2), (7.21, 0.34), (7.94, 0.015)],
            [SLATE, SLATE, BARK, RED, BRASS, CREAM],
            TIMBER,
            9,
        )
        for h in [1.4, 3.86, 5.9, 6.6, 7.08]:
            m.ring((s * 2.61, h, 0), 0.236, 0.055, BRASS, GOLD, 12)
        m.tube(
            [(s * 2.61, 5.96, 0), (s * 3.84, 6.38, 0.3), (s * 4.48, 7.38, 0.56)],
            [0.24, 0.19, 0.014],
            [BARK, COPPER, CREAM],
            GOLD,
            8,
        )
        for j in range(4):
            p = (s * (2.96 + 0.34 * j), 5.94 + 0.213 * j, 0.14 + 0.112 * j)
            m.tube([p, V(p) - Y * (2.78 - 0.551 * j)], 0.026, BRASS, GOLD, 5)
            m.oval(V(p) - Y * (2.78 - 0.551 * j), (0.127, 0.246, 0.127), BLUE, LIGHT, 8, 5)
    m.block((0, 1.21, 0), (6.86, 0.32, 0.48), BARK)
    with m.at((0, 4.0, 0)):
        m.tube([(0, 0, z) for z in [-0.58, 0, 0.58]], [2.241, 2.48, 2.241], 0x853F2C, TIMBER, 40, axis=X)
        m.tube([(0, 0, 0.58), (0, 0, 0.613)], 2.17, 0x1A444F, GLASS, 48, axis=X)
        for r, d, c, k in [
            (2.47, 0.086, BRASS, GOLD),
            (2.53, 0.022, BLUE, LIGHT),
            (2.213, 0.122, BRASS, GOLD),
            (1.95, 0.033, GILT, GOLD),
            (1.81, 0.031, BLUE, LIGHT),
        ]:
            wheel(m, (0, 0, 0.64), r, d, c, k, 64)
        for i in range(24):
            a = i * tau / 24
            m.oval((2.226 * sin(a), 2.226 * cos(a), 0.77), 0.072, GILT, GOLD, 8, 4)
        q = [-1.98 + 3.96 * i / 36 for i in range(37)]
        m.tube(
            [(1.291 * sin(a), -0.163 - 1.27 * cos(a), 0.68) for a in q],
            [0.007 + 0.426 * (1 - (a / 1.98) ** 2) for a in q],
            BLUE,
            LIGHT,
            8,
            axis=Z,
        )
        medallion(m, (0, 0.48, 0.74), 0.625)
    return [m]


def peach():
    m = Carving("Blossom")
    g = Random(387)
    m.branch(
        [
            (0, -0.79, 0, 0.66),
            (-0.24, 1.43, 0, 0.431),
            (0.38, 3.39, -0.11, 0.35),
            (-0.19, 4.19, 0.11, 0.246),
            (0.118, 5.82, -0.11, 0.108),
            (0.27, 6.97, 0, 0.011),
        ],
        BARK,
        TIMBER,
        9,
    )
    for j in range(8):
        a = 2.399 * j
        m.branch(
            [(0, 1, 0, 0.33), (*polar(a, 0.94, 0.09), 0.19), (*polar(a, 1.89, -0.31), 0.003)],
            0x432D39,
            TIMBER,
            6,
            2,
        )
    for j in range(13):
        a = j * 2.399
        r = 4.21 - 0.204 * j
        mid = polar(a, r * 0.56, 2.76 + 0.232 * j)
        tip = polar(a + 0.172, r, 3.48 + j * 0.241)
        m.branch(
            [(0, 1.44 + 0.28 * j, 0, 0.242), (*mid, 0.173), (*tip, 0.049), (*(tip + Y * 0.682), 0.009)],
            0x563438,
            TIMBER,
            7,
            2,
        )
        for k in range(5):
            b = a + 2.392 * k
            p = tip + polar(b, g.uniform(0.41, 1.362), g.uniform(0.131, 0.969))
            m.tube([tip, tip.lerp(p, 0.67) + Y * 0.172, p], [0.079, 0.045, 0.004], BARK, TIMBER, 5)
            c = colors(0xC33E68, 0xFFD3CD, g.uniform(0.22, 0.87))
            for i in range(24):
                t = b + i * 2.449
                q = p + polar(t, g.uniform(0.04, 1.194), g.uniform(-0.311, 0.68))
                scale = g.uniform(0.19, 0.459)
                tone = colors(c, 0xFFF3EC, g.uniform(0.0, 0.64))
                for n in range(3):
                    v = t + n * tau / 3
                    d = polar(v, scale, 0.312 * sin(t + n))
                    e = polar(v + 1.571, scale * 0.776, 0.176 * cos(v * 2.0))
                    m.panel(
                        [q - d * 0.451 - e, q - d * 0.451 + e, q + d * 1.31 + e, q + d * 1.31 - e],
                        [shade(c, 0.724), c, tone, tone],
                        GRASS,
                        [(2.5, 1.0), (3.0, 1.0), (3.0, 0.0), (2.5, 0.0)],
                    )
    for s in BOTH:
        with m.at(polar(1.6 * s, 2.341, 2.811), 0, 0.63):
            lantern_body(m, 1, False)
            m.tube([(0, 0.39, 0), (0, 1.89, 0)], 0.016, BRASS, GOLD, 5)
    return [m]


def moon_bridge():
    m = Carving("MoonBridge")

    def y(x):
        return sqrt(max(0, 18**2 - x * x)) - 13.09

    for j in range(-12, 12):
        for s in BOTH:
            p, q = j, j + 0.995
            m.panel(
                [(p, y(p), 2 * s), (q, y(q), 2 * s), (q, y(q) - 1.247, 2 * s), (p, y(p) - 1.247, 2 * s)],
                0x6B6D7E,
                STONE,
            )
            m.beam((p, y(p) - 0.08, s * 2.06), (q, y(q) - 0.08, s * 2.06), 0.17, RED)
            for h in [0.39, 1.29]:
                m.beam((p, y(p) + h, 1.948 * s), (q, y(q) + h, 1.948 * s), 0.127, RED)
            for t in [0, 0.41, 0.63]:
                x = p + t
                d = 0.127 if t else 0.282
                m.block((x, y(x) + 0.715, s * 1.943), (d, 1.64 if not t else 1.047, d), RED)
                if t == 0:
                    m.lathe(
                        (x, y(x) + 1.49, 1.943 * s),
                        [(0, 0.11), (0.104, 0.202), (0.29, 0.139), (0.36, 0.0)],
                        BRASS,
                        GOLD,
                        8,
                    )
            if j % 4 == 0:
                with m.at((p, y(p) + 2.17, 1.943 * s), 0, 0.86):
                    lantern_body(m, 1, False)
        m.panel([(p, y(p), 2), (q, y(q), 2), (q, y(q), -2), (p, y(p), -2)], 0x997D67, STONE)
        m.panel(
            [(p, y(p) - 1.247, 2), (q, y(q) - 1.247, 2), (q, y(q) - 1.247, -2), (p, y(p) - 1.247, -2)],
            SLATE,
            STONE,
        )
    for s in BOTH:
        m.block((s * 11.24, -0.84, 0), (2.1, 3.74, 4.46), SLATE, STONE, 0.142)
    return [m]


def storm_mast():
    m = Carving("StormMast")
    m.lathe(
        ORIGIN,
        [
            (-1.64, 1.9),
            (0.19, 1.9),
            (0.32, 1.58),
            (0.65, 1.58),
            (0.78, 1.237),
            (1.219, 1.05),
            (8.47, 0.611),
            (9.46, 1.25),
            (9.81, 1.231),
            (10.16, 0.79),
        ],
        SLATE,
        STONE,
        8,
        smooth=False,
    )
    for h, r in [
        (0.33, 1.57),
        (0.67, 1.53),
        (1.28, 1.03),
        (2.78, 0.97),
        (7.81, 0.664),
        (9.26, 1.26),
        (9.71, 1.24),
    ]:
        m.ring((0, h, 0), r, 0.092, BRASS, GOLD, 16)
        m.ring((0, h + 0.16, 0), r * 0.96, 0.045, VIOLET, LIGHT, 16)
    for i in range(8):
        a = tau * i / 8
        with m.at(ORIGIN, a):
            m.tube([(0, 1.26, 1.041), (0, 7.74, 0.638)], [0.043, 0.039], VIOLET, LIGHT, 5)
            m.tube(
                [(0, 1.37, 1.04), (0, 2.33, 1.312), (0, 3.71, 0.931)],
                [0.212, 0.261, 0.024],
                BRASS,
                GOLD,
                5,
            )
            m.branch(
                [
                    (0, 8.39, 0.62, 0.117),
                    (0, 9.23, 1.57, 0.196),
                    (0, 10.76, 1.583, 0.136),
                    (0, 11.72, 1.033, 0.007),
                ],
                BRASS,
                GOLD,
                6,
                2,
            )
            if i % 2 == 0:
                medallion(m, (0, 5.07, 0.763), 0.474, VIOLET)
    m.oval((0, 10.68, 0), 0.914, VIOLET, LIGHT, 18, 10)
    m.lathe((0, 10.79, 0), [(0, 0.477), (1.19, 0.25), (2.7, 0.014)], GILT, GOLD, 6)
    return [m]


def fir():
    m = Carving("FrostFir")
    g = Random(754)
    m.lathe(ORIGIN, [(-0.841, 0.521), (0.43, 0.376), (4.69, 0.238), (9.35, 0.051)], 0x3C3545, TIMBER, 9)
    for i in range(65):
        a = i * 2.39897
        y = 1.241 + i * 0.121
        r = (2.893 - i * 0.037) * g.uniform(0.71, 1.081)
        with m.at((0, y, 0), a):
            m.tube(
                [(0, 0, 0), (0, -0.17, r * 0.41), (0, 0.117, r * 0.95)],
                [0.077, 0.041, 0.013],
                0x3C3947,
                TIMBER,
                4,
            )
            for j in range(-4, 5):
                t = abs(j) / 5
                p = Z * (r * (0.079 + 0.712 * t)) - Y * 0.138
                tip = V(
                    (
                        (1 if j > 0 else -1) * r * 0.316 * (1.0 - 0.643 * t) if j else 0,
                        0.071 + g.random() * 0.295,
                        r * (0.74 + 0.261 * t) if j else r * 1.138,
                    )
                )
                breadth = r * 0.192
                tip.y += 0.18
                c = colors(0x173C4D, 0x337077, g.random())
                snow = colors(0xA6CEDF, 0xECF7FC, g.random())
                for off, tint, volume, span in [(0, c, 1.0, 1.0), (0.106, snow, 0.84, 0.961)]:
                    q = p.lerp(tip, 0.537) + Y * (off + 0.063)
                    v = p.lerp(tip, span) + Y * off
                    m.tube(
                        [p + Y * off, q, v],
                        [0.043, (breadth * volume, 0.12), 0.017],
                        [shade(tint, 0.59), tint, tint],
                        STONE if off else TIMBER,
                        4,
                        axis=X,
                        smooth=False,
                    )
    return [m]


def facets(m, base, h, r, c, tip, tilt, offset):
    """Cut hexagonal crystals. The narrow bevels catch rim light at night."""
    with m.at(base, offset):
        p = V((0, h, tilt * h))
        m.tube(
            [ORIGIN, p * 0.311, p * 0.761, p],
            [r * 0.84, r, r * 0.782, 0.005],
            [shade(c, 0.47), c, tip, 0xEBFFFC],
            GLASS,
            6,
            axis=X,
            smooth=False,
        )
        for j in range(0, 6, 2):
            a = pi * j / 3 + pi / 2
            m.tube(
                [polar(a, r * 0.86), p * 0.31 + polar(a, r), p * 0.76 + polar(a, r * 0.81), p],
                [0.014, 0.024, 0.013, 0.001],
                tip,
                LIGHT,
                4,
            )


def ice():
    m = Carving("GlassIce")
    g = Random(331)
    for i in range(12):
        a = i * 2.36
        r = i * 0.141
        facets(
            m,
            polar(a, r, -0.87),
            6.18 - 0.309 * i + g.uniform(-0.45, 0.49),
            0.923 - i * 0.047,
            0x185D92,
            0x86EFF9,
            0.091 + 0.033 * i,
            a,
        )
    return [m]


def crag():
    m = Carving("CinderCrag")
    g = Random(721)
    for i in range(13):
        a = i * 2.4
        r = 0.48 * sqrt(i)
        h = 6.52 - 0.361 * i + g.uniform(-0.53, 0.92)
        q = 0.579 - i * 0.012
        p = polar(a, r, -1.0)
        v = polar(a, 0.162 * r, h)
        c = colors(0x261D28, 0x734242, g.random())
        m.tube(
            [p, p + v * 0.743, p + v * 0.942, p + v],
            [q * 1.49, q * 1.02, q, 0.813 * q],
            [BLACK, c, c, shade(c, 1.55)],
            STONE,
            6,
            axis=X,
            smooth=False,
            angle=a,
        )
        if i % 3 == 2:
            m.tube(
                [p + v * 0.314, p + v * 0.774, p + v * 1.131],
                [q * 0.41, q * 0.397, 0.017],
                [RED, FIRE, 0xFFE06B],
                LIGHT,
                5,
            )
        if i > 5:
            line = [
                p + v * (j * 0.187) + polar(a + 0.177 * sin(j * 4), q * (1.48 - 0.111 * j))
                for j in range(6)
            ]
            m.tube(line, [0.087, 0.094, 0.038, 0.065, 0.039, 0.004], FIRE, LIGHT, 4)
    return [m]


def crucible():
    m = Carving("Crucible")
    m.lathe(
        ORIGIN,
        [
            (-2.86, 3.19),
            (0.31, 3.213),
            (1.11, 2.37),
            (1.73, 2.29),
            (2.09, 2.9),
            (2.41, 2.86),
            (3.03, 2.481),
            (5.49, 2.86),
            (5.96, 3.73),
            (6.38, 3.97),
            (6.52, 3.86),
        ],
        SLATE,
        STONE,
        16,
        smooth=False,
    )
    for h, r in [
        (0.41, 3.191),
        (1.6, 2.44),
        (2.11, 2.79),
        (2.41, 2.78),
        (5.46, 2.87),
        (6.17, 3.94),
        (6.49, 3.87),
    ]:
        m.ring((0, h, 0), r, 0.154, BRASS, GOLD, 32)
    m.lathe((0, 6.51, 0), [(0, 3.614), (0.19, 3.21), (0.316, 2.314)], FIRE, LIGHT, 24)
    for i in range(12):
        a = i * tau / 12
        with m.at(ORIGIN, a):
            m.block((0, 3.851, 2.613), (0.241, 3.07, 0.381), COPPER, GOLD)
            medallion(m, (0, 4.319, 2.771), 0.48, FIRE)
            m.branch(
                [
                    (0, 5.224, 2.41, 0.28),
                    (0, 5.926, 4.02, 0.531),
                    (0, 7.33, 4.483, 0.492),
                    (0, 8.97, 3.71, 0.013),
                ],
                BRASS,
                GOLD,
                6,
                2,
            )
            m.tube(
                [
                    (0, 6.46, 1.7),
                    (0.19, 7.412, 1.47),
                    (-0.51, 8.62, 0.93),
                    (0.04, 9.481 + 0.83 * cos(i * 4), 0.98),
                ],
                [0.85, 0.631, 0.403, 0.009],
                [0xFFDC43, FIRE, 0xED3B0D, 0xA51619],
                LIGHT,
                7,
            )
    for s in BOTH:
        with m.at((s * 4.28, 7.45, 0), s * pi / 2):
            wheel(m, ORIGIN, 1.29, 0.216)
    return [m]
