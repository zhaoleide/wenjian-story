"""Carved skyline, gilded causeways and mountains for the upper air.
All dimensions in metres. Local +Z faces the entrance. A single static
draw per landmark, moving dials and water are mounted separately by Godot.
"""

from math import cos, pi, sin, tau
from random import Random
from mathutils import Matrix
from forge import (
    BOTH,
    V,
    Carving,
    X,
    Y,
    Z,
    TIMBER,
    STONE,
    LIGHT,
    GOLD,
    SILK,
    INK,
    PAINT,
    GLASS,
    TILE,
    SCREEN,
    GLAZE,
    MOSS,
    LEAF,
    colors,
    shade,
    polar,
    mix,
    clamp,
)
from timbers import roof, lattice
from vistas import lamp, plaque
from fulmination import bell, banner
from ornaments import ribbon
from storm_beasts import hoop, ray

GOLD0, ROSE, PEARL, RED = 0xFFBE5E, 0xE47C40, 0xFFF0BF, 0xB13725
JADE, ICE, NIGHT, INDIGO = 0x328D84, 0x9CF2F5, 0x202F48, 0x53689E
STONE0, BLUE, IRON, PALE = 0xCEC4AF, 0x254763, 0x465769, 0xF3E9D1


def terrace():
    """Underside of a plate. Curved stone lip over a fluted, hanging karst."""
    m = Carving("Karst")
    rng = Random(2451)
    for i in range(73):
        a = tau * i / 73
        length = rng.uniform(8.0, 37.0) * (0.827 + 0.18 * sin(9 * a))
        r = 34.3 + rng.uniform(-1.74, 1.34)
        w = rng.uniform(2.3, 5.67)
        c = colors(IRON, 0x338075, rng.random() * 0.446)
        p = polar(a, r)
        m.tube(
            [
                p * 0.70 - Y * (length + 6),
                p * 0.746 - Y * length,
                p * 0.948 - Y * 6.6,
                p - Y * 3.6,
                p - Y * 1.42,
            ],
            [
                (0.04, 0.04),
                (0.76 * w, 0.66 * w),
                (w, 1.09 * w),
                (1.116 * w, 1.09 * w),
                (0.93 * w, 0.98 * w),
            ],
            [NIGHT, shade(c, 0.73), c, shade(c, 0.817), 0x668582],
            STONE,
            7,
            axis=polar(a, 1),
            smooth=False,
            twist=rng.random() * 0.48,
        )

    def shell(u, v):
        a = tau * u
        k = 1 - v
        r = 36.2 * (k**0.553) * (1 + 0.052 * sin(27 * a + v * 3) + 0.03 * sin(13 * a - v * 2))
        return polar(a, r, -1.032 - 53 * v + 2.16 * sin(a * 7) * v)

    m.patch(
        96,
        11,
        shell,
        lambda u, v: colors(0x435D69, 0x20394F, v),
        STONE,
        loop=True,
        smooth=False,
        flip=True,
    )
    for y, r, t, c, kind in [
        (-2.06, 39.91, 0.51, IRON, STONE),
        (-1.78, 40.13, 0.114, GOLD0, GOLD),
        (-1.22, 39.63, 0.64, JADE, STONE),
        (-0.78, 39.88, 0.162, PEARL, GOLD),
        (-0.421, 40.14, 0.607, STONE0, STONE),
        (-0.123, 40.22, 0.128, GOLD0, GOLD),
    ]:
        m.lathe(
            (0, 0, 0),
            [(y - t * 0.5, r - 0.087), (y, r), (y + t * 0.5, r - 0.027)],
            c,
            kind,
            112,
            caps=False,
            smooth=False,
        )
    for j in range(56):
        with m.at(yaw=j * tau / 56):
            m.block((0, -1.15, 39.61), (0.89, 1.56, 0.926), PALE, STONE, 0.112)
            m.block((0, -1.07, 40.07), (0.47, 0.472, 0.085), GOLD0, GOLD, 0.06)
            m.oval((0, -1.06, 40.121), (0.141, 0.227, 0.055), ICE, LIGHT, 6, 3)
            if j % 2 == 0:
                m.lathe(
                    (0, -1.88, 39.91),
                    [(-1.66, 0.024), (-0.67, 0.284), (-0.23, 0.224), (-0.11, 0.433)],
                    GOLD0,
                    GOLD,
                    7,
                )
                m.tube([(0, -3.18, 39.92), (0, -4.63, 39.82)], [0.149, 0.001], ICE, GLASS, 6)
    return [m]


def peak():
    m = Carving("CloudKarst")
    rng = Random(2511)
    for i in range(13):
        a = tau * i / 13
        r = 3.6 + 0.3 * rng.random()
        p = polar(a, r)
        y = rng.uniform(5.38, 13.03)
        w = rng.uniform(1.1, 2.39)
        c = colors(IRON, JADE, 0.072 + 0.312 * rng.random())
        m.tube(
            [
                p * 0.43 - Y * 15,
                p * 0.91 - Y * 8,
                p * 1.04 + Y * 1.22,
                p * 1.089 + Y * (y - 0.55),
                p + Y * y,
            ],
            [0.251, w * 0.77, w * 1.031, w, w * 0.631],
            [NIGHT, IRON, c, shade(c, 1.11), 0x7F9476],
            STONE,
            7,
            smooth=False,
            twist=0.226,
        )
    m.tube(
        [-Y * 19, -Y * 3, Y * 9, Y * 14, Y * 15, Y * 15.2],
        [0.077, 5.06, 4.44, 3.87, 3.36, 2.917],
        [NIGHT, BLUE, IRON, 0x5D7E79, 0x5E8C72, 0x97B57E],
        STONE,
        13,
        smooth=False,
    )
    return [m]


def roof_trim(m, y, w, d, rise, peak, tip=1.18):
    roof(m, (0, y, 0), w, d, rise, peak, tip, False, True)
    for s in BOTH:
        for v in BOTH:
            m.branch(
                [
                    (s * (w - 2.23), y + 0.5, d * v, 0.132),
                    (s * (w - 0.16), y + tip, d * v, 0.175),
                    (s * (w + 0.637), y + tip + 0.892, d * v, 0.134),
                    (s * (w + 0.81), y + tip + 1.53, d * v, 0.009),
                ],
                GOLD0,
                GOLD,
                6,
                4,
            )
            bell(m, (s * w, y + tip - 0.046, d * v), 0.893)
        m.tube(
            [
                (s * peak, y + rise + 0.045, 0),
                (s * (peak + 0.694), y + rise + 0.424, 0),
                (s * (peak + 0.894), y + rise + 1.078, 0),
            ],
            [0.174, 0.223, 0.003],
            GOLD0,
            GOLD,
            6,
        )
    m.tube([(-peak, y + rise, 0.0), (peak, y + rise, 0.0)], 0.121, PEARL, GOLD, 6)


def roundel(m, y, r, top):
    m.lathe(
        (0, y, 0), [(0, r), (0.243, r * 1.034), (0.521, r * 0.949), (0.879, r * 0.811)], GOLD0, GOLD, 12
    )
    m.lathe((0, y, 0), [(0.82, r * 0.69), (top * 0.71, r * 0.23), (top, r * 0.007)], PEARL, GOLD, 10)
    for i in range(3):
        m.ring((0, y + 1.09 + top * 0.091 * i, 0), r * (0.93 - i * 0.132), 0.052, GOLD0, GOLD, 12, 4)
    m.oval((0, y + top * 0.69, 0), r * 0.405, ICE, GLASS, 8, 5)


def chamber(m, y, w, d, h, paint, n):
    m.block(
        (0, y + h * 0.47, 0), (2 * w - 0.251, h * 0.96, d * 2 - 0.231), shade(paint, 0.63), TIMBER, 0
    )
    for k in range(4):
        with m.at(yaw=k * pi / 2):
            a, b = (w, d) if not k % 2 else (d, w)
            count = n if not k % 2 else max(2, n - 2)
            for j in range(count):
                x = -a + (j + 0.5) * (2 * a / count)
                v = 2 * a / count - 0.567
                m.panel(
                    [
                        (x - v * 0.5, y + 0.59, b + 0.1),
                        (x + v * 0.5, y + 0.59, b + 0.1),
                        (x + v * 0.5, y + h * 0.811, b + 0.1),
                        (x - v * 0.5, y + h * 0.811, b + 0.1),
                    ],
                    0xFFA347,
                    SCREEN,
                    [(0, 0), (3, 0), (3, 1), (0, 1)],
                )
                for s in BOTH:
                    m.beam(
                        (x + s * v * 0.5, y + 0.24, b + 0.11),
                        (x + s * v * 0.5, y + h * 0.851, b + 0.11),
                        0.13,
                        GOLD0,
                        GOLD,
                    )
            for j in range(count + 1):
                x = -a + j * (2 * a / count)
                m.lathe(
                    (x, y, b + 0.23),
                    [
                        (0.0, 0.333),
                        (0.373, 0.35),
                        (0.448, 0.24),
                        (h - 0.37, 0.211),
                        (h - 0.15, 0.37),
                        (h, 0.363),
                    ],
                    paint,
                    TIMBER,
                    8,
                )
                for s in BOTH:
                    m.beam(
                        (x, y + h - 0.89, b + 0.31), (x + s * 0.83, y + h, b + 0.38), 0.149, GOLD0, GOLD
                    )
                m.block((x, y + h - 0.225, b + 0.31), (0.764, 0.384, 0.863), JADE, TIMBER, 0.03)
            for dh, depth, c in [
                (-0.191, 0.411, IRON),
                (0.044, 0.183, PEARL),
                (0.321, 0.516, STONE0),
                (0.718, 0.124, GOLD0),
                (h - 0.053, 0.182, GOLD0),
                (h + 0.109, 0.346, paint),
            ]:
                m.block(
                    (0, y + dh, b + 0.243),
                    (2 * a + 1.518, depth, 0.589),
                    c,
                    STONE if c in (STONE0, IRON) else GOLD if c in (PEARL, GOLD0) else TIMBER,
                    0.0,
                )


def palace():
    m = Carving("HallOfNineSuns")
    for y, w, d, h, c in [
        (-1.0, 16.0, 11.0, 1.2, IRON),
        (-0.236, 15.8, 10.8, 0.636, PALE),
        (0.224, 14.4, 9.0, 0.327, GOLD0),
        (0.53, 14.2, 8.88, 0.743, PALE),
    ]:
        m.block((0, y, 0), (w * 2, h, d * 2), c, STONE if c != GOLD0 else GOLD, 0.083)
    chamber(m, 1.0, 11.0, 6.21, 5.274, RED, 8)
    roof_trim(m, 6.52, 15.6, 9.69, 5.068, 6.78, 1.78)
    chamber(m, 9.24, 7.24, 4.14, 4.626, 0xBA3D24, 6)
    roof_trim(m, 14.12, 11.0, 6.91, 4.7, 5.87, 1.46)
    chamber(m, 16.82, 3.994, 3.1, 4.16, JADE, 4)
    roof_trim(m, 21.18, 7.8, 5.8, 4.38, 2.094)
    roundel(m, 25.41, 0.934, 5.18)
    for s in BOTH:
        for v in BOTH:
            with m.at((s * 17.0, -0.44, v * 2.54), (s * 0.36 if v > 0 else pi - s * 0.36), 0.689):
                chamber(m, 0, 3.68, 3.23, 6.1, RED, 4)
                roof_trim(m, 6.31, 6.1, 5.13, 4.52, 0.1)
                roundel(m, 10.61, 0.872, 4.62)
            lamp(m, (s * 11.42, 4.186, 8.126 * v), 1.754)
        for i in range(8):
            x = (13.43 + i * 0.296) * s
            m.lathe(
                (x, 0, 7.361 - i * 1.687),
                [(0.1, 0.373), (1.46, 0.257), (1.66, 0.39), (2.193, 0.059)],
                PEARL,
                STONE,
                6,
            )
        with m.at((s * 10.69, 6.001, 8.016), s * 0.16):
            banner(m, (0, 0, 0), 1.416, 5.226, s * 0.4, RED)
    for j in range(8):
        m.block((0, 0.105 * j, 11.26 - 0.442 * j), (8.41, 0.21, 0.544), PALE, STONE, 0.024)
    plaque(m, (0, 5.177, 7.16), 1.317, JADE, ICE, 9)
    return [m]


def tower():
    m = Carving("StarPavilion")
    m.lathe((0, 0, 0), [(-1.0, 4.62), (-0.11, 4.973), (0.229, 4.696), (0.78, 3.949)], STONE0, STONE, 8)
    for i in range(5):
        with m.at((0, 0.866 + i * 3.921, 0), scale=1.03 - i * 0.084):
            chamber(m, 0, 2.4, 2.4, 3.153, RED if i % 2 else BLUE, 3)
            roof(m, (0, 3.31, 0), 4.86, 4.86, 3.0, 0.013, 1.126, False, True)
            for s in BOTH:
                for v in BOTH:
                    bell(m, (4.691 * s, 4.12, 4.691 * v), 0.76)
    roundel(m, 20.646, 0.82, 5.2)
    return [m]


KIT = {"AetherBase": terrace, "AetherNeedle": peak, "SunPalace": palace, "StarPavilion": tower}


def zodiac():
    m = Carving("CelestialClock")
    c = V((0.0, 0.0, 0.0))
    for radius, thickness, col in [
        (1.0, 0.016, GOLD0),
        (0.944, 0.007, PEARL),
        (0.631, 0.011, GOLD0),
        (0.578, 0.008, ICE),
    ]:
        hoop(m, c, radius, thickness, col, 104)
    for i in range(96):
        a = i * tau / 96
        v, w = ray(a), ray(a + pi / 2)
        m.tube(
            [v * 0.942, v * (0.797 if i % 8 == 0 else 0.849 if i % 2 == 0 else 0.891)],
            0.004 if i % 4 else 0.008,
            PEARL,
            GOLD,
            4,
        )
        if i % 8 == 0:
            p = v * 0.721
            m.oval(p, (0.029, 0.029, 0.019), ICE, LIGHT, 6, 3)
            for s in BOTH:
                m.tube([v * 0.601, p + w * 0.056 * s, v * 0.855], 0.007, GOLD0, GOLD, 5)
                v1 = ray(a + s * pi / 12)
                m.tube([v * 0.63, v1 * 0.987, v * 1.119], [0.004, 0.008, 0.004], PEARL, GOLD, 4)
            m.tube(
                [v * 0.973, v * 1.03, v * 1.197],
                [(0.018, 0.011), (0.038, 0.025), (0.002, 0.001)],
                GOLD0,
                GOLD,
                5,
                axis=w,
            )
            t = ray(a + pi / 12)
            m.oval(t * 0.707, 0.013, PEARL, LIGHT, 6, 3)
    return [m]


def arch():
    m = Carving("SolarGate")
    for s in BOTH:
        with m.at((5.413 * s, 0, 0)):
            m.lathe(
                (0, 0, 0),
                [(-0.74, 1.174), (0.3, 1.117), (0.51, 1.23), (0.73, 1.04), (1.0, 0.745), (1.15, 0.79)],
                STONE0,
                STONE,
                8,
                smooth=False,
            )
            m.lathe(
                (0, 0, 0), [(0.91, 0.571), (4.36, 0.437), (6.91, 0.496), (7.42, 0.713)], RED, TIMBER, 10
            )
            for i in range(7):
                a = i * tau / 7
                m.tube(
                    [polar(a, 0.557, 1.061), polar(a + 0.614, 0.452, 4.18), polar(a + 1.22, 0.534, 7.0)],
                    0.041,
                    GOLD0,
                    GOLD,
                    5,
                )
            for y in [1.071, 1.413, 6.226, 6.87, 7.216]:
                m.ring((0, y, 0), 0.601 if y < 2 else 0.57, 0.079, GOLD0, GOLD, 16, 5)
            for e in BOTH:
                m.beam((0, 5.819, 0), (e * 1.663, 7.318, 0), 0.315, JADE, TIMBER, 0.482)
                lamp(m, (e * 1.674, 6.181, 0), 1.02)
                m.block((e * 0.98, 7.55, 0), (0.336, 0.411, 2.88), GOLD0, GOLD, 0.06)
    for z in BOTH:
        for y, c, h in [
            (7.181, 0x632C2D, 0.424),
            (7.423, GOLD0, 0.103),
            (7.697, JADE, 0.316),
            (7.96, RED, 0.281),
        ]:
            m.block((0, y, z * 0.514), (14.77, h, 0.384), c, TIMBER if c != GOLD0 else GOLD, 0.044)
        plaque(m, (0, 7.228, z * 0.821), 0.818, JADE, PEARL, 8)
    roof_trim(m, 8.164, 8.664, 2.24, 2.669, 5.614, 0.852)
    roundel(m, 10.808, 0.442, 2.028)
    return [m]


def beacon():
    m = Carving("LanternStone")
    m.lathe(
        (0, 0, 0),
        [
            (-0.733, 0.583),
            (0.11, 0.64),
            (0.224, 0.562),
            (0.35, 0.381),
            (0.446, 0.411),
            (1.319, 0.244),
            (1.47, 0.515),
            (1.636, 0.524),
        ],
        STONE0,
        STONE,
        8,
        smooth=False,
    )
    for i in range(4):
        a = i * pi * 0.5
        m.tube([polar(a, 0.304, 0.35), polar(a, 0.304, 1.411)], 0.038, GOLD0, GOLD, 5)
        m.tube([polar(a, 0.282, 1.642), polar(a, 0.379, 2.389)], 0.039, JADE, TIMBER, 5)
    m.lathe(
        (0, 0, 0), [(1.616, 0.214), (1.875, 0.289), (2.171, 0.298), (2.39, 0.179)], 0xFFBF53, LIGHT, 8
    )
    m.lathe(
        (0, 0, 0),
        [(2.341, 0.416), (2.371, 0.614), (2.564, 0.308), (2.759, 0.119), (3.081, 0.014)],
        [RED, JADE, BLUE, GOLD0, PEARL],
        TILE,
        4,
        smooth=False,
    )
    m.ring((0, 1.593, 0), 0.507, 0.047, GOLD0, GOLD, 12, 4)
    return [m]


def obelisk():
    m = Carving("ThunderReliquary")
    for y, r, col in [
        (0, 2.411, IRON),
        (0.5, 2.263, PALE),
        (0.773, 1.971, GOLD0),
        (1.23, 1.795, INDIGO),
    ]:
        m.lathe(
            (0, y, 0),
            [(-0.281, r), (0.174, r), (0.279, r - 0.105)],
            col,
            GOLD if col == GOLD0 else STONE,
            8,
            smooth=False,
        )
    m.lathe(
        (0, 0, 0),
        [(1.1, 1.263), (3.06, 1.21), (9.29, 0.777), (11.06, 0.96), (11.51, 1.331)],
        BLUE,
        STONE,
        8,
        smooth=False,
    )
    for i in range(8):
        with m.at(yaw=i * tau / 8):
            m.tube([(0, 1.267, 1.204), (0, 8.91, 0.838), (0, 11.294, 1.092)], 0.099, GOLD0, GOLD, 6)
            for d in BOTH:
                m.tube(
                    [
                        (d * 0.246, 2.24, 1.119),
                        (d * 0.263, 3.118, 1.147),
                        (d * 0.091, 4.67, 1.061),
                        (d * 0.174, 5.19, 0.971),
                        (d * 0.067, 9.387, 0.84),
                    ],
                    0.029,
                    ICE,
                    LIGHT,
                    5,
                )
            m.branch(
                [
                    (0, 10.2, 0.819, 0.24),
                    (0, 11.167, 1.891, 0.193),
                    (0, 12.276, 2.389, 0.26),
                    (0, 14.551, 2.109, 0.006),
                ],
                GOLD0,
                GOLD,
                6,
                3,
            )
            if i % 2 == 0:
                bell(m, (0, 12.05, 2.368), 1.397)
    for y in [2.01, 2.146, 6.48, 6.594, 9.962, 10.4, 11.669]:
        m.ring((0, y, 0), 1.31 if y < 3.0 or y > 10.2 else 1.081, 0.067, GOLD0, GOLD, 8, 6)
    m.lathe(
        (0, 0, 0), [(11.44, 1.398), (11.922, 1.972), (12.08, 1.991), (12.239, 1.524)], INDIGO, GLAZE, 8
    )
    m.tube(
        [(0, 12.04, 0), (0, 13.712, 0), (0, 15.922, 0)],
        [0.016, 1.192, 0.011],
        [0x1624AF, 0x836ADD, ICE],
        GLASS,
        6,
        smooth=False,
    )
    for i in range(5):
        a = i * tau / 5
        m.tube(
            [polar(a, 1.117, 13.778), polar(a, 0.37, 14.942), polar(a, 0.01, 15.7)],
            [0.071, 0.032, 0.001],
            ICE,
            LIGHT,
            4,
        )
    return [m]


def monument():
    m = Carving("SwordOfWinter")
    # True bevels along a central fuller with a split silver guard.
    m.tube(
        [(0, -5.21, 0), (0, 0.43, 0), (0, 17.964, 0), (0, 19.836, 0)],
        [(0.04, 0.04), (1.977, 0.424), (2.171, 0.741), (1.186, 0.482)],
        [INDIGO, 0xB5C5FE, 0x5267BC, BLUE],
        GLASS,
        4,
        axis=X,
        smooth=False,
    )
    for d in BOTH:
        m.tube(
            [(d * 0.02, -4.87, 0), (d * 1.96, 0.411, 0), (d * 2.178, 17.972, 0), (d * 1.447, 19.13, 0)],
            [0.007, 0.098, 0.144, 0.003],
            PEARL,
            GOLD,
            5,
        )
        m.tube(
            [
                (0, -3.73, d * 0.071),
                (0, 0.811, d * 0.414),
                (0, 17.574, d * 0.726),
                (0, 19.26, d * 0.661),
            ],
            [0.009, 0.08, 0.133, 0.026],
            ICE,
            LIGHT,
            4,
        )
        for i in range(6):
            p = V((0.0, 16.732 - 1.66 * i, 0.689 - 0.029 * i))
            q = p + V((d * 0.558, 0.693, -0.108))
            m.tube([p - Y * 0.364, q, p + Y * 0.866], 0.057, GOLD0, GOLD, 5)
        for s in BOTH:
            m.tube(
                [
                    (0, 18.413, 0.0),
                    (d * 1.744, 19.781, s * 0.129),
                    (d * 4.31, 18.59, s * 0.296),
                    (d * 6.46, 15.09, s * 0.349),
                ],
                [(0.41, 0.447), (0.708, 0.495), (0.457, 0.419), (0.009, 0.008)],
                [GOLD0, PEARL, BLUE, ICE],
                GOLD,
                6,
            )
            m.tube(
                [
                    (d * 2.0, 19.37, s * 0.034),
                    (d * 4.541, 20.374, s * 0.12),
                    (d * 6.497, 20.391, s * 0.041),
                    (d * 8.747, 22.857, 0),
                ],
                [0.09, 0.751, 0.371, 0.007],
                GOLD0,
                GOLD,
                5,
            )
        bell(m, (d * 6.357, 20.23, 0.0), 2.42)
    m.lathe(
        (0, 0, 0),
        [
            (19.532, 0.894),
            (20.124, 0.647),
            (25.433, 0.548),
            (26.069, 1.017),
            (26.53, 0.936),
            (28.493, 0.041),
        ],
        INDIGO,
        TIMBER,
        10,
    )
    for j in range(14):
        m.ring(
            (0, 20.537 + j * 0.355, 0),
            0.65,
            0.085,
            GOLD0 if j % 2 else ICE,
            GOLD if j % 2 else GLASS,
            12,
            4,
        )
    plaque(m, (0, 19.271, 0.647), 1.634, INDIGO, ICE, 6)
    return [m]


KIT.update(
    {
        "SunWheel": zodiac,
        "PhoenixWay": arch,
        "HighLamp": beacon,
        "StormEye": obelisk,
        "WinterJian": monument,
    }
)


def parapet():
    """One four-metre run of carved balustrade. Share the end post with the next run."""
    m = Carving("MoonRail")
    for y, w, d, c, kind in [
        (0.108, 0.22, 0.392, STONE0, STONE),
        (0.215, 0.066, 0.401, JADE, STONE),
        (0.725, 0.096, 0.196, PALE, STONE),
        (0.816, 0.081, 0.219, GOLD0, GOLD),
    ]:
        m.block((0, y, 0), (4.03, w, d), c, kind, 0.0)
    for x in [-1.99, 0.0]:
        m.lathe(
            (x, 0, 0),
            [
                (-0.13, 0.211),
                (0.327, 0.196),
                (0.356, 0.142),
                (0.791, 0.142),
                (0.868, 0.216),
                (0.963, 0.152),
            ],
            PALE,
            STONE,
            6,
            smooth=False,
        )
        m.lathe(
            (x, 0, 0), [(0.957, 0.15), (1.041, 0.185), (1.099, 0.093), (1.263, 0.017)], GOLD0, GOLD, 6
        )
    for d in BOTH:
        for v in BOTH:
            m.tube(
                [(d + 0.74 * v, 0.472, 0), (d + 0.347 * v, 0.472, 0), (d, 0.697, 0)],
                0.047,
                JADE,
                STONE,
                4,
            )
            m.tube([(d, 0.708, 0), (d + 0.308 * v, 0.487, 0), (d, 0.247, 0)], 0.034, GOLD0, GOLD, 4)
        m.oval((d, 0.483, 0), (0.172, 0.182, 0.121), ICE, GLASS, 6, 3)
    return [m]


def terrace_garden(theme):
    """Island garden facing +Z. The weathered shelf meets the walkable lip."""
    from garden import rock
    from grove import leaf

    rng = Random(61819 + theme)
    m = Carving(["PeachBank", "FrostBank", "FulguriteBank"][theme])
    jade, verdure, mica, petal, hue = [
        (0x235F56, 0x7FA254, 0x97EDBD, 0xDC4569, 0xFFEBCC),
        (0x1F4360, 0x5586BA, 0xA5DCFB, 0x7E48BA, 0xFFD1FB),
        (0x17334F, 0x267685, 0x63EBDE, 0x2732B9, 0xABF8FF),
    ][theme]
    for k in range(21):
        a = k * 2.4
        p = V((5.24 * cos(a), -5.86 - rng.random() * 2.4, 3.27 * sin(a)))
        h = -p.y - 0.27 + rng.uniform(-0.12, 0.32)
        rock(m, p, (rng.uniform(1.68, 2.49), h, 2.342), k, shade(jade, 0.86), 6, 3)
    m.tube(
        [(0, -1.9, 0), (0, -0.48, 0), (0, -0.244, 0)],
        [(7.69, 5.35), (7.67, 5.32), (7.44, 5.12)],
        [IRON, jade, verdure],
        STONE,
        34,
        axis=X,
        smooth=False,
    )
    for i in range(12):
        s = -1 if i % 2 else 1
        x = s * rng.uniform(2.91, 5.66)
        z = rng.uniform(-2.97, 2.98)
        up = rng.uniform(0.66, 1.71)
        rock(
            m,
            (x, -0.71, z),
            (1.032 * up, 1.716 * up, 1.2),
            29 + i,
            colors(jade, mica, rng.random() * 0.387),
            6,
            3,
        )
        if theme:
            for n in range(4):
                height = rng.uniform(2.731, 7.946) * (0.92 if theme == 1 else 0.67)
                base = V((x + rng.uniform(-0.536, 0.536), 0.0, z + rng.uniform(-0.561, 0.56)))
                tip = base + V(
                    (rng.uniform(-1.276, 1.276) + s * 0.82, height, rng.uniform(-0.843, 1.18))
                )
                axis = (tip - base).normalized()
                if theme == 1:
                    w = height * 0.038
                    cross = (axis.cross(Z)).normalized()
                    m.tube(
                        [base, base.lerp(tip, 0.719), base.lerp(tip, 0.805)],
                        [(w, 0.043), (w * 1.17, 0.093), (w * 0.41, 0.052)],
                        [0x2A3998, 0x98B6FF, 0x27519C],
                        GLASS,
                        4,
                        axis=cross,
                        smooth=False,
                    )
                    at = base.lerp(tip, 0.761)
                    m.tube(
                        [at - cross * 3 * w + Y * 0.104, at, at + cross * 3 * w + Y * 0.104],
                        [0.011, w * 0.646, 0.018],
                        GOLD0,
                        GOLD,
                        4,
                    )
                    m.tube(
                        [at, tip - Y * 0.04, tip],
                        [w * 0.32, w * 0.34, w * 0.51],
                        [INDIGO, JADE, PEARL],
                        STONE,
                        5,
                    )
                else:
                    w = rng.uniform(0.16, 0.48)
                    m.tube(
                        [base, base.lerp(tip, 0.799), tip],
                        [w, w * 0.631, 0.003],
                        [jade, 0x348ACC, mica],
                        GLASS,
                        6,
                        smooth=False,
                    )
                    m.oval(tip, w * 0.12, mica, LIGHT, 5, 3)
    if theme == 0:
        m.tube(
            [(0, -0.43, 2.2), (0, 0.158, 2.2)],
            [(4.72, 2.921), (4.531, 2.726)],
            0x38ABA3,
            GLAZE,
            21,
            axis=X,
        )
        for i in range(33):
            rad = rng.random() ** 0.62
            a = rng.random() * tau
            p = V((cos(a) * 4.233 * rad, 0.191 + i * 0.002, 2.2 + sin(a) * 2.379 * rad))
            width = rng.uniform(0.156, 0.423)
            m.oval(p, (width, 0.042, width * 0.91), colors(jade, verdure, rng.random()), LEAF, 7, 3)
            if i % 3:
                continue
            for n in range(13):
                angle = n * 2.4
                d = polar(angle, 0.27 if n > 5 else 0.143, 0.204 if n > 5 else 0.367)
                tangent = polar(angle + 0.5 * pi, 0.113)
                mid = p + d * 0.57 - Y * 0.054
                m.panel([p, mid - tangent, p + d, mid + tangent], [0xFFCAD6, hue, petal, hue], PAINT)
            m.oval(p + Y * 0.107, 0.105, GOLD0, GOLD, 6, 3)
    for j in range(175):
        a = tau * rng.random()
        p = V((cos(a) * rng.uniform(4.19, 7.47), -0.26, sin(a) * rng.uniform(3.47, 5.46)))
        h = rng.uniform(0.22, 1.22)
        if theme == 0 and abs(p.x) < 4.27 and p.z > 1.02:
            h *= 0.539
        for n in range(10):
            angle = n * 2.412 + a
            span = h * rng.uniform(0.3, 0.847)
            d = polar(angle, span, rng.uniform(0.43, 1.031) * h)
            leaf(
                m, p, d, polar(angle + 1.571, 1.0), 0.09 * h, colors(jade, verdure, rng.random()), 0.167
            )
        if j % 2:
            continue
        q = p + Y * h * 0.843
        for n in range(5):
            d = polar(n * tau / 5, 0.254 * h, h * 0.183)
            side = polar(n * tau / 5 + 1.571, 0.106 * h)
            mid = q + d * 0.55
            m.panel([q, mid - side, q + d, mid + side], [petal, hue, hue, petal], PAINT)
    for j in range(21):
        a = tau * j / 21.0
        p = V((cos(a) * 7.641, -0.39, sin(a) * 5.64))
        for i in range(3):
            x = p + polar(a + pi * 0.5, 0.24 * (i - 1))
            h = rng.uniform(2.0, 7.39)
            d = V((0.448 * sin(i + j), -h, 0.227))
            m.tube([x, x + d * 0.52, x + d], [0.141, 0.092, 0.007], [jade, verdure, mica], SILK, 4)
            for n in range(8):
                q = x + d * (n / 8) + Y * 0.047
                leaf(
                    m,
                    q,
                    polar(a, 0.36, -0.51),
                    polar(a + 1.57, 1.0),
                    0.18,
                    colors(jade, mica, n / 16.0),
                    0.07,
                )
    return [m]


def peach_bank():
    return terrace_garden(0)


def frost_bank():
    return terrace_garden(1)


def fulgurite_bank():
    return terrace_garden(2)


KIT.update(
    {
        "JadeRail": parapet,
        "PeachBank": peach_bank,
        "FrostBank": frost_bank,
        "FulguriteBank": fulgurite_bank,
    }
)


def folded_letter():
    """A folded paper crane with burnished edges and two separate creases.
    In flight its feet carry a calligrapher's slip between two jade rollers.
    """
    m = Carving("Courier")
    a = V((0.0, 0.192, 0.031))
    b = V((0.0, -0.21, -0.08))
    neck = V((0.0, 0.721, 0.603))
    tail = V((0.0, 0.544, -1.072))
    for d in (-1, 1):
        x = V((d * 0.206, 0.007, 0.31))
        y = V((d * 0.166, -0.027, -0.423))
        for tri in [(a, x, y), (b, y, x), (x, neck, b), (x, a, neck), (b, tail, y), (a, y, tail)]:
            m.panel(tri, [0xFFFDEF, PEARL, 0xFEB461], INK, reverse=d < 0)
        tip = V((d * 0.052, 0.641, 0.668))
        m.panel([tip, neck, (0.0, 0.573, 0.934)], [RED, 0xFF605D, RED], PAINT)
        m.panel([tip, neck, x], [PEARL, 0xFFFDEF, PEARL], INK)
        m.tube([x, y, tail], 0.012, GOLD0, GOLD, 5)
        m.tube([x, neck], 0.009, GOLD0, GOLD, 5)
    for z in [-0.217, 0.161]:
        m.tube([(0.0, -0.138, z), (0.0, -0.529, z * 0.61)], 0.012, GOLD0, GOLD, 5)
    for h in [-0.51, -1.125]:
        m.tube([(-0.308, h, 0.0), (0.308, h, 0.0)], 0.037, JADE, GLAZE, 9)
        for d in (-1, 1):
            m.tube([(d * 0.251, h, 0.0), (d * 0.318, h, 0.0)], 0.047, GOLD0, GOLD, 8)

    def paper(u, v):
        return ((2.0 * u - 1.0) * 0.231, -0.529 - 0.589 * v, 0.057 * sin(v * pi))

    m.patch(4, 12, paper, 0xFFDB81, LIGHT)
    for d in (-1, 1):
        m.tube([paper(0.5 + 0.46 * d, t / 12.0) for t in range(13)], 0.014, RED, INK, 5)
        for i in range(5):
            u = 0.5 + d * 0.281
            t = 0.154 + i * 0.155
            m.tube([paper(u, t), paper(u + 0.052, t + 0.058)], 0.012, RED, PAINT, 4)
    m.tube([paper(0.5, 0.21), paper(0.5, 0.68)], 0.022, BLUE, PAINT, 5)
    m.tube([paper(0.32, 0.37), paper(0.68, 0.37)], 0.023, BLUE, PAINT, 5)
    m.tube([paper(0.33, 0.81), paper(0.67, 0.81)], 0.024, RED, INK, 5)
    meshes = [m]
    for d, side in [(1, "L"), (-1, "R")]:
        wing = Carving("Paper" + side, (d * 0.12, 0.0, 0.0))
        tip = V((d * 1.286, 0.401, -0.225))
        front = V((d * 0.136, 0.027, 0.332))
        heel = V((d * 0.113, 0.026, -0.438))
        fold = V((d * 0.412, 0.269, -0.094))
        # Keep the two-toned tip on the same surface as each fold.
        f = front.lerp(tip, 0.59)
        c = fold.lerp(tip, 0.68)
        h = heel.lerp(tip, 0.57)
        wing.panel([f, front, fold, c], [0x88F7E3, PEARL, 0xFFFDF5, 0xFFFDF5], INK)
        wing.panel([c, fold, heel, h], [PEARL, 0xFFBE55, 0xE47C40, PEARL], INK)
        wing.panel([tip, f, c], [JADE, 0x46B8B2, 0x87F3CF], INK)
        wing.panel([tip, c, h], [JADE, 0x7BDBD5, 0x22665F], INK)
        wing.tube([f, c, h], 0.011, GOLD0, GOLD, 5)
        wing.panel([front, heel, fold], [0xFFF4E3, PEARL, 0xFFF9F3], INK)
        wing.tube([front, tip, heel], 0.014, GOLD0, GOLD, 5)
        wing.tube([fold, tip], 0.013, 0xAFFFCF, LIGHT, 5)
        meshes.append(wing)
    return meshes


def sky_lantern():
    """A hexagonal paper lantern for the extra ending. One instanced surface."""
    m = Carving("Votive")
    m.lathe(
        (0, 0, 0),
        [(-0.5, 0.223), (-0.211, 0.355), (0.395, 0.326), (0.5, 0.241)],
        [0xFF9640, 0xFFE985, 0xFFA239, RED],
        LIGHT,
        6,
        smooth=False,
    )
    for i in range(6):
        a = i * tau / 6
        m.tube(
            [
                polar(a, 0.237, -0.5),
                polar(a, 0.362, -0.211),
                polar(a, 0.334, 0.395),
                polar(a, 0.244, 0.5),
            ],
            0.012,
            RED,
            INK,
            4,
        )
    m.ring((0, 0.497, 0), 0.251, 0.027, GOLD0, GOLD, 6, 4)
    m.ring((0, -0.494, 0), 0.233, 0.032, GOLD0, GOLD, 6, 4)
    m.tube([(0, -0.5, 0), (0, -0.914, 0)], [0.021, 0.043], RED, INK, 5)
    return [m]


KIT.update({"CloudCourier": folded_letter, "WishLamp": sky_lantern})
