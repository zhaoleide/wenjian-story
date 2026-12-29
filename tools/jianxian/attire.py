"""Crossed lapels, embroidered shoulder mantle, belted split hanfu and boots."""

from math import cos, pi, sin, sqrt, tau

from rig import GRIP
from weave import (
    GEM,
    GOLD,
    INK,
    LIGHT,
    PAPER,
    SIDES,
    SKIN,
    TEAL,
    chain,
    clamp,
    colors,
    mix,
    samples,
    shade,
)


def trunk(y):
    return chain(y, (1.374, 'Hips'), (1.489, 'Spine'), (1.665, 'Chest'))


def dress(w):
    silk, lake, m = w['Porcelain'], w['JadeSilk'], w['Ornaments']
    shape = [
        (1.155, 0.219, 0.152, 0, -0.011),
        (1.272, 0.198, 0.146, 0, 0),
        (1.383, 0.154, 0.116, 0, 0),
        (1.463, 0.164, 0.122, 0, 0),
        (1.542, 0.188, 0.137, 0, 0),
        (1.649, 0.222, 0.159, 0, 0.012),
        (1.737, 0.239, 0.146, 0, -0.004),
        (1.788, 0.266, 0.125, 0, -0.014),
        (1.826, 0.227, 0.111, 0, -0.015),
        (1.866, 0.108, 0.096, 0, -0.002),
        (1.89, 0.092, 0.084, 0, 0),
        (1.912, 0.081, 0.078, 0, 0),
    ]
    rows = samples(shape, 2)
    silk.loft(
        rows,
        lambda u, v: shade(PAPER, 0.935 + 0.056 * sin(14 * tau * u - 7 * v) + 0.015 * cos(25 * tau * u + v * 9)),
        trunk,
        38,
        0.018,
    )

    def front(x, y):
        for a, b in zip(rows, rows[1:]):
            if y <= b[0]:
                r = clamp((y - a[0]) / (b[0] - a[0]))
                width, depth, _, offset = [mix(p, q, r) for p, q in zip(a[1:], b[1:])]
                return offset + depth * sqrt(max(0.1, 1 - (x / width) ** 2))
        return 0.049

    # The top flap crosses from the wearer's left to her right hip.
    lake.loft([(1.899, 0.093, 0.091, 0, 0), (1.912, 0.089, 0.087, 0, 0)], 0x428786, trunk, 38)
    for d in [-1, 1]:

        def collar(u, v):
            x = d * (0.086 - (0.203 if d > 0 else 0.09) * v + (u - 0.5) * (0.052 + 0.031 * v))
            y = 1.908 - (0.448 if d > 0 else 0.201) * v - (u - 0.5) * 0.026
            z = front(x, y) + (0.017 if d > 0 else 0.008) + 0.004 * sin(u * pi)
            return (x, y, z)

        for a, b, c in [
            (0, 0.109, 0x64A09A),
            (0.109, 0.141, LIGHT),
            (0.141, 0.934, PAPER),
            (0.934, 0.97, GOLD),
            (0.97, 1, 0x578982),
        ]:
            silk.grid(2, 23, lambda u, v: (collar(mix(a, b, u), v), c, trunk(collar(0.5, v)[1])), flip=d > 0)
        for i in range(4 if d == 1 else 1):
            start = 0.116 + (0.217 if d == 1 else 0.364) * i
            size = 0.213 if d == 1 else 0.427
            path = []
            for x, y, r in samples(
                [
                    (0.653, 0.02, 0.0003),
                    (0.64, 0.287, 0.0033),
                    (0.407, 0.46, 0.0028),
                    (0.368, 0.69, 0.0022),
                    (0.594, 0.724, 0.0019),
                    (0.531, 0.582, 0.0002),
                ],
                3,
            ):
                p = collar(x, start + size * y)
                path.append((p[0], p[1], p[2] + 0.0026, r))
            m.strand(path, 0xE1AC5E, lambda v: trunk(collar(0.5, start + size * v)[1]), 4)
            p = collar(0.71, start + size * 0.71)
            m.bead((p[0], p[1], p[2] + 0.004), (0.0043, 0.006, 0.002), GOLD, trunk(p[1]), 5, 3)
    # Structured waist with piping, central jade boss and tassel.
    band = [
        (1.305, 0.19, 0.151, 0, 0.005),
        (1.342, 0.175, 0.14, 0, 0.004),
        (1.411, 0.171, 0.132, 0, 0.005),
        (1.471, 0.183, 0.139, 0, 0.007),
    ]
    lake.loft(band, lambda u, v: shade(INK, 1 + 0.37 * sin(v * pi)), trunk, 36)
    for i in [0, 1, 3]:
        y, rx, rz, x, z = band[i]
        m.loft(
            [(y - 0.005, rx + 0.005, rz + 0.005, x, z), (y + 0.005, rx + 0.005, rz + 0.005, x, z)],
            LIGHT if i != 1 else GOLD,
            trunk,
            36,
        )
    for d in [-1, 1]:
        m.strand(
            [
                (d * 0.185, 1.391, 0.012, 0.004),
                (d * 0.135, 1.391, 0.112, 0.011),
                (d * 0.106, 1.378, 0.121, 0.009),
                (d * 0.088, 1.407, 0.137, 0.01),
                (d * 0.06, 1.407, 0.151, 0.005),
                (d * 0.035, 1.378, 0.166, 0.008),
            ],
            LIGHT,
            'Hips',
            6,
            2,
        )
    for r, depth, c in [(0.065, 0.155, GOLD), (0.052, 0.17, 0x965025), (0.046, 0.181, LIGHT), (0.037, 0.19, GEM)]:
        m.bead((0, 1.387, depth), (r, 1.23 * r, r * 0.47), c, 'Hips', 14, 6)
    m.bead((-0.009, 1.401, 0.205), (0.009, 0.012, 0.004), 0xEAFFDA, 'Hips', 6, 4)


def arm_bind(y, side):
    return chain(
        y,
        (1.08, 'Hand' + side),
        (1.141, 'Forearm' + side),
        (1.364, 'Forearm' + side),
        (1.475, 'Arm' + side),
        (1.754, 'Arm' + side),
        (1.865, 'Shoulder' + side),
    )


def sleeves(w):
    silk, lake, m = w['Porcelain'], w['JadeSilk'], w['Ornaments']
    for d, k in SIDES:
        bind = lambda y: arm_bind(y, k)
        outline = [
            (1.818, 0.023, 0.043, 0.221, -0.008),
            (1.786, 0.071, 0.074, 0.248, -0.008),
            (1.721, 0.083, 0.097, 0.264, -0.005),
            (1.619, 0.089, 0.102, 0.288, -0.017),
            (1.488, 0.092, 0.105, 0.32, -0.025),
            (1.412, 0.118, 0.14, 0.329, -0.038),
            (1.328, 0.125, 0.148, 0.349, -0.04),
            (1.264, 0.102, 0.113, 0.357, -0.025),
            (1.25, 0.066, 0.086, 0.359, 0.026),
            (1.259, 0.041, 0.065, 0.356, 0.029),
        ]
        rows = samples([(y, x, z, d * cx, cz) for y, x, z, cx, cz in outline], 3)

        def cuff(u, v):
            y, rx, rz, x, z = rows[round(v * (len(rows) - 1))]
            a = u * tau
            billow = 0.091 * sin(8 * a + 5 * d * v) + 0.034 * cos(13 * a - 8 * d * v)
            pt = (
                x + rx * sin(a) * (1 + billow),
                y - (0.052 + 0.11 * (1 - cos(a))) * sin(pi * v) ** 2 * max(0, v - 0.35),
                z + rz * cos(a) * (1 + billow),
            )
            c = shade(PAPER, 0.945 + billow * 0.53 + 0.025 * sin(6 * a - 11 * v) - 0.083 * (1 - cos(a)) * v)
            return (pt, c, bind(y))

        silk.grid(23, len(rows) - 1, cuff, True, True)
        guard = [
            (1.303, 0.039, 0.052, d * 0.343, 0.021),
            (1.25, 0.069, 0.076, d * 0.356, 0.031),
            (1.153, 0.048, 0.053, d * 0.371, 0.048),
            (1.08, 0.052, 0.056, d * 0.376, 0.060),
        ]
        lake.loft(guard, lambda u, v: colors(TEAL, INK, 0.35 + 0.29 * sin(tau * u + v * 1.45)), bind, 16)
        for i in [1, 3]:
            y, rx, rz, x, z = guard[i]
            m.loft(
                [(y + 0.011, rx + 0.008, rz + 0.006, x, z), (y - 0.011, rx + 0.003, rz + 0.005, x, z)], GOLD, bind, 16
            )
        m.strand(
            [
                (d * 0.354, 1.252, 0.111, 0.018),
                (d * 0.36, 1.218, 0.108, 0.01),
                (d * 0.376, 1.153, 0.104, 0.007),
                (d * 0.376, 1.079, 0.118, 0.019),
            ],
            LIGHT,
            'Forearm' + k,
            5,
            3,
            0.42,
        )
        m.bead((d * 0.355, 1.218, 0.111), (0.012, 0.025, 0.007), GEM, 'Forearm' + k)

        # Embroidered cape, one continuous curved patch from shoulder over the upper arm.
        def cape(u, v, s):
            a = u * pi * 0.5
            x = 0.099 + (0.23 + 0.063 * v) * sin(a) + 0.042 * v
            y = 1.888 - (0.044 + 0.14 * v) * sin(a) ** 2 - 0.174 * v + 0.018 * sin(3 * a) * v
            z = (0.074 + 0.101 * sin(0.5 * pi * (v**0.65)) + 0.029 * sin(pi * u)) * (1 - 0.82 * u**5)
            return (d * x, y, s * z)

        def joins(u, v):
            return chain(0.764 * u + 0.203 * v, (0.012, 'Chest'), (0.391, 'Shoulder' + k), (1.12, 'Arm' + k))

        for s in [-1, 1]:
            w['Crane'].grid(14, 11, lambda u, v: (cape(u, v, s), 0xFFFFFF, joins(u, v), (u, 1 - v)), flip=s == d)
            for border in ['inside', 'hem']:
                path = [cape(0, i / 14, s) if border == 'inside' else cape(i / 14, 1, s) for i in range(15)]
                m.line(path, 0.006, LIGHT, lambda v: joins(0, v) if border == 'inside' else joins(v, 1))
        silk.grid(
            14,
            5,
            lambda u, v: (
                (cape(u, 0, 1)[0], cape(u, 0, 1)[1] + 0.003 * sin(pi * v), cape(u, 0, 1)[2] * (1 - 2 * v)),
                TEAL,
                joins(u, 0),
            ),
            flip=d < 0,
        )
        lake.grid(
            7,
            10,
            lambda u, v: (
                (cape(1, v, 1)[0] + 0.005 * sin(pi * u), cape(1, v, 1)[1], cape(1, v, 1)[2] * (1 - 2 * u)),
                TEAL,
                joins(1, v),
            ),
            flip=d > 0,
        )


def hands(w):
    skin = w['Skin']
    for d, k in SIDES:
        bind = 'Hand' + k
        skin.loft(
            [
                (1.122, 0.032, 0.031, d * 0.374, 0.058),
                (1.07, 0.034, 0.039, d * 0.379, 0.061),
                (1.018, 0.031, 0.051, d * 0.388, 0.067),
                (0.997, 0.022, 0.046, d * 0.39, 0.069),
            ],
            SKIN,
            bind,
            12,
        )
        for j in range(4):
            z = 0.105 - 0.022 * j
            length = [0.106, 0.115, 0.101, 0.076][j]
            bent = d < 0 or j > 1
            path = [(d * 0.395, 1.022, z, 0.014), (d * 0.398, 0.99, z, 0.012)]
            if bent:
                path += [
                    (d * 0.381, 0.976 + 0.002 * j, z, 0.012),
                    (d * 0.353, 0.991 + 0.002 * j, z, 0.011),
                    (d * 0.35, 1.017, z, 0.006),
                ]
            else:
                path += [
                    (d * (0.389 - 0.013 * j), 1.012 - length * 0.72, z + 0.002, 0.011),
                    (d * (0.375 - 0.013 * j), 1.012 - length, z + 0.007, 0.006),
                ]
            skin.strand(path, SKIN, bind, 6, 2, 0.88)
        skin.strand(
            [
                (d * 0.364, 1.069, 0.092, 0.016),
                (d * 0.351, 1.042, 0.112, 0.017),
                (d * 0.343, 1.022, 0.104, 0.012),
                (d * 0.345, 1.012, 0.081, 0.006),
            ],
            SKIN,
            bind,
            7,
            2,
        )


def boots(w):
    pants, lake, m = w['Boots'], w['JadeSilk'], w['Ornaments']
    for d, k in SIDES:
        bind = lambda y: chain(
            y,
            (0.092, 'Foot' + k),
            (0.16, 'Calf' + k),
            (0.556, 'Calf' + k),
            (0.679, 'Thigh' + k),
            (1.049, 'Thigh' + k),
            (1.191, 'Hips'),
        )
        rows = [
            (1.274, 0.093, 0.115, d * 0.096, -0.001),
            (1.134, 0.112, 0.146, d * 0.117, 0),
            (0.982, 0.114, 0.132, d * 0.126, 0.008),
            (0.764, 0.092, 0.099, d * 0.13, 0.026),
            (0.68, 0.083, 0.089, d * 0.134, 0.035),
            (0.622, 0.08, 0.085, d * 0.137, 0.035),
            (0.579, 0.078, 0.073, d * 0.136, 0.017),
            (0.508, 0.071, 0.079, d * 0.139, 0.005),
            (0.45, 0.066, 0.075, d * 0.139, 0.004),
        ]
        pants.loft(
            samples(rows, 2), lambda u, v: shade(0x243445, 1 + 0.115 * sin(tau * u * 8 + v * 4)), bind, 19, 0.044
        )
        rows = [
            (0.109, 0.058, 0.066, d * 0.15, 0),
            (0.179, 0.056, 0.064, d * 0.148, -0.011),
            (0.324, 0.069, 0.075, d * 0.146, -0.009),
            (0.454, 0.085, 0.09, d * 0.141, 0.009),
            (0.515, 0.082, 0.09, d * 0.141, 0.012),
        ]
        lake.loft(samples(rows, 2), lambda u, v: colors(0x0B1A2C, INK, v * 0.6), bind, 16)
        m.loft([(0.494, 0.086, 0.093, d * 0.142, 0.012), (0.507, 0.086, 0.094, d * 0.142, 0.012)], GOLD, bind, 16)
        for s in [-1, 1]:
            m.strand(
                [
                    (d * 0.143, 0.387, 0.074, 0.002),
                    (d * 0.147 + s * 0.026, 0.456, 0.095, 0.006),
                    (d * 0.141 + s * 0.056, 0.48, 0.087, 0.005),
                    (d * 0.141 + s * 0.07, 0.5, 0.059, 0.004),
                ],
                GOLD,
                'Calf' + k,
                5,
                2,
            )
        m.bead((d * 0.143, 0.446, 0.097), (0.011, 0.023, 0.006), LIGHT, 'Calf' + k, 6, 3)
        p = d * 0.149
        rows = [
            (0.028, 0.073, 0.155, p, 0.065),
            (0.061, 0.071, 0.155, p, 0.065),
            (0.09, 0.066, 0.141, p, 0.05),
            (0.122, 0.062, 0.102, p, 0.022),
            (0.162, 0.054, 0.069, p, 0),
        ]
        pants.loft(samples(rows, 2), 0x152231, 'Foot' + k, 18)
        pants.loft(
            [(0.002, 0.002, 0.003, p, 0.061), (0.004, 0.073, 0.158, p, 0.065), (0.032, 0.076, 0.161, p, 0.065)],
            0x151425,
            'Foot' + k,
            18,
        )
        m.loft([(0.023, 0.076, 0.161, p, 0.065), (0.032, 0.076, 0.161, p, 0.065)], GOLD, 'Foot' + k, 18)
        m.strand(
            [(p, 0.105, 0.122, 0.003), (p, 0.084, 0.186, 0.023), (p, 0.065, 0.218, 0.014), (p, 0.043, 0.224, 0.002)],
            GOLD,
            'Foot' + k,
            7,
            2,
            0.34,
        )


def skirts(w):
    """Open arcs leave the knees free. Outer and inner layers use the same hem joints."""
    silk, teal, trim = w['Porcelain'], w['JadeSilk'], w['Ornaments']
    for d, k in SIDES:
        for upper in [False, True]:

            def position(u, v):
                a = (
                    (0.115 + 0.36 * v + 0.39 * v**3 + u * (3.049 - 0.79 * v))
                    if upper
                    else (0.29 + 0.09 * v + u * (2.865 - 0.09 * v))
                )
                end = (
                    (0.824 + 0.231 * sin(pi * u) + 0.052 * sin(4 * pi * u))
                    if upper
                    else (1.016 + 0.154 * sin(pi * u) + 0.066 * sin(3 * pi * u + 0.6))
                )
                t = v * end / 1.23
                # Hip volume under the sash, then gradual flare into a folded hem.
                wave = sin(a * 11 + t * 2.4) + 0.34 * sin(a * 17 - t * 3.41)
                extra = (0.008 if upper else 0) + (0.052 if upper else 0.001) * v
                fold = 1 + 0.043 * wave * (0.25 + 0.75 * v)
                rx = (0.172 + 0.053 * min(1, t * 6) + 0.252 * t + extra) * fold
                rz = (0.134 + 0.051 * min(1, t * 6) + 0.23 * t + extra) * fold
                return (
                    d * rx * sin(a),
                    1.356 - end * v + 0.019 * wave * v,
                    -0.19 * t * t + rz * cos(a) - 0.115 * t**3 + (1 - u) ** 5 * 0.071 * v + extra * 0.58 * cos(a),
                )

            def bias(u, v):
                name = 'Hem*' + k if u < 0.766 else 'Train*'
                hem = chain(
                    v,
                    (0, 'Hips'),
                    (0.118, name.replace('*', '1')),
                    (0.53, name.replace('*', '2')),
                    (0.91, name.replace('*', '3')),
                )
                # Each front panel clears the raised knee. Fade that motion
                # toward the side seam where the running wind takes over.
                f = clamp((0.435 - u) / 0.274) * clamp(v / 0.112)
                if f <= 0:
                    return hem
                if f >= 1:
                    return 'Fold' + k
                if isinstance(hem, str):
                    hem = {hem: 1.0}
                return {'Fold' + k: f, **{joint: q * (1 - f) for joint, q in hem.items()}}

            def pigment(u, v):
                c = colors(PAPER, 0xAEEBE1, v**4) if upper else colors(0x9FF2DF, 0x137580, v**0.84)
                return shade(
                    c, 0.88 + 0.085 * sin(u * 8 * tau + 1.7 * v) + 0.055 * sin(u * 13 * tau - 2 * v) + 0.035 * v
                )

            (silk if upper else teal).grid(
                31, 10, lambda u, v: (position(u, v), pigment(u, v), bias(u, v)), flip=d > 0
            )
            trim.strand(
                [(*position(0, i / 16), 0.005 if upper else 0.004) for i in range(17)], LIGHT, lambda v: bias(0, v), 5
            )
            trim.strand(
                [(*position(i / 35, 1), 0.005 if upper else 0.003) for i in range(36)], GOLD, lambda v: bias(v, 1), 4
            )
            # Fine gold cloud curls wrapped to the physical cloth.
            for j in range(3 if upper else 2):
                path = []

                def scroll(q):
                    return 0.031 + 0.11 * q + 0.017 * sin(q * 2.4 * tau), 0.956 - 0.056 * q - 0.015 * cos(
                        q * 2.4 * tau
                    )

                for i in range(20):
                    q = i / 19
                    u, v = scroll(q)
                    u += 0.3 * j
                    x, y, z = position(u, v)
                    path.append((x * 1.018, y, z + 0.009 * cos(2.8 * u + 0.6), 0.0046 * sin(pi * q) ** 0.5 + 0.0001))
                trim.strand(path, 0xE5B666, lambda q: bias(scroll(q)[0] + 0.3 * j, scroll(q)[1]), 4)

    def apron(v):
        return chain(v, (0, 'Hips'), (0.15, 'Apron1'), (0.608, 'Apron2'), (0.97, 'Apron3'))

    def flap(u, v):
        return (
            (u - 0.5) * (0.17 + 0.031 * v) + 0.032 * v + 0.018 * sin(2.4 * pi * v),
            1.366 - (0.59 + 0.102 * (1 - u)) * v,
            0.155 + 0.061 * clamp(4 * v) + 0.04 * v + 0.008 * cos(u * 2.88 * pi),
        )

    teal.grid(
        11, 12, lambda u, v: (flap(u, v), colors(TEAL, INK, 0.51 + 0.32 * sin(3 * pi * u + v)), apron(v)), flip=True
    )
    for u in (0, 1):
        trim.line([flap(u, i / 13) for i in range(14)], 0.0045, LIGHT, apron)
    for v in (1, 0.966):
        trim.line([flap(i / 10, v) for i in range(11)], 0.0042, GOLD, apron(v))
    path = []
    for i in range(17):
        t = i / 16
        x, y, z = flap(0.5 + 0.352 * sin(t * 2 * pi), 0.853 - 0.184 * t + 0.03 * cos(t * 2.1 * pi))
        path.append((x, y, z + 0.008, 0.0002 + 0.006 * sin(t * pi)))
    trim.strand(path, LIGHT, 'Apron2', 5)
    trim.line([(0, 1.35, 0.202), (0.009, 1.264, 0.228), (0.017, 1.195, 0.248)], 0.005, GOLD, 'Apron1')
    for i in range(3):
        trim.bead(
            (0.012, 1.245 + i * 0.031, 0.236 - i * 0.007),
            (0.012, 0.017, 0.012),
            LIGHT if i != 1 else GEM,
            'Apron1',
            8,
            4,
        )
    trim.strand(
        [
            (0.017, 1.207, 0.248, 0.003),
            (0.017, 1.183, 0.251, 0.016),
            (0.017, 1.151, 0.251, 0.011),
            (0.018, 1.013, 0.259, 0.037),
            (0.018, 1.003, 0.25, 0.002),
        ],
        lambda u, v: shade(GOLD, 0.95 + 0.13 * sin(6 * tau * u)),
        lambda v: apron(0.22 + 0.32 * v),
        15,
        2,
        0.64,
    )


def sword(w):
    """A miniature gilt crane guard, fluted grip and diamond-section steel blade."""
    j = w['Jian']

    def p(x, y, z):
        return (GRIP[0] + x, GRIP[1] + y, GRIP[2] + z)

    def edge(knots, c, n=8, depth=1, steps=1):
        j.strand([(*p(x, y, z), r) for x, y, z, r in knots], c, 'Blade', n, steps, depth)

    edge([(0, 0, -0.218, 0.002), (0, 0, -0.186, 0.035), (0, 0, -0.148, 0.026), (0, 0, 0.174, 0.029)], INK, 12)
    for i in range(7):
        z = -0.16 + i * 0.051
        edge([(0, 0, z - 0.007, 0.03), (0, 0, z, 0.031)], LIGHT, 12)
    for d in [-1, 1]:
        edge(
            [
                (d * 0.031, 0, 0.162, 0.031),
                (d * 0.103, 0, 0.168, 0.021),
                (d * 0.158, 0, 0.109, 0.018),
                (d * 0.186, 0, 0.14, 0.001),
            ],
            GOLD,
            7,
            0.57,
            3,
        )
        edge(
            [(d * 0.063, 0, 0.175, 0.005), (d * 0.123, 0, 0.209, 0.016), (d * 0.17, 0, 0.265, 0.0005)],
            LIGHT,
            6,
            0.52,
            3,
        )
    edge([(0, 0, 0.107, 0.036), (0, 0, 0.175, 0.089), (0, 0, 0.252, 0.057), (0, 0, 0.315, 0.002)], GOLD, 10, 0.48)
    for s in [-1, 1]:
        j.bead(p(0, s * 0.039, 0.183), (0.022, 0.014, 0.033), GEM, 'Blade', 8, 5)
        for d in [-1, 1]:

            def sheet(u, v):
                rad = (0.047 - 0.02 * v) * min(1, 8 * (1 - v)) + 0.0001
                pt = p(rad * d * u, s * 0.015 * (1 - u) * (1 - v * 0.88), 0.223 + v * 1.396)
                c = colors(0x83B9CB if s * d > 0 else 0xB5E5ED, 0xF5FFFF, u**2 * 0.77 + 0.205 * v)
                return (pt, c, 'Blade')

            j.grid(3, 9, sheet, flip=d * s > 0)
    edge([(0, 0, -0.235, 0.002), (0, 0, -0.203, 0.053), (0, 0, -0.169, 0.032)], LIGHT, 8, 0.74)
    j.bead(p(0, 0, -0.23), (0.022, 0.024, 0.023), GEM, 'Blade', 10, 5)
