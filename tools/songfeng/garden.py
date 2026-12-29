"""Botanical layers, rockeries and mountain silhouettes for Songfeng Terrace."""

from math import cos, sin, pi, tau, sqrt
from random import Random

from forge import (
    Carving,
    STONE,
    TIMBER,
    LIGHT,
    MOSS,
    LEAF,
    GRASS,
    X,
    Y,
    ORIGIN,
    BOTH,
    polar,
    shade,
    colors,
    mix,
    clamp,
    V,
)

WOOD, CORK, DRY, MOSSY = 0x462D31, 0x664139, 0x95614A, 0x657646


def bark(u, v):
    return shade(colors(WOOD, CORK, v), 1 + 0.078 * sin(19 * u + v) + 0.073 * sin(11 * u - 2 * v))


def fan(m, p, a, scale, tilt, roll, col):
    # A slightly cupped bough catches the light as individual leaf sprays pass in front.
    along = polar(a, 1)
    across = polar(a + pi / 2, 1)
    lift = Y * cos(tilt) + along * sin(tilt)
    normal = along * cos(tilt) - Y * sin(tilt)

    def place(u, v):
        x = u - 0.5
        h = v - 0.5
        return (
            p
            + (
                across * (x * cos(roll) - h * sin(roll))
                + lift * (h * cos(roll) + x * sin(roll)) * 0.865
                + normal * (0.122 - 0.359 * (x * x + 0.64 * h * h))
            )
            * scale
        )

    m.patch(3, 3, place, col, LEAF, ao=lambda u, v: 0.59 + 0.37 * v)


def maple():
    rng = Random(129)
    b = Carving("Tree")
    leaf = Carving("Leaves")
    b.branch(
        [
            (0, -0.98, 0, 0.563, 0.484),
            (0.024, 0.088, 0, 0.436, 0.483),
            (-0.135, 0.647, -0.01, 0.344, 0.292),
            (0.003, 1.372, 0.137, 0.301, 0.275),
            (0.316, 2.061, 0.178, 0.262, 0.243),
            (0.282, 2.606, 0.14, 0.203, 0.198),
            (0.635, 3.297, 0.073, 0.164, 0.124),
            (0.619, 4.13, -0.109, 0.092, 0.084),
            (0.359, 5.053, -0.304, 0.044, 0.037),
            (0.022, 5.566, -0.572, 0.012, 0.009),
        ],
        bark,
        TIMBER,
        13,
    )
    for i in range(9):
        a = tau * (i + rng.uniform(-0.27, 0.27)) / 9
        r = rng.uniform(1.03, 1.68)
        path = [
            (-0.039, 0.713, 0, 0.185),
            (*polar(a, 0.251, 0.364), 0.22),
            (*polar(a + 0.2, 0.552, 0.138), 0.173),
            (*polar(a + 0.27, r * 0.747, 0.042), 0.097),
            (*polar(a + 0.03, r, -0.104), 0.016),
        ]
        b.branch(path, bark, TIMBER, 7, steps=2)
    for j in range(8):
        a = tau * (j * 0.382 + 0.179)
        stem = V((-0.071 + 0.412 * sin(j * 0.34), 1.327 + j * 0.358, 0.116))
        reach = rng.uniform(2.42, 3.267) - 0.103 * j
        height = 3.41 + j * 0.256 + rng.uniform(-0.285, 0.361)
        joint = polar(a + 0.082, 0.443 * reach, mix(stem.y, height, 0.616))
        tip = polar(a, reach, height)
        path = [
            (*stem, 0.198 - j * 0.015),
            (*(stem.lerp(joint, 0.525) + Y * 0.051), 0.144 - j * 0.012),
            (*joint, 0.116 - j * 0.008),
            (*polar(a - 0.172, 0.709 * reach, height - 0.26), 0.081),
            (*tip, 0.014),
        ]
        b.branch(path, bark, TIMBER, 8, steps=2)
        for k in range(3):
            t = (k + 1) / 4
            start = joint.lerp(tip, t * 0.813)
            sign = 1 if k % 2 else -1
            vec = polar(
                a + sign * (0.822 + 0.317 * k), rng.uniform(0.833, 1.311), rng.uniform(0.476, 1.134)
            )
            end = start + vec
            b.branch(
                [
                    (*start, 0.077),
                    (*(start + vec * 0.36 - Y * 0.054), 0.049),
                    (*(end - vec * 0.279), 0.028),
                    (*end, 0.006),
                ],
                bark,
                TIMBER,
                6,
                steps=2,
            )
            for w in BOTH:
                offset = polar(a + 0.7 * w, 0.539, 0.134)
                b.tube(
                    [start.lerp(end, 0.487), end + offset * 0.52, end + offset],
                    [0.026, 0.013, 0.003],
                    CORK,
                    TIMBER,
                    4,
                )
            light = clamp(0.47 + 0.23 * (end.y - 4) + rng.uniform(-0.25, 0.25))
            tone = colors(0xC4606E, 0xFFF7CB, light)
            for layer in range(3):
                angle = a + layer * 2.18 + rng.uniform(-0.411, 0.411)
                center = end + polar(angle, 0.299, 0.022 + rng.uniform(-0.27, 0.225))
                fan(
                    leaf,
                    center,
                    angle,
                    rng.uniform(1.904, 2.727),
                    rng.uniform(0.365, 1.143),
                    rng.uniform(-1.73, 1.73),
                    shade(tone, 0.87 + 0.072 * layer),
                )
    for j in range(11):
        a = tau * j / 11
        fan(
            leaf,
            polar(a, rng.uniform(0.47, 1.474), rng.uniform(5.569, 6.09)),
            a,
            rng.uniform(1.99, 2.88),
            rng.uniform(0.58, 1.31),
            rng.uniform(-1, 1),
            0xFFF7DC,
        )
    return [b, leaf]


def rock(m, p, size, seed, c, edges=8, levels=4, kind=STONE):
    rng = Random(seed)
    rx, ry, rz = size
    amp = [rng.uniform(0.794, 1.163) for _ in range(edges)]
    tilt = (rng.uniform(-0.37, 0.37), rng.uniform(-0.16, 0.16))
    prev = []
    for j in range(levels + 1):
        v = j / levels
        row = []
        r = 0.944 + 0.17 * sin(v * pi) - 0.372 * v**5
        for i, rad in enumerate(amp):
            a = (i + 0.13 * sin(i * 7.3 + j * 1.52)) * tau / edges
            x = rx * (r * rad * sin(a) + v * tilt[0])
            z = rz * (r * rad * cos(a) + v * tilt[1])
            height = v + (0.066 if j == levels else 0.103) * sin(i * 5.85 + j * 0.345)
            pos = V(p) + V((x, ry * height, z))
            hue = shade(c, (0.59 + 0.497 * v) * rng.uniform(0.883, 1.066))
            row.append(m.point(pos, hue, kind, (i / edges, v)))
        if j:
            m.stitch(prev, row, True, False)
        prev = row
    mid = m.point(V(p) + V((rx * tilt[0], ry * 1.04, rz * tilt[1])), shade(c, 1.08), kind)
    for i in range(edges):
        m.face([mid, row[i - 1], row[i]])


def blade(m, p, a, length, width, bend, c, tint):
    cross = polar(a + pi / 2, width)
    end = polar(a, bend, length)
    mid = polar(a, bend * 0.21, length * 0.588)
    ids = []
    for sign in BOTH:
        base = m.point(p + cross * sign, c, GRASS, (0, 0), 0.52)
        knee = m.point(p + mid + cross * (0.702 * sign), colors(c, tint, 0.536), GRASS, (0.5, 0.56), 0.81)
        ids.append((base, knee))
    top = m.point(p + end, tint, GRASS, (1, 1))
    m.face([ids[0][0], ids[1][0], ids[1][1], ids[0][1]], True)
    m.face([ids[0][1], ids[1][1], top], True)


def bloom(m, p, r, c, detail):
    for j in range(5):
        a = tau * j / 5
        d = polar(a, r)
        across = polar(a + pi / 2, r * 0.53)
        peak = d + Y * r * 0.411
        m.panel(
            [p, p + peak * 0.683 - across, p + peak * 1.113, p + peak * 0.683 + across],
            [0xF2A340, c, shade(c, 1.14), c],
            GRASS,
        )
    if detail:
        m.oval(p + Y * 0.009, r * 0.34, 0xFFD080, LIGHT, 5, 3)


def garden():
    rng = Random(338)
    stems = Carving("Grass")
    flowers = Carving("Flowers")
    stone = Carving("Stones")
    for j in range(15):
        a = 4.36 * j
        r = rng.uniform(0.37, 1.583)
        rx, rz = rng.uniform(0.207, 0.659), rng.uniform(0.22, 0.565)
        rock(
            stone,
            polar(a, r, -0.25),
            (rx, rng.uniform(0.29, 0.81), rz),
            j * 331,
            rng.choice((0x827877, 0x746A64, 0x677176, 0x655F60)),
            6,
            3,
        )
    stone.oval((0, -0.179, 0), (2.561, 0.295, 1.975), 0x707A3D, MOSS, 20, 6)
    for j in range(116):
        a = tau * j * 0.382
        r = sqrt(rng.random())
        p = V((2.561 * r * sin(a), 0.041 - r * r * 0.205, 1.961 * r * cos(a)))
        tint = rng.choice([0x96984A, 0xB19F53, 0x97B361, 0xD5A650, 0x739651, 0x61916A])
        h = rng.uniform(0.234, 0.594)
        if j % 6 == 0:
            rise = h * 1.67
            tip = p + V((0.19, rise, 0.033))
            c = rng.choice([0xCA572E, 0xFFE7AA, 0xFD6C33, 0xF4C177])
            flowers.tube(
                [p, p + V((0.024, rise * 0.416, 0.011)), tip], [0.014, 0.01, 0.004], MOSSY, GRASS, 4
            )
            bloom(flowers, tip, rng.uniform(0.057, 0.107), c, True)
            for i in BOTH:
                more = tip + V((i * 0.081, -0.093, 0.073))
                flowers.tube([tip - Y * 0.115 - X * 0.06, more], [0.007, 0.003], MOSSY, GRASS, 4)
                bloom(flowers, more, 0.054, c, False)
        elif j % 5 == 2:
            tip = p + V((0.21, h * 1.85, -0.13))
            flowers.tube([p, tip], [0.009, 0.005], 0xB4934B, GRASS, 4)
            for i in range(3):
                a = tau * i / 3
                base = tip + polar(a, 0.037, -0.066)
                end = tip + polar(a, 0.088, 0.177) + X * 0.125
                flowers.tube(
                    [base, base.lerp(end, 0.5) + Y * 0.023, end], [0.014, 0.024, 0.001], 0xF9DB93, GRASS, 5
                )
        for i in range(11):
            blade(
                stems,
                p + polar(2.4 * i, rng.uniform(0.026, 0.176)),
                2.4 * i + j,
                h * rng.uniform(0.58, 1.25),
                rng.uniform(0.012, 0.044),
                h * rng.uniform(0.13, 0.83),
                0x28472E,
                shade(tint, rng.uniform(0.73, 1.16)),
            )
    return [stems, flowers, stone]


def island(paved):
    """One unit is a six-metre radius. The flat top coincides with the landing."""
    m = Carving("Quay" if paved else "Shore")
    rng = Random(594)
    m.lathe(
        ORIGIN,
        [(-3.21, 5.16), (-0.713, 5.71), (-0.419, 5.86), (-0.213, 6.04), (-0.073, 6.01), (0.0, 5.84)],
        [0x303846, 0x494C52, 0x556164, 0x667368, 0x65725B, 0x666B59],
        STONE if paved else MOSS,
        36,
        smooth=False,
    )
    if paved:
        m.lathe(
            ORIGIN,
            [(-0.326, 6.01), (-0.207, 6.104), (-0.136, 6.137), (-0.039, 6.148), (0.011, 6.06)],
            [0x3B4852, 0x798184, 0x536068, 0x98918A, 0x918881],
            STONE,
            36,
            smooth=False,
        )
        for j in range(3):
            m.ring((0, 0.016, 0), 5.117 + j * 0.379, 0.017, 0x766659, STONE, 72, 4)
    for i in range(48):
        a = i * tau / 48
        if paved and abs(sin(2 * a)) < 0.661:
            continue
        r = rng.uniform(5.75, 6.67)
        scale = rng.uniform(0.278, 0.911)
        edge = polar(a, r, -0.859)
        rock(m, edge, (scale, rng.uniform(0.59, 1.034), scale * 0.736), i * 72, 0x687780, 7, 3)
        if i % 2 == 1 or not paved:
            m.oval(
                polar(a, r - 0.455, -0.094),
                (scale, rng.uniform(0.133, 0.338), scale * 0.82),
                0x50644D,
                MOSS,
                7,
                4,
            )
            for k in range(8):
                blade(
                    m,
                    polar(a + k * 0.004, r - 0.49, 0.103),
                    k * 2.4,
                    rng.uniform(0.139, 0.442),
                    0.026,
                    0.22,
                    0x4F5F31,
                    0x9C9D4E,
                )
    return [m]


def quay():
    return island(True)


def bank():
    return island(False)


def pine():
    trunk = Carving("Pine")
    sprays = Carving("Needles")
    spine = [
        (0, -0.54, 0, 0.276),
        (-0.083, 0.941, 0.02, 0.221),
        (0.182, 1.515, 0.067, 0.155),
        (0.672, 2.126, 0.131, 0.12),
        (0.611, 2.784, 0.121, 0.074),
        (0.39, 3.356, 0.152, 0.019),
    ]
    trunk.branch(spine, bark, TIMBER, 9, 3)
    rng = Random(116)

    # UVs restrict each curved spray to the upright needle cluster in Pine Tree 01.
    def spray(start, azimuth, size, lift, roll, shade0):
        across = polar(azimuth + pi / 2, 1)
        reach = polar(azimuth, cos(lift), sin(lift))
        up = polar(azimuth, -sin(lift), cos(lift))
        tilt = across * cos(roll) + up * sin(roll)

        def point(u, v):
            return start + size * (reach * v + tilt * ((u - 0.5) * 0.473) + up * ((v - 0.44) ** 2) * 0.29)

        sprays.patch(
            1,
            2,
            point,
            shade0,
            LEAF,
            tex=lambda u, v: (0.029 + 0.203 * u, 0.548 + 0.414 * v),
            ao=lambda u, v: 0.654 + 0.34 * v,
        )

    for j, (base, h) in enumerate(
        [
            (1, 0.49),
            (1, 0.95),
            (2, 0.31),
            (2, 0.66),
            (2, 0.962),
            (3, 0.43),
            (3, 0.9),
            (4, 0.32),
            (4, 0.946),
        ]
    ):
        a = j * 2.391
        r = rng.uniform(1.29, 2.224) - j * 0.122
        start = V(spine[base][:3]).lerp(V(spine[base + 1][:3]), h)
        tip = start + polar(a, r, rng.uniform(0.43, 0.787))
        elbow = start.lerp(tip, 0.67) - Y * 0.213
        trunk.branch(
            [(*start, 0.098 - j * 0.0077), (*elbow, 0.052 - j * 0.0038), (*tip, 0.015)], bark, TIMBER, 6, 2
        )
        for k in range(6):
            leg = elbow.lerp(tip, k * 0.18)
            az = a + (-1 if k % 2 else 1) * rng.uniform(0.713, 1.632)
            end = leg + polar(az, rng.uniform(0.35, 0.674), rng.uniform(0.179, 0.29))
            trunk.tube(
                [leg, leg.lerp(end, 0.554) - Y * 0.063, end], [0.031, 0.017, 0.006], CORK, TIMBER, 4
            )
            color = colors(0x376B64, 0xB1C781, rng.uniform(0.16, 0.63) + 0.033 * j)
            for i in range(16):
                origin = leg.lerp(end, min(1.0, 0.47 + 0.047 * i))
                spray(
                    origin,
                    az + i * 2.39,
                    rng.uniform(0.391, 0.708),
                    rng.uniform(-0.26, 0.93),
                    rng.uniform(-1.761, 1.79),
                    shade(color, rng.uniform(0.77, 1.17)),
                )
    return [trunk, sprays]
