"""Double lapels, woven crane mantle, leather belt and split robe."""

from math import cos, pi, sin, sqrt, tau

from rig import GRIP
from weave import GEM, GOLD, INK, LIGHT, SIDES, SKIN, chain, clamp, colors, mix, samples, shade, swatch


def trunk(y):
    return chain(y, (1.398, 'Hips'), (1.49, 'Spine'), (1.677, 'Chest'))


def bodice(y):
    for a, b in zip(BODY, BODY[1:]):
        if y <= b[0]:
            t = clamp((y - a[0]) / (b[0] - a[0]))
            return [mix(p, q, t) for p, q in zip(a[1:], b[1:])]
    return BODY[-1][1:]


# Bust, waist and shoulder line. The outer shoulder continues onto the sleeve.
BODY = samples(
    [
        (1.205, 0.187, 0.129, -0.013),
        (1.285, 0.168, 0.124, -0.009),
        (1.36, 0.141, 0.105, -0.006),
        (1.436, 0.129, 0.097, -0.004),
        (1.508, 0.135, 0.1, -0.003),
        (1.566, 0.151, 0.11, -0.001),
        (1.616, 0.163, 0.133, 0.011),
        (1.659, 0.175, 0.148, 0.018),
        (1.692, 0.181, 0.145, 0.014),
        (1.74, 0.185, 0.126, 0.003),
        (1.778, 0.194, 0.108, -0.005),
        (1.793, 0.21, 0.095, -0.008),
        (1.813, 0.185, 0.088, -0.012),
        (1.828, 0.123, 0.077, -0.009),
        (1.843, 0.087, 0.069, -0.006),
        (1.862, 0.063, 0.06, -0.004),
    ],
    3,
)


def dress(w):
    silk, metal = w['Porcelain'], w['Ornaments']

    def body(u, v):
        y, rx, rz, cz = BODY[round((1 - v) * (len(BODY) - 1))]
        a = (u - 0.5) * tau
        folds = 0.01 * sin(a * 15 - v * 7) + 0.007 * sin(a * 22 + v * 8) + 0.006 * cos(a * 17 - 6 * v)
        folds *= 0.26 + 0.74 * sin(pi * v)
        x = rx * (1 + folds) * sin(a)
        z = cz + rz * cos(a) * (1 + folds) - 0.006 * sin(pi * v) * max(0, 1 - abs(a) * 3)
        return (x, y, z), 0xFFFFFF, trunk(y), swatch('Porcelain', abs(1 - 2 * u), v)

    silk.grid(48, len(BODY) - 1, body, flip=True)

    def front(x, y):
        rx, rz, cz = bodice(y)
        return cz + rz * sqrt(max(0.036, 1 - (x / rx) ** 2))

    # Bias-cut facing. Follow the original collar up the sides of the neck.
    # Continue the pattern below the painting by folding the embroidery back
    # along each lapel, with the inside flap tucked under the outside flap.
    from face import CX, PIXEL, CHIN, uv

    outline = samples(
        [
            (952, 155, 161, -0.011, -0.016),
            (959, 154, 172, -0.003, -0.013),
            (988, 150, 180, 0.024, -0.003),
            (1020, 127, 196, 0.048, 0.013),
            (1075, 83, 211, 0.063, 0.032),
            (1130, 39, 217, 0.074, 0.051),
            (1179, 0, 199, 0.081, 0.061),
            (1218, -29, 183, 0.088, 0.068),
            (1250, -52, 166, 0.098, 0.077),
        ],
        4,
    )
    for d in [-1, 1]:
        joins = len(outline) - 1
        n = joins + 29

        def lapel(u, v):
            t = v * n
            if t <= joins:
                py, left, right, a, b = outline[round(t)]
                span = mix(left, right, u)
                direct = span
                x = d * span * PIXEL * 0.96
                y = 1.938 + (CHIN - py) * PIXEL
                z = mix(a, b, u) + 0.011 * sin(pi * u) * v
                turn = clamp((1.881 - y) / 0.048)
                if y < 1.881:
                    z = mix(z, front(x, y) + 0.005, turn)
                z += 0.002 * turn
            else:
                t = (t - joins) / (n - joins)
                py = 1250 - 171 * (1 - abs(((4.5 * t) % 2) - 1))
                px, width = 0, 0
                for row, following in zip(outline, outline[1:]):
                    if py <= following[0]:
                        m = clamp((py - row[0]) / (following[0] - row[0]))
                        px = mix(row[1], following[1], m)
                        width = mix(row[2], following[2], m)
                        break
                direct = mix(px, width, u)
                x = d * (mix(-52, 166, u) * PIXEL * 0.96 * (1 - 0.19 * t) - (0.12 if d > 0 else 0.121) * t**0.873)
                y = 1.938 + (CHIN - 1250) * PIXEL - (0.398 if d > 0 else 0.181) * t
                z = front(x, y) + 0.007
                if d < 0:
                    z -= 0.055 * t
                if d > 0:
                    z -= 0.041 * clamp((t - 0.713) / 0.287) ** 2
            z += 0.002 * sin(pi * u) + (0.008 if d > 0 else -0.002) * clamp((1.894 - y) / 0.051)
            return (x, y, z), 0xFFFFFF, trunk(y), uv(CX + direct, py)

        w['Collar'].grid(20, n, lapel, flip=d > 0)

        def rear(u, v):
            a = u * pi * 0.515
            p = lapel(1, round(v * joins) / n)[0]
            y = p[1] - 0.022 * u * v
            x = p[0] * cos(a) + d * 0.009 * sin(2 * a)
            z = p[2] * (1 - sin(a)) - (0.062 + 0.04 * v * v) * sin(a)
            return (x, y, z), 0xFFFFFF, trunk(y), swatch('Porcelain', u, v)

        silk.grid(10, 16, rear, flip=d > 0)
        for u in [0.009, 0.985]:
            metal.line([lapel(u, i / n)[0] for i in range(n + 1)], 0.0012, LIGHT, lambda v: lapel(u, v)[2], 4)

    # Fine brocade winds around the torso in opposite directions, ending in
    # an openwork clasp. Use the very same waist curve on the skirt below.
    def band(style, top, bottom, extra, wave, count):
        def waist(u, v):
            a = (u - 0.5) * tau
            y = mix(top, bottom, v) + wave * sin(a + 0.3) + 0.006 * cos(2 * a - 0.95)
            rx = 0.139 + extra + 0.236 * max(0, 1.442 - y) + 0.109 * max(0, y - 1.442)
            rz = 0.109 + extra + 0.163 * max(0, 1.442 - y) + 0.106 * max(0, y - 1.442)
            if style == 'SilkTie':
                rx += 0.002 * sin(a * 4 + v * 9)
                rz += 0.003 * sin(a * 2 + v * 11)
            return (rx * sin(a), y, rz * cos(a)), 0xFFFFFF, trunk(y), swatch(style, 1 - abs((u * count) % 2 - 1), v)

        w[style].grid(52, 6, waist, flip=True)
        for edge in (0, 1):
            metal.line([waist(i / 52, edge)[0] for i in range(53)], 0.00135, GOLD, lambda u: waist(u, edge)[2], 4)

    band('JadeSilk', 1.499, 1.365, 0.001, 0.012, 4)
    band('SilkTie', 1.453, 1.385, 0.006, -0.016, 2)
    band('Belt', 1.45, 1.4, 0.012, 0.018, 4)
    for r, z, c in [
        (0.041, 0.128, 0x74482A),
        (0.037, 0.132, GOLD),
        (0.029, 0.137, 0x2C3028),
        (0.025, 0.141, LIGHT),
        (0.02, 0.146, GEM),
    ]:
        metal.bead((0, 1.428, z), (r, 1.27 * r, r * 0.43), c, 'Hips', 12, 6)
    for i in range(16):
        a = tau * i / 16
        metal.bead((0.03 * sin(a), 1.428 + 0.038 * cos(a), 0.147), (0.003, 0.003, 0.003), LIGHT, 'Hips', 5, 3)
    for d in [-1, 1]:
        for j in range(2):

            def cord(v):
                a = 0.18 + 1.42 * v
                length = sin(pi * v)
                return (
                    d * (0.153 + (0.041 + 0.016 * j) * length) * sin(a),
                    1.421 + 0.003 * j - (0.073 + 0.047 * j) * length,
                    (0.141 + 0.023 * length) * cos(a) + 0.009 + 0.008 * j * length,
                )

            metal.line([cord(i / 24) for i in range(25)], 0.0016, GOLD if j else LIGHT, 'Hips', 4)
            for i in range(6):
                r = 0.0051 if i % 3 == 0 else 0.0024
                metal.bead(cord((i + 0.45) / 6), (r, r * 1.71, r), GEM if i % 3 == 0 else GOLD, 'Hips', 6, 3)


def arm_bind(y, side):
    return chain(
        y,
        (1.08, 'Hand' + side),
        (1.14, 'Forearm' + side),
        (1.385, 'Forearm' + side),
        (1.477, 'Arm' + side),
        (1.742, 'Arm' + side),
        (1.841, 'Shoulder' + side),
    )


def sleeves(w):
    m = w['Ornaments']
    for d, k in SIDES:
        bind = lambda y: arm_bind(y, k)
        outline = [
            (1.82, 0.016, 0.032, 0.169, -0.009),
            (1.808, 0.047, 0.065, 0.188, -0.009),
            (1.782, 0.065, 0.078, 0.204, -0.008),
            (1.728, 0.069, 0.078, 0.222, -0.009),
            (1.631, 0.062, 0.071, 0.245, -0.014),
            (1.538, 0.058, 0.068, 0.271, -0.018),
            (1.461, 0.061, 0.074, 0.29, -0.019),
            (1.39, 0.068, 0.082, 0.304, -0.021),
            (1.34, 0.076, 0.086, 0.319, -0.018),
            (1.302, 0.074, 0.091, 0.328, 0.002),
            (1.299, 0.066, 0.077, 0.33, 0.016),
            (1.312, 0.043, 0.051, 0.33, 0.019),
        ]
        rows = samples(outline, 3)

        def sleeve(u, v, pad=0):
            a = v * (len(rows) - 1)
            n = min(len(rows) - 2, int(a))
            y, rx, rz, cx, cz = [mix(left, right, a - n) for left, right in zip(rows[n], rows[n + 1])]
            a = tau * (u - 0.5)
            folds = (
                0.044 * sin(8 * a + 4 * d * v) + 0.021 * cos(a * 11 - 8 * v * d) + 0.014 * sin(15 * a + 7 * v)
            ) * (0.26 + 0.74 * v)
            folds += (0.005 + 0.027 * v) * sin(a * 4 + v * 35 + 1.92 * sin(a * 2)) + 0.018 * v * cos(5 * a - 27 * v)
            p = (
                d * cx + (rx * (1 + folds) + pad) * sin(a),
                y - (0.012 + 0.092 * (1 - cos(a))) * sin(pi * v) ** 2 * max(0, v - 0.34),
                cz + (rz * (1 + folds) + pad) * cos(a),
            )
            return p, 0xFFFFFF, bind(y), swatch('Porcelain', u, v)

        count = len(rows) - 1
        w['Porcelain'].grid(30, count, sleeve, flip=True)

        # The crane embroidery follows the slope of the upper arm. Leave a
        # shoulder of white silk and sweep a pointed double border underneath.
        def band(u, v):
            a = tau * (u - 0.5)
            side = d * sin(a)
            outside = (1 + side) / 2
            top = 0.24 - 0.135 * outside
            bottom = 0.327 + 0.151 * outside**3 + 0.041 * cos(a)
            return sleeve(u, mix(top, bottom, v), 0.0036)

        for style, start, end in [('Crane', 0, 0.905), ('Trim', 0.905, 1)]:

            def panel(u, v):
                p, c, b, _ = band(u, mix(start, end, v))
                return p, c, b, swatch(style, 1 - abs(2 * u - 1), v)

            w[style].grid(32, 8 if style == 'Crane' else 2, panel, flip=True)
        for i in [0, 0.902, 1]:
            m.line([band(u / 32, i)[0] for u in range(33)], 0.0016, LIGHT, lambda v: band(v, i)[2], 4)
        x, y, z = band(0.5, 1)[0]
        m.bead((x, y, z), (0.011, 0.021, 0.005), GOLD, bind(y), 8, 4)
        m.bead((x, y, z + 0.004), (0.007, 0.014, 0.003), GEM, bind(y), 7, 4)

        for style, top, bottom, add in [
            ('JadeSilk', 1.318, 1.09, 0),
            ('Belt', 1.24, 1.123, 0.002),
            ('Trim', 1.288, 1.26, 0.004),
            ('Trim', 1.12, 1.087, 0.004),
        ]:

            def guard(u, v):
                y = mix(top, bottom, v)
                a = (u - 0.5) * tau
                t = (y - 1.084) / 0.253
                r = 0.033 + 0.019 * t + 0.003 * cos(t * tau) + add
                return (
                    (d * (0.381 - 0.054 * t) + r * sin(a), y, 0.062 - 0.051 * t + (r + 0.005) * cos(a)),
                    0xFFFFFF,
                    bind(y),
                    swatch(style, 1 - abs(2 * u - 1), v),
                )

            w[style].grid(24, 5, guard, flip=True)
        for y in (1.104, 1.235, 1.26):
            t = (y - 1.084) / 0.253
            r = 0.038 + 0.019 * t + 0.003 * cos(t * tau)
            m.loft(
                [
                    (y + 0.002, r, r + 0.005, d * (0.381 - 0.054 * t), 0.062 - 0.051 * t),
                    (y - 0.002, r, r + 0.005, d * (0.381 - 0.054 * t), 0.062 - 0.051 * t),
                ],
                GOLD,
                bind,
                20,
            )
        m.bead((d * 0.36, 1.179, 0.092), (0.013, 0.024, 0.006), GOLD, 'Forearm' + k, 10, 5)
        m.bead((d * 0.36, 1.179, 0.097), (0.008, 0.018, 0.004), GEM, 'Forearm' + k, 8, 4)


def hands(w):
    skin = w['Skin']
    for d, k in SIDES:
        bind = 'Hand' + k
        skin.loft(
            [
                (1.122, 0.032, 0.031, d * 0.374, 0.058),
                (1.07, 0.034, 0.039, d * 0.379, 0.061),
                (1.018, 0.031, 0.051, d * 0.388, 0.067),
                (0.997, 0.017, 0.044, d * 0.39, 0.069),
            ],
            SKIN,
            bind,
            12,
        )
        for j in range(4):
            z = 0.105 - 0.022 * j
            length = [0.106, 0.115, 0.101, 0.076][j]
            bent = d < 0
            path = [(d * 0.395, 1.022, z, 0.014), (d * 0.398, 0.99, z, 0.012)]
            if bent:
                path += [
                    (d * 0.381, 0.976 + 0.002 * j, z, 0.012),
                    (d * 0.353, 0.991 + 0.002 * j, z, 0.011),
                    (d * 0.35, 1.017, z, 0.006),
                ]
            else:
                path += [
                    (d * (0.392 - 0.0062 * j), 1.012 - length * 0.678, z + 0.003 * (1 - j), 0.0098),
                    (d * (0.381 - 0.0091 * j), 1.012 - length * (1 - 0.031 * j), z + 0.005 * (1 - j), 0.0066),
                    (d * (0.374 - 0.01 * j), 1.009 - length * (1 - 0.04 * j), z + 0.005 * (1 - j), 0.0013),
                ]
            skin.strand(path, SKIN, bind, 6, 2, 0.88)
        skin.strand(
            [
                (d * 0.364, 1.069, 0.092, 0.016),
                (d * 0.351, 1.042, 0.112, 0.017),
                (d * 0.343, 1.022, 0.104 if d < 0 else 0.124, 0.012),
                (d * 0.345, 1.012, 0.081 if d < 0 else 0.125, 0.006),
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
            (1.309, 0.068, 0.101, d * 0.073, -0.001),
            (1.176, 0.073, 0.092, d * 0.082, 0),
            (1.036, 0.075, 0.094, d * 0.097, 0.008),
            (0.809, 0.078, 0.085, d * 0.12, 0.026),
            (0.714, 0.067, 0.071, d * 0.12, 0.035),
            (0.65, 0.064, 0.076, d * 0.122, 0.035),
            (0.585, 0.067, 0.071, d * 0.125, 0.017),
            (0.508, 0.061, 0.071, d * 0.133, 0.011),
            (0.45, 0.058, 0.065, d * 0.135, 0.003),
        ]
        pants.loft(
            samples(rows, 2), lambda u, v: shade(0x243445, 1 + 0.115 * sin(tau * u * 8 + v * 4)), bind, 19, 0.044
        )
        calf = [
            (0.077, 0.05, 0.053, d * 0.15, 0.002),
            (0.132, 0.046, 0.053, d * 0.15, -0.006),
            (0.204, 0.041, 0.049, d * 0.148, -0.009),
            (0.302, 0.052, 0.059, d * 0.143, -0.015),
            (0.41, 0.066, 0.068, d * 0.136, -0.006),
            (0.48, 0.068, 0.078, d * 0.134, 0.011),
            (0.521, 0.064, 0.073, d * 0.133, 0.012),
        ]
        lake.loft(samples(calf, 3), INK, bind, 20)
        m.loft([(0.505, 0.066, 0.078, d * 0.134, 0.012), (0.519, 0.065, 0.078, d * 0.134, 0.012)], GOLD, bind, 20)
        for s in [-1, 1]:
            m.strand(
                [
                    (d * 0.135, 0.39, 0.062, 0.001),
                    (d * 0.135 + s * 0.021, 0.459, 0.08, 0.005),
                    (d * 0.134 + s * 0.045, 0.472, 0.069, 0.0036),
                    (d * 0.133 + s * 0.056, 0.511, 0.054, 0.003),
                ],
                GOLD,
                'Calf' + k,
                5,
                2,
            )
        m.bead((d * 0.134, 0.449, 0.085), (0.008, 0.021, 0.004), LIGHT, 'Calf' + k, 6, 3)
        p = d * 0.149
        # Shoe sections run heel to toe. The tip curves up, the sole
        # narrows at the arch and the instep flows into the boot.
        sections = samples(
            [
                (-0.075, 0.007, 0.009, 0.063),
                (-0.062, 0.039, 0.006, 0.115),
                (-0.033, 0.05, 0.004, 0.157),
                (0.004, 0.049, 0.012, 0.158),
                (0.047, 0.044, 0.021, 0.121),
                (0.096, 0.051, 0.009, 0.085),
                (0.137, 0.053, 0.003, 0.072),
                (0.166, 0.045, 0.006, 0.065),
                (0.196, 0.029, 0.018, 0.064),
                (0.213, 0.002, 0.044, 0.061),
            ],
            3,
        )

        def shoe(u, v):
            z, r, sole, top = sections[round(v * (len(sections) - 1))]
            a = tau * u
            x = p + r * sin(a)
            y = sole + (top - sole) * ((1 + cos(a)) * 0.5) ** 1.58
            return (x, y, z), 0x182536 if y > sole + 0.014 else 0x131024, 'Foot' + k

        pants.grid(16, len(sections) - 1, shoe, True, True)
        for s in (-1, 1):
            m.line([(p + s * r * 0.977, sole + 0.014, z) for z, r, sole, _ in sections], 0.0023, GOLD, 'Foot' + k, 5)
            m.strand(
                [
                    (p + s * 0.033, 0.086, 0.064, 0.0001),
                    (p + s * 0.029, 0.075, 0.108, 0.006),
                    (p + s * 0.014, 0.068, 0.159, 0.004),
                    (p, 0.064, 0.196, 0.001),
                ],
                GOLD,
                'Foot' + k,
                6,
                2,
                0.51,
            )
        m.bead((p, 0.069, 0.16), (0.007, 0.004, 0.02), LIGHT, 'Foot' + k, 6, 4)


def skirts(w):
    """Open arcs leave the knees free. Outer and inner layers use the same hem joints."""
    silk, teal, trim = w['Porcelain'], w['JadeSilk'], w['Ornaments']
    for d, k in SIDES:
        for upper in [False, True]:

            def position(u, v):
                a = (
                    (0.019 + 0.46 * v + 0.42 * v**3 + u * (3.15 - 0.88 * v))
                    if upper
                    else (0.009 + 0.408 * v**1.6 + u * (3.148 - 0.408 * v**1.6))
                )
                end = (
                    (0.735 + 0.165 * d * (1 - u) ** 3 + 0.416 * sin(pi * u * 0.696) + 0.049 * sin(4 * pi * u))
                    if upper
                    else (0.947 - 0.105 * d * (1 - u) ** 2 + 0.312 * sin(2.31 * u) + 0.036 * sin(3 * pi * u + 0.6))
                )
                t = v * end / 1.23
                # Hip volume under the sash, then gradual flare into a folded hem.
                wave = sin(a * 11 + t * 2.4) + 0.34 * sin(a * 17 - t * 3.41)
                extra = (0.008 if upper else 0) + (0.037 if upper else 0.001) * v
                fold = 1 + 0.06 * wave * (0.25 + 0.75 * v)
                rx = (0.131 + 0.086 * min(1, t * 5) + 0.129 * t**2.128 + extra) * fold
                rz = (0.095 + 0.066 * min(1, t * 5) + 0.174 * t**1.52 + extra) * fold
                return (
                    d * rx * sin(a),
                    1.427 - end * v + 0.019 * wave * v,
                    -0.126 * t * t + rz * cos(a) - 0.081 * t**3 + (1 - u) ** 5 * 0.071 * v + extra * 0.58 * cos(a),
                )

            def bias(u, v):
                # Front pleats clear the knee. At the back blend both adjacent
                # hem links into the train, avoiding a hard hinge in a stride.
                lift = clamp((0.505 - u) / 0.282) * clamp(v / 0.117)
                behind = clamp((u - 0.541) / 0.387)
                result = {}
                for root, amount in [('Hem*' + k, (1 - lift) * (1 - behind)), ('Train*', (1 - lift) * behind)]:
                    if amount <= 0:
                        continue
                    link = chain(
                        v,
                        (0, 'Hips'),
                        (0.151, root.replace('*', '1')),
                        (0.534, root.replace('*', '2')),
                        (0.911, root.replace('*', '3')),
                    )
                    if isinstance(link, str):
                        link = {link: 1}
                    for name, weight in link.items():
                        result[name] = result.get(name, 0) + weight * amount
                if lift > 0:
                    result['Fold' + k] = lift
                return result

            (silk if upper else teal).grid(
                48,
                19,
                lambda u, v: (
                    position(u, v),
                    0xFFFFFF,
                    bias(u, v),
                    swatch('Porcelain' if upper else 'JadeSilk', u, v),
                ),
                flip=d > 0,
            )
            trim.strand(
                [(*position(0, i / 16), 0.0023 if upper else 0.002) for i in range(17)],
                LIGHT,
                lambda v: bias(0, v),
                5,
            )
            trim.strand(
                [(*position(i / 35, 1), 0.002 if upper else 0.0023) for i in range(36)], GOLD, lambda v: bias(v, 1), 4
            )
            if upper:
                silkTrim = w['Floral']

                def edge(u, v):
                    t = 0.955 + v * 0.042
                    p = position(u, t)
                    return (
                        (p[0] * 1.011, p[1] - 0.001, p[2] * 1.015),
                        0xFFFFFF,
                        bias(u, t),
                        swatch('Floral', 1 - abs((u * 4) % 2 - 1), v),
                    )

                silkTrim.grid(60, 3, edge, flip=d > 0)

                def inset(u, v):
                    t = 0.01 + 0.084 * u
                    p = position(t, v)
                    return (p[0] * 1.019, p[1], p[2] + 0.006), 0xFFFFFF, bias(t, v), swatch('JadeSilk', 0.26 * u, v)

                teal.grid(6, 24, inset, flip=d > 0)

    def apron(v):
        return chain(v, (0, 'Hips'), (0.15, 'Apron1'), (0.608, 'Apron2'), (0.97, 'Apron3'))

    def flap(u, v):
        return (
            (u - 0.5) * (0.094 - 0.019 * v) - 0.098 * v + 0.026 * sin(1.84 * pi * v),
            1.416 - (0.697 + 0.146 * (1 - u)) * v,
            0.128 + 0.062 * clamp(4 * v) + 0.075 * v + 0.005 * cos(u * 2.88 * pi),
        )

    teal.grid(11, 12, lambda u, v: (flap(u, v), 0xFFFFFF, apron(v), swatch('JadeSilk', u * 0.52, v)), flip=True)
    for u in (0, 1):
        trim.line([flap(u, i / 13) for i in range(14)], 0.002, LIGHT, apron)
    for v in (1, 0.966):
        trim.line([flap(i / 10, v) for i in range(11)], 0.002, GOLD, apron(v))
    path = []
    for i in range(17):
        t = i / 16
        x, y, z = flap(0.5 + 0.352 * sin(t * 2 * pi), 0.853 - 0.184 * t + 0.03 * cos(t * 2.1 * pi))
        path.append((x, y, z + 0.008, 0.0002 + 0.003 * sin(t * pi)))
    trim.strand(path, LIGHT, 'Apron2', 5)
    trim.line([(0, 1.414, 0.151), (0.009, 1.264, 0.213), (0.017, 1.195, 0.234)], 0.0026, GOLD, 'Apron1')
    for i in range(3):
        trim.bead(
            (0.012, 1.245 + i * 0.031, 0.233 - i * 0.013),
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


def streamers(w):
    # The pair of brocade ties is part of the sash. Their gold edges share
    # the surface weights all the way to the bias cut at the ends.
    for d, k in SIDES:
        rows = samples(
            [
                (0.143, 1.422, -0.028, 0.019),
                (0.192, 1.283, -0.078, 0.024),
                (0.248, 1.163, -0.111, 0.037),
                (0.299, 1.017, -0.187, 0.045),
                (0.323, 0.917, -0.286, 0.047),
                (0.327, 0.752, -0.473, 0.054),
                (0.374, 0.651, -0.643, 0.047),
                (0.481, 0.573, -0.755, 0.031),
                (0.572, 0.519 - 0.036 * d, -0.905, 0.0038),
            ],
            4,
        )

        def sash(u, v):
            x, y, z, r = rows[round(v * (len(rows) - 1))]
            a = -1.32 + 3.9 * v + 0.41 * d
            q = (u - 0.5) * 2
            b = r * q
            binding = chain(v, (0, 'Hips'), (0.116, 'Sash1' + k), (0.41, 'Sash2' + k), (0.731, 'Sash3' + k))
            p = (
                d * (x + b * cos(a)) + 0.005 * sin(6.2 * u + v * 7),
                y + 0.016 * q * v**4 + 0.009 * cos(5 * u + 3 * v),
                z + b * sin(a),
            )
            return p, 0xFFFFFF, binding, swatch('JadeSilk', 0.24 * u, 0.11 + 0.861 * v)

        w['JadeSilk'].grid(4, len(rows) - 1, sash, flip=d < 0)
        for edge in (0, 1):
            w['Ornaments'].line(
                [sash(edge, i / (len(rows) - 1))[0] for i in range(len(rows))],
                0.0019,
                LIGHT,
                lambda v: sash(edge, v)[2],
                3,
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
