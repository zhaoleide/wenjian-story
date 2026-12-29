"""Valley deer, long-tailed firebirds and the wardens of the sky court.
The parts have named pivots so that the game can combine procedural motion and
a frozen pose. The larger forms add their own silhouette, trim and headpieces.
"""

from math import pi, tau, sin, cos
from random import Random
from forge import (
    Carving,
    V,
    X,
    Y,
    Z,
    Matrix,
    ORIGIN,
    PAINT,
    GOLD,
    GLASS,
    INK,
    LIGHT,
    TIMBER,
    BOTH,
    polar,
    colors,
    shade,
)
from terrace import GILT, BRONZE, EDGE, DEEP, TEAL
from spirits import NIGHT, ICE, BONE, BLUE, SNOW, FIRE, CINNABAR, SABLE
from timbers import tassel

PEACOCK = 0x0C6368
INK_BLUE = 0x122B49
JADE = 0x58CDC0
MINT = 0xC2FFCD
AMBER = 0xFFB62C
CORAL = 0xCE2345
WINE = 0x771834


def lr(sign):
    return "L" if sign == 1 else "R"


def diadem(obj, p, r, shade0, spikes):
    with obj.at(p, rotation=Matrix.Rotation(pi * 0.5, 3, "X")):
        obj.ring(ORIGIN, r, 0.024, GILT, GOLD, 44, 6)
        obj.ring(ORIGIN, r * 0.881, 0.012, shade0, LIGHT, 44, 5)
        for j in range(spikes):
            with obj.at(ORIGIN, tau * j / spikes):
                obj.tube(
                    [(0, 0, r * 0.831), (0, 0, r * 1.017), (0, 0, r * (1.29 if j % 3 == 0 else 1.147))],
                    [(0.017, 0.017), (0.066, 0.049), (0.004, 0.002)],
                    EDGE,
                    GOLD,
                    6,
                    axis=X,
                )
                if j % 3 == 0:
                    obj.oval((0, -0.047, r * 1.024), (0.028, 0.021, 0.048), shade0, LIGHT, 7, 4)


def roe_foot(s, rear, skin, guard):
    foot = ("Rear" if rear else "Fore") + lr(s)
    x = s * (0.184 if rear else 0.157)
    z = -0.463 if rear else 0.423
    upper = Carving(foot, (x, 0.983, z))
    knee = V((x, 0.398, z - (0.168 if rear else 0.033)))
    heel = V((x, 0.123, z - (0.088 if rear else -0.022)))
    lower = Carving("Paw" + foot, knee)
    upper.branch(
        [
            (x, 1.104, z, 0.043, 0.039),
            (x, 0.914, z, 0.121, 0.173),
            (x, 0.715, z + (0.133 if rear else -0.07), 0.09, 0.091),
            (x, 0.579, z + (0.098 if rear else -0.068), 0.054, 0.076),
            (*knee, 0.056, 0.066),
        ],
        lambda u, v: colors(skin, PEACOCK, v**2),
        PAINT,
        10,
        steps=3,
        axis=X,
    )
    upper.oval(knee, 0.066, PEACOCK, PAINT, 9, 5)
    lower.tube(
        [knee, knee.lerp(heel, 0.45), heel],
        [0.056, 0.036, 0.049],
        lambda u, v: colors(PEACOCK, INK_BLUE, v),
        PAINT,
        9,
    )
    for i in range(3 if guard else 1):
        p = knee.lerp(heel, 0.232 + 0.119 * i)
        lower.ring(p, 0.058, 0.012, EDGE if i != 1 else JADE, GOLD if i != 1 else LIGHT, 10, 4)
    for k in BOTH:
        bottom = heel + V((k * 0.027, -0.115, 0.054))
        lower.tube(
            [heel, bottom + Y * 0.036, bottom],
            [(0.027, 0.031), (0.037, 0.082), (0.035, 0.078)],
            0x18283B,
            PAINT,
            8,
            axis=X,
        )
    return [upper, lower]


def horn(m, s, big):
    root = V((0.134 * s, 1.873, 0.627))
    with m.at(root, 0, 1.18 if big else 0.653):
        m.tube([(0, -0.06, 0), (0.041 * s, 0.14, -0.022)], [0.069, 0.051], TEAL, PAINT, 8)
        m.ring((0.032 * s, 0.103, -0.021), 0.062, 0.018, EDGE, GOLD, 10, 5)

        def branch(data):
            m.branch(
                [(x * s, y, z, r) for x, y, z, r in data],
                lambda u, v: colors(BRONZE, EDGE, v**0.49),
                GOLD,
                8,
                3,
            )

        branch(
            [
                (0, 0, 0, 0.051),
                (0.1, 0.196, -0.056, 0.056),
                (0.381, 0.329, -0.243, 0.039),
                (0.593, 0.499, -0.331, 0.029),
                (0.611, 0.789, -0.433, 0.005),
            ]
        )
        branch(
            [(0.234, 0.269, -0.132, 0.041), (0.176, 0.471, -0.221, 0.029), (0.243, 0.665, -0.292, 0.004)]
        )
        branch(
            [(0.423, 0.366, -0.267, 0.033), (0.426, 0.608, -0.237, 0.022), (0.488, 0.751, -0.247, 0.004)]
        )
        branch(
            [(0.521, 0.436, -0.3, 0.026), (0.741, 0.538, -0.306, 0.014), (0.851, 0.687, -0.316, 0.003)]
        )
        branch([(0.044, 0.141, -0.028, 0.036), (0.066, 0.32, 0.08, 0.021), (0.027, 0.414, 0.105, 0.002)])
        if big:
            for x, y, z in [(0.555, 0.486, -0.211), (0.177, 0.465, -0.105)]:
                m.tube([(x * s, y, z - 0.114), (x * s, y - 0.195, z - 0.103)], 0.0063, EDGE, GOLD, 5)
                m.oval((x * s, y - 0.21, z - 0.109), (0.035, 0.069, 0.033), ICE, LIGHT, 9, 6)
            for j in range(6):
                p = V(((0.323 + j * 0.049) * s, 0.31 + 0.037 * j, -0.214 - 0.025 * j))
                m.branch(
                    [
                        (*p, 0.012),
                        (*(p + V((s * 0.06, 0.045, 0.013))), 0.04),
                        (*(p + V((s * 0.149, 0.082, 0.047))), 0.001),
                    ],
                    MINT,
                    GLASS,
                    6,
                    2,
                )


def deer(big):
    chest = Carving("Chest", (0, 0.978, 0))
    head = Carving("Head", (0, 1.565, 0.571))
    tail = Carving("Tail", (0, 1.128, -0.641))
    skin = 0xDAF7EB if big else 0x3FA995
    mane = 0xB3FFE6 if big else BONE
    chest.branch(
        [
            (0, 1.071, -0.696, 0.115, 0.127),
            (0, 1.046, -0.472, 0.309, 0.301),
            (0, 0.966, -0.041, 0.293, 0.29),
            (0, 0.997, 0.301, 0.271, 0.352),
            (0, 1.141, 0.486, 0.197, 0.243),
            (0, 1.349, 0.526, 0.163, 0.172),
            (0, 1.611, 0.574, 0.157, 0.137),
            (0, 1.697, 0.631, 0.128, 0.119),
        ],
        lambda u, v: colors(skin, mane, min(1.0, 0.28 + 0.73 * sin(tau * u - 0.27) + 0.321 * v)),
        PAINT,
        19,
        4,
        axis=X,
    )
    tail.branch(
        [
            (0, 1.091, -0.593, 0.058, 0.061),
            (0, 1.162, -0.753, 0.106, 0.115),
            (0, 1.303, -0.891, 0.073, 0.065),
            (0, 1.424, -0.987, 0.003, 0.007),
        ],
        lambda u, v: colors(skin, BONE, v),
        PAINT,
        10,
        4,
        axis=X,
    )
    for j in range(8):
        y = 1.071 + 0.086 * j
        chest.branch(
            [(0, y + 0.069, 0.403, 0.08), (0, y, 0.279, 0.099), (0, y - 0.11, 0.037 + 0.028 * j, 0.001)],
            lambda u, v: colors(PEACOCK, JADE, v),
            PAINT,
            8,
            3,
            axis=X,
        )
    for j, (y, r) in enumerate([(1.369, 0.192), (1.421, 0.184), (1.469, 0.186)]):
        chest.ring((0, y, 0.515), r, 0.013 if j != 1 else 0.038, EDGE if j != 1 else TEAL, GOLD)
    chest.oval((0, 1.282, 0.729), (0.078, 0.104, 0.048), GILT, GOLD)
    chest.oval((0, 1.289, 0.762), (0.053, 0.068, 0.032), ICE, LIGHT)
    if big:
        diadem(chest, (0, 1.501, -0.412), 0.761, JADE, 15)
    head.branch(
        [
            (0, 1.72, 0.498, 0.102, 0.118),
            (0, 1.734, 0.643, 0.231, 0.241),
            (0, 1.711, 0.802, 0.211, 0.196),
            (0, 1.639, 0.946, 0.132, 0.111),
            (0, 1.602, 1.061, 0.109, 0.074),
            (0, 1.628, 1.096, 0.061, 0.046),
        ],
        lambda u, v: colors(mane, skin, 0.81 * sin(tau * u) + 0.94 - v * 0.52),
        PAINT,
        24,
        4,
        axis=X,
    )
    head.oval((0, 1.645, 1.098), (0.076, 0.04, 0.035), NIGHT, PAINT)
    head.oval((0, 1.832, 0.902), (0.043, 0.072, 0.026), GILT, GOLD)
    head.oval((0, 1.831, 0.922), (0.021, 0.048, 0.017), AMBER if not big else JADE, LIGHT)
    for s in BOTH:
        horn(head, s, big)
        head.branch(
            [
                (0.139 * s, 1.807, 0.638, 0.051, 0.05),
                (0.313 * s, 1.921, 0.578, 0.116, 0.054),
                (0.521 * s, 2.025, 0.458, 0.007, 0.005),
            ],
            lambda u, v: colors(skin, mane, v),
            PAINT,
            11,
            4,
            axis=Y,
        )
        head.branch(
            [
                (0.166 * s, 1.808, 0.687, 0.009),
                (0.312 * s, 1.913, 0.646, 0.069),
                (0.463 * s, 1.993, 0.528, 0.003),
            ],
            0xE18C72 if not big else PEACOCK,
            PAINT,
            9,
            3,
        )
        with head.at((0.16 * s, 1.719, 0.909), 0.84 * s):
            head.oval(ORIGIN, (0.071, 0.072, 0.032), INK_BLUE, PAINT, 15, 8)
            head.oval((0, -0.003, 0.016), (0.052, 0.056, 0.029), 0xA4793B, GOLD, 14, 7)
            head.oval((0.002, -0.002, 0.031), (0.033, 0.052, 0.018), NIGHT, PAINT, 14, 7)
            head.oval((-0.016, 0.022, 0.049), 0.015, SNOW, LIGHT, 8, 5)
            head.branch(
                [
                    (-0.047 * s, 0.047, 0.024, 0.009),
                    (0.033 * s, 0.068, 0.015, 0.012),
                    (0.121 * s, 0.08, -0.037, 0.003),
                ],
                NIGHT,
                PAINT,
                6,
                3,
            )
        for j in range(5):
            head.oval(
                (s * (0.195 + 0.008 * j), 1.667 - 0.021 * cos(j * 0.716), 0.837 - 0.049 * j),
                (0.013, 0.016, 0.013),
                EDGE,
                GOLD,
                7,
                4,
            )
        for j in range(7):
            z = 0.342 - 0.124 * j
            spot = 0.266 + 0.053 * cos(j * 0.862)
            chest.oval(
                (s * spot, 1.029 + 0.061 * sin(j * 1.77), z), (0.024, 0.033, 0.057), MINT, GLASS, 8, 4
            )
        if big:
            for j in range(5):
                p = V((s * 0.161, 1.147, 0.389 - 0.047 * j))
                chest.branch(
                    [
                        (*p, 0.041),
                        (*(p + V((0.232 * s, 0.147, -0.271))), 0.097),
                        (*(p + V((s * (0.44 + 0.068 * j), 0.133 + 0.143 * j, -0.942))), 0.002),
                    ],
                    lambda u, v: colors(TEAL, JADE if j % 2 else EDGE, v),
                    GOLD,
                    9,
                    4,
                )
    parts = [chest, head, tail]
    for s in BOTH:
        for rear in [False, True]:
            parts += roe_foot(s, rear, skin, big)
    return parts


def roe():
    return deer(False)


def stag():
    return deer(True)


def feather(m, p, q, axis, width, bow, base, tip, shine=False, eye=False):
    p, q, axis = V(p), V(q), V(axis).normalized()
    normal = (q - p).cross(axis).normalized()
    if normal.dot(Y) < 0:
        normal = -normal

    def pos(u, v):
        broad = (max(0.006, sin(pi * v))) ** 0.673
        nick = 0.083 * sin(44 * v + 0.233) + 0.044 * cos(71 * v) if u < 0.28 else 0
        return (
            p.lerp(q, v)
            + bow * sin(pi * v)
            + axis * ((2 * u - 1 + nick) * width * broad)
            + normal * (1 - abs(u * 2 - 1)) * width * 0.216 * broad
        )

    def dye(u, v):
        r = colors(base, tip, v**1.577)
        if v > 0.873 or u < 0.016:
            r = colors(r, EDGE, 0.614)
        if abs(u - 0.5) < 0.081:
            r = colors(r, BONE, 0.437)
        return shade(r, 1.12 - 0.28 * u)

    m.patch(4, 10, pos, dye, GLASS if shine else PAINT)
    m.tube(
        [pos(0.5, j / 10) for j in range(11)],
        [0.011 * (1.0 - j * 0.088) for j in range(11)],
        EDGE,
        GOLD,
        4,
    )
    if eye:
        for k, (lo, hi, color) in enumerate(
            [(0.42, 0.91, EDGE), (0.54, 0.887, 0x125674), (0.61, 0.839, ICE)]
        ):

            def oval(u, v):
                return (
                    pos(0.5 + (0.36 - 0.081 * k) * sin(pi * v) * (2 * u - 1), lo + v * (hi - lo))
                    + normal * (k + 1) * 0.0063
                )

            m.patch(5, 8, oval, color, LIGHT if k == 2 else GOLD)


def flight_feathers(s, big):
    shoulder = V((0.208 * s, 0.102, 0.146))
    wing = Carving("Wing" + lr(s), shoulder)
    span = 2.367 if big else 1.924
    elbow = V((0.844 * s, 0.408, 0.067))
    wrist = V((1.473 * s, 0.472, 0.217))
    wing.branch(
        [(*shoulder, 0.157, 0.209), (*elbow, 0.152, 0.213), (*wrist, 0.063, 0.131)],
        lambda u, v: colors(WINE, CINNABAR, v),
        PAINT,
        12,
        steps=3,
        axis=Y,
    )
    for i in range(10):
        f = i / 9.0
        p = shoulder.lerp(wrist, 0.09 + 0.722 * f)
        p.y += 0.141 * sin(f * pi)
        end = V(((0.451 + span * 0.851 * f) * s, 0.271 * f + 0.986 * f**3 + 0.08, -1.344 + 0.961 * f**2))
        feather(
            wing,
            p,
            end,
            (s * (1 - f), -0.36 * f, -f),
            0.198 + 0.031 * sin(f * pi),
            V((0.24 * s, -0.31 * f + 0.096, 0.0)),
            WINE if not big else 0x2D2748,
            CINNABAR if i % 2 else 0xF98C31,
            i % 4 == 0,
        )
    for j in range(2):
        for i in range(8):
            f = i / 7
            p = shoulder.lerp(elbow, 0.27 + f * 0.731)
            p += V((0, 0.044 + 0.053 * j, 0.094 * j))
            end = V(
                (
                    (0.43 + 1.442 * f - 0.364 * j) * s,
                    0.245 + 0.431 * f + 0.14 * j,
                    -1.046 + 0.864 * f + 0.293 * j,
                )
            )
            feather(
                wing,
                p,
                end,
                (s * (1.0 - f), -0.41 * f, -f),
                0.141 - 0.018 * j,
                V((s * 0.16, 0.011, -0.014)),
                CORAL if j else WINE,
                AMBER if i % 3 else BONE,
                bool(j),
            )
    wing.branch(
        [
            (*shoulder, 0.033),
            (*(elbow + V((0, 0.09, 0.173))), 0.058),
            (*(wrist + V((0, 0.031, 0.087))), 0.007),
        ],
        EDGE,
        GOLD,
        6,
        steps=4,
    )
    for j in range(3):
        a = elbow + V((s * 0.098 * j, 0.011, 0.161))
        wing.oval(a, (0.071, 0.081, 0.084), GILT, GOLD, 7, 5)
        wing.oval(a + Z * 0.049, (0.051, 0.059, 0.057), ICE if big else FIRE, LIGHT, 7, 5)
    return wing


def phoenix(big):
    breast = Carving("Chest")
    skull = Carving("Head", (0, 0.392, 0.455))
    small = CORAL if not big else 0xDC3827
    breast.branch(
        [
            (0, 0.038, -0.613, 0.103, 0.128),
            (0, 0.013, -0.338, 0.249, 0.189),
            (0, 0.0, 0.113, 0.316, 0.318),
            (0, 0.098, 0.333, 0.271, 0.298),
            (0, 0.316, 0.431, 0.131, 0.184),
            (0, 0.54, 0.514, 0.154, 0.147),
        ],
        lambda u, v: colors(small, 0xFFDC8A, 0.031 + 0.784 * sin(tau * u) + 0.21 * v),
        PAINT,
        21,
        4,
        axis=X,
    )
    breast.ring((0, 0.24, 0.375), 0.249, 0.037, GILT, GOLD)
    breast.oval((0, 0.174, 0.627), (0.062, 0.083, 0.034), ICE, LIGHT)
    skull.oval((0, 0.58, 0.537), (0.194, 0.194, 0.232), small, PAINT, 22, 12)
    skull.branch(
        [
            (0, 0.557, 0.673, 0.128, 0.071),
            (0, 0.546, 0.793, 0.081, 0.057),
            (0, 0.476, 0.889, 0.003, 0.002),
        ],
        EDGE,
        GOLD,
        9,
        4,
        axis=X,
    )
    skull.branch(
        [
            (0, 0.484, 0.674, 0.085, 0.033),
            (0, 0.469, 0.796, 0.037, 0.013),
            (0, 0.484, 0.846, 0.001, 0.002),
        ],
        BRONZE,
        GOLD,
        9,
        4,
        axis=X,
    )
    for s in BOTH:
        with skull.at((s * 0.119, 0.589, 0.706), s * 0.718):
            skull.oval(ORIGIN, (0.087, 0.053, 0.032), NIGHT, PAINT, 16, 7)
            skull.oval((-0.009 * s, 0.0, 0.026), (0.039, 0.047, 0.024), AMBER, LIGHT, 14, 8)
            skull.oval((-0.01 * s, 0.0, 0.041), (0.019, 0.034, 0.011), NIGHT, PAINT, 9, 6)
            skull.oval((-0.017, 0.008, 0.054), 0.008, BONE, LIGHT, 7, 4)
        for j in range(3):
            p = (s * 0.04, 0.623 + 0.019 * j, 0.711)
            q = (s * (0.362 - 0.041 * j), 0.647 + 0.109 * j, 0.182 - 0.04 * j)
            feather(
                skull,
                p,
                q,
                (s * 0.58, 0.94, 0.0),
                0.069,
                V((0.069 * s, 0.023, -0.035)),
                CINNABAR,
                EDGE if j != 1 else WINE,
                j == 2,
            )
        for j in range(3):
            p = V((s * (0.028 + 0.061 * j), 0.718, 0.582))
            end = V((s * (0.086 + 0.083 * j), 1.051 - 0.138 * j, -0.081))
            skull.branch(
                [(*p, 0.029), (*(p.lerp(end, 0.421) + Y * 0.137), 0.056), (*end, 0.019)],
                lambda u, v: colors(AMBER, WINE, v),
                GLASS,
                8,
                4,
            )
            skull.oval(end, 0.04, ICE if big else FIRE, LIGHT, 8, 5)
        # Talons tuck close to the body in flight.
        p = V((s * 0.158, -0.18, -0.073))
        a = p + V((s * 0.054, -0.198, -0.233))
        breast.tube([p, a], [0.081, 0.028], GILT, GOLD, 7)
        for j in [-1, 0, 1]:
            breast.branch(
                [
                    (*a, 0.022),
                    (*(a + V((j * 0.037, -0.041, 0.069))), 0.011),
                    (*(a + V((j * 0.051, -0.11, 0.102))), 0.001),
                ],
                BRONZE,
                GOLD,
                6,
                2,
            )
    if big:
        diadem(breast, (0, 0.547, -0.513), 0.768, AMBER, 18)
    parts = [breast, skull, flight_feathers(1, big), flight_feathers(-1, big)]
    for j in range(9 if big else 5):
        s = (-1 if j % 2 else 1) * ((j + 1) // 2)
        a = V((0.032 * s, 0.034, -0.428))
        p = Carving("Tail" + str(j + 1), a)
        end = V((s * 0.431, -0.72 + 0.218 * abs(s), (-2.91 if big else -2.26) + 0.213 * abs(s)))
        feather(
            p,
            a,
            end,
            (1, 0.25 * s, 0.211 * s),
            0.156 if big else 0.134,
            V((0.131 * s, 0.264 - 0.116 * abs(s), 0)),
            WINE,
            AMBER if j % 2 else CORAL,
            True,
            big or j % 2 == 0,
        )
        parts.append(p)
    return parts


def bird():
    return phoenix(False)


def firebird():
    return phoenix(True)


def blade(m, height, glow):
    """A faceted jian, hilt at origin, tip points up."""
    m.lathe(
        ORIGIN,
        [(-0.291, 0.034), (-0.232, 0.049), (0.144, 0.037), (0.201, 0.059), (0.226, 0.121)],
        WINE,
        PAINT,
        9,
    )
    m.oval((0, -0.281, 0), (0.056, 0.089, 0.051), GILT, GOLD)
    for j in range(5):
        m.ring((0, -0.211 + j * 0.076, 0), 0.044, 0.008, EDGE, GOLD, 9, 4)
    for side in BOTH:
        m.branch(
            [(0, 0.19, 0, 0.044), (side * 0.176, 0.222, 0, 0.042), (side * 0.276, 0.322, 0, 0.012)],
            EDGE,
            GOLD,
            7,
            3,
        )
        m.tube(
            [(0, 0.193, 0.034), (side * 0.127, 0.248, 0.022), (side * 0.033, 0.428, 0.011)],
            0.019,
            GILT,
            GOLD,
            5,
        )
    m.oval((0, 0.239, 0.062), 0.051, glow, LIGHT, 9, 5)
    m.lathe(
        ORIGIN,
        [
            (0.228, (0.091, 0.036)),
            (0.436, (0.097, 0.036)),
            (height * 0.862, (0.068, 0.027)),
            (height, (0.001, 0.001)),
        ],
        lambda u, v: colors(0x3C6D96, 0xBDFBFC, v * 0.85 + 0.28 * (cos(u * tau) ** 4)),
        GOLD,
        4,
        smooth=False,
    )
    for j in BOTH:
        m.tube(
            [(0, 0.367, 0.051 * j), (0, height * 0.838, 0.035 * j), (0, height, 0.004 * j)],
            [0.009, 0.006, 0.001],
            glow,
            LIGHT,
            5,
        )


def warden(big):
    cloth = 0x20325F if big else TEAL
    steel = 0x394368 if big else 0x225969
    dye = 0xDAABFF if big else ICE
    parts = []
    body = Carving("Harness", (0, 1.116, 0))
    parts.append(body)
    body.lathe(
        ORIGIN,
        [
            (0.761, (0.24, 0.184)),
            (1.068, (0.183, 0.144)),
            (1.332, (0.316, 0.201)),
            (1.479, (0.357, 0.222)),
            (1.552, (0.147, 0.122)),
            (1.683, (0.112, 0.113)),
        ],
        INK_BLUE,
        PAINT,
        14,
    )
    for j in range(4):
        w = 0.229 + j * 0.043
        with body.at((0, 1.018 + 0.116 * j, 0)):
            body.lathe(
                ORIGIN,
                [
                    (0, (w, 0.186 + j * 0.018)),
                    (0.134, (w + 0.026, 0.211 + j * 0.016)),
                    (0.15, (w + 0.026, 0.218 + j * 0.016)),
                ],
                [DEEP, steel, BRONZE],
                GOLD,
                12,
                smooth=False,
            )
    for j in range(9):
        with body.at((0, 1.043, 0), j * tau / 9):

            def point(u, t):
                a = (u - 0.5) * 0.78
                r = 0.197 + 0.253 * t + 0.026 * cos(u * pi * 6) + 0.076 * sin(t * pi)
                return polar(a, r, -t * (0.947 - 0.163 * abs(2 * u - 1)) + 0.05 * cos(u * tau))

            body.patch(
                6, 9, point, lambda u, t: colors(cloth, dye if j % 2 == 0 else GILT, t**4.61), PAINT
            )
            body.tube([point(0.92, 0.1 * i) for i in range(11)], 0.01, GILT, GOLD, 5)
            for l in range(3):
                y = 0.043 + 0.143 * l
                body.patch(
                    5,
                    3,
                    lambda u, t: point(u, y + 0.13 * t) + polar(0.71 * (u - 0.5), 0.044),
                    lambda u, t: colors(steel, BRONZE if t > 0.91 else INK_BLUE, t),
                    GOLD,
                )
    for y, w in [(1.04, 0.264), (1.011, 0.256), (0.954, 0.262)]:
        body.ring((0, y, 0), w, 0.018, GILT, GOLD)
    body.oval((0, 1, 0.244), (0.129, 0.104, 0.046), BRONZE, GOLD, 8, 4)
    body.oval((0, 1, 0.268), (0.071, 0.056, 0.041), dye, LIGHT, 8, 4)
    for side in BOTH:
        body.branch(
            [
                (0.29 * side, 1.48, 0.109, 0.04),
                (0.133 * side, 1.336, 0.273, 0.081),
                (0, 1.277, 0.276, 0.016),
            ],
            EDGE,
            GOLD,
            8,
            3,
        )
    body.oval((0, 1.307, 0.277), (0.092, 0.114, 0.055), dye, LIGHT)
    mask = Carving("Mask", (0, 1.63, 0))
    parts.append(mask)
    mask.lathe(
        ORIGIN,
        [
            (1.541, (0.041, 0.058)),
            (1.657, (0.159, 0.158)),
            (1.791, (0.177, 0.179)),
            (1.914, (0.149, 0.167)),
            (1.963, (0.067, 0.083)),
        ],
        NIGHT,
        PAINT,
        11,
    )
    mask.lathe(
        ORIGIN,
        [
            (1.767, (0.192, 0.197)),
            (1.844, (0.209, 0.217)),
            (1.962, (0.163, 0.17)),
            (2.046, (0.044, 0.037)),
        ],
        [BRONZE, steel, INK_BLUE, EDGE],
        GOLD,
        12,
        smooth=False,
    )
    for s in BOTH:
        mask.branch(
            [(0, 1.731, 0.191, 0.041), (s * 0.145, 1.794, 0.103, 0.039), (s * 0.288, 1.866, 0.0, 0.007)],
            GILT,
            GOLD,
            7,
            3,
        )
        mask.branch(
            [
                (0.023 * s, 1.711, 0.168, 0.009),
                (0.081 * s, 1.732, 0.157, 0.021),
                (0.151 * s, 1.746, 0.081, 0.002),
            ],
            dye,
            LIGHT,
            8,
            3,
        )
        mask.branch(
            [
                (0.02 * s, 1.599, 0.136, 0.013),
                (0.137 * s, 1.685, 0.12, 0.033),
                (0.239 * s, 1.753, 0.042, 0.004),
            ],
            BRONZE,
            GOLD,
            7,
            3,
        )
        mask.branch(
            [
                (0.092 * s, 1.81, 0.118, 0.042),
                (0.197 * s, 1.898, 0.146, 0.069),
                (0.333 * s, 2.058, 0.084, 0.043),
                ((0.357 if big else 0.321) * s, 2.273 if big else 2.182, 0.02, 0.003),
            ],
            lambda u, t: colors(BRONZE, EDGE, t),
            GOLD,
            9,
            2,
        )
        for j in range(5):
            t = j * 0.067
            mask.branch(
                [
                    (0.134 * s, 1.87, -0.09, 0.046),
                    (0.137 * s, 1.723, -0.271 - t, 0.083),
                    (0.264 * s, 1.304, -0.641 - t, 0.027),
                    (0.336 * s, 1.12, -0.863 - t, 0.004),
                ],
                lambda u, v: colors(INK_BLUE, cloth, v),
                PAINT,
                6,
                3,
            )
    mask.oval((0, 1.843, 0.217), (0.041, 0.097, 0.034), dye, LIGHT)
    for s in BOTH:
        with body.at((s * 0.406, 1.451, 0.0)):
            for j in range(4):
                w = 0.197 + 0.036 * j
                body.lathe(
                    (s * 0.074 * j, 0.079 * j, 0),
                    [
                        (-0.128, (w, 0.247)),
                        (-0.102, (w, 0.251)),
                        (0.023, (w * 0.819, 0.213)),
                        (0.146, (0.037, 0.049)),
                    ],
                    [GILT, steel, INK_BLUE, BRONZE],
                    GOLD,
                    9,
                    smooth=False,
                )
            body.branch(
                [
                    (s * 0.031, 0.122, 0, 0.122),
                    (s * 0.252, 0.281, 0.0, 0.107),
                    (s * 0.559, 0.516, 0.004, 0.006),
                ],
                EDGE,
                GOLD,
                8,
                3,
            )
            body.oval((s * 0.156, 0.202, 0.262), (0.059, 0.072, 0.038), dye, LIGHT, 8, 4)
        joint = V((0.439 * s, 1.366, 0.0))
        hand = V((s * 0.716, 0.976, 0.552 if s < 0 else 0.29))
        arm = Carving("Arm" + lr(s), joint)
        parts.append(arm)
        arm.tube([joint, (s * 0.59, 1.0, -0.016), hand], [0.139, 0.124, 0.069], NIGHT, PAINT, 10)
        arm.oval(hand, 0.115, steel, GOLD, 8, 6)
        arm.tube(
            [(s * 0.595, 1.0, 0.013), hand.lerp(V((s * 0.595, 1.0, 0.013)), 0.25), hand],
            [0.161, 0.131, 0.097],
            [BRONZE, steel, GILT],
            GOLD,
            9,
        )
        if big or s < 0:
            with arm.at(
                hand, rotation=Matrix.Rotation(-s * 0.723, 3, "X") @ Matrix.Rotation(-s * 0.624, 3, "Z")
            ):
                blade(arm, 1.87 if big else 1.513, dye)
        else:
            arm.oval(hand + Y * 0.098, 0.138, dye, LIGHT)
    if big:
        halo = Carving("Halo", (0, 1.371, -0.536))
        diadem(halo, halo.pivot, 1.166, dye, 18)
        parts.append(halo)
        for j in range(8):
            rot = Matrix.Rotation(j * pi * 0.25, 3, "Z")
            with halo.at(halo.pivot + rot @ V((0, 0.976, 0.0)), scale=0.61, rotation=rot):
                blade(halo, 1.186, dye)
    return parts


def sentinel():
    return warden(False)


def lord():
    return warden(True)
