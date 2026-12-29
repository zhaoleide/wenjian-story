"""Stonework, masks, thunder emblems and the opposing dragons of the last shrine."""

from math import pi, sin, cos, tau
from random import Random
from mathutils import Matrix
from forge import (
    Carving,
    V,
    X,
    Y,
    Z,
    ORIGIN,
    BOTH,
    STONE,
    GOLD,
    TIMBER,
    LIGHT,
    GLASS,
    polar,
    shade,
    colors,
)
from terrace import slab, star
from timbers import roof, column, tassel, lantern_body
from landscapes import (
    wheel,
    medallion,
    BLUE,
    BRASS,
    GILT,
    CREAM,
    SLATE,
    RED,
    COPPER,
    JADE,
    FIRE,
    VIOLET,
    BLACK,
    BARK,
)


def dais():
    # The central tiles are drawn by the inlay shader. Keep the actual paving at Y=0.
    m = Carving("Dais")
    m.lathe(
        ORIGIN,
        [
            (-9.0, 8.0),
            (-5.0, 13.0),
            (-3.53, 14.4),
            (-2.64, 14.38),
            (-2.18, 16.24),
            (-1.237, 16.24),
            (-0.963, 17.1),
            (-0.076, 17.1),
            (-0.045, 16.97),
        ],
        0x384155,
        STONE,
        72,
        smooth=False,
    )
    for y, r in [(-3.39, 14.4), (-2.07, 16.31), (-1.35, 16.33), (-0.918, 17.1), (-0.36, 17.13)]:
        m.ring((0, y, 0), r, 0.094, BRASS, GOLD, 96)
    for i in range(48):
        a = tau * i / 48
        slab(m, a, a + tau / 48, 15.67, 17.31, 0.0, 0x717981 if i % 2 else 0x65707F, n=3, depth=0.36)
        with m.at(ORIGIN, a):
            star(m, (0, 0.011, 16.51), 0.71 if i % 3 else 1.18)
            m.block((0, -0.67, 17.14), (0.682, 0.35, 0.24), COPPER, GOLD, 0.06)
            if i % 2:
                continue
            m.lathe(
                (0, -1.89, 16.26),
                [(-0.931, 0.019), (-0.49, 0.364), (0.341, 0.31), (0.52, 0.11)],
                BRASS,
                GOLD,
                6,
            )
            m.oval((0, -1.941, 16.546), (0.142, 0.274, 0.117), JADE, LIGHT, 6, 4)
            for s in BOTH:
                m.beam((s * 1.44, -0.61, 17.148), (s * 0.123, -1.98, 16.412), 0.152, COPPER, GOLD)
    for r in [15.79, 16.06, 17.09]:
        m.ring((0, 0.012, 0), r, 0.03, GILT, GOLD, 192, 4)
    return [m]


def vixen_arch():
    m = Carving("VixenArch")
    for s in BOTH:
        column(m, s * 3.614, 0, 7.84, 0.416)
        column(m, s * 6.2, 0, 5.937, 0.296, True)
        m.block((s * 4.911, 5.539, 0), (3.72, 0.317, 0.416), BARK, TIMBER)
        roof(m, (s * 5.357, 6.0, 0), 2.684, 1.882, 1.079, 1.397, 0.536, False)
        with m.at((s * 4.794, 4.3, 0.067), 0, 1.744):
            lantern_body(m)
            m.tube([(0, 0.431, 0), (0, 0.75, 0)], 0.026, COPPER, GOLD, 6)
    for h, w, d, c in [
        (5.14, 9.96, 0.317, RED),
        (5.479, 10.08, 0.119, BRASS),
        (6.81, 9.126, 0.714, 0x76322A),
        (7.31, 9.61, 0.236, RED),
    ]:
        m.block((0, h, 0), (w, d, 0.618), c, TIMBER, 0.062)
    roof(m, (0, 7.92, 0), 5.521, 3.12, 2.01, 2.816, 0.987, True)
    with m.at((0, 5.967, 1.227)):
        wheel(m, ORIGIN, 2.246, 0.142, BRASS)
        wheel(m, ORIGIN, 2.071, 0.046, FIRE, LIGHT)
        m.lathe(
            (0, 0, 0),
            [
                (-1.72, (0.083, 0.096)),
                (-1.43, (0.357, 0.414)),
                (-0.645, (1.184, 0.704)),
                (0.39, (1.497, 0.836)),
                (0.841, (1.246, 0.526)),
                (1.36, (0.682, 0.34)),
                (1.47, (0.216, 0.211)),
            ],
            CREAM,
            STONE,
            22,
        )
        for s in BOTH:
            m.tube(
                [(s * 0.684, 0.621, 0.0), (s * 1.36, 1.618, 0.014), (s * 1.723, 2.48, 0.19)],
                [0.669, 0.425, 0.017],
                [CREAM, CREAM, RED],
                STONE,
                9,
            )
            m.tube(
                [(s * 0.951, 0.711, 0.546), (s * 1.33, 1.46, 0.46), (s * 1.66, 2.324, 0.26)],
                [0.101, 0.241, 0.016],
                RED,
                TIMBER,
                6,
            )
            for i in range(3):
                m.tube(
                    [
                        (s * 0.362, -0.354 * i, 0.836),
                        (s * 0.766, -0.287 * i + 0.024, 0.819),
                        (s * 1.491, 0.487 - i * 0.274, 0.374),
                    ],
                    [0.041, (0.14, 0.096), 0.014],
                    BLACK if not i else RED,
                    TIMBER,
                    5,
                )
            m.oval((s * 0.678, 0.011, 0.916), (0.116, 0.09, 0.062), FIRE, LIGHT, 9, 6)
            tassel(m, s * 1.51, -0.49, 0, 2.13)
        m.oval((0, -1.311, 0.482), (0.216, 0.091, 0.159), BLACK, GOLD, 9, 4)
        medallion(m, (0, 0.779, 0.646), 0.411, FIRE)
    return [m]


def soul_light():
    m = Carving("SoulLight")
    m.lathe(
        ORIGIN,
        [
            (-1.42, 1.043),
            (0.247, 1.014),
            (0.32, 0.847),
            (0.61, 0.826),
            (0.77, 0.546),
            (2.952, 0.482),
            (3.293, 0.962),
            (3.521, 0.98),
            (3.85, 0.54),
        ],
        0x4C575D,
        STONE,
        8,
        smooth=False,
    )
    for h, r in [
        (0.236, 1.02),
        (0.682, 0.71),
        (1.116, 0.52),
        (2.681, 0.524),
        (3.263, 0.992),
        (3.46, 1.0),
    ]:
        m.ring((0, h, 0), r, 0.048, BRASS, GOLD, 8)
    for j in range(8):
        with m.at(ORIGIN, j * pi / 4):
            m.tube(
                [(0, 3.36, 0.8), (0, 3.78, 1.174), (0, 4.56, 0.917)],
                [0.11, 0.234, 0.013],
                [COPPER, BRASS, 0xAFE7DE],
                GOLD,
                6,
            )
            m.tube(
                [(0, 1.127, 0.53), (0, 1.891, 0.591), (0, 2.639, 0.498)],
                [0.007, 0.088, 0.007],
                JADE,
                LIGHT,
                5,
            )
    m.branch(
        [
            (0, 3.632, 0, 0.224),
            (0.09, 4.018, 0, 0.536),
            (-0.161, 4.669, 0, 0.326),
            (0.187, 5.32, 0.167, 0.163),
            (0.011, 5.79, 0.0, 0.009),
        ],
        JADE,
        LIGHT,
        12,
        2,
    )
    return [m]


def grave_arch():
    m = Carving("GraveArch")
    for i in range(5):
        m.block(
            (0, 0.206 * i - 0.19, 0), (16.7 - 0.844 * i, 0.49, 9.0 - i * 0.763), 0x495761, STONE, 0.136
        )
    m.block((0, 5.14, -0.169), (11.77, 9.42, 4.171), SLATE, STONE, 0.293)
    for side in BOTH:
        m.block((2.039 * side, 4.652, 2.0), (3.986, 7.698, 0.624), 0x213136, STONE, 0.091)
        for k in range(3):
            x = side * (4.416 + k * 1.36)
            y = 9.933 - k * 1.17
            m.block((x, y * 0.5, 0.141), (1.31, y, 5.288), 0x4A555B, STONE, 0.083)
            m.block((x, y, 0.0), (1.473, 0.399, 5.918), 0x899085, STONE, 0.056)
            m.block((x, y - 0.538, 0.194), (1.362, 0.204, 5.36), COPPER, GOLD)
            m.block((x, y * 0.57, 2.807), (0.146, y * 0.56, 0.041), JADE, LIGHT)
            medallion(m, (x, y * 0.56, 2.911), 0.598 if k else 0.821)
        for i in range(4):
            for j in range(5):
                m.oval((side * (0.446 + i * 1.019), 1.51 + j * 1.48, 2.319), 0.144, BRASS, GOLD, 8, 4)
    for i in range(4):
        m.block(
            (0, 9.482 + i * 0.336, 0),
            (10.38 + i, 0.337, 5.647 + i * 0.34),
            0x58696D if i != 2 else COPPER,
            STONE,
            0.054,
        )
    roof(m, (0, 10.879, 0), 8.341, 4.216, 3.143, 4.222, 0.843, False)
    for i in range(3):
        wheel(
            m,
            (0, 4.931, 2.564),
            3.127 - 0.293 * i,
            0.127 if i != 1 else 0.056,
            BRASS if i != 1 else JADE,
            GOLD if i != 1 else LIGHT,
        )
    medallion(m, (0, 4.931, 2.638), 1.49)
    for i in range(14):
        a = i * tau / 14
        with m.at((0, 4.931, 2.69), rotation=Matrix.Rotation(a, 3, "Z")):
            m.block((0, 2.1, 0), (0.082, 0.703, 0.16), GILT, GOLD)
    return [m]


def thunder_drum():
    m = Carving("StormWheel")
    for s in BOTH:
        with m.at((s * 5.37, 0, 0)):
            m.lathe(
                ORIGIN,
                [
                    (-2, 1.354),
                    (0.33, 1.641),
                    (0.611, 1.383),
                    (1.27, 1.131),
                    (1.73, 0.763),
                    (9.41, 0.613),
                    (10.051, 1.233),
                    (10.46, 1.111),
                    (12.01, 0.007),
                ],
                SLATE,
                STONE,
                8,
                smooth=False,
            )
            for y, r in [(0.48, 1.49), (1.291, 1.15), (2.17, 0.769), (9.076, 0.661), (10.29, 1.233)]:
                m.ring((0, y, 0), r, 0.16, BRASS, GOLD, 8)
        m.beam((s * 5.4, 1.91, 0), (s * 0.49, 6.77, 0), 0.47, COPPER, GOLD)
        m.branch(
            [
                (s * 5.4, 7.74, 0, 0.296),
                (s * 5.2, 10.92, 0, 0.211),
                (s * 3.64, 13.763, 0, 0.157),
                (s * 1.18, 14.04, 0.2, 0.01),
            ],
            BRASS,
            GOLD,
            8,
        )
    m.block((0, 5.814, 0), (13.876, 0.741, 0.832), COPPER, GOLD)
    with m.at((0, 6.683, 0.339)):
        for r, w, c, style in [
            (5.11, 0.083, VIOLET, LIGHT),
            (5.33, 0.189, BRASS, GOLD),
            (4.879, 0.293, COPPER, GOLD),
            (3.706, 0.147, GILT, GOLD),
            (2.886, 0.097, VIOLET, LIGHT),
        ]:
            wheel(m, (0, 0, 0.216), r, w, c, style, 64)
        for j in range(8):
            with m.at(rotation=Matrix.Rotation(j * pi / 4, 3, "Z")):
                m.block((0, 2.68, 0.338), (0.269, 4.77, 0.263), BRASS, GOLD)
                m.tube(
                    [(0, 3.827, -0.91), (0, 3.827, 0.038), (0, 3.827, 1.491)],
                    [1.08, 1.247, 1.08],
                    0x712037,
                    TIMBER,
                    22,
                )
                m.tube([(0, 3.827, 1.493), (0, 3.827, 1.642)], [1.038, 0.991], 0x594375, GLASS, 24)
                wheel(m, (0, 3.827, 1.666), 0.967, 0.092, BRASS, GOLD, 26)
                for k in range(3):
                    with m.at((0, 3.827, 1.67), rotation=Matrix.Rotation(k * tau / 3, 3, "Z")):
                        m.tube(
                            [
                                (0.12, 0.311, 0),
                                (0.459, 0.288, 0),
                                (0.678, 0.089, 0),
                                (0.748, -0.206, 0),
                                (0.63, -0.497, 0),
                            ],
                            [0.224, 0.184, 0.121, 0.074, 0.007],
                            VIOLET,
                            LIGHT,
                            8,
                        )
        medallion(m, (0, 0, 0.3), 1.92, VIOLET)
    return [m]


def sky_jian():
    m = Carving("SkyJian")
    m.tube(
        [(0, -3, 0), (0, 0.1, 0), (0, 9.63, 0), (0, 10.96, 0)],
        [(0.01, 0.01), (0.964, 0.312), (1.24, 0.426), (0.891, 0.38)],
        [0xC7DDEF, 0xD7FAF8, 0x45859D, SLATE],
        GLASS,
        4,
        axis=X,
        smooth=False,
    )
    for s in BOTH:
        for t in BOTH:
            m.tube(
                [(s * 0.857, -0.47, 0), (s * 1.237, 9.639, 0), (s * 1.023, 10.37, 0)],
                [0.031, 0.072, 0.156],
                GILT,
                GOLD,
                5,
            )
            m.tube(
                [(0, 0.083, t * 0.321), (s * 0.13, 6.812, t * 0.391), (0, 9.978, t * 0.428)],
                [0.011, 0.039, 0.016],
                BLUE,
                LIGHT,
                5,
            )
        with m.at((0, 0, 0), pi if s == -1 else 0):
            for j in range(4):
                medallion(m, (0, 9.786 - j * 0.74, 0.427), 0.362 - 0.046 * j, BLUE)
            for i in BOTH:
                m.branch(
                    [
                        (i * 0.118, 11.271, 0, 0.281),
                        (i * 1.141, 11.58, 0.1, 0.297),
                        (i * 2.231, 10.821, 0.214, 0.326),
                        (i * 3.12, 10.484, 0.671, 0.186),
                        (i * 3.754, 10.807, 0.768, 0.006),
                    ],
                    BRASS,
                    GOLD,
                    7,
                    3,
                )
                m.branch(
                    [
                        (i * 0.419, 10.853, 0.23, 0.237),
                        (i * 1.426, 10.81, 0.21, 0.19),
                        (i * 2.51, 9.933, 0.401, 0.036),
                    ],
                    GILT,
                    GOLD,
                    6,
                    3,
                )
            medallion(m, (0, 11.03, 0.472), 0.997, BLUE)
    m.lathe(
        (0, 11.0, 0),
        [
            (0, 0.49),
            (0.76, 0.564),
            (1.093, 0.422),
            (4.19, 0.386),
            (4.481, 0.673),
            (4.83, 0.639),
            (5.101, 0.21),
        ],
        BARK,
        TIMBER,
        12,
    )
    for j in range(12):
        m.ring((0, 12.096 + 0.279 * j, 0), 0.425, 0.069, BRASS if j % 3 else GILT, GOLD, 12)
    wheel(m, (0, 16.693, 0), 0.897, 0.179, BRASS)
    m.oval((0, 16.69, 0), 0.481, BLUE, LIGHT)
    for side in BOTH:
        tassel(m, side * 2.512, 10.487, 0.601, 2.314)
    return [m]


def dragon(m, sign):
    # Tail and coiled body support a gilded crest. Head turns towards the shared pearl.
    g = Random(329)

    def spine(t):
        return V(
            (
                sign * (6.91 + 1.853 * sin(2 * pi * t + 0.58)),
                1.314 + 9.413 * t,
                -0.383 + 1.83 * cos(2 * pi * t + 0.58),
            )
        )

    for j in range(26):
        t = j / 25
        p = spine(t)
        r = 0.513 + 0.543 * t
        m.oval(p, (r, r * 0.863, r), colors(0x19515F, 0x318585, g.random()), GLASS, 10, 6)
        for k in range(5):
            a = pi * k / 4 - 1.571
            m.tube(
                [
                    p + polar(a, r * 0.607, -0.19),
                    p + polar(a, r * 1.071, -0.037),
                    p + polar(a, r * 0.683, 0.319),
                ],
                [0.132, (0.278, 0.16), 0.021],
                BRASS if (j + k) % 4 == 0 else 0x59B6A5,
                GOLD,
                5,
                axis=X,
            )
        if j % 2:
            m.tube(
                [p, p + X * sign * r * 1.151, p + X * sign * r * 1.774 - Y * 0.877],
                [0.312, 0.191, 0.004],
                BRASS,
                GOLD,
                6,
            )
    a = spine(1.0)
    b = V((sign * 5.142, 12.639, 1.628))
    m.tube([a, a + Y * 1.512 - X * sign * 0.256, b], [1.184, 1.18, 1.146], 0x236471, GLASS, 12)
    with m.at(b, -1.098 * sign, 1.31):
        m.oval(ORIGIN, (1.18, 1.173, 1.36), 0x28716C, GLASS)
        m.oval((0, -0.119, 1.263), (0.823, 0.714, 1.437), BRASS, GOLD, 16, 8)
        m.oval((0, -0.71, 1.44), (0.734, 0.214, 1.243), BLACK, TIMBER, 13, 7)
        m.oval((0, -0.964, 1.36), (0.727, 0.281, 1.371), BRASS, GOLD)
        for s in BOTH:
            for k in range(4):
                m.tube(
                    [(s * 0.52, -0.498, 1.139 + k * 0.311), (s * 0.488, -0.86, 1.27 + k * 0.311)],
                    [0.132, 0.008],
                    CREAM,
                    STONE,
                    7,
                )
            m.branch(
                [
                    (s * 0.651, 0.392, 0.18, 0.341),
                    (s * 0.993, 1.66, -0.28, 0.224),
                    (s * 0.856, 2.49, -1.176, 0.193),
                    (s * 1.221, 3.049, -1.897, 0.014),
                ],
                GILT,
                GOLD,
                7,
            )
            m.branch(
                [
                    (s * 0.921, 1.959, -0.441, 0.196),
                    (s * 1.61, 2.421, -0.836, 0.119),
                    (s * 1.889, 2.87, -1.47, 0.005),
                ],
                BRASS,
                GOLD,
                7,
            )
            m.oval((s * 0.851, 0.153, 0.943), (0.289, 0.214, 0.293), GILT, LIGHT, 11, 6)
            m.oval((s * 0.683, 0.105, 2.181), 0.177, BLACK, TIMBER, 6, 4)
            m.branch(
                [
                    (s * 0.391, 0.533, 1.377, 0.086),
                    (s * 0.773, 0.539, 1.146, 0.186),
                    (s * 1.347, 0.611, 0.891, 0.224),
                    (s * 1.774, 0.989, 0.461, 0.007),
                ],
                BRASS,
                GOLD,
                7,
            )
            for k in range(6):
                m.branch(
                    [
                        (s * 0.86, 0.317 - k * 0.246, 0.224, 0.212),
                        (s * 1.429, 0.621 - k * 0.213, -0.383, 0.312),
                        (s * (2.137 - 0.119 * k), 1.31 - k * 0.186, -2.23, 0.006),
                    ],
                    GILT if k % 2 else BRASS,
                    GOLD,
                    7,
                )
            m.branch(
                [
                    (s * 0.64, -0.306, 2.193, 0.046),
                    (s * 1.19, -0.68, 2.937, 0.068),
                    (s * 1.53, -0.231, 3.351, 0.046),
                    (s * 2.199, -0.583, 3.516, 0.009),
                ],
                GILT,
                GOLD,
                6,
                5,
            )
        medallion(m, (0, 0.751, 1.092), 0.351)


def dragon_gate():
    m = Carving("DragonGate")
    for s in BOTH:
        with m.at((s * 6.918, 0, 0)):
            m.lathe(
                ORIGIN,
                [
                    (-7.379, 2.556),
                    (0.2, 2.411),
                    (0.44, 2.562),
                    (0.935, 1.641),
                    (1.293, 1.362),
                    (9.011, 1.19),
                    (10.991, 1.458),
                    (11.383, 1.355),
                ],
                SLATE,
                STONE,
                12,
                smooth=False,
            )
            for h, r in [
                (0.277, 2.489),
                (0.786, 1.946),
                (1.251, 1.431),
                (5.911, 1.31),
                (9.014, 1.24),
                (11.076, 1.453),
            ]:
                m.ring((0, h, 0), r, 0.113, BRASS, GOLD, 16)
        dragon(m, s)
    for r, w, c, k in [
        (8.521, 0.264, COPPER, GOLD),
        (8.917, 0.071, GILT, GOLD),
        (8.214, 0.074, JADE, LIGHT),
        (7.923, 0.108, BRASS, GOLD),
    ]:
        wheel(m, (0, 8.754, -1.476), r, w, c, k, 96)
    for i in range(36):
        a = tau * i / 36
        with m.at((0, 8.754, -1.476), rotation=Matrix.Rotation(a, 3, "Z")):
            m.tube(
                [(0, 8.041, 0), (0, 8.782, 0), (0, 9.49 + 0.743 * (i % 3 == 0), 0)],
                [0.093, 0.351, 0.009],
                BRASS,
                GOLD,
                5,
            )
    with m.at((0, 12.413, 2.312)):
        m.oval(ORIGIN, 1.147, 0xFFE39D, LIGHT, 24, 16)
        wheel(m, ORIGIN, 1.64, 0.063, BRASS)
        wheel(m, ORIGIN, 1.788, 0.036, GILT, LIGHT)
    return [m]
