"""The final keeper, the two seals and the festival lanterns of Zhaoshui."""

from math import tau, pi, sin, cos
from forge import (
    BOTH,
    GOLD,
    SILK,
    LIGHT,
    GLAZE,
    PAINT,
    TIMBER,
    INK,
    Carving,
    Matrix,
    V,
    X,
    Y,
    Z,
    polar,
    mix,
    shade,
)

R = Matrix.Rotation
EBONY = 0x19132D
BLUE = 0x213455
PLUM = 0x622444
FLAME = 0xFF5339
RUSSET = 0xBB2639
BRASS = 0xA96038
METAL = 0xE7AE65
PALE = 0xFFE8AD
MINT = 0x91FFFB
JADE = 0x157082
MILK = 0xFFFFED
CLOUD = 0x94B5D9
DEEP = 0x141B29
ZERO = (0, 0, 0)


def stroke(m, f, radius=0.007, paint=METAL, ink=GOLD, n=21, sides=5):
    m.tube([f(i / n) for i in range(n + 1)], radius, paint, ink, sides)


def flare(m, at, size, tint=FLAME, detail=8):
    """A burnt silk lantern with curved ribs and copper feet."""
    with m.at(at, scale=size):
        paper = RUSSET if tint == FLAME else JADE
        m.lathe(
            ZERO,
            [(-0.32, 0.156), (-0.253, 0.288), (0, 0.352), (0.261, 0.286), (0.32, 0.158)],
            [paper, tint, MILK, tint, paper],
            LIGHT,
            2 * detail,
        )
        for d in BOTH:
            m.lathe(
                (0, d * 0.326, 0), [(-0.042, 0.181), (0, 0.193), (0.042, 0.166)], BRASS, GOLD, detail
            )
            m.ring((0, d * 0.312, 0), 0.189, 0.012, PALE, GOLD, detail, 4)
        for i in range(detail):
            with m.at(yaw=i * tau / detail):
                m.branch(
                    [
                        (0, -0.306, 0.184, 0.014),
                        (0, -0.25, 0.29, 0.01),
                        (0, 0, 0.358, 0.012),
                        (0, 0.25, 0.29, 0.01),
                        (0, 0.306, 0.184, 0.014),
                    ],
                    BRASS,
                    GOLD,
                    4,
                    1,
                )
        m.lathe(
            ZERO,
            [(-0.75, 0.041), (-0.603, 0.026), (-0.466, 0.015), (-0.388, 0.019)],
            [paper, tint, PALE, BRASS],
            SILK,
            7,
        )
        m.oval((0, -0.454, 0), 0.038, METAL, GOLD, 7, 4)


def streetlight():
    m = Carving("Holiday")
    flare(m, ZERO, 1.0, FLAME, 12)
    for d in BOTH:
        for i in range(12):
            with m.at(yaw=i * tau / 12):
                stroke(
                    m,
                    lambda t: (
                        0.158 * t - 0.079,
                        d * (0.187 + 0.056 * sin(pi * t)),
                        0.32 - 0.024 * sin(pi * t),
                    ),
                    0.006,
                    METAL,
                    GOLD,
                    10,
                    4,
                )
                m.oval((0, d * 0.162, 0.33), 0.012, PALE, GOLD, 7, 4)
    with m.at((0, 0.425, 0), rotation=R(pi / 2, 3, "X")):
        m.ring(ZERO, 0.071, 0.011, METAL, GOLD, 16, 5)
    return [m]


def lantern():
    # A single mesh for instanced processions against the sky.
    m = Carving("Wish")
    m.lathe(
        ZERO,
        [(-0.31, 0.153), (-0.233, 0.186), (0.235, 0.304), (0.291, 0.271)],
        [FLAME, PALE, 0xFF9833, RUSSET],
        LIGHT,
        8,
    )
    for d in BOTH:
        m.ring((0, d * 0.28, 0), 0.167 if d < 0 else 0.278, 0.014, METAL, GOLD, 8, 4)
    return [m]


def knot(m, p, r, angle=0, glow=MINT):
    with m.at(p, rotation=R(angle, 3, "Z"), scale=r):
        m.tube(
            [(0, -1, 0), (0, 0, 0), (0, 1, 0)],
            [0.001, (0.551, 0.28), 0.001],
            METAL,
            GOLD,
            6,
            axis=X,
            smooth=False,
        )
        m.tube(
            [(0, -0.769, 0.148), (0, 0, 0.219), (0, 0.769, 0.148)],
            [0.001, (0.371, 0.22), 0.001],
            glow,
            LIGHT,
            5,
            axis=X,
            smooth=False,
        )


def seals():
    m = Carving("Cage")
    flare(m, ZERO, 1.07, MINT, 12)
    halo = Carving("Halo")
    with halo.at((0, 0, -0.07), rotation=R(pi / 2, 3, "X")):
        for r in [0.491, 0.568]:
            halo.ring(ZERO, r, 0.015, METAL, GOLD, 48, 6)
        for i in range(12):
            with halo.at(yaw=i * tau / 12):
                halo.lathe((0, 0, 0.53), [(-0.017, 0.025), (0.017, 0.025)], MINT, LIGHT, 6)
                halo.tube(
                    [(0, 0, 0.561), (0, 0, 0.619), (0, 0, 0.746 if not i % 3 else 0.658)],
                    [0.007, 0.041, 0.001],
                    [METAL, PALE, MINT],
                    GOLD,
                    5,
                )
    out = [m, halo]
    for d, side in [(-1, "R"), (1, "L")]:
        p = (d * 0.341, -0.163, 0)
        cord = Carving("Cord" + side, p)
        cord.tube(
            [p, (d * 0.397, -0.36, 0), (d * 0.36, -0.578, 0), (d * 0.418, -0.708, -0.176)],
            [0.016, 0.023, 0.039, 0.003],
            [PALE, BRASS, JADE, MINT],
            SILK,
            7,
        )
        out.append(cord)
    return out


def mask():
    m = Carving("Mask", (0, 1.91, 0.013))
    m.oval((0, 1.984, -0.037), (0.211, 0.239, 0.192), EBONY, SILK, 28, 15)
    m.branch(
        [
            (0, 1.731, 0.131, 0.014, 0.015),
            (0, 1.816, 0.143, 0.115, 0.075),
            (0, 1.956, 0.117, 0.185, 0.125),
            (0, 2.061, 0.092, 0.179, 0.143),
            (0, 2.116, 0.067, 0.123, 0.08),
        ],
        MILK,
        GLAZE,
        28,
        3,
        axis=X,
    )
    for d in BOTH:
        m.branch(
            [
                (d * 0.018, 1.926, 0.244, 0.001),
                (d * 0.088, 1.959, 0.236, 0.033),
                (d * 0.14, 1.97, 0.204, 0.023),
                (d * 0.218, 2.043, 0.128, 0.003),
            ],
            DEEP,
            INK,
            8,
            4,
        )
        m.branch(
            [
                (d * 0.035, 1.938, 0.265, 0.001),
                (d * 0.096, 1.959, 0.273, 0.011),
                (d * 0.16, 1.991, 0.212, 0.002),
            ],
            FLAME,
            LIGHT,
            7,
            3,
        )
        m.branch(
            [
                (d * 0.042, 1.996, 0.231, 0.003),
                (d * 0.13, 2.048, 0.198, 0.016),
                (d * 0.246, 2.186, 0.12, 0.002),
            ],
            BRASS,
            GOLD,
            7,
            5,
        )
        for i in range(3):
            u = 0.061 + 0.033 * i
            m.branch(
                [
                    (d * u, 1.91, 0.237 - i * 0.013, 0.009),
                    (d * (u + 0.012), 1.87, 0.235 - i * 0.019, 0.006),
                    (d * (u + 0.036), 1.824 - i * 0.008, 0.198 - 0.034 * i, 0.001),
                ],
                RUSSET,
                PAINT,
                6,
                3,
            )
        m.branch(
            [
                (d * 0.095, 1.772, 0.16, 0.008),
                (d * 0.192, 1.936, 0.064, 0.037),
                (d * 0.189, 2.121, -0.022, 0.031),
                (d * 0.233, 2.37, -0.171, 0.002),
            ],
            METAL,
            GOLD,
            8,
            5,
        )
        for i in range(4):
            x = d * (0.176 + 0.023 * i)
            m.branch(
                [
                    (x, 2.113, 0.019, 0.009),
                    (x, 1.784, -0.026, 0.023),
                    (x * 1.4, 1.516, -0.124, 0.037),
                    (x * 1.615, 1.05 - i * 0.062, -0.275, 0.001),
                ],
                EBONY if i % 2 else BLUE,
                SILK,
                7,
                4,
            )
    # A narrow ceremonial hat and a comb of red jade beads.
    m.lathe(
        (0, 2.112, 0),
        [(-0.047, 0.22), (0.017, 0.239), (0.054, 0.196), (0.266, 0.169), (0.288, 0.197)],
        [BRASS, METAL, BLUE, EBONY, METAL],
        GOLD,
        18,
    )
    m.block((0, 2.422, -0.011), (0.614, 0.058, 0.413), BRASS, GOLD, 0.011)
    m.block((0, 2.456, -0.011), (0.634, 0.027, 0.431), PALE, GOLD, 0.009)
    for j in range(-5, 6):
        x = j * 0.056
        y = 2.198 - 0.051 * abs(j) / 5
        m.beam((x, 2.426, 0.193), (x, y, 0.237), 0.006, METAL, GOLD)
        for i in range(6):
            t = i / 5
            m.oval(
                (x, mix(2.412, y, t), mix(0.198, 0.237, t)),
                0.009 if i < 5 else 0.017,
                RUSSET if i % 2 == 0 else PALE,
                GOLD,
                7,
                4,
            )
    knot(m, (0, 2.065, 0.246), 0.111, 0, FLAME)
    return m


def nimbus():
    m = Carving("Sundial", (0, 1.743, -0.51))
    with m.at(m.pivot, rotation=R(pi / 2, 3, "X")):
        for i, w in enumerate([0.774, 0.825, 0.957, 0.996]):
            m.ring(ZERO, w, [0.008, 0.015, 0.019, 0.006][i], PALE if i % 2 else BRASS, GOLD, 84, 6)
        for j in range(28):
            with m.at(yaw=tau * j / 28):
                m.tube(
                    [(0, 0, 0.814), (0, 0, 0.895), (0, 0, 0.971)],
                    [(0.017, 0.019), (0.04, 0.046), (0.016, 0.019)],
                    JADE if j % 2 else PLUM,
                    GOLD,
                    7,
                )
                m.oval((0, -0.04, 0.896), 0.026, MINT if j % 2 else FLAME, LIGHT, 8, 4)
                m.tube(
                    [(0, 0, 0.97), (0, 0, 1.019), (0, 0, 1.16 if j % 2 else 1.077)],
                    [0.023, 0.041, 0.001],
                    [BRASS, METAL, PALE],
                    GOLD,
                    6,
                )
    return m


def robes():
    m = Carving("Vestment", (0, 0.993, 0))
    for i in range(3):

        def robe(u, v):
            a = (u - 0.5) * tau
            y = (
                mix(1.225, [0.115, 0.23, 0.379][i], v)
                + (0.035 + 0.021 * i) * sin(a * [9, 8, 7][i] + i) * v
            )
            r = 0.243 + (0.314 + i * 0.055) * v**1.321
            r += 0.029 * sin(a * 17 + i * 0.796) * v + 0.018 * cos(a * 7) * v
            return V((r * sin(a), y, 0.791 * r * cos(a) - v**2 * 0.151))

        def paint(u, v):
            return shade([RUSSET, BLUE, EBONY][i], 0.813 + 0.172 * cos(tau * u * 17) + 0.3 * v**7)

        m.patch(85, 16, robe, paint, SILK, loop=True)
        for j in [0.821, 0.953, 1]:
            stroke(
                m,
                lambda t: robe(t, j),
                0.009 if j > 0.89 else 0.005,
                PALE if j > 0.88 else METAL,
                GOLD,
                94,
            )
        if i == 2:
            for j in range(14):
                a = j / 14

                def scroll(t):
                    return robe(a + 0.024 * sin(t * tau), 0.94 - 0.273 * t) + polar(a * tau + pi, 0.014)

                stroke(m, scroll, 0.009, METAL, GOLD, 18)
                knot(m, robe(a, 0.861) + polar(a * tau + pi, 0.023), 0.057, 0.192, FLAME)
    for d in BOTH:

        def stole(u, v):
            x = d * (0.081 + 0.123 * (u - 0.45) + 0.156 * v + 0.167 * v**3 + 0.064 * sin(2 * pi * v))
            z = 0.247 + 0.186 * v - 0.083 * v * v + 0.042 * sin(pi * v * 3)
            return x, 1.179 - 1.02 * v + 0.112 * v * abs(u - 0.5), z

        m.patch(10, 19, stole, PLUM, SILK, flip=d > 0)
        for i in [0, 1]:
            stroke(m, lambda t: stole(i, t), 0.009, METAL)
        for i in range(6):
            knot(m, stole(0.5, 0.17 + i * 0.138), 0.053, pi / 4, FLAME)
    return m


def keeper():
    c = Carving("Harness", (0, 1.121, 0))
    c.branch(
        [
            (0, 1.031, 0, 0.245, 0.181),
            (0, 1.21, 0, 0.201, 0.144),
            (0, 1.478, 0, 0.319, 0.243),
            (0, 1.673, 0, 0.418, 0.243),
            (0, 1.751, 0, 0.364, 0.162),
            (0, 1.811, 0, 0.124, 0.121),
            (0, 1.943, 0, 0.102, 0.105),
        ],
        BLUE,
        SILK,
        29,
        3,
        axis=X,
    )
    for d in BOTH:
        for i in range(3):
            c.branch(
                [
                    (d * 0.109, 1.789 - i * 0.031, 0.134, 0.042),
                    (d * 0.177, 1.711 - i * 0.094, 0.223, 0.053),
                    (d * 0.078, 1.582 - i * 0.069, 0.271, 0.047),
                    (-d * 0.178, 1.333 - i * 0.077, 0.147, 0.025),
                ],
                METAL if i == 0 else PLUM if i == 1 else RUSSET,
                SILK,
                8,
                4,
            )
        for i in range(5):
            c.branch(
                [
                    (d * 0.086, 1.253 - 0.048 * i, 0.207, 0.004),
                    (d * 0.234, 1.31 - 0.024 * i, 0.166, 0.018),
                    (d * 0.261, 1.442 - 0.039 * i, 0.146, 0.005),
                ],
                PALE,
                GOLD,
                6,
                4,
            )
        for i in range(2):
            x = d * (0.192 + 0.054 * i)
            p = (x, 1.191, 0.189)
            q = (d * (0.241 + 0.117 * i), 0.592 + 0.074 * i, 0.372)
            stroke(c, lambda t: V(p).lerp(V(q), t) + Z * 0.037 * sin(t * pi), 0.006, PALE, GOLD, 15)
            for j in range(9):
                at = V(p).lerp(V(q), j / 9) + Z * 0.037 * sin(pi * j / 9)
                c.oval(at, 0.011 if j % 2 else 0.016, JADE if j % 2 else PALE, GOLD, 7, 4)
            knot(c, q, 0.088, 0, MINT)
    for i in range(3):
        c.lathe(
            (0, 1.051 + 0.046 * i, 0),
            [(-0.023, 0.273), (0.023, 0.274)],
            BRASS if i != 1 else PLUM,
            GOLD,
            28,
        )
    c.oval((0, 1.113, 0.238), (0.162, 0.081, 0.059), METAL, GOLD, 14, 7)
    knot(c, (0, 1.113, 0.281), 0.131, 0, MINT)
    with c.at((0, 1.484, 0.297), rotation=R(pi / 2, 3, "X")):
        c.ring(ZERO, 0.139, 0.023, METAL, GOLD, 36)
        c.ring(ZERO, 0.166, 0.007, PALE, GOLD, 36)
    knot(c, (0, 1.484, 0.307), 0.141, 0, FLAME)
    objects = [c, mask(), robes(), nimbus()]
    for d, side in [(-1, "R"), (1, "L")]:
        m = Carving("Arm" + side, (d * 0.349, 1.637, 0))
        objects.append(m)
        m.oval((d * 0.431, 1.656, 0), (0.241, 0.151, 0.27), DEEP, SILK, 18, 12)
        for j in range(4):

            def plate(u, v):
                a = (u - 0.5) * pi * 1.64
                return (
                    d * (0.407 + (0.312 - 0.012 * j) * cos(a) + v * 0.043),
                    1.796 - 0.061 * j - 0.128 * v + 0.13 * max(0, cos(a)) ** 6,
                    0.293 * sin(a),
                )

            m.patch(32, 4, plate, BLUE if j % 2 else PLUM, GOLD, flip=d < 0)
            stroke(m, lambda t: plate(t, 1), 0.011, PALE, GOLD, 32)
            stroke(m, lambda t: plate(t, 0.73), 0.006, METAL, GOLD, 32)
        knot(m, (d * 0.503, 1.63, 0.308), 0.124, d * 0.38, FLAME)
        m.branch(
            [
                (d * 0.471, 1.523, 0, 0.158),
                (d * 0.617, 1.322, 0.062, 0.149),
                (d * 0.681, 1.351, 0.274, 0.158),
                (d * 0.712, 1.399, 0.525, 0.11),
            ],
            PLUM,
            SILK,
            16,
            5,
        )

        def sleeve(u, v):
            a = tau * u
            spread = 0.126 + 0.144 * v
            return (
                d * (0.644 + 0.083 * v) + spread * cos(a),
                1.298 + 0.1 * v + spread * sin(a) - (0.227 - 0.23 * sin(a)) * v * v,
                0.067 + 0.445 * v + 0.043 * cos(a * 5) * v,
            )

        m.patch(50, 13, sleeve, BLUE, SILK, loop=True)
        for f in [0.511, 0.841, 0.919, 1]:
            stroke(m, lambda t: sleeve(t, f), 0.015 if f == 1 else 0.007, METAL, GOLD, 50)
        # A gloved five-fingered hand opens under a captive flame.
        m.oval((d * 0.735, 1.398, 0.567), (0.132, 0.061, 0.124), DEEP, GLAZE)
        for j in range(5):
            x = d * (0.634 + 0.049 * j)
            length = [0.106, 0.141, 0.163, 0.14, 0.115][j]
            m.branch(
                [
                    (x, 1.367, 0.606, 0.025),
                    (x, 1.408, 0.672 + length * 0.38, 0.022),
                    (x, 1.434 + length * 0.529, 0.633 + length, 0.013),
                    (x, 1.451 + length * 0.572, 0.631 + length * 0.916, 0.001),
                ],
                BRASS if j == 0 else METAL,
                GOLD,
                7,
                3,
            )
        flare(m, (d * 0.738, 1.814, 0.624), 0.498, MINT if d > 0 else FLAME, 8)
        # Outer embroidered trailing cords, bound to each upper arm.
        for j in range(2):
            m.branch(
                [
                    (d * 0.463, 1.672, -0.17, 0.041),
                    (d * 0.654, 1.384, -0.304, 0.055),
                    (d * (0.933 + 0.089 * j), 0.717, -0.381, 0.043),
                    (d * (0.803 + 0.227 * j), 0.232 + j * 0.162, -0.518, 0.003),
                ],
                RUSSET if j == 0 else METAL,
                SILK,
                7,
                4,
            )
    return objects


def lotus():
    """Folded paper flowers. A single coloured mesh is instanced on the lake."""
    m = Carving("RiverLight")
    m.lathe(ZERO, [(-0.035, 0.086), (0.023, 0.132), (0.099, 0.054)], PLUM, PAINT, 9)
    for row in range(2):
        for j in range(7):
            with m.at(yaw=tau * (j + 0.5 * row) / 7):

                def petal(u, v):
                    side = 2 * u - 1
                    return (
                        (0.008 + 0.089 * sin(pi * v)) * side * (1 - 0.31 * row),
                        0.012
                        + v * (0.113 + 0.071 * row)
                        + 0.031 * abs(side) * sin(pi * v)
                        + 0.046 * v * v,
                        0.059 + 0.167 * v * (1.0 - 0.49 * row) + 0.015 * sin(pi * v),
                    )

                m.patch(2, 3, petal, [FLAME, PALE][row], LIGHT, flip=True)
    m.lathe((0, 0.072, 0), [(0, 0.054), (0.089, 0.061), (0.222, 0.003)], MILK, LIGHT, 6)
    return [m]


def supper():
    """The noodles from the letter, two pairs of chopsticks and a little jug."""
    m = Carving("Supper")
    walnut = 0x55202A
    apricot = 0xF1BB86
    for d in BOTH:
        for p in BOTH:
            m.block((0.681 * d, 0.492, p * 0.286), (0.096, 0.929, 0.096), walnut, TIMBER, 0.011)
            for y in [0.077, 0.227, 0.791]:
                m.block((0.681 * d, y, p * 0.286), (0.121, 0.045, 0.121), METAL, GOLD, 0.005)
        m.block((d * 0.681, 0.622, 0), (0.084, 0.085, 0.636), walnut, TIMBER)
        m.block((0, 0.783, d * 0.286), (1.492, 0.109, 0.083), RUSSET, TIMBER)
        m.block((0, 0.735, d * 0.301), (1.485, 0.018, 0.061), BRASS, GOLD, 0)
    m.block((0, 0.871, 0), (1.697, 0.087, 0.834), BRASS, GOLD)
    m.block((0, 0.928, 0), (1.766, 0.061, 0.873), walnut, TIMBER, 0.016)
    for i in range(11):
        m.block(
            (0, 0.969, (i - 5) * 0.074),
            (1.657, 0.023, 0.073),
            0xA24930 if i % 2 else 0x983F29,
            TIMBER,
            0.003,
        )
    for d in BOTH:
        with m.at((d * 0.409, 0.982, 0.0), yaw=0.252 * d):
            m.block((0, 0.002, 0), (0.516, 0.011, 0.562), INK, TIMBER, 0.004)
            m.block((0, 0.012, 0), (0.491, 0.01, 0.537), JADE, SILK, 0.002)
            m.lathe(
                (0, 0.019, 0),
                [
                    (0, 0.114),
                    (0.013, 0.114),
                    (0.034, 0.126),
                    (0.061, 0.163),
                    (0.171, 0.212),
                    (0.181, 0.216),
                ],
                MILK,
                GLAZE,
                36,
                caps=False,
            )
            m.ring((0.0, 0.2, 0.0), 0.214, 0.006, MILK, GLAZE, 36, 6)
            for y, r in [(0.03, 0.114), (0.149, 0.207), (0.173, 0.215)]:
                m.ring((0.0, y, 0.0), r, 0.004, BLUE, GLAZE, 36, 4)
            for j in range(16):
                with m.at(yaw=tau * j / 16):
                    m.oval((0, 0.122, 0.192), (0.013, 0.017, 0.007), BLUE, GLAZE, 6, 4)
            m.lathe((0, 0.177, 0), [(0.0, 0.203), (0.006, 0.209)], 0xC07431, GLAZE, 36)
            for j in range(9):
                with m.at(yaw=j * 1.991):
                    stroke(
                        m,
                        lambda v: (
                            0.058 + 0.053 * cos(v * tau),
                            0.186 + 0.004 * sin(v * 3 * pi),
                            0.115 * sin(v * tau),
                        ),
                        0.0063,
                        apricot,
                        GLAZE,
                        21,
                        4,
                    )
            count = 2 if d < 0 else 1
            for j in range(count):
                x = j * 0.131 - 0.069
                m.oval((x, 0.194, -0.013), (0.076, 0.01, 0.068), MILK, GLAZE, 15, 5)
                m.oval((x, 0.205, -0.01), (0.036, 0.011, 0.036), 0xFFA833, GLAZE, 12, 5)
            for j in range(11):
                with m.at(yaw=j * 2.411):
                    m.oval(
                        (0, 0.197, 0.14 + 0.015 * cos(j)), (0.016, 0.004, 0.008), 0x689957, GLAZE, 5, 3
                    )
            for j in BOTH:
                with m.at((0, 0.214, 0.149 + j * 0.024), yaw=-0.32 * d):
                    m.beam((-0.286, 0.0, 0.0), (0.286, 0.0, 0.0), 0.013, walnut)
                    m.beam((0.192 * d, 0.0, 0.0), (0.248 * d, 0.0, 0.0), 0.0143, METAL, GOLD)
    # A porcelain jug and two cups.
    m.lathe(
        (0.0, 0.98, -0.219),
        [(0, 0.065), (0.093, 0.094), (0.156, 0.069), (0.197, 0.032), (0.252, 0.035), (0.262, 0.043)],
        MILK,
        GLAZE,
        20,
    )
    m.ring((0.0, 1.07, -0.219), 0.093, 0.004, BLUE, GLAZE, 20, 4)
    for d in BOTH:
        m.lathe(
            (0.708 * d, 0.98, 0.112),
            [(0, 0.061), (0.102, 0.07), (0.107, 0.067)],
            MILK,
            GLAZE,
            15,
            caps=False,
        )
        m.lathe((0.708 * d, 1.057, 0.112), [(0.0, 0.068), (0.01, 0.068)], 0xA64515, GLAZE, 15)
        m.ring((0.708 * d, 1.081, 0.112), 0.07, 0.005, BLUE, GLAZE, 15, 4)
    return [m]
