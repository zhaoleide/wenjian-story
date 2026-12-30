"""Cloud shrine and underground armillary. Landscape meshes for the two thunder maps."""

from math import cos, sin, pi, tau
from mathutils import Matrix
from forge import (
    Carving,
    GOLD,
    STONE,
    TIMBER,
    LIGHT,
    GLASS,
    SILK,
    SCREEN,
    GLAZE,
    V,
    X,
    Y,
    Z,
    ORIGIN,
    BOTH,
    polar,
    colors,
    shade,
)
from timbers import roof, lantern_body
from terrace import GILT, BRONZE, EDGE

BLUE, DEEP, BASALT, MORTAR = 0x294766, 0x13192F, 0x334260, 0x485878
RED, VERMILION, SUNSET, COAL = 0x78202D, 0xDB452B, 0xFF9F3B, 0x301C26
JADE, FLAME, ICE, GLOW, WHITE = 0x1B7989, 0x6CE2EE, 0x98E8FF, 0x27B0F7, 0xEDF7FF


def turn(axis, a):
    return Matrix.Rotation(a, 3, axis)


def bell(m, p, size):
    with m.at(p, scale=size):
        m.tube([ORIGIN, (0, -0.35, 0)], 0.019, GILT, GOLD, 5)
        m.lathe(
            ORIGIN,
            [(-0.73, 0.33), (-0.64, 0.24), (-0.46, 0.207), (-0.37, 0.18), (-0.314, 0.031)],
            GILT,
            GOLD,
            10,
        )
        m.ring((0, -0.70, 0), 0.295, 0.035, EDGE, GOLD, 10, 4)
        m.oval((0, -0.775, 0), (0.109, 0.184, 0.103), SUNSET, LIGHT, 7, 4)
        m.lathe(
            ORIGIN,
            [(-1.486, 0.073), (-1.38, 0.076), (-1.03, 0.043), (-0.871, 0.016)],
            VERMILION,
            SILK,
            6,
        )


def banner(m, p, width, height, phase, col):
    with m.at(p):

        def fold(u, v):
            tip = (1 - abs(2 * u - 1)) ** 2
            length = height * v * (1 - 0.112 * tip * v**6)
            return (
                (u - 0.5) * width + 0.39 * v * v * sin(phase + v * 2.01),
                -length,
                0.21 * v * sin(phase + u * 6.7 + v * 4) - v * v * 0.66,
            )

        m.patch(10, 18, fold, lambda u, v: shade(col, 0.873 + 0.16 * sin(6.0 * u + v * 3.0)), SILK)


def palace():
    m = Carving("ThunderHall")
    cloth = Carving("Pennants")
    # The stairs are part of a stepped breakwater rising out of the storm sea.
    m.block((0, -2.54, 0), (24, 10.2, 11), BASALT, STONE, 0.22)
    for j in range(12):
        h = 2.61 - 0.297 * j
        m.block(
            (0, h - 0.17, 5.36 + j * 0.431), (6.7, 0.33, 0.54), MORTAR if j % 3 else BASALT, STONE, 0.027
        )
    for s in BOTH:
        m.beam((s * 3.46, 3.19, 5.39), (s * 3.46, -0.137, 10.36), 0.53, BASALT, STONE)
        m.beam((s * 3.46, 3.49, 5.39), (s * 3.46, 0.163, 10.36), 0.11, GILT, GOLD)
        for j in range(5):
            m.block((s * (4.59 + j * 1.61), 0.43, 5.53), (1.54, 4.07, 0.51), BLUE, STONE, 0.07)
            m.block((s * (4.59 + j * 1.61), 2.46, 5.51), (1.56, 0.46, 0.861), MORTAR, STONE, 0.04)
            m.block((s * (4.59 + j * 1.61), 0.77, 5.816), (0.059, 1.9, 0.07), GILT, GOLD, 0)
    for tier, (y, w, r, h) in enumerate(
        [(2.66, 10.61, 4.23, 4.18), (8.19, 6.71, 3.74, 3.61), (12.84, 4.15, 3.52, 3.76)]
    ):
        # Separate tiled roofs with sweeping copper hips, dark cornices, lit silk and open galleries.
        m.block((0, y + 0.106, 0), (2 * w + 1.27, 0.36, 2 * r + 1.33), DEEP, TIMBER, 0.043)
        m.block((0, y + 0.263, 0), (2 * w + 1.36, 0.085, 2 * r + 1.39), GILT, GOLD, 0)
        m.block((0, y + h * 0.508, 0), (2 * w - 0.64, h, 2 * r - 1.06), COAL, TIMBER, 0)
        for side in range(4):
            half, depth = (w, r) if side % 2 == 0 else (r, w)
            n = round(half * 0.723) if half > 5 else 3
            with m.at(ORIGIN, side * pi / 2):
                for j in range(n):
                    x = ((j + 0.5) * 2 / n - 1) * half
                    with m.at((x, y + 0.82, depth - 0.304)):
                        m.patch(
                            9,
                            3,
                            lambda u, v: ((u - 0.5) * (2 * half / n - 0.37), v * (h - 1.381), 0),
                            SUNSET,
                            SCREEN,
                            tex=lambda u, v: (u * 7.0, v),
                        )
                        for a in [0.09, h - 1.46]:
                            m.block((0, a, 0.054), (half * 2 / n - 0.24, 0.103, 0.143), BRONZE, GOLD, 0)
                for j in range(n + 1):
                    x = (2 * j / n - 1) * half
                    m.lathe(
                        (x, y, depth),
                        [(0.29, 0.248), (0.45, 0.249), (0.62, 0.161), (h, 0.143)],
                        RED,
                        TIMBER,
                        8,
                    )
                    for dh in [0.41, 0.59, h - 0.551, h - 0.206]:
                        m.lathe((x, y + dh, depth), [(0, 0.187), (0.076, 0.187)], GILT, GOLD, 8)
                    for s in BOTH:
                        m.beam(
                            (x, y + h - 0.879, depth),
                            (x + 0.731 * s, y + h - 0.25, depth + 0.29),
                            0.156,
                            VERMILION,
                        )
                    if side % 2 == 0 and (tier == 0 or j in (0, n)):
                        with m.at((x, y + h - 1.11, depth + 0.61)):
                            lantern_body(m, 0.873, False)
                            m.oval((0, 0, 0.193), (0.11, 0.257, 0.12), SUNSET, LIGHT, 8, 5)
                m.block((0, y + h - 0.145, depth), (2 * half + 0.91, 0.394, 0.732), BLUE, TIMBER, 0)
                m.block(
                    (0, y + h - 0.287, depth + 0.374), (2 * half + 0.96, 0.059, 0.101), EDGE, GOLD, 0
                )
        rise = 2.46 if tier < 2 else 3.1
        roof(
            m,
            (0, y + h, 0),
            w + 2.291,
            r + 2.31,
            rise,
            max(0.715, w - 3.57),
            1.479 if not tier else 1.26,
            False,
        )
        for s in BOTH:
            for t in BOTH:
                bell(m, (s * (w + 2.127), y + h + 1.0, t * (r + 2.151)), 0.927)
    for s in BOTH:
        for i in range(2):
            x = s * (7.63 + i * 3.44)
            m.lathe((x, 0, 6.28), [(-1.0, 0.163), (8.7, 0.123), (9.7, 0.011)], GILT, GOLD, 9)
            m.beam((x - 1.37, 8.06, 6.28), (x + 1.37, 8.06, 6.28), 0.101, GILT, GOLD)
            banner(cloth, (x, 8.03, 6.34), 1.85, 5.97, (i + 2) * s, RED)
        with m.at((s * 3.08, 5.59, 6.23)):
            lantern_body(m, 1.54, False)
            m.tube([(0, 0.37, 0), (0, 1.43, 0)], 0.036, BRONZE, GOLD, 6)
    m.lathe(
        (0, 18.42, 0),
        [(0, 0.638), (0.781, 0.561), (1.4, 0.38), (2.64, 0.156), (5.232, 0.008)],
        GILT,
        GOLD,
        10,
    )
    for i in range(7):
        m.ring((0, 19.884 + i * 0.34, 0), 0.551 - 0.067 * i, 0.066, EDGE, GOLD, 14, 5)
    m.oval((0, 22.43, 0), (0.179, 0.369, 0.179), ICE, LIGHT, 10, 6)
    return [m, cloth]


def horn(m, s, y, a, b, scale, col):
    path = [
        (s * a, y, 0),
        (s * (a + 0.639 * scale), y + 0.291 * scale, 0),
        (s * (a + 1.038 * scale), y + 0.846 * scale, 0),
        (s * (a + 0.93 * scale), y + 1.4 * scale, 0),
        (s * (a + 0.616 * scale), y + 1.998 * scale, 0),
    ]
    m.tube(path, [b * 0.622, b, b * 0.731, b * 0.371, 0.003], col, GOLD, 6, axis=Z, smooth=False)
    m.tube(
        [V(p) + Z * b * 0.76 for p in path],
        [b * 0.29, b * 0.29, b * 0.24, b * 0.159, 0.002],
        EDGE,
        GOLD,
        5,
        axis=Z,
    )


def conductor():
    m = Carving("CloudSpire")
    cloth = Carving("SilkStreamers")
    m.lathe(
        ORIGIN,
        [
            (-4, 1.81),
            (0.348, 1.7),
            (0.423, 1.55),
            (0.55, 1.54),
            (0.896, 1.041),
            (1.1, 1.08),
            (1.45, 0.771),
            (6.91, 0.53),
            (7.348, 0.854),
            (7.83, 0.84),
        ],
        BASALT,
        STONE,
        8,
        smooth=False,
    )
    for y, r in [
        (0.48, 1.59),
        (0.964, 1.136),
        (1.4, 0.887),
        (6.13, 0.728),
        (6.69, 0.704),
        (7.345, 0.923),
    ]:
        m.lathe(
            ORIGIN, [(y - 0.08, r), (y + 0.089, r), (y + 0.14, r - 0.081)], GILT, GOLD, 8, smooth=False
        )
    for j in range(8):
        a = (j + 0.5) * tau / 8
        with m.at(ORIGIN, a):
            m.tube(
                [(0, 1.43, 0.751), (0, 2.11, 0.724), (0, 5.43, 0.612), (0, 6.15, 0.542)],
                [0.006, 0.082, 0.052, 0.01],
                GLOW,
                LIGHT,
                5,
            )
            m.tube(
                [(0, 7.54, 0.619), (0, 8.061, 0.86), (0, 8.51, 0.92)],
                [0.211, 0.138, 0.007],
                BRONZE,
                GOLD,
                6,
            )
    with m.at((0, 8.783, 0), rotation=turn("X", pi / 2)):
        m.ring(ORIGIN, 1.27, 0.106, GILT, GOLD, 36, 6)
        m.ring(ORIGIN, 1.063, 0.038, FLAME, LIGHT, 36, 5)
    m.lathe((0, 8.77, 0), [(-0.927, 0.019), (0, 0.471), (0.961, 0.007)], ICE, LIGHT, 6, smooth=False)
    for s in BOTH:
        horn(m, s, 7.18, 0.81, 0.211, 1.64, GILT)
        bell(m, (s * 1.96, 8.01, 0), 0.781)
        banner(cloth, (s * 1.63, 7.88, 0.02), 0.59, 3.613, s * 1.462, VERMILION)
    m.lathe(
        (0, 10.01, 0),
        [(0, 0.27), (0.36, 0.19), (0.49, 0.231), (2.34, 0.005)],
        EDGE,
        GOLD,
        7,
        smooth=False,
    )
    return [m, cloth]


def pier():
    m = Carving("DragonPier")
    m.lathe(
        ORIGIN,
        [
            (-18.0, 2.47),
            (-1, 2.59),
            (0.3, 2.45),
            (0.81, 2.13),
            (1.42, 2.22),
            (1.73, 1.58),
            (15.8, 1.419),
            (16.77, 2.04),
            (17.36, 2.08),
            (17.43, 1.66),
            (25.0, 1.52),
            (26.0, 2.61),
            (27.0, 2.69),
        ],
        BLUE,
        STONE,
        12,
        smooth=False,
    )
    for y, r in [
        (-1.95, 2.67),
        (0.27, 2.62),
        (1.36, 2.27),
        (2.31, 1.674),
        (3.11, 1.677),
        (11.871, 1.73),
        (13.12, 1.71),
        (15.8, 1.63),
        (16.8, 2.15),
        (17.31, 2.23),
        (23.0, 1.84),
        (25.62, 2.27),
        (26.81, 2.84),
    ]:
        m.lathe(
            ORIGIN,
            [(y - 0.13, r - 0.091), (y - 0.09, r), (y + 0.09, r), (y + 0.136, r - 0.091)],
            GILT,
            GOLD,
            12,
            smooth=False,
        )
        m.ring((0, y + 0.184, 0), r - 0.079, 0.038, FLAME if y > 0.8 else GLOW, LIGHT, 12, 4)
    for j in range(12):
        with m.at(ORIGIN, tau * (j + 0.5) / 12):
            m.beam((0, 3.2, 1.481), (0, 11.84, 1.436), 0.112, BRONZE, GOLD)
            m.beam((0, 17.5, 1.573), (0, 22.91, 1.491), 0.049, GLOW, LIGHT)
            m.tube(
                [(0, 11.8, 1.502), (0, 12.52, 1.935), (0, 13.26, 1.518)],
                [0.141, (0.454, 0.394), 0.063],
                EDGE if j % 2 else GILT,
                GOLD,
                5,
                axis=X,
                smooth=False,
            )
            if j % 3 == 0:
                m.tube(
                    [(0, 1.58, 2.07), (0, 2.618, 2.436), (0, 3.56, 2.02)],
                    [0.174, (0.521, 0.411), 0.007],
                    GILT,
                    GOLD,
                    6,
                    axis=X,
                    smooth=False,
                )
                m.oval((0, 2.5, 2.72), (0.176, 0.39, 0.159), FLAME, LIGHT, 6, 4)
    # Spine along a helix. The head sits clear of the upper hoop at the inward side.
    path = [polar((i / 39.0 - 1) * tau * 1.28, 1.65, 3.117 + i * 0.186) for i in range(40)]
    m.tube(path, [0.106 + 0.00984 * i for i in range(40)], JADE, GLASS, 9)
    for j in range(37):
        p = path[j + 1]
        r = 0.141 + j * 0.0091
        with m.at(p, (float(j + 1) / 39 - 1) * tau * 1.28):
            m.tube(
                [(0, 0, r * 0.673), (-r * 0.673, 0.147, r * 1.326), (-r * 1.117, 0.361, r * 1.46)],
                [r * 0.571, r * 0.38, 0.002],
                GILT,
                GOLD,
                5,
                axis=Y,
            )
            for sign in BOTH:
                m.tube(
                    [
                        (0, r * sign * 0.44, 0),
                        (0.113, r * sign * 0.926, r * 0.512),
                        (-0.17, r * sign * 0.82, r * 0.986),
                    ],
                    [0.136, 0.162, 0.006],
                    ICE if j % 4 == 0 else BRONZE,
                    GOLD,
                    5,
                )
    with m.at((0, 10.591, 2.03), scale=1.13):
        m.oval(ORIGIN, (0.771, 0.586, 0.709), JADE, GLASS, 12, 6)
        m.oval((0, -0.234, 0.595), (0.649, 0.267, 0.601), BLUE, STONE, 10, 5)
        m.oval((0, -0.494, 0.753), (0.536, 0.119, 0.514), BRONZE, GOLD, 10, 4)
        m.oval((0, -0.653, 1.18), (0.331, 0.397, 0.322), GLOW, LIGHT, 10, 5)
        for s in BOTH:
            m.oval((s * 0.405, 0.076, 0.578), (0.167, 0.124, 0.154), SUNSET, LIGHT, 8, 4)
            m.oval((s * 0.245, -0.138, 1.104), (0.135, 0.081, 0.089), COAL, STONE, 7, 4)
            m.branch(
                [
                    (s * 0.296, 0.296, -0.031, 0.194),
                    (s * 0.81, 0.86, -0.316, 0.116),
                    (s * 0.887, 1.473, -0.71, 0.008),
                ],
                GILT,
                GOLD,
                7,
            )
            m.branch(
                [(s * 0.646, 0.691, -0.214, 0.093), (s * 1.176, 1.18, -0.411, 0.006)], EDGE, GOLD, 6
            )
            m.branch(
                [
                    (s * 0.086, 0.19, 0.698, 0.131),
                    (s * 0.45, 0.34, 0.604, 0.15),
                    (s * 1.14, 0.612, 0.26, 0.012),
                ],
                GILT,
                GOLD,
                7,
            )
            m.branch(
                [
                    (s * 0.37, -0.192, 1.011, 0.047),
                    (s * 1.121, -0.13, 1.133, 0.027),
                    (s * 1.447, 0.38, 0.617, 0.001),
                ],
                EDGE,
                GOLD,
                5,
            )
            for i in range(4):
                m.tube(
                    [
                        (s * 0.443, -0.27 + i * 0.14, 0.26),
                        (s * 0.86, -0.449 + i * 0.17, 0.167),
                        (s * 1.59, -0.874 + i * 0.321, -0.198),
                    ],
                    [0.26, 0.169, 0.004],
                    GILT if i % 2 else JADE,
                    GOLD,
                    6,
                )
        m.lathe((0, 0, 1.18), [(-2.728, 0.011), (-1.631, 0.072), (-0.842, 0.041)], ICE, LIGHT, 6)
    return [m]


def span():
    m = Carving("Span")
    # Interlocked bronze links span two columns 30 degrees apart on a 25.2 m radius.
    length = 2 * 25.2 * sin(pi / 12)

    def catenary(t):
        return V(((t - 0.5) * length, -2.63 * 4 * t * (1.0 - t), 0.0))

    for j in range(27):
        p = catenary(j / 26)
        slope = (j / 13 - 1.0) * 0.667
        angle = 1.19 if j % 2 else -0.239
        with m.at(p, rotation=turn("Z", slope) @ turn("X", angle)):
            loop = [(0.399 * cos(tau * k / 12), 0, 0.211 * sin(tau * k / 12)) for k in range(13)]
            m.tube(loop, 0.062, BRONZE if j % 4 else EDGE, GOLD, 5, axis=Y, caps=False)
    m.tube([catenary(j / 30) + Y * 0.12 for j in range(31)], 0.021, FLAME, LIGHT, 5, axis=Y)
    for t in [0.176, 0.5, 0.824]:
        with m.at(catenary(t) - Y * 0.13):
            bell(m, ORIGIN, 1.153 if t == 0.5 else 0.724)
    m.block((0, 9.61, 0), (length, 0.92, 1.81), DEEP, TIMBER, 0.086)
    for y in (9.093, 9.364, 10.16):
        m.block((0, y, 0), (length, 0.148, 2.03), GILT, GOLD, 0)
    for s in BOTH:
        for i in range(4):
            m.beam((s * 6.0, 6.6 + i * 0.6, 0), (s * (3.19 - i * 0.104), 9.16, 0), 0.24, BRONZE, GOLD)
    # Raised foundation, below the combat plane.
    m.block((0, -18.01, 0), (length, 10.27, 2.31), DEEP, STONE, 0.061)
    for y in (-12.971, -13.313, -15.47):
        m.block((0, y, 0), (length, 0.16, 2.62), GILT, GOLD, 0.032)
    return [m]


def armillary():
    # The axis of each independent body is the crystal centre. The model is hung
    # clear of the floor so the rings can actually precess around one another.
    fixed = Carving("Astrolabe")
    gold = Carving("Armillary")
    band = Carving("Ecliptic")
    gem = Carving("Thunderheart")
    for m, radius, n in [(fixed, 6.312, 16), (gold, 5.297, 12), (band, 3.573, 8)]:
        with m.at(rotation=turn("X", pi / 2)):
            m.ring(ORIGIN, radius, 0.297, BLUE, STONE, 96, 10)
            m.ring(ORIGIN, radius - 0.281, 0.046, FLAME if m == band else EDGE, GOLD, 96, 5)
            m.ring(ORIGIN, radius + 0.281, 0.082, GILT, GOLD, 96, 6)
            m.ring((0, -0.27, 0), radius, 0.048, ICE if m == fixed else GLOW, LIGHT, 96, 5)
            for j in range(n):
                with m.at(ORIGIN, j * tau / n):
                    w = 0.693 if j % 2 == 0 else 0.431
                    m.tube(
                        [(0, 0, radius - w), (0, 0, radius), (0, 0, radius + w * 1.368)],
                        [0.034, (0.409, 0.367), 0.009],
                        GILT,
                        GOLD,
                        6,
                        axis=X,
                        smooth=False,
                    )
                    m.oval(
                        (0, -0.314, radius), (0.201, 0.177, 0.293), ICE if j % 2 else SUNSET, LIGHT, 8, 5
                    )
                    for k in range(1, 6):
                        with m.at(ORIGIN, tau * k / (n * 6)):
                            m.block(
                                (0, -0.296, radius),
                                (0.058, 0.067, 0.184 if k != 3 else 0.379),
                                EDGE,
                                GOLD,
                                0,
                            )
        if m == fixed:
            for s in BOTH:
                with m.at((s * 5.391, -3.144, 0), scale=1.07):
                    horn(m, s, 0.0, 0.011, 0.38, 2.349, GILT)
    for j in range(7):
        angle = j * tau / 7
        with gem.at(ORIGIN, angle):
            gem.tube(
                [
                    (0, -1.546, 0.71),
                    (0, -0.6, 1.371),
                    (0, 0.471, 1.637),
                    (0, 1.3, 1.387),
                    (0, 2.13, 0.83),
                ],
                [0.09, 0.381, 0.422, 0.269, 0.003],
                JADE if j % 2 else GILT,
                GOLD,
                6,
                smooth=False,
            )
            gem.tube(
                [(0, -1.498, 0.82), (0, 0.47, 2.0), (0, 1.516, 1.453)],
                [0.007, 0.112, 0.005],
                ICE,
                LIGHT,
                5,
            )
    gem.lathe(
        ORIGIN,
        [(-2.97, 0.003), (-0.679, 1.17), (0.467, 1.246), (2.964, 0.008)],
        ICE,
        LIGHT,
        9,
        smooth=False,
    )
    gem.ring(ORIGIN, 2.18, 0.043, FLAME, LIGHT, 48, 5)
    return [fixed, gold, band, gem]
