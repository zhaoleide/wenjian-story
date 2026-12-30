"""Two guardians of the thunder districts.

The drum heads, silk sash and qilin's horn each have their own origin for
combat reactions. Sculpted filigree, repoussé and fur stay in their parent
mesh. All measurements follow the other +Y up, +Z forward bestiary rigs.
"""

from math import cos, pi, sin, tau
from forge import BOTH, X, Y, Z, V, Matrix, Carving, GOLD, GLASS, LIGHT, PAINT, colors, shade, polar

PATINA, BLUE, MIDNIGHT = 0x207788, 0x174054, 0x0E1423
COPPER, DUSK, GOLDEN, IVORY = 0xBD632E, 0x692735, 0xEBAC56, 0xFFE8B2
CRIMSON, RED, CLOUD = 0x711332, 0xEB3937, 0xBEDCF6
SKY, SPARK = 0x42D7FF, 0xFFF39B
INLAY = 15
R = Matrix.Rotation
FACE = R(pi * 0.5, 3, "X")


def grad(a, b):
    return lambda u, v: colors(a, b, v)


def plate(m, p, q, w, a=BLUE, b=GOLDEN, axis=X, camber=0.058, kind=GOLD):
    """A raised ridge on a tapered, slightly convex leaf."""
    p, q = V(p), V(q)
    outward = V(axis).cross(q - p).normalized()
    if outward.z < 0:
        outward = -outward
    u = p.lerp(q, 0.35) + outward * camber
    v = p.lerp(q, 0.728) + outward * camber * 0.859
    m.tube(
        [p, u, v, q],
        [(w * 0.46, w * 0.21), (w, w * 0.48), (w * 0.697, w * 0.283), (0.002, 0.002)],
        [shade(a, 0.64), a, colors(a, b, 0.419), b],
        kind,
        8,
        axis=axis,
        angle=pi * 0.25,
    )
    m.tube(
        [p + outward * w * 0.2, u + outward * w * 0.447, v + outward * w * 0.26, q],
        [w * 0.068, w * 0.129, w * 0.09, 0.001],
        [a, b, b, IVORY],
        GOLD,
        5,
    )


def brooch(m, at, width, height, light=SKY):
    p = V(at)
    m.oval(p, (width, height, width * 0.47), MIDNIGHT, PAINT, 10, 5)
    m.oval(p + Z * (width * 0.16), (width * 0.84, height * 0.97, width * 0.491), GOLDEN, GOLD, 8, 5)
    m.oval(
        p + Z * (width * 0.41),
        (width * 0.604, height * 0.716, width * 0.456),
        light,
        LIGHT,
        8,
        5,
        smooth=False,
    )


def bead(m, p, r):
    m.oval(p, (r, r, r * 0.684), IVORY, GOLD, 6, 4)


def taotie(m, at, r, light):
    """Symmetric beast-mask fitting used on the gorget and shoulder cops."""
    with m.at(at, scale=r):
        m.oval((0.0, 0.0, 0.0), (0.928, 0.747, 0.417), DUSK, GOLD, 12, 7)
        m.oval((0.0, -0.321, 0.23), (0.641, 0.48, 0.377), COPPER, GOLD, 10, 5)
        for s in BOTH:
            m.tube(
                [
                    (s * 0.067, 0.106, 0.28),
                    (s * 0.343, 0.304, 0.413),
                    (s * 0.691, 0.297, 0.187),
                    (s * 1.192, 0.781, 0.091),
                ],
                [0.134, 0.262, 0.167, 0.012],
                [IVORY, GOLDEN, COPPER, GOLDEN],
                GOLD,
                7,
            )
            m.tube(
                [(s * 0.153, -0.103, 0.414), (s * 0.348, -0.011, 0.493), (s * 0.639, 0.059, 0.347)],
                [0.015, 0.102, 0.005],
                light,
                LIGHT,
                6,
            )
            m.tube(
                [(s * 0.443, -0.193, 0.241), (s * 0.493, -0.538, 0.496), (s * 0.243, -0.923, 0.407)],
                [0.167, 0.137, 0.007],
                [COPPER, IVORY, GOLDEN],
                GOLD,
                6,
            )
            for i in range(3):
                a = (s * (0.434 + 0.078 * i), 0.004 - 0.128 * i, 0.223)
                b = (s * (1.111 - 0.123 * i), -0.116 - 0.414 * i, 0.017)
                plate(m, a, b, 0.158, PATINA, IVORY, Y, 0.047)
        brooch(m, (0.0, 0.437, 0.341), 0.217, 0.421, light)
        m.oval((0.0, -0.29, 0.533), (0.28, 0.214, 0.18), GOLDEN, GOLD, 8, 4)
        m.oval((0.0, -0.309, 0.701), (0.14, 0.094, 0.033), MIDNIGHT, PAINT, 7, 4)


def general_head():
    m = Carving("Mask", (0, 1.648, 0.045))
    # Blackened bronze face under a two-piece crown. The narrow eye lights
    # and curved fangs can still be distinguished through a lightning flash.
    m.lathe(
        (0, 1.706, 0.173),
        [
            (-0.083, (0.069, 0.101)),
            (-0.026, (0.166, 0.16)),
            (0.127, (0.229, 0.213)),
            (0.255, (0.219, 0.213)),
            (0.347, (0.151, 0.181)),
            (0.366, 0.021),
        ],
        [COPPER, DUSK, MIDNIGHT, BLUE, DUSK, MIDNIGHT],
        GOLD,
        18,
    )
    m.oval((0, 1.731, 0.343), (0.151, 0.079, 0.072), MIDNIGHT, PAINT, 14, 6)
    m.oval((0, 1.79, 0.377), (0.084, 0.062, 0.063), grad(COPPER, IVORY), GOLD, 10, 7)
    for k in range(-2, 3):
        q = abs(k) * 0.005
        m.oval((k * 0.033, 1.752 + q, 0.411 - q), (0.016, 0.016, 0.011), IVORY, GOLD, 6, 4)
    for s in BOTH:
        m.oval((s * 0.112, 1.824, 0.347), (0.111, 0.063, 0.048), MIDNIGHT, PAINT, 10, 6)
        m.tube(
            [
                (s * 0.031, 1.812, 0.395),
                (s * 0.094, 1.826, 0.407),
                (s * 0.148, 1.847, 0.379),
                (s * 0.202, 1.858, 0.318),
            ],
            [0.004, (0.023, 0.019), 0.017, 0.002],
            SPARK,
            LIGHT,
            9,
            axis=Y,
        )
        m.branch(
            [
                (s * 0.027, 1.847, 0.397, 0.025),
                (s * 0.135, 1.893, 0.365, 0.051),
                (s * 0.248, 1.908, 0.258, 0.041),
                (s * 0.312, 2.037, 0.207, 0.001),
            ],
            grad(IVORY, COPPER),
            GOLD,
            9,
            4,
        )
        m.branch(
            [
                (s * 0.078, 1.691, 0.377, 0.029),
                (s * 0.115, 1.723, 0.425, 0.031),
                (s * 0.119, 1.789, 0.439, 0.003),
            ],
            grad(GOLDEN, IVORY),
            INLAY,
            8,
        )
        for j in range(5):
            p = (s * (0.12 + 0.024 * j), 1.814 - 0.025 * j, 0.333 - 0.037 * j)
            q = (s * (0.301 + 0.019 * j), 1.858 - 0.081 * j, 0.163 - 0.07 * j)
            plate(m, p, q, 0.057, COPPER if j % 2 else BLUE, IVORY, Y, 0.042)
        for j in range(5):
            u = j / 4
            p = (s * (0.171 + 0.046 * u), 1.774 - 0.113 * u, 0.179 - 0.066 * u)
            q = (s * (0.317 + 0.067 * u), 1.44 - 0.15 * u, -0.417 - 0.058 * u)
            plate(m, p, q, 0.08, CRIMSON, GOLDEN if not j % 2 else RED, X, 0.022, INLAY)
        # Incised horns and wide, embossed lappets.
        path = [
            (s * 0.161, 1.969, 0.077, 0.123),
            (s * 0.316, 2.004, 0.092, 0.082),
            (s * 0.442, 2.172, 0.17, 0.063),
            (s * 0.502, 2.349, 0.107, 0.028),
            (s * 0.627, 2.48, -0.031, 0.001),
        ]
        m.branch(
            path, lambda u, v: colors(COPPER, IVORY, v * 0.876 + 0.172 * cos(tau * 4 * u)), GOLD, 11, 5
        )
        for j in range(3):
            p = V((s * (0.233 + j * 0.047), 1.966 + j * 0.028, 0.096))
            d = V((s * 0.014, 0.008, 0.004))
            m.tube(
                [p - d, p, p + d],
                [0.106 - 0.009 * j, 0.116 - 0.011 * j, 0.103 - 0.009 * j],
                [DUSK, GOLDEN, IVORY],
                GOLD,
                11,
            )
        for j in range(3):
            start = (s * 0.193, 1.984 - j * 0.05, 0.08)
            end = (s * (0.397 + j * 0.045), 2.203 - 0.136 * j, -0.433 - j * 0.123)
            plate(m, start, end, 0.079, BLUE, SKY if j == 1 else GOLDEN, Y)
    m.lathe(
        (0, 1.94, 0.063),
        [
            (-0.046, (0.274, 0.276)),
            (0.023, (0.267, 0.286)),
            (0.153, (0.186, 0.224)),
            (0.219, (0.098, 0.107)),
            (0.247, 0.037),
        ],
        [COPPER, GOLDEN, BLUE, PATINA, GOLDEN],
        GOLD,
        20,
    )
    for k in range(-3, 4):
        a = k * 0.387
        p = V((0, 1.93, 0.063)) + polar(a, 0.285)
        m.tube(
            [p + Y * 0.039, p + Y * 0.009, p - Y * 0.004],
            [0.046, 0.048, 0.031],
            [BLUE, GOLDEN, COPPER],
            GOLD,
            8,
        )
        plate(
            m, p + Z * 0.015, p + V((0.067 * k, 0.327 - 0.034 * abs(k), -0.137)), 0.067, COPPER, IVORY, X
        )
    brooch(m, (0, 1.97, 0.393), 0.081, 0.147, SKY)
    for s in BOTH:
        for j in range(5):
            m.branch(
                [
                    (s * 0.02, 2.127, 0.053, 0.041),
                    (s * (0.06 + j * 0.031), 2.31 + 0.028 * j, -0.239, 0.056),
                    (s * (0.116 + j * 0.053), 2.241 + 0.065 * j, -0.562, 0.047),
                    (s * (0.146 + j * 0.062), 1.98 + 0.101 * j, -0.837, 0.001),
                ],
                grad(CRIMSON, RED if j % 2 else GOLDEN),
                INLAY,
                7,
                3,
            )
    # Three cascading locks under the chin.
    for j in range(-3, 4):
        x = j * 0.027
        m.branch(
            [
                (x, 1.68, 0.366, 0.034),
                (x * 1.524, 1.594, 0.472, 0.054),
                (x * 1.595, 1.483 + 0.036 * abs(j), 0.573, 0.028),
                (x * 1.766, 1.387 + 0.031 * abs(j), 0.531, 0.002),
            ],
            grad(BLUE, CLOUD),
            INLAY,
            7,
            3,
        )
    return m


def general_body(tone):
    m = Carving("Harness", (0, 0.91, 0))
    m.lathe(
        (0.0, 0.0, 0.0),
        [
            (0.521, (0.289, 0.222)),
            (0.834, (0.322, 0.274)),
            (1.19, (0.366, 0.296)),
            (1.421, (0.572, 0.369)),
            (1.581, (0.526, 0.278)),
            (1.679, (0.414, 0.212)),
            (1.702, 0.219),
        ],
        [MIDNIGHT, CRIMSON, MIDNIGHT, BLUE, PATINA, DUSK, MIDNIGHT],
        PAINT,
        20,
    )
    # Raised collars above overlapping blue-green lamellae and red waist ties.
    for j in range(5):
        y = 1.009 + j * 0.103
        x = 0.431 + 0.052 * j
        z = 0.344 + 0.026 * j
        m.lathe(
            (0, y, 0.0),
            [
                (0.0, (x, z)),
                (0.021, (x + 0.024, z + 0.019)),
                (0.048, (x, z)),
                (0.143, (x - 0.018, z - 0.031)),
            ],
            [DUSK, GOLDEN if j in (0, 4) else COPPER, PATINA, BLUE],
            GOLD,
            24,
        )
    for k in range(16):
        a = k * tau / 16
        with m.at((0.314 * sin(a), 0.904, 0.248 * cos(a)), a):
            q = sin(a * 0.37 + 0.43) * 0.056
            points = [
                (0, 0.016, 0.0),
                (0, -0.271, 0.093),
                (0.0, -0.49 + q, 0.239),
                (0.0, -0.587 + q, 0.228),
            ]
            m.tube(
                points,
                [(0.067, 0.061), (0.09, 0.063), (0.125, 0.039), (0.077, 0.017)],
                [CRIMSON, MIDNIGHT, BLUE, COPPER],
                PAINT,
                8,
                axis=X,
            )
            for j in range(3):
                y = -0.131 - j * 0.133
                z = 0.107 + 0.067 * j
                w = 0.079 + j * 0.019
                m.tube(
                    [
                        (0, y, z),
                        (0.0, y - 0.111, z + 0.042),
                        (0, y - 0.151, z + 0.063),
                        (0, y - 0.173, z + 0.051),
                    ],
                    [(w, 0.026), (w + 0.013, 0.037), (w - 0.006, 0.022), (w * 0.621, 0.011)],
                    [MIDNIGHT, PATINA if j % 2 or k % 2 else BLUE, COPPER, GOLDEN],
                    GOLD,
                    8,
                    axis=X,
                )
            if k % 2 == 0:
                bead(m, (0, -0.475, 0.319), 0.022)
    for j in range(3):
        m.lathe(
            (0.0, 0.836 + j * 0.071, 0.0),
            [(-0.046, (0.436, 0.352)), (0.013, (0.442, 0.374)), (0.044, (0.427, 0.351))],
            [DUSK, RED if j == 1 else GOLDEN, CRIMSON if j == 1 else COPPER],
            GOLD,
            24,
        )
    for s in BOTH:
        for j in range(4):
            p = (s * 0.226, 1.194 + 0.086 * j, 0.436)
            q = (s * (0.579 + j * 0.069), 1.253 + 0.162 * j, 0.201 - 0.027 * j)
            plate(m, p, q, 0.096, COPPER if j % 2 else PATINA, IVORY, Y, 0.117)
        for j in range(5):
            x = 0.251 + j * 0.062
            m.oval((s * x, 1.519 + 0.032 * j, 0.358 - 0.039 * j), 0.04, GOLDEN, GOLD, 8, 4)
        for j in range(3):
            p = V((s * (0.164 + 0.052 * j), 0.883, 0.397))
            q = V((s * (0.236 + 0.069 * j), 0.396 + 0.057 * j, 0.611))
            plate(m, p, q, 0.057, CRIMSON, RED if j % 2 else GOLDEN, X, 0.014, INLAY)
        m.branch(
            [
                (s * 0.084, 1.539, 0.348, 0.081),
                (s * 0.366, 1.652, 0.182, 0.094),
                (s * 0.548, 1.801, -0.241, 0.046),
                (s * 0.636, 1.97, -0.451, 0.009),
            ],
            grad(GOLDEN, COPPER),
            GOLD,
            8,
            3,
        )
    # The bronze seal of Zhenze.
    m.block((0.0, 0.911, 0.394), (0.219, 0.21, 0.083), COPPER, GOLD, 0.026)
    m.block((0.0, 0.918, 0.437), (0.18, 0.164, 0.027), CRIMSON, GOLD, 0.011)
    for k in range(3):
        m.block((0.0, 0.96 - 0.041 * k, 0.456), (0.124, 0.021, 0.012), IVORY, GOLD, 0.001)
    m.block((0.029, 0.915, 0.466), (0.016, 0.126, 0.011), GOLDEN, GOLD, 0.001)
    taotie(m, (0, 1.256, 0.481), 0.246, tone)
    # A halo of linked sockets for the orbiting drums.
    hub = V((0.0, 1.393, -0.767))
    with m.at(hub, rotation=FACE):
        for r, w, c, b in [
            (1.092, 0.044, COPPER, GOLD),
            (1.141, 0.013, SKY, LIGHT),
            (1.281, 0.032, GOLDEN, GOLD),
        ]:
            m.ring((0, 0, 0), r, w, c, b, 60, 6)
        for k in range(16):
            a = k * tau / 16
            m.tube(
                [polar(a, 1.079), polar(a, 1.177, 0.011), polar(a, 1.292)],
                [0.036, 0.065, 0.011],
                [GOLDEN, BLUE, IVORY],
                GOLD,
                6,
            )
    for s in BOTH:
        for i in range(4):
            p = V((s * 0.083, 1.093 + i * 0.121, -0.338))
            q = V((s * (0.503 + 0.058 * i), 1.19 + i * 0.137, -0.213))
            plate(m, p, q, 0.071, BLUE, GOLDEN, Y, -0.102)
    with m.at((0, 1.29, -0.449), yaw=pi):
        taotie(m, (0, 0, 0), 0.291, SKY)
    m.tube([(0.0, 1.292, -0.157), hub], [0.153, 0.129], BLUE, GOLD, 12)
    return m


def drum(k):
    a = (k + 0.5) * tau / 8.0
    p = V((1.268 * sin(a), 1.394 + 1.268 * cos(a), -0.743))
    m = Carving("Drum" + str(k), p)
    with m.at(p, rotation=FACE):
        m.lathe(
            (0, 0, 0),
            [
                (-0.151, 0.197),
                (-0.139, 0.244),
                (-0.087, 0.269),
                (0.0, 0.285),
                (0.084, 0.269),
                (0.116, 0.267),
                (0.131, 0.241),
                (0.156, 0.223),
                (0.157, 0.191),
                (0.158, 0.029),
            ],
            [DUSK, COPPER, CRIMSON, RED, DUSK, COPPER, GOLDEN, IVORY, BLUE, PATINA],
            GOLD,
            20,
        )
        m.ring((0.0, 0.159, 0.0), 0.178, 0.013, SPARK, LIGHT, 19, 5)
        m.ring((0.0, -0.141, 0.0), 0.222, 0.027, GOLDEN, GOLD, 18, 5)
        for j in range(10):
            p0 = polar(j * tau / 10.0, 0.258, 0.086)
            m.oval(p0, 0.025, GOLDEN, GOLD, 6, 4)
            m.tube(
                [p0, polar((j + 0.5) * tau / 10.0, 0.274, -0.082)],
                [0.015, 0.01],
                IVORY if j % 2 else GOLDEN,
                GOLD,
                5,
            )
        # A raised thunder spiral on each skin.
        for j in range(3):
            a = j * tau / 3
            m.tube(
                [
                    polar(a, 0.027, 0.181),
                    polar(a + 0.43, 0.08, 0.174),
                    polar(a + 1.016, 0.122, 0.172),
                    polar(a + 1.779, 0.129, 0.169),
                ],
                [0.01, 0.039, 0.021, 0.002],
                grad(IVORY, SKY),
                LIGHT,
                7,
                axis=Y,
            )
        m.oval((0, 0.181, 0), 0.036, SPARK, LIGHT, 7, 4)
    return m


def sash():
    pivot = (0, 0.904, -0.231)
    m = Carving("Cincture", pivot)
    for s in BOTH:

        def seam(u, v):
            k = (u - 0.5) * (0.223 + 0.121 * sin(pi * v)) * (1.0 - 0.891 * v**8)
            return (
                s * (0.173 + 1.04 * v + 0.161 * sin(v * 6.45) + k),
                0.992 - 0.57 * sin(4.121 * v) + k * sin(7.3 * v),
                -0.116 - 1.311 * v + 0.214 * sin(3.33 * v) + k * 0.369,
            )

        m.patch(
            8,
            29,
            seam,
            lambda u, v: colors(CRIMSON, RED, 0.49 + 0.327 * cos(tau * u * 1.62) + 0.172 * cos(11 * v)),
            INLAY,
        )
        for u in [0.047, 0.953]:
            m.tube([seam(u, j / 29) for j in range(30)], 0.012, grad(GOLDEN, IVORY), GOLD, 6)
    return m


def general_leg(s, side):
    hip = V((s * 0.261, 0.77, 0))
    ankle = V((s * 0.427, 0.128, 0.013))
    knee = V((s * 0.371, 0.461, 0.117))
    m = Carving("Leg" + side, hip)
    m.tube([hip + Y * 0.074, knee, ankle], [0.209, 0.149, 0.128], [MIDNIGHT, CRIMSON, DUSK], PAINT, 12)
    m.lathe(
        ankle,
        [(-0.117, (0.158, 0.231)), (-0.094, (0.182, 0.236)), (0.042, (0.162, 0.197)), (0.094, 0.133)],
        [MIDNIGHT, GOLDEN, BLUE, MIDNIGHT],
        GOLD,
        14,
    )
    m.tube(
        [
            ankle - Z * 0.081,
            ankle + Z * 0.173 - Y * 0.031,
            ankle + Z * 0.312 - Y * 0.019,
            ankle + Z * 0.411 + Y * 0.054,
        ],
        [(0.149, 0.119), (0.171, 0.093), (0.126, 0.107), (0.02, 0.019)],
        [BLUE, PATINA, COPPER, IVORY],
        GOLD,
        13,
        axis=X,
    )
    for j in range(4):
        p = ankle.lerp(knee, 0.113 + 0.184 * j)
        m.lathe(
            p,
            [
                (0.0, 0.162 + j * 0.012),
                (0.033, 0.182 + j * 0.011),
                (0.058, 0.193 + j * 0.011),
                (0.096, 0.176 + j * 0.01),
            ],
            [MIDNIGHT, COPPER, GOLDEN if j == 1 else PATINA, BLUE],
            GOLD,
            14,
        )
    taotie(m, knee + Z * 0.151, 0.163, SKY)
    return m


def general_arm(s, side):
    shoulder = V((s * 0.573, 1.45, 0.0))
    elbow = V((s * 0.887, 1.022, 0.081))
    fist = V((s * 1.039, 0.897, 0.511))
    m = Carving("Arm" + side, shoulder)
    m.tube([shoulder, elbow, fist], [0.258, 0.18, 0.132], grad(BLUE, MIDNIGHT), PAINT, 14)
    pivot = shoulder + V((s * 0.117, 0.125, -0.019))
    m.oval(pivot, (0.39, 0.291, 0.394), grad(BLUE, PATINA), GOLD, 16, 9)
    for j in range(4):
        a = V((s * (0.718 + 0.073 * j), 1.278 + 0.119 * j, -0.071))
        w = 0.344 - 0.036 * j
        m.lathe(
            a,
            [(-0.02, (w, w * 1.185)), (0.032, (w + 0.037, w * 1.244)), (0.119, (w * 0.913, w * 1.129))],
            [DUSK, GOLDEN if j % 2 == 0 else COPPER, BLUE],
            GOLD,
            16,
        )
        p = pivot + V((s * (0.079 + 0.096 * j), 0.046, 0.184 - 0.083 * j))
        q = p + V((s * (0.269 + 0.017 * j), 0.593 - 0.067 * j, -0.291))
        plate(m, p, q, 0.142, BLUE if j % 2 else COPPER, IVORY, X)
    taotie(m, pivot + Z * 0.362, 0.285, SKY)
    for j in range(4):
        a = elbow.lerp(fist, 0.022 + j * 0.174)
        b = elbow.lerp(fist, 0.254 + j * 0.17)
        r = 0.251 - 0.023 * j
        m.tube(
            [a, a.lerp(b, 0.316), b],
            [r, r + 0.018, r - 0.022],
            [BLUE, GOLDEN if j in (0, 3) else COPPER, PATINA],
            GOLD,
            14,
        )
    for j in range(3):
        p = elbow + V((s * 0.163, 0.11 - j * 0.059, 0.062))
        q = p + V((s * 0.171, 0.348 - 0.112 * j, -0.386 - 0.061 * j))
        plate(m, p, q, 0.057, COPPER, IVORY, Y)
    m.oval(fist, (0.204, 0.212, 0.179), MIDNIGHT, PAINT, 12, 7)
    for j in range(4):
        p = fist + Y * (0.134 - 0.084 * j) + V((s * 0.086, 0, 0.084))
        m.tube(
            [
                p - V((0, 0, 0.117)),
                p,
                p + V((-s * 0.063, 0, 0.103)),
                p + V((-s * 0.18, 0.007, 0.08)),
                p + V((-s * 0.22, 0.01, -0.01)),
            ],
            [0.067, 0.068, 0.058, 0.047, 0.023],
            [BLUE, GOLDEN, COPPER, BLUE, MIDNIGHT],
            GOLD,
            8,
            axis=Y,
        )
    m.tube(
        [
            fist + V((-s * 0.079, 0.06, -0.077)),
            fist + V((-s * 0.154, 0.126, 0.067)),
            fist + V((-s * 0.104, 0.0, 0.191)),
        ],
        [0.09, 0.069, 0.047],
        [BLUE, COPPER, IVORY],
        GOLD,
        8,
    )
    return m, fist


def mallet(p):
    m = Carving("Mallet", p)
    with m.at(p):
        m.lathe(
            (0, 0, 0),
            [
                (-0.593, 0.006),
                (-0.486, 0.094),
                (-0.429, 0.061),
                (0.293, 0.052),
                (0.718, 0.043),
                (0.773, 0.148),
            ],
            [GOLDEN, COPPER, MIDNIGHT, BLUE, CRIMSON, GOLDEN],
            GOLD,
            12,
        )
        for j in range(7):
            m.ring(
                (0, 0.295 + 0.064 * j, 0), 0.053, 0.012, GOLDEN if j % 3 == 0 else COPPER, GOLD, 10, 5
            )
        # A ribbed, hollow bell hammer with a floating core.
        for s in BOTH:
            y = 0.961 + s * 0.186
            m.lathe(
                (0, y, 0),
                [
                    (-0.089, 0.271),
                    (-0.058, 0.336),
                    (-0.03, 0.351),
                    (0.022, 0.339),
                    (0.071, 0.332),
                    (0.094, 0.29),
                ],
                [DUSK, GOLDEN, IVORY, COPPER, BLUE, GOLDEN],
                GOLD,
                16,
            )
            m.ring((0, y + 0.026, 0), 0.344, 0.014, SKY, LIGHT, 18, 6)
        m.oval((0, 0.961, 0), (0.236, 0.389, 0.236), SKY, LIGHT, 16, 9)
        for k in range(8):
            with m.at(yaw=(k + 0.5) * tau / 8):
                m.tube(
                    [
                        (0, 0.763, 0.211),
                        (0, 0.863, 0.289),
                        (0, 0.992, 0.304),
                        (0, 1.119, 0.281),
                        (0, 1.183, 0.206),
                    ],
                    [(0.091, 0.081), (0.072, 0.054), (0.062, 0.067), (0.078, 0.051), (0.123, 0.146)],
                    [GOLDEN, BLUE, COPPER, PATINA, GOLDEN],
                    GOLD,
                    8,
                    axis=X,
                )
        m.lathe(
            (0, 1.218, 0), [(0.0, 0.172), (0.086, 0.106), (0.229, 0.003)], [BLUE, COPPER, IVORY], GOLD, 9
        )
        brooch(m, (0, 0.963, 0.317), 0.118, 0.183, SPARK)
    return m


def general(light):
    parts = [general_head(), general_body(light), sash()]
    for s in BOTH:
        side = "L" if s > 0 else "R"
        arm, fist = general_arm(s, side)
        parts.extend([general_leg(s, side), arm])
        if s == 1:
            parts.append(mallet(fist))
    return parts + [drum(k) for k in range(8)]


FUR, SILVER, COBALT, TEAL = 0xF4F6FF, 0x8AC4E1, 0x273693, 0x47A5BE


def tuft(m, p, q, width, axis, root, tip, curve, glint=False):
    p, q = V(p), V(q)
    u = p.lerp(q, 0.338) + curve
    v = p.lerp(q, 0.731) + curve * 0.442
    edge = axis.cross(q - p).normalized()
    if edge.z < 0:
        edge = -edge
    m.branch(
        [
            (*p, width * 0.524, width * 0.42),
            (*u, width, width * 0.646),
            (*v, width * 0.482, width * 0.391),
            (*q, 0.001, 0.001),
        ],
        grad(root, tip),
        INLAY,
        7,
        3,
        axis=axis,
    )
    m.tube(
        [p + edge * width * 0.373, u + edge * width * 0.603, v + edge * width * 0.354, q],
        [0.001, width * 0.09, width * 0.046, 0.0006],
        [root, FUR, SILVER, tip],
        LIGHT if glint else INLAY,
        5,
    )


def qilin_head():
    m = Carving("Head", (0, 1.18, 0.529))
    jaw = Carving("Mandible", (0, 1.188, 0.852))
    m.branch(
        [
            (0, 1.257, 0.412, 0.15, 0.186),
            (0, 1.306, 0.638, 0.338, 0.353),
            (0, 1.292, 0.817, 0.326, 0.279),
            (0, 1.259, 0.937, 0.261, 0.191),
            (0, 1.236, 1.09, 0.16, 0.115),
            (0, 1.198, 1.224, 0.186, 0.096),
            (0, 1.195, 1.27, 0.119, 0.016),
        ],
        grad(COBALT, SILVER),
        PAINT,
        20,
        4,
        axis=X,
    )
    m.oval((0, 1.251, 1.232), (0.163, 0.094, 0.078), grad(MIDNIGHT, BLUE), GLASS, 16, 8)
    m.oval((0, 1.119, 1.066), (0.173, 0.036, 0.176), MIDNIGHT, PAINT, 14, 6)
    jaw.branch(
        [
            (0, 1.145, 0.76, 0.136, 0.116),
            (0, 1.093, 0.98, 0.166, 0.08),
            (0, 1.072, 1.151, 0.137, 0.068),
            (0, 1.088, 1.248, 0.09, 0.019),
        ],
        grad(COBALT, FUR),
        INLAY,
        14,
        4,
        axis=X,
    )
    jaw.oval((0, 1.132, 1.114), (0.137, 0.021, 0.133), CRIMSON, PAINT, 14, 5)
    for k in range(-2, 3):
        q = abs(k) * 0.004
        m.oval((k * 0.031, 1.119 - q, 1.239 - q), (0.016, 0.032, 0.014), IVORY, INLAY, 6, 5)
    # Inner eyelid shadow, jade iris and a bright slit set behind the brow.
    for s in BOTH:
        with m.at((s * 0.196, 1.332, 0.979), rotation=R(s * 0.341, 3, "Y") @ R(s * 0.284, 3, "Z")):
            m.oval((0, 0, 0), (0.129, 0.066, 0.044), MIDNIGHT, PAINT, 16, 8)
            m.oval((0, -0.009, 0.015), (0.099, 0.041, 0.039), SKY, LIGHT, 14, 7)
            m.oval((-s * 0.016, -0.011, 0.044), (0.022, 0.046, 0.011), MIDNIGHT, PAINT, 11, 6)
            m.oval((-s * 0.043, 0.013, 0.056), 0.013, FUR, LIGHT, 6, 5)
        m.oval((s * 0.089, 1.258, 1.298), (0.037, 0.026, 0.011), MIDNIGHT, PAINT, 10, 5)
        m.oval((s * 0.103, 1.167, 1.154), (0.136, 0.074, 0.123), FUR, INLAY, 15, 8)
        m.branch(
            [
                (s * 0.097, 1.361, 0.99, 0.032),
                (s * 0.183, 1.403, 0.986, 0.053),
                (s * 0.328, 1.456, 0.876, 0.064),
                (s * 0.472, 1.534, 0.693, 0.006),
            ],
            grad(IVORY, GOLDEN),
            GOLD,
            9,
            4,
        )
        for i in range(3):
            a = (s * (0.102 + 0.037 * i), 1.337 - 0.032 * i, 1.043 - 0.028 * i)
            b = (s * (0.251 + 0.046 * i), 1.241 - 0.031 * i, 0.927 - 0.065 * i)
            c = (s * (0.354 + 0.051 * i), 1.315 - 0.036 * i, 0.786 - 0.041 * i)
            m.tube([a, b, c], [0.004, 0.029, 0.007], grad(TEAL, FUR), LIGHT if i == 1 else INLAY, 6)
        for j in range(4):
            p = (s * 0.151, 1.144, 1.164 - 0.057 * j)
            m.tube(
                [
                    p,
                    V(p) + V((s * 0.017, -0.068, 0.009)),
                    V(p) + V((s * 0.011, -0.161 if j == 0 else -0.094, -0.037)),
                ],
                [0.041, 0.021, 0.002],
                grad(GOLDEN, IVORY),
                INLAY,
                7,
            )
            jaw.tube(
                [(s * 0.119, 1.086, 1.151 - 0.071 * j), (s * 0.139, 1.161, 1.172 - 0.069 * j)],
                [0.024, 0.001],
                IVORY,
                INLAY,
                7,
            )
        for i in range(2):
            m.branch(
                [
                    (s * 0.151, 1.2 + 0.038 * i, 1.231, 0.021),
                    (s * 0.358, 1.181 + 0.079 * i, 1.316, 0.014),
                    (s * (0.631 + i * 0.154), 1.02 + 0.173 * i, 1.12, 0.011),
                    (s * (0.923 + i * 0.14), 1.297 + 0.27 * i, 0.478, 0.002),
                ],
                grad(IVORY, FUR),
                GOLD if i else INLAY,
                6,
                5,
            )
        # Twin swept lightning fins, a ruff of thirteen locks per cheek.
        for j in range(13):
            a = -1.124 + 2.322 * j / 12.0
            d = V((s * cos(a), sin(a), 0))
            p = V((0, 1.332, 0.719)) + d * 0.238
            span = 0.361 + 0.092 * cos(13.423 * j)
            q = p + d * span + V((0.0, 0.242, -0.617 - 0.144 * sin(6.319 * j)))
            tuft(
                m,
                p,
                q,
                0.132,
                V((-s * sin(a), cos(a), 0)),
                COBALT if j % 2 else TEAL,
                FUR if j % 4 else SILVER,
                d * 0.142,
                j in [2, 9],
            )
            if j % 2 == 0:
                plate(
                    m,
                    p + Z * 0.024,
                    q + Z * 0.093,
                    0.044,
                    BLUE,
                    GOLDEN,
                    V((-s * sin(a), cos(a), 0)),
                    0.069,
                )
        for j in range(4):
            p = (s * (0.217 + 0.011 * j), 1.47, 0.591 - 0.074 * j)
            q = (s * (0.671 - 0.033 * j), 1.92 - 0.067 * j, 0.08 - 0.103 * j)
            plate(m, p, q, 0.104, BLUE if j % 2 else COPPER, IVORY, Y, 0.061)
        for k in range(4):
            p = (s * (0.05 + 0.041 * k), 1.068, 1.133 - 0.058 * k)
            q = (s * (0.089 + 0.087 * k), 0.783 + 0.034 * k, 1.003 - 0.059 * k)
            tuft(jaw, p, q, 0.067, X, FUR, SILVER, X * s * 0.034)
    brooch(m, (0.0, 1.429, 0.988), 0.069, 0.119, SKY)
    for j in range(3):
        m.ring(
            (0, 1.526 + 0.036 * j, 0.869 - 0.008 * j),
            0.151 - 0.019 * j,
            0.024,
            IVORY if j != 1 else COPPER,
            GOLD,
            15,
            6,
        )
    horn = Carving("StormHorn", (0, 1.519, 0.862))
    horn.branch(
        [
            (0, 1.506, 0.861, 0.142),
            (0, 1.737, 0.903, 0.109),
            (0, 1.941, 0.847, 0.074),
            (0, 2.263, 0.619, 0.004),
        ],
        lambda u, v: colors(COPPER, IVORY, 0.581 * v + 0.318 * cos(tau * 5 * u) + 0.319),
        GOLD,
        15,
        6,
        twist=1.883,
    )
    for s in BOTH:
        horn.branch(
            [
                (s * 0.031, 1.512, 1.011, 0.02),
                (s * 0.064, 1.751, 0.976, 0.017),
                (s * 0.027, 1.924, 0.934, 0.011),
                (s * 0.003, 2.248, 0.633, 0.001),
            ],
            SKY,
            LIGHT,
            6,
            4,
        )
    return [m, jaw, horn]


def qilin(parts, light):
    """Keep the shared spring-jointed legs and rebuild the mane and crown."""
    m = parts[0]
    for j in range(24):
        a = j * tau / 24.0
        axis = V((cos(a), -sin(a), 0))
        d = V((sin(a), cos(a), 0))
        p = V((0, 1.037, 0.412)) + d * 0.297
        q = p + d * (0.337 + 0.078 * sin(7.41 * j)) + V((0, 0.152, -0.781))
        tuft(m, p, q, 0.179, axis, BLUE, light if j % 2 else FUR, d * 0.143, j % 4 == 1)
    # White fur on the ventral ridge, away from the dark ground.
    for j in range(-4, 5):
        x = 0.064 * j
        p = (x, 1.184, 0.68 - 0.111 * abs(j) / 4)
        q = (x * 1.218, 0.438 + 0.042 * abs(j), 0.601)
        tuft(m, p, q, 0.105, X, SILVER, FUR, Z * 0.135)
    with m.at((0.0, 0.866, 0.722), scale=0.17):
        taotie(m, (0, 0, 0), 1.0, SKY)
    for s in BOTH:
        for i in range(5):
            p = (s * 0.12, 1.117 + 0.027 * i, 0.682)
            q = (s * (0.439 + i * 0.047), 1.04 - 0.071 * i, 0.412)
            plate(m, p, q, 0.068, PATINA if i % 2 else GOLDEN, IVORY, Y, 0.147)
        for j in range(7):
            p = (s * 0.117, 1.184 + 0.193 * cos(j * 0.641), 0.271 - 0.148 * j)
            q = (s * (0.302 + 0.129 * cos(j * 0.449)), 1.776 - 0.046 * j, -0.228 - 0.13 * j)
            tuft(
                m,
                p,
                q,
                0.147,
                X,
                BLUE if j % 2 == 0 else COBALT,
                TEAL if j % 2 == 0 else FUR,
                Y * 0.148,
                j % 4 == 0,
            )
        for j in range(5):
            p = (s * 0.229, 1.064, -0.334 - 0.046 * j)
            plate(
                m,
                p,
                V(p) + V((s * (0.319 - 0.025 * j), 0.229 + 0.064 * j, -0.38)),
                0.094,
                BLUE,
                IVORY,
                Y,
                0.091,
            )
        limb = next(b for b in parts if b.name == "Fore" + ("L" if s == 1 else "R"))
        with limb.at(limb.pivot + V((s * 0.167, 0.018, 0.196)), yaw=s * 0.426):
            taotie(limb, (0, 0, 0), 0.173, light)
        for j in range(3):
            p = limb.pivot + V((s * 0.184, -0.109 * j, 0.047))
            end = p + V((s * 0.202, -0.023 * j, -0.521 + 0.077 * j))
            tuft(limb, p, end, 0.113, Y, CLOUD, TEAL, X * s * 0.107)
    # The tail twists up like a whitecut wave with streaks of blue fire.
    tail = Carving("Tail", (0, 0.887, -0.671))
    tail.branch(
        [
            (0, 0.889, -0.591, 0.147),
            (0.169, 0.973, -1.157, 0.126),
            (0.382, 1.126, -1.376, 0.087),
            (0.608, 1.487, -1.404, 0.036),
            (0.434, 1.694, -1.557, 0.013),
        ],
        grad(COBALT, TEAL),
        INLAY,
        11,
        5,
    )
    for j in range(12):
        a = j * tau / 12
        p = V((0.334 + 0.193 * cos(a), 1.142 + 0.174 * sin(a), -1.387))
        d = V((cos(a), sin(a), 0))
        tuft(
            tail,
            p,
            p + V((0.391, 0.696, -0.611)) + d * 0.19,
            0.127,
            d.cross(Z),
            COBALT,
            SILVER if j % 2 else FUR,
            X * 0.212 + d * 0.139,
            j % 4 == 2,
        )
    return parts + [tail] + qilin_head()
