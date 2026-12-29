"""Two families of original creatures. +Z is the muzzle; origins are motion pivots."""

from math import cos, sin, pi, tau
from mathutils import Matrix
from forge import (
    Carving,
    GOLD,
    PAINT,
    LIGHT,
    TIMBER,
    GLASS,
    INK,
    X,
    Y,
    Z,
    ORIGIN,
    BOTH,
    polar,
    shade,
    colors,
    mix,
    clamp,
    V,
)
from terrace import GILT, BRONZE, EDGE, TEAL
from timbers import tassel

BONE = 0xFFF1D5
SABLE = 0x301E31
NIGHT = 0x142337
RED = 0xD7321F
CINNABAR = 0xFC5931
RUBY = 0xC23129
FIRE = 0xFF9526
ICE = 0x60FAEB
SEA = 0x217788
SNOW = 0xEBF9FD
BLUE = 0x9ABDDD


def marking(m, pts, w, c, kind=PAINT):
    m.branch([(*p, r) for p, r in zip(pts, w)], c, kind, 6, steps=2)


def ear(m, s, white):
    base = SNOW if white else 0xCC3E20
    tips = 0x25546B if white else 0x422037
    skin = 0xF69283 if white else 0xFFB073
    with m.at((s * 0.194, 1.389, 0.669), rotation=Matrix.Rotation(-0.335 * s, 3, "Z")):
        m.branch(
            [
                (0, -0.064, 0, 0.159, 0.101),
                (0.012 * s, 0.041, 0.002, 0.152, 0.095),
                (0.018 * s, 0.217, -0.051, 0.094, 0.064),
                (0.03 * s, 0.382, -0.123, 0.031, 0.031),
                (0.068 * s, 0.469, -0.169, 0.002, 0.003),
            ],
            lambda u, v: colors(base, tips, smooth(v, 0.48, 0.91)),
            PAINT,
            11,
            steps=2,
            axis=X,
        )
        m.branch(
            [
                (0, -0.006, 0.072, 0.088, 0.028),
                (0, 0.09, 0.073, 0.103, 0.032),
                (0.017 * s, 0.216, 0.008, 0.055, 0.022),
                (0.031 * s, 0.341, -0.057, 0.006, 0.007),
            ],
            lambda u, v: colors(skin, 0x79264C, v),
            PAINT,
            9,
            steps=2,
            axis=X,
        )
        for q in BOTH:
            m.branch(
                [
                    (0, 0.003, 0.084, 0.045),
                    (0.044 * q, 0.08, 0.111, 0.035),
                    (0.071 * q, 0.143, 0.075, 0.003),
                ],
                BONE,
                PAINT,
                6,
                2,
            )
        if white:
            m.ring((0.017 * s, 0.233, -0.063), 0.082, 0.014, GILT, GOLD, 13, 5)
            m.tube([(0.131 * s, 0.159, 0.014), (0.145 * s, 0.043, 0.009)], 0.009, GILT, GOLD, 5)
            m.oval((0.15 * s, 0.008, 0.009), (0.026, 0.054, 0.026), ICE, LIGHT, 7, 4)


def smooth(f, a, b):
    t = clamp((f - a) / (b - a))
    return t * t * (3.0 - 2.0 * t)


def eye(m, s, white):
    # Both lids, the painted iris and catchlights follow the same convex eye surface.
    with m.at(
        (s * 0.149, 1.274, 0.911),
        rotation=Matrix.Rotation(s * 0.443, 3, "Y") @ Matrix.Rotation(s * 0.242, 3, "Z"),
    ):
        pupil = ICE if white else 0xFFAC23

        def globe(x, y):
            return 0.028 - 0.60 * x * x - 1.84 * y * y

        def almond(u, v):
            x = (u - 0.5) * 0.188
            h = sin(pi * clamp(0.006 + 0.988 * u)) ** 0.794
            y = h * mix(-0.034, 0.044, v)
            return x, y, globe(x, y)

        m.patch(9, 4, almond, 0xFFECB8, PAINT)
        m.oval((0, 0.004, 0.032), (0.043, 0.042, 0.015), pupil, LIGHT, 13, 7)
        m.oval((0, 0.005, 0.048), (0.011, 0.037, 0.004), NIGHT, PAINT, 9, 5)
        m.oval((-0.011, 0.026, 0.053), 0.007, 0xFFFFFF, LIGHT, 6, 4)
        for q in BOTH:
            pts = []
            for i in range(13):
                u = i / 12
                x, y, z = almond(u, (q + 1) * 0.5)
                pts.append((x, y, z + 0.006))
            m.tube(
                pts,
                [0.003 + (0.012 if q > 0 else 0.006) * sin(pi * i / 12) ** 0.44 for i in range(13)],
                SABLE,
                PAINT,
                6,
            )
        marking(
            m,
            [
                (-0.112 * s, 0.011, 0.021),
                (-0.021 * s, 0.058, 0.033),
                (0.083 * s, 0.063, 0.018),
                (0.128 * s, 0.099, -0.022),
            ],
            [0.003, 0.018, 0.013, 0.002],
            RUBY if white else BONE,
        )
        marking(
            m,
            [(0.067 * s, 0.031, 0.031), (0.108 * s, 0.017, 0.023), (0.153 * s, 0.057, -0.022)],
            [0.014, 0.011, 0.001],
            0x8C1929 if white else SABLE,
        )


def face(white):
    m = Carving("Head", (0, 1.113, 0.49))
    pelt = SNOW if white else 0xE94921
    chin = 0xD1EBF5 if white else BONE

    # The narrowing of the snout is asymmetric vertically. The lower jaw clears
    # the ruff when the head dips during a pounce.
    def mask(u, v):
        light = (sin(u * tau) + 1.0) * 0.5
        return colors(chin, pelt, smooth(light, 0.185, 0.35) * smooth(1 - v, 0.091, 0.35))

    m.branch(
        [
            (0, 1.179, 0.382, 0.174, 0.153),
            (0, 1.212, 0.529, 0.312, 0.264),
            (0, 1.243, 0.695, 0.354, 0.279),
            (0, 1.243, 0.828, 0.297, 0.204),
            (0, 1.21, 0.921, 0.203, 0.135),
            (0, 1.162, 1.029, 0.126, 0.089),
            (0, 1.175, 1.121, 0.073, 0.061),
            (0, 1.17, 1.153, 0.021, 0.024),
        ],
        mask,
        PAINT,
        30,
        steps=3,
        axis=X,
    )
    m.oval((0, 1.077, 1.011), (0.112, 0.052, 0.132), chin, PAINT, 16, 6)
    m.branch(
        [
            (0, 1.147, 1.136, 0.019, 0.021),
            (0, 1.173, 1.146, 0.055, 0.034),
            (0, 1.201, 1.135, 0.061, 0.031),
            (0, 1.211, 1.122, 0.033, 0.012),
        ],
        NIGHT,
        PAINT,
        11,
        2,
        axis=X,
    )
    m.oval((-0.017, 1.201, 1.166), (0.013, 0.006, 0.005), 0x90ABC8, GLASS, 6, 4)
    for s in BOTH:
        # Swept cheek feathers break up the silhouette.
        for j in range(3):
            y = 1.23 - j * 0.082
            x = 0.237 - j * 0.024
            m.branch(
                [
                    (x * s, y + 0.036, 0.723, 0.105, 0.068),
                    ((x + 0.057) * s, y, 0.691, 0.098, 0.069),
                    ((x + 0.131) * s, y - 0.001, 0.647, 0.072, 0.047),
                    (
                        (x + 0.248 - j * 0.024) * s,
                        y + 0.047 - 0.042 * j,
                        0.557 - j * 0.064,
                        0.002,
                        0.002,
                    ),
                ],
                lambda u, v: colors(chin, BLUE if white else 0xF6AA57, v * v),
                PAINT,
                9,
                2,
                axis=Y,
            )
        m.oval((s * 0.082, 1.13, 0.999), (0.077, 0.056, 0.103), chin, PAINT, 12, 6)
        marking(
            m,
            [
                (0, 1.121, 1.139),
                (0.049 * s, 1.101, 1.126),
                (0.12 * s, 1.099, 1.062),
                (0.159 * s, 1.113, 0.991),
            ],
            [0.004, 0.008, 0.006, 0.002],
            SABLE,
        )
        eye(m, s, white)
        for n in range(2):
            marking(
                m,
                [
                    (0.097 * s, 1.146 - n * 0.021, 1.077),
                    (0.203 * s, 1.169 - n * 0.035, 1.065),
                    (0.306 * s, 1.174 - n * 0.042, 1.003),
                ],
                [0.0033, 0.002, 0.0004],
                BONE,
            )
        m.branch(
            [
                (0.141 * s, 1.372, 0.881, 0.012),
                (0.252 * s, 1.378, 0.83, 0.016),
                (0.29 * s, 1.402, 0.736, 0.001),
            ],
            GILT,
            GOLD,
            6,
            2,
        )
        if white:
            # A lacquer and gold coronet branching like winter plum.
            m.branch(
                [
                    (0.04 * s, 1.391, 0.875, 0.021),
                    (0.146 * s, 1.477, 0.758, 0.039),
                    (0.167 * s, 1.544, 0.673, 0.044),
                    (0.126 * s, 1.717, 0.594, 0.026),
                    (0.214 * s, 1.849, 0.498, 0.004),
                ],
                GILT,
                GOLD,
                9,
                3,
            )
            m.branch(
                [
                    (0.147 * s, 1.611, 0.64, 0.026),
                    (0.067 * s, 1.733, 0.569, 0.021),
                    (0.034 * s, 1.886, 0.531, 0.002),
                ],
                EDGE,
                GOLD,
                7,
                3,
            )
    # A prismatic bindi.
    for d, c, kind in [(1.0, GILT, GOLD), (0.617, ICE if white else FIRE, LIGHT)]:
        p = V((0, 1.409, 0.895 + 0.019 * (1 - d)))
        edge = [
            p + V((x * d, y * d, -y * 0.691))
            for x, y in [(0, -0.086), (0.047, 0), (0, 0.106), (-0.047, 0)]
        ]
        for i in range(4):
            m.panel([edge[i - 1], edge[i], p + Z * 0.017], [c, shade(c, 0.82), shade(c, 1.32)], kind)
    return m


def torso(white):
    m = Carving("Chest", (0, 0.775, -0.016))
    coat, lower = (SNOW, BLUE) if white else (0xD4391E, 0xFCB560)
    m.branch(
        [
            (0, 0.792, -0.708, 0.106, 0.131),
            (0, 0.754, -0.538, 0.273, 0.279),
            (0, 0.769, -0.255, 0.248, 0.239),
            (0, 0.778, -0.029, 0.224, 0.211),
            (0, 0.799, 0.206, 0.27, 0.273),
            (0, 0.849, 0.393, 0.251, 0.329),
            (0, 1.095, 0.491, 0.216, 0.195),
        ],
        lambda u, v: colors(lower, coat, smooth(sin(u * tau), -0.77, 0.21)),
        PAINT,
        18,
        steps=3,
        axis=X,
    )
    # Raised bib and overlapping locks.
    for j in range(11):
        a = tau * j / 11
        d = polar(a, 1)
        p = V((0, 0.948, 0.402)) + d * 0.13
        flight = d * 0.241 - Z * 0.172 - Y * 0.226
        if j in [0, 1, 10]:
            flight = d * 0.13 + Z * 0.029 - Y * (0.361 + 0.09 * (j == 0))
        end = p + flight
        m.branch(
            [
                (*(p + Y * 0.161), 0.065, 0.09),
                (*(p + Y * 0.064 + d * 0.034), 0.12, 0.132),
                (*(p + flight * 0.473 + d * 0.075), 0.094, 0.104),
                (*end, 0.001, 0.001),
            ],
            lambda u, v: colors(BONE if not white else SNOW, 0x76CCDC if white else 0xFFDAA1, v**3),
            PAINT,
            9,
            steps=2,
            axis=polar(a + pi / 2, 1),
        )
    for i, (r, y, c) in enumerate(
        [(0.274, 1.063, GILT), (0.281, 1.024, 0x1A5458 if not white else RUBY), (0.276, 0.986, GILT)]
    ):
        m.ring((0, y, 0.457), r, 0.029 if i == 1 else 0.015, c, GOLD, 23, 6)
    m.oval((0, 0.954, 0.767), (0.067, 0.093, 0.028), GILT, GOLD, 10, 6)
    m.oval((0, 0.954, 0.792), (0.041, 0.059, 0.018), ICE if white else 0x42EDD0, LIGHT, 10, 5)
    return m


def limbs(white, s, rear):
    foot = ("Rear" if rear else "Fore") + ("L" if s > 0 else "R")
    z = -0.446 if rear else 0.327
    x = s * (0.163 if rear else 0.181)
    thigh = Carving(foot, (x, 0.807, z))
    hock = V((x, 0.286, z + (-0.179 if rear else 0.015)))
    paw = Carving("Paw" + foot, hock)
    toe = V((x, 0.079, z + (-0.019 if rear else 0.057)))
    base = SNOW if white else 0xE34323
    dark = 0x2B5571 if white else 0x381D2A
    # Angular hock on the hind pair, almost straight carpus on the forelegs.
    path = [
        (x, 0.914, z, 0.058, 0.071),
        (x, 0.786, z, 0.139, 0.172),
        (x, 0.581, z + (0.122 if rear else -0.037), 0.106, 0.137),
        (x, 0.47, z + (0.096 if rear else -0.057), 0.076, 0.101),
        (*hock, 0.069, 0.068),
    ]
    thigh.branch(path, lambda u, v: colors(base, dark, smooth(v, 0.48, 0.89)), PAINT, 9, 3, axis=X)
    thigh.oval(hock, 0.071, dark, PAINT, 9, 4)
    paw.tube([hock, hock.lerp(toe, 0.66), toe], [0.067, 0.045, 0.063], dark, PAINT, 10)
    paw.oval(toe, (0.084, 0.071, 0.119), dark, PAINT, 11, 6)
    for k in range(-1, 2):
        tip = toe + V((k * 0.042, -0.024, 0.089 - 0.021 * abs(k)))
        paw.oval(tip, (0.038, 0.042, 0.069), BLUE if white else SABLE, PAINT, 7, 4)
        paw.tube([tip + Z * 0.043, tip + Z * 0.078 - Y * 0.026], [0.015, 0.002], EDGE, GOLD, 5)
    if not rear or white:
        paw.tube([hock.lerp(toe, 0.35), hock.lerp(toe, 0.513)], [0.064, 0.061], GILT, GOLD, 10)
    return [thigh, paw]


def plume(white, k, j):
    start = V((k * 0.054, 0.824, -0.623))
    m = Carving("Tail" + (str(j) if j > 1 else ""), start)
    reach = 1.468 if white else 1.19
    sway = k * 0.802 if white else 0.273
    high = 2.031 - 0.261 * abs(k) if white else 1.528
    end = V((sway * 1.13 + 0.154, high, -1.234 - reach * 0.611))
    curve = [
        (*start, 0.089, 0.099),
        (sway * 0.23, 0.763, -0.925, 0.133, 0.163),
        (sway * 0.477, 0.896, -1.209, 0.193, 0.239),
        (sway * 0.781, high * 0.42 + 0.462, -1.361, 0.283, 0.255),
        (sway * 0.964, high * 0.724 + 0.291, -1.538, 0.221, 0.191),
        (sway * 1.12, high * 0.86 + 0.099, -1.638 - reach * 0.163, 0.133, 0.151),
        (*end, 0.002, 0.002),
    ]
    root, body, tip = (0x5F9AA9, SNOW, 0x36BFC7) if white else (0xAB291F, 0xF0531D, BONE)

    def coat(u, v):
        base = colors(root, body, smooth(v, 0.044, 0.514))
        edge = 0.635 + 0.073 * sin(u * 5 * tau + v * 13) + 0.04 * cos(3 * tau * u)
        return shade(
            colors(base, tip, smooth(v, edge, edge + 0.09)), 0.941 + 0.086 * cos(7 * tau * u + 4 * v)
        )

    m.branch(curve, coat, PAINT, 16, 4, axis=X)
    for s in BOTH:
        # Wisps are three-dimensional and share the parent tail's pivot.
        m.branch(
            [
                (sway * 0.45 + s * 0.078, 0.891, -1.151, 0.045),
                (sway * 0.747 + s * 0.195, high * 0.42 + 0.443, -1.295, 0.098),
                (sway * 0.953 + s * 0.226, high * 0.67 + 0.178, -1.527, 0.073),
                (sway * 1.143 + s * 0.256, high * 0.795 + 0.141, -1.762, 0.001),
            ],
            lambda u, v: colors(body, tip, smooth(v, 0.5, 0.82)),
            PAINT,
            7,
            3,
        )
        m.branch(
            [
                (sway * 0.796 + s * 0.108, high * 0.53 + 0.448, -1.308, 0.031),
                (sway * 0.969 + s * 0.155, high * 0.77 + 0.368, -1.507, 0.055),
                (sway * 1.091 + s * 0.199, high * 0.969 + 0.105, -1.703, 0.002),
            ],
            lambda u, v: colors(tip, ICE if white else FIRE, v * v),
            PAINT,
            6,
            3,
        )
    if white:
        m.branch(
            [
                (sway * 0.896, high * 0.65 + 0.528, -1.336, 0.004),
                (sway * 0.997, high * 0.802 + 0.32, -1.393, 0.013),
                (sway * 1.12, high * 0.874 + 0.184, -1.616, 0.002),
            ],
            GILT,
            GOLD,
            5,
            3,
        )
    return m


def animal(white):
    parts = [torso(white), face(white)]
    for s in BOTH:
        flap = Carving("EarL" if s > 0 else "EarR", (s * 0.194, 1.389, 0.669))
        ear(flap, s, white)
        parts.append(flap)
        parts.extend(limbs(white, s, False))
        parts.extend(limbs(white, s, True))
    for i, k in enumerate([0, -1, 1, -2, 2] if white else [0]):
        parts.append(plume(white, k, i + 1))
    return parts


def fox():
    return animal(False)


def queen():
    return animal(True)


def wick():
    m = Carving("Light")
    pivot = (0, 0.056, -0.195)
    halo = Carving("Halo", pivot)
    # A floating octagonal shrine lamp, with a vitreous spirit eye in the front.
    m.lathe(
        ORIGIN,
        [(-0.478, 0.15), (-0.318, 0.33), (-0.054, 0.411), (0.221, 0.378), (0.294, 0.282)],
        [TEAL, 0x24A3A9, 0x46E3D2, 0x2B898A, TEAL],
        LIGHT,
        8,
        angle=pi / 8,
        smooth=False,
    )
    for i in range(8):
        a = tau * i / 8
        with m.at(ORIGIN, a):
            m.branch(
                [
                    (0, -0.39, 0.22, 0.027),
                    (0, -0.153, 0.39, 0.047),
                    (0, 0.136, 0.379, 0.031),
                    (0, 0.306, 0.308, 0.043),
                ],
                NIGHT,
                PAINT,
                6,
                steps=2,
            )
            m.branch(
                [
                    (0, 0.281, 0.18, 0.076),
                    (0, 0.243, 0.421, 0.081),
                    (0, 0.302, 0.578, 0.048),
                    (0, 0.413, 0.629, 0.004),
                ],
                GILT,
                GOLD,
                6,
                steps=2,
            )
            m.oval((0, 0.257, 0.484), 0.038, ICE, LIGHT, 6, 4)
    m.lathe(
        ORIGIN,
        [(0.257, 0.572), (0.314, 0.51), (0.392, 0.31), (0.537, 0.143), (0.57, 0.078)],
        [BRONZE, NIGHT, TEAL, NIGHT, GILT],
        TIMBER,
        8,
        angle=pi / 8,
        smooth=False,
    )
    m.lathe(ORIGIN, [(0.523, 0.129), (0.641, 0.086), (0.723, 0.112), (0.82, 0.009)], GILT, GOLD, 9)
    m.lathe(
        ORIGIN,
        [
            (-0.672, 0.043),
            (-0.516, 0.176),
            (-0.461, 0.243),
            (-0.403, 0.286),
            (-0.357, 0.326),
            (-0.31, 0.331),
        ],
        [GILT, TEAL, NIGHT, GILT, GILT, NIGHT],
        GOLD,
        8,
        smooth=False,
    )
    m.ring((0, 0.264, 0), 0.541, 0.025, GILT, GOLD, 8, 6)
    for i in range(2):
        with m.at(ORIGIN, i * pi):
            m.oval((0, -0.025, 0.421), (0.186, 0.191, 0.072), NIGHT, PAINT, 15, 8)
            m.oval((0, -0.025, 0.471), (0.136, 0.142, 0.077), GILT, GOLD, 13, 8)
            m.oval((0, -0.026, 0.522), (0.097, 0.103, 0.053), ICE, LIGHT, 12, 8)
            m.oval((0, -0.025, 0.571), (0.023, 0.069, 0.014), NIGHT, PAINT, 10, 6)
            m.oval((-0.02, 0.008, 0.588), 0.019, 0xFFFFFF, LIGHT, 7, 4)
    with halo.at(pivot, rotation=Matrix.Rotation(pi * 0.5, 3, "X")):
        for j in range(4):
            a = pi * 0.5 * j
            halo.ring(ORIGIN, 0.763, 0.022, GILT, GOLD, 16, 6, a + 0.089, a + 1.431)
            halo.ring(ORIGIN, 0.703, 0.013, ICE, LIGHT, 16, 5, a + 0.263, a + 1.195)
            with halo.at(ORIGIN, a):
                halo.oval((0, 0, 0.779), (0.062, 0.034, 0.105), GILT, GOLD, 8, 5)
                halo.oval((0, 0.028, 0.779), (0.036, 0.034, 0.061), ICE, LIGHT, 8, 5)
    cords = []
    for s in BOTH:
        x = 0.381 * s
        cord = Carving("Cord" + ("L" if s == 1 else "R"), (x, 0.141, 0))
        cord.tube(
            [(x, 0.141, 0), (0.528 * s, -0.193, 0), (0.53 * s, -0.311, 0)],
            [0.018, 0.012, 0.012],
            GILT,
            GOLD,
            6,
        )
        with cord.at((0.533 * s, -0.304, 0), rotation=Matrix.Rotation(0.179 * s, 3, "Z")):
            for k in range(7):
                v = k / 7
                cord.block((0, -0.068 * k, 0), (0.135, 0.076, 0.016), BONE, PAINT, 0)
                cord.block(
                    (0.014 * sin(k), -0.068 * k, 0.013), (0.026 + 0.049 * v, 0.022, 0.008), RED, INK, 0
                )
            tassel(cord, 0, -0.425, 0, 0.427)
        cords.append(cord)
    return [m, halo, *cords]
