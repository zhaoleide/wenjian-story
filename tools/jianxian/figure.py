"""Head, swept locks, jade hairpin and secondary hair/ribbon chains."""

from math import asin, cos, exp, pi, sin, tau

from rig import PONY
from weave import (
    GEM,
    GOLD,
    LIGHT,
    RUBY,
    SIDES,
    SKIN,
    V,
    chain,
    clamp,
    colors,
    curve,
    mix,
    shade,
)


def eyelids(x, y, z, px, py):
    # Width from the bridge, then the upper, lower and closed lid boundaries
    # at each cross section of the eye. Most travel belongs to the upper lid.
    eye = [
        (36, 548, 555, 551),
        (49, 536, 551, 551),
        (65, 517, 551, 553),
        (86, 509, 553, 552),
        (113, 511, 547, 548),
        (133, 516, 538, 541),
        (150, 518, 533, 535),
        (160, 515, 529, 532),
    ]
    along = abs(px - 636)
    if 36 < along < 160 and 497 < py < 589 and z > 0.015:
        for a, b in zip(eye, eye[1:]):
            if along < b[0]:
                t = (along - a[0]) / (b[0] - a[0])
                upper, lower, closed = [mix(i, j, t) for i, j in zip(a[1:], b[1:])]
                break
        # The outer rim remains fixed. The small raised edge makes the
        # upper and lower lid meet over the recessed eye, also in profile.
        edges = [(497, 497), (upper, closed - 3.2), (lower, closed + 2.8), (589, 589)]
        for a, b in zip(edges, edges[1:]):
            if py <= b[0]:
                dst = mix(a[1], b[1], (py - a[0]) / (b[0] - a[0]))
                break
        fade = clamp((along - 36) / 13) * clamp((160 - along) / 16)
        y -= fade * (dst - py) * 0.000615
        z += fade * 0.0022 * exp(-(((dst - closed) / 18) ** 2))
    return (x, y, z)


def face(w):
    # Height, half width, centre, depth, portrait row, usable painted half-width.
    # The UVs stop short of hair and jewelry. Cheek colour continues around the ears.
    profile = [
        (1.925, 0.009, 0.099, 0.014, 810, 14),
        (1.935, 0.036, 0.085, 0.043, 798, 28),
        (1.958, 0.066, 0.058, 0.079, 765, 66),
        (1.987, 0.089, 0.038, 0.106, 716, 98),
        (2.007, 0.103, 0.026, 0.123, 682, 116),
        (2.027, 0.114, 0.016, 0.135, 654, 125),
        (2.056, 0.13, 0.006, 0.145, 612, 147),
        (2.084, 0.138, 0.002, 0.149, 565, 157),
        (2.104, 0.139, 0.001, 0.148, 532, 158),
        (2.127, 0.137, 0, 0.153, 494, 155),
        (2.154, 0.136, -0.001, 0.153, 448, 128),
        (2.183, 0.133, -0.004, 0.150, 399, 94),
        (2.206, 0.122, -0.008, 0.139, 370, 66),
        (2.245, 0.1, -0.014, 0.112, 366, 56),
        (2.271, 0.062, -0.016, 0.069, 366, 41),
        (2.284, 0.002, -0.017, 0.004, 366, 24),
    ]
    # Add loops only where the eyelid needs them.
    rings = []
    for i in range(len(profile) - 1):
        n = 10 if i in (7, 8) else 2
        rings.extend(curve(profile, (i + j / n) / (len(profile) - 1)) for j in range(n))
    rings.append(profile[-1])
    blink = w['Face'].shapes['Blink'] = []

    def surface(u, v):
        y, hw, cz, depth, py, spread = rings[round(v * (len(rings) - 1))]
        a = tau * u - 0.39 * sin(tau * u)
        x = hw * sin(a)
        front = cos(a)
        z = cz + depth * front
        if front > 0:

            def bump(w, h, center, offset=0):
                return exp(-(((abs(x) - offset) / w) ** 2) - ((y - center) / h) ** 2)

            z += (
                0.016 * bump(0.017, 0.062, 2.067)
                + 0.022 * bump(0.020, 0.019, 2.029)
                + 0.008 * bump(0.013, 0.014, 2.025, 0.016)
                - 0.008 * bump(0.033, 0.019, 2.105, 0.056)
                + 0.007 * bump(0.046, 0.031, 2.069, 0.071)
                + 0.007 * bump(0.037, 0.011, 1.987)
                + 0.003 * bump(0.030, 0.009, 1.983)
            ) * clamp(3 * front)
        # Project only the face plane. Ease the UVs into the side colour.
        f = abs(x) * 1495 / spread
        if f > 0.8:
            f = 1 - 0.20 * exp(-5 * (f - 0.8))
        px = 636 + (1 if x > 0 else -1) * f * spread
        k = clamp(0.7 - 2 * front)
        px, py = mix(px, 741 if x > 0 else 529, k), mix(py, 602, k)
        blink.append(eyelids(x, y, z, px, py))
        return ((x, y, z), 0xFFFFFF, 'Head', ((px - 410) / 454, 1 - (py - 310) / 534))

    w['Face'].grid(84, len(rings) - 1, surface, True)
    skin = w['Skin']
    skin.loft(
        [
            (1.804, 0.083, 0.082, 0, -0.003),
            (1.892, 0.062, 0.067, 0, 0.001),
            (1.972, 0.068, 0.078, 0, 0.013),
            (2.020, 0.083, 0.085, 0, 0.018),
        ],
        lambda u, v: colors(SKIN, 0xC38A74, v),
        lambda y: chain(y, (1.805, 'Chest'), (1.901, 'Neck'), (1.97, 'Head')),
        20,
    )
    for d, k in SIDES:
        skin.bead((d * 0.139, 2.059, 0.027), (0.025, 0.058, 0.027), SKIN, 'Head', tilt=-d * 0.24)
        skin.bead((d * 0.148, 2.058, 0.047), (0.012, 0.034, 0.007), 0xC48770, 'Head', tilt=-d * 0.23)
        j = 'Pendant' + k
        metal = w['Ornaments']
        metal.bead((d * 0.154, 2.02, 0.062), (0.013, 0.013, 0.013), LIGHT, j)
        metal.line([(d * 0.154, 2.02, 0.062), (d * 0.155, 1.977, 0.065)], 0.003, GOLD, j)
        metal.bead((d * 0.155, 1.981, 0.065), (0.009, 0.009, 0.009), LIGHT, j)
        metal.strand(
            [
                (d * 0.155, 1.978, 0.065, 0.003),
                (d * 0.155, 1.944, 0.065, 0.014),
                (d * 0.155, 1.933, 0.065, 0.012),
                (d * 0.155, 1.926, 0.065, 0.002),
            ],
            lambda u, v: colors(0x0A776F, 0x96FAE0, sin(pi * v)),
            j,
            8,
            2,
            0.69,
        )


def hair(w):
    locks, red = w['Locks'], w['SilkTie']

    def shade_hair(u, v):
        return shade(0x272339, 0.91 + 0.17 * sin(3 * tau * u) + 0.25 * sin(tau * v - 0.77))

    def cap(u, v):
        a = tau * u
        a0 = min(a, tau - a)
        edge = (
            2.192
            + 0.033 * exp(-(((a0 - 0.385) / 0.28) ** 2))
            - 0.121 * clamp((a0 - 0.53) / 0.76)
            - 0.124 * clamp((a0 - 1.41) / 1.1)
        )
        phi = mix(asin(max(-0.94, (edge - 2.129) / 0.191)), pi * 0.499, v)
        q = 1 + 0.012 * sin(31 * a - 2 * v) + 0.02 * cos(11 * a - 3 * v)
        return (
            (0.162 * cos(phi) * sin(a) * q, 2.129 + 0.191 * sin(phi), -0.012 + 0.198 * cos(phi) * cos(a) * q),
            shade(0x242137, 0.97 + 0.16 * cos(23 * a - 4 * v) + 0.12 * sin(53 * a + 2 * v) + 0.18 * sin(v * pi)),
            'Head',
        )

    locks.grid(64, 12, cap, True)
    for d, side in SIDES:
        for j in range(4):
            off = 0.011 * j
            # Fan the part out from the centre and tuck it behind each ear.
            lock = [
                (d * (0.0002 + 0.001 * j), 2.197 + off, 0.176 - 0.003 * j, 0.004),
                (d * 0.063, 2.218 + off, 0.16 - 0.004 * j, 0.027),
                (d * (0.109 + 0.006 * j), 2.197 + off, 0.118 - 0.01 * j, 0.028),
                (d * (0.142 + 0.005 * j), 2.139 + off, 0.072 - 0.017 * j, 0.028),
                (d * (0.144 + 0.004 * j), 2.099 + off, 0.021 - 0.024 * j, 0.022),
                (d * 0.128, 2.097 + off, -0.087 - 0.013 * j, 0.025),
                (d * 0.047, 2.249, -0.136, 0.017),
            ]
            locks.strand(lock, shade_hair, 'Head', 9, 3, 0.75, (0, 1, 0))
            if j in (0, 2):
                locks.strand(
                    [(x + d * 0.006, y + 0.006, z + 0.018, r * 0.092) for x, y, z, r in lock], 0x50415A, 'Head', 4, 3
                )
        for j in range(3):
            # Two fine wisps break the straight edge around the forehead.
            wisp = [
                (d * 0.005, 2.203 + 0.017 * j, 0.169, 0.0004),
                (d * 0.057, 2.207 + 0.012 * j, 0.175 - 0.004 * j, 0.003),
                (d * (0.096 + 0.01 * j), 2.161 + 0.017 * j, 0.14, 0.0027),
                (d * (0.12 + 0.009 * j), 2.092, 0.108, 0.002),
                (d * (0.107 + 0.01 * j), 2.012 - 0.021 * j, 0.124, 0.0001),
            ]
            locks.strand(wisp, 0x453448 if j == 1 else 0x211B2B, 'Head', 5, 4)
        # Separate loose temple locks have their own joints when the head turns.
        loose = [
            (d * 0.072, 2.198, 0.136, 0.008),
            (d * 0.129, 2.098, 0.097, 0.017),
            (d * 0.129, 2.009, 0.10, 0.013),
            (d * 0.154, 1.920, 0.131, 0.01),
            (d * 0.165, 1.812, 0.166, 0.009),
            (d * 0.184, 1.706, 0.197, 0.006),
            (d * (0.147 if d == 1 else 0.165), 1.583, 0.235, 0.0003),
        ]
        bind = lambda v: chain(v, (0.19, 'Head'), (0.43, 'Tress' + side))
        locks.strand(loose, shade_hair, bind, 8, 3, 0.78)
        locks.strand(
            [(x + d * 0.012 * sin(i), y, z + 0.009, r * 0.25) for i, (x, y, z, r) in enumerate(loose)],
            0x281F2E,
            bind,
            5,
            3,
            0.6,
        )
        locks.strand(
            [
                (d * 0.132, 2.114, 0.037, 0.023),
                (d * 0.124, 1.994, -0.071, 0.04),
                (d * 0.11, 1.861, -0.101, 0.023),
                (d * 0.166, 1.734, -0.19, 0.012),
                (d * 0.137, 1.573, -0.249, 0.0004),
            ],
            shade_hair,
            bind,
            7,
            3,
            0.75,
        )
    locks.bead((0, 2.292, -0.095), (0.088, 0.096, 0.104), 0x231E2F, 'Head', 16, 10)
    locks.bead((0, 2.279, -0.158), (0.087, 0.067, 0.075), RUBY, 'Head')
    pony = lambda v: chain(
        v,
        (0, 'Head'),
        (0.1, 'Ponytail1'),
        (0.29, 'Ponytail2'),
        (0.5, 'Ponytail3'),
        (0.7, 'Ponytail4'),
        (0.91, 'Ponytail5'),
    )
    for i in range(9):
        a = i * tau / 9
        path = []
        for j, (x, y, z) in enumerate(PONY):
            wave = a - 0.42 * j
            dx = [0.039, 0.061, 0.091, 0.088, 0.082, 0.093][j] * sin(wave)
            dz = [0.034, 0.047, 0.076, 0.078, 0.075, 0.103][j] * cos(wave)
            path.append(
                (
                    x + dx,
                    y + 0.013 * sin(a) + (0.065 * sin(3 * a) if j == 5 else 0),
                    z + dz,
                    [0.037, 0.051, 0.061, 0.049, 0.031, 0.0001][j],
                )
            )
        locks.strand(
            path,
            lambda u, v: shade(0x232032, 1 + 0.35 * sin(a * 2 + v * 5) + 0.13 * sin(tau * u * 2)),
            pony,
            8,
            4,
            0.86,
        )
        if i % 2 == 0:
            locks.strand([(x + r * sin(a), y, z + r * cos(a), r * 0.08) for x, y, z, r in path], 0x514460, pony, 4, 4)
    for d, side in SIDES:
        bind = lambda v: chain(
            v,
            (0, 'Head'),
            (0.11, 'Ribbon1' + side),
            (0.37, 'Ribbon2' + side),
            (0.65, 'Ribbon3' + side),
            (0.91, 'Ribbon4' + side),
        )
        path = [
            (d * 0.027, 2.299, -0.181, 0.025),
            (d * 0.106, 2.192, -0.276, 0.025),
            (d * 0.139, 1.981, -0.328, 0.023),
            (d * 0.172, 1.713, -0.405, 0.021),
            (d * 0.201, 1.534, -0.513, 0.027),
            (d * 0.263, 1.339, -0.575, 0.024),
            (d * 0.227, 1.148, -0.738, 0.023),
            (d * 0.321, 0.913 + d * 0.085, -0.807, 0.0007),
        ]
        red.strand(path, lambda u, v: shade(RUBY, 0.99 + 0.19 * cos(tau * u) + 0.11 * sin(tau * v)), bind, 6, 3, 0.115)
        red.strand([(x + d * r * 0.82, y, z - 0.003, r * 0.064) for x, y, z, r in path], 0xFF9074, bind, 4, 3)


def coronet(w):
    m = w['Ornaments']
    m.loft(
        [(2.274, 0.072, 0.068, 0, -0.043), (2.291, 0.087, 0.081, 0, -0.043), (2.338, 0.071, 0.067, 0, -0.043)],
        GOLD,
        'Head',
        16,
    )
    m.line([(-0.241, 2.311, -0.015), (0.289, 2.314, -0.027)], 0.0065, LIGHT, 'Head', 8)
    m.bead((-0.241, 2.311, -0.015), (0.021, 0.012, 0.012), GOLD, 'Head')
    m.bead((-0.24, 2.311, -0.005), (0.011, 0.007, 0.007), GEM, 'Head')
    for i in range(5):
        d = i - 2
        tip = (0.052 * d, 2.418 - 0.036 * abs(d), 0.025 - 0.008 * abs(d))
        base = (0.006 * d, 2.287, 0.066)
        mid = (0.039 * d, 2.333 - 0.018 * abs(d), 0.056)
        m.strand(
            [(*base, 0.003), (*mid, 0.033 if not d else 0.023), (*tip, 0.0005)],
            lambda u, v: colors(0xC3832F, LIGHT, 0.72 * sin(v * pi) + 0.19 * sin(tau * u)),
            'Head',
            8,
            3,
            0.47,
        )
        m.strand(
            [
                (*V(base).lerp(V(mid), 0.42), 0.003),
                (mid[0], mid[1] + 0.006, mid[2] + 0.011, 0.019 if not d else 0.011),
                (tip[0] * 0.94, tip[1] - 0.024, tip[2] + 0.015, 0.0001),
            ],
            lambda u, v: colors(0x046363, 0x74FBE5, clamp(v + 0.14 * sin(tau * u))),
            'Head',
            7,
            3,
            0.51,
        )
    m.bead((0, 2.31, 0.077), (0.011, 0.016, 0.008), 0x84F7EA, 'Head')
    twig = [(0.137, 2.314, -0.023), (0.18, 2.272, -0.013), (0.237, 2.261, -0.013), (0.28, 2.221, -0.022)]
    m.line(twig, 0.0036, GOLD, 'Head', 5, 3)
    for i, (x, y, z) in enumerate(twig[1:]):
        d = 0.026 if i == 1 else -0.018
        m.strand(
            [(x, y, z, 0.0001), (x + 0.029, y + d * 0.65, z, 0.012), (x + 0.052, y + d, z, 0.0002)],
            LIGHT,
            'Head',
            6,
            3,
            0.45,
            (0, 1, 0),
        )
