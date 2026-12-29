"""Town houses, tea awnings, waystones and the suspended arena."""

from math import cos, sin, tau, pi
from random import Random
from forge import (
    Carving,
    V,
    Matrix,
    X,
    Y,
    Z,
    BOTH,
    ORIGIN,
    TIMBER,
    TILE,
    LIGHT,
    STONE,
    GOLD,
    SILK,
    SCREEN,
    GLASS,
    polar,
    colors,
    shade,
    mix,
)
from timbers import (
    lantern_body,
    roof,
    lattice,
    tassel,
    COAL,
    BARK,
    RED,
    SKY,
    LAPIS,
    JADE,
    HEART,
    GREEN,
)
from terrace import GILT, BRONZE, EDGE, PEARL, PALE, SLATE, TEAL, DEEP, DARK

PLASTER = 0xECDBC2


def balcony(m, z, height, width):
    for h in [0.09, 0.67, 0.79]:
        m.block((0, height + h, z), (width, 0.067, 0.095), HEART, TIMBER, 0)
    for j in range(15):
        x = width * (j / 14 - 0.5)
        m.block((x, height + 0.423, z), (0.081, 0.779, 0.081), RED, TIMBER, 0)
        if j % 7 == 0:
            m.lathe(
                (x, height + 0.796, z),
                [(0, 0.092), (0.059, 0.085), (0.158, 0.065), (0.192, 0.012)],
                GILT,
                GOLD,
                7,
            )


def dwelling():
    m = Carving("House")
    m.block((0, 0.138, 0), (7.19, 0.376, 5.23), SLATE, STONE, 0.065)
    m.block((0, 3.107, 0), (6.577, 5.596, 4.485), PLASTER, STONE)
    m.block((0, 1.37, 0), (6.62, 2.18, 4.56), BARK, TIMBER)
    for side in BOTH:
        with m.at((0, 0, side * 2.281), pi if side < 0 else 0):
            for h in [0.45, 2.84, 3.27, 4.0, 5.49, 5.793]:
                m.block((0, h, 0.031), (7.016, 0.157, 0.206), HEART, TIMBER, 0.011)
            for x in [-3.254, -1.171, 1.171, 3.254]:
                m.block((x, 3.084, 0.061), (0.209, 5.881, 0.207), HEART, TIMBER)
                m.lathe((x, 0.25, 0.061), [(0, 0.21), (0.31, 0.21), (0.38, 0.163)], 0xA49C8F, STONE, 8)
            for k in [-1, 0, 1]:
                m.block((k * 2.147, 4.764, 0.05), (1.593, 1.284, 0.127), 0xEBBF96, SCREEN, 0.0)
                if k != 0:
                    lattice(m, (k * 2.147, 1.859, 0.162), 1.52, 1.406, 4)
            for s in BOTH:
                m.block((0.455 * s, 1.591, 0.104), (0.873, 2.458, 0.157), RED, TIMBER)
                m.block((s * 0.461, 1.981, 0.19), (0.663, 1.155, 0.056), GILT, SCREEN, 0.0)
                m.block((s * 0.449, 0.878, 0.185), (0.663, 0.67, 0.051), BARK, TIMBER, 0)
                m.oval((s * 0.133, 1.241, 0.231), 0.073, EDGE, GOLD, 8, 4)
            for j in range(3):
                m.block(
                    (0, 0.238 - 0.107 * j, 0.508 + j * 0.322),
                    (2.151 + j * 0.22, 0.167, 0.39),
                    PALE,
                    STONE,
                    0.019,
                )
            m.block((0, 3.018, 0.273), (7.873, 0.255, 1.567), TEAL, TILE, 0.016)
            m.block((0, 3.151, 1.061), (7.948, 0.096, 0.123), 0xA68A62, GOLD)
            balcony(m, 0.893, 3.18, 7.343)
            for s in BOTH:
                with m.at((s * 2.837, 2.46, 0.743)):
                    lantern_body(m, 0.653, False)
                m.tube([(s * 2.837, 2.671, 0.743), (s * 2.837, 3.218, 0.743)], 0.024, GILT, GOLD, 5)
                m.beam((s * 3.106, 2.268, 0.039), (s * 3.106, 3.047, 0.852), 0.135, RED, TIMBER)
        with m.at((side * 3.289, 0, 0), side * pi / 2):
            for h in [0.471, 2.986, 3.247, 5.66]:
                m.block((0, h, 0.0), (4.91, 0.167, 0.187), HEART, TIMBER, 0.0)
            for h in [1.826, 4.749]:
                m.block((0, h, 0.018), (2.427, 1.206, 0.139), PEARL, SCREEN, 0.0)
                for x in [-1.3, 1.3]:
                    m.block((x, h, 0.094), (0.116, 1.374, 0.129), BARK, TIMBER, 0.0)
    roof(m, (0, 5.963, 0), 4.531, 3.752, 1.81, 2.013, 0.68, False, True)
    return [m]


def canopy(m, blues):
    for s in BOTH:
        for j in BOTH:
            m.lathe(
                (s * 1.741, -0.09, j * 0.851),
                [(0, 0.071), (2.62, 0.061), (2.709, 0.041)],
                HEART,
                TIMBER,
                7,
            )
        m.beam((-1.963, 2.584, s * 0.857), (1.963, 2.584, s * 0.857), 0.104, RED)
        m.beam((s * 1.742, 2.54, -1.034), (s * 1.742, 2.54, 1.034), 0.092, BARK)
        with m.at((s * 1.708, 2.016, 1.074)):
            lantern_body(m, 0.743, False)
    for j in range(8):
        x = -2.0 + j * 0.5
        c = blues[2] if j in [1, 6] else blues[j % 2]
        m.patch(
            3,
            9,
            lambda u, v: (
                x + 0.503 * u,
                2.638 + 0.429 * sin(pi * v) - 0.176 * v - 0.038 * sin(pi * u),
                2.62 * v - 1.34,
            ),
            c,
            TILE,
            flip=True,
        )
        m.patch(
            6,
            1,
            lambda u, v: (x + 0.503 * u, 2.47 - v * (0.187 + 0.123 * sin(u * pi)), 1.28 + 0.022 * v),
            c,
            TILE,
        )
        m.tube(
            [(x + 0.062, 2.274, 1.29), (x + 0.243, 2.198, 1.29), (x + 0.441, 2.274, 1.29)],
            0.017,
            EDGE,
            GOLD,
            4,
        )


def market(porcelain):
    m = Carving("Dyehouse" if porcelain else "Fruits")
    blues = [0x2A7277, 0x2A767F, 0xE9C891] if porcelain else [0xCC5532, 0xB93529, 0xFFCA70]
    rng = Random(812)
    canopy(m, blues)
    m.block((0, 0.487, 0), (3.236, 0.918, 1.491), BARK, TIMBER)
    m.block((0, 0.911, 0), (3.409, 0.113, 1.638), TEAL if porcelain else RED, TIMBER)
    for i in range(11):
        m.block((-1.498 + 0.3 * i, 0.482, 0.772), (0.283, 0.603, 0.061), 0x945339, TIMBER, 0.008)
    if not porcelain:
        for j in range(3):
            x = (j - 1) * 1.059
            m.block((x, 0.993, 0.086), (0.991, 0.119, 1.109), 0xD39559, TIMBER)
            for a in range(4):
                for b in range(3):
                    size = rng.uniform(0.09, 0.157)
                    pos = (
                        x + b * 0.282 - 0.284 + rng.uniform(-0.034, 0.034),
                        1.11 + 0.035 * sin(b + a),
                        a * 0.276 - 0.418,
                    )
                    m.oval(pos, size, [0xF8BC3E, 0xBF2631, 0x90C04A][j], TILE, 7, 4)
                    m.oval(V(pos) + Y * size + X * 0.026, (0.078, 0.024, 0.051), 0x5C8736, TILE, 5, 3)
    else:
        for i in range(8):
            p = (-1.252 + 0.797 * (i // 2), 0.961, (i % 2 - 0.5) * 0.686)
            with m.at(p, 0, rng.uniform(0.684, 1.18)):
                m.lathe(
                    ORIGIN,
                    [
                        (0, 0.163),
                        (0.047, 0.136),
                        (0.291, 0.252),
                        (0.464, 0.183),
                        (0.52, 0.087),
                        (0.701, 0.073),
                        (0.762, 0.124),
                        (0.793, 0.108),
                        (0.77, 0.084),
                        (0.631, 0.061),
                    ],
                    0xCEF0DD,
                    TILE,
                    14,
                )
                for h, r in [(0.16, 0.191), (0.217, 0.227), (0.458, 0.187), (0.745, 0.113)]:
                    m.ring((0, h, 0), r, 0.02, 0x134872, TILE, 13, 4)
    return [m]


def fruits():
    return market(False)


def ceramics():
    return market(True)


def stone():
    m = Carving("Stele")
    for j, (w, h) in enumerate([(2.74, 0.327), (2.412, 0.223), (2.224, 0.14)]):
        m.block(
            (0, 0.141 + j * 0.221, 0),
            (w, h, w * 0.601),
            [SLATE, DARK, GILT][j],
            STONE if j < 2 else GOLD,
            0.027,
        )
    m.lathe(
        ORIGIN,
        [(0.63, (1.071, 0.64)), (1.09, (0.82, 0.436)), (3.775, (0.69, 0.318)), (4.26, (0.045, 0.027))],
        DEEP,
        STONE,
        8,
        smooth=False,
    )
    for sign in BOTH:
        with m.at(ORIGIN, pi if sign < 0 else 0):
            m.block((0, 2.337, 0.39), (0.771, 2.45, 0.107), 0x136870, GLASS, 0.036)
            for k in BOTH:
                m.beam((k * 0.421, 1.108, 0.427), (k * 0.421, 3.563, 0.427), 0.061, EDGE, GOLD)
                m.branch(
                    [
                        (k * 0.917, 0.642, 0.23, 0.113),
                        (k * 0.473, 1.76, 0.38, 0.078),
                        (k * 0.831, 2.86, 0.342, 0.086),
                        (k * 0.479, 3.719, 0.36, 0.019),
                    ],
                    GILT,
                    GOLD,
                    7,
                    4,
                )
            for j in range(3):
                with m.at((0, 1.537 + 0.799 * j, 0.476)):
                    for s in BOTH:
                        m.tube(
                            [(0, -0.336, 0), (0.19 * s, 0.032, 0), (0, 0.345, 0)], 0.016, GREEN, LIGHT, 5
                        )
                        m.tube(
                            [(0.27 * s, -0.039, 0), (0.061 * s, 0.113, 0), (0, 0.016, 0)],
                            0.013,
                            EDGE,
                            GOLD,
                            4,
                        )
                    m.oval(ORIGIN, (0.071, 0.108, 0.037), 0xA9FFDF, LIGHT, 9, 5)
    with m.at((0, 4.066, 0), rotation=Matrix.Rotation(pi / 2, 3, "X")):
        m.ring(ORIGIN, 0.619, 0.037, GILT, GOLD)
        m.ring(ORIGIN, 0.57, 0.013, 0x55E5DB, LIGHT)
        m.oval(ORIGIN, (0.192, 0.164, 0.286), GREEN, LIGHT)
    return [m]


def needle():
    m = Carving("SwordPillar")
    for i in range(4):
        m.lathe(
            (0, 0.48 * i, 0),
            [(0, 1.696 - 0.162 * i), (0.372, 1.392 - 0.158 * i), (0.452, 1.448 - 0.162 * i)],
            DEEP if i % 2 == 0 else SLATE,
            STONE,
            8,
            smooth=False,
        )
        m.ring((0, 0.48 * i + 0.452, 0), 1.435 - 0.16 * i, 0.044, GILT, GOLD, 8, 5)
    m.lathe(
        ORIGIN,
        [(1.787, (0.586, 0.357)), (8.632, (0.927, 0.328)), (9.138, (0.832, 0.39))],
        0x326484,
        GLASS,
        6,
        smooth=False,
    )
    for k in BOTH:
        m.branch(
            [
                (k * 0.624, 1.822, 0, 0.092),
                (k * 0.718, 6.238, 0, 0.117),
                (k * 0.918, 8.613, 0, 0.126),
                (k * 1.172, 9.537, 0, 0.016),
            ],
            GILT,
            GOLD,
        )
        m.tube([(0, 1.917, k * 0.333), (0, 8.463, k * 0.375)], 0.043, 0x6DDCFF, LIGHT)
        m.branch(
            [(0, 8.819, 0, 0.282), (k * 1.352, 8.498, 0, 0.192), (k * 2.362, 9.711, 0, 0.019)],
            0xFFC66F,
            GOLD,
            7,
            5,
        )
        m.branch(
            [
                (0, 8.794, k * 0.2, 0.061),
                (k * 1.316, 8.774, k * 0.2, 0.058),
                (k * 2.332, 9.721, k * 0.2, 0.009),
            ],
            GREEN,
            LIGHT,
        )
        tassel(m, k * 1.454, 8.492, 0, 1.5)
    m.lathe(
        ORIGIN,
        [(9.0, 0.43), (9.461, 0.197), (11.526, 0.264), (11.84, 0.167), (12.341, 0.025)],
        GILT,
        GOLD,
        10,
    )
    for j in range(9):
        m.ring((0, 9.61 + 0.191 * j, 0), 0.256, 0.046, TEAL, TILE, 9)
    return [m]
