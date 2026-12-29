"""Eight original offline sword cultivators built with the native 57-joint rig.

Each character is a single skinned body plus one detachable weapon. Trim,
facial features and props live in that same vertex-colour material.
"""

from math import sin, cos, tau, pi, sqrt
from pathlib import Path
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))
from wardrobe import Workshop, OUT, pack, skeleton, feather, stone, bead, sashbind, HONEY, IVORY, GOLD
from weave import SIDES, chain, colors, mix, curve, clamp, shade, weight
from greetings import actions
import bpy

# Coat, lapel, sash, jade, hair, face. Order is shared with ROSTER.
PAINT = [
    (0x162B3B, 0x287977, 0xA8DBCF, 0xFEC673, 0x202137, 0xF4C4A8),
    (0x61132B, 0xBC2935, 0xFFD698, 0xECB046, 0x30172A, 0xFFE0CD),
    (0x445C79, 0xD8E5E5, 0x87B5CD, 0x4BC7E9, 0xC9D1E5, 0xECC4A6),
    (0x145452, 0x91C991, 0xFFE3A4, 0xFFA36E, 0x45313A, 0xFFD6C0),
    (0x1F1D31, 0x5C4B4C, 0xC13C2B, 0xFFB449, 0x201C2B, 0xD69A7B),
    (0x462359, 0x916BB1, 0xCBEDFE, 0xAC8AF7, 0x262036, 0xFCE0DA),
    (0x203D69, 0x3771B7, 0x97C9EE, 0x62F7DA, 0x252D3A, 0xE9B69D),
    (0x704431, 0xFFEDC2, 0xE4A04F, 0x66DED7, 0xE6D7CB, 0xFFDFCA),
]
WOMEN = {1, 3, 5, 7}
BLACK = 0x21192B
MOON = 0xF8F1DA


def circ(p, center, r, tone, bone, w=0.005, n=18, depth=1.0):
    x, y, z = center
    p.line(
        [(x + sin(i * tau / n) * r, y, z + cos(i * tau / n) * r * depth) for i in range(n + 1)],
        w,
        tone,
        bone,
        4,
    )


def band(p, at, rows, tint, bind, n=16):
    # Rows are height, width, depth and fore-aft bias.
    def point(u, t):
        y, w, d, z = curve(rows, t)
        a = u * tau
        k = tint(u, t) if callable(tint) else tint
        return (
            (at[0] + w * sin(a), at[1] + y, at[2] + d * cos(a) + z),
            k,
            bind(t) if callable(bind) else bind,
        )

    p.grid(n, (len(rows) - 1) * 2, point, True)


def profile(h, wide, age):
    rows = [
        (1.946, 0.016, 0.048, 0.024),
        (1.961, 0.058, 0.075, 0.019),
        (2.008, 0.095, 0.093, 0.014),
        (2.062, 0.118, 0.102, 0.012),
        (2.114, 0.123, 0.107, 0.012),
        (2.223, 0.103, 0.101, 0.003),
        (2.262, 0.019, 0.054, -0.015),
    ]
    lower = rows[0]
    for upper in rows[1:]:
        if h <= upper[0]:
            f = clamp((h - lower[0]) / (upper[0] - lower[0]))
            w, d, z = [mix(i, j, f) for i, j in zip(lower[1:], upper[1:])]
            return w * wide * (1 + age * 0.069 * clamp((2.117 - h) * 9)), d, z
        lower = upper
    return rows[-1][1:]


def face(p, i):
    deep, coat, sash, jade, hair, skin = PAINT[i]
    gentle = i in WOMEN
    wide = [1.02, 0.968, 1.068, 0.983, 1.12, 0.943, 1.018, 0.958][i]
    age = i in [2, 4]

    def front(x, y, pad=0.0):
        w, d, z = profile(y, wide, age)
        return x, y, z + d * sqrt(max(0.0, 1.0 - (x / w) ** 2)) + pad

    def skull(u, v):
        y = 1.946 + v * 0.316
        a = u * tau
        w, d, z = profile(y, wide, age)
        c = shade(skin, 0.781 + 0.219 * max(0.0, cos(a)))
        if 0.22 < v < 0.39 and 0.219 < abs(sin(a)) < 0.78:
            c = colors(c, 0xEC866C, 0.131)
        return (w * sin(a), y, d * cos(a) + z), c, "Head"

    p.grid(28, 22, skull, True)
    for d, k in SIDES:
        p.bead((d * 0.114 * wide, 2.047, 0.004), (0.021, 0.037, 0.021), skin, "Head", 7, 5)

        def eye(t):
            return 0.022 + 0.065 * t, 2.059 + 0.009 * t + (i % 3 - 1) * 0.004 * t

        def lid(t):
            return (0.012 if gentle else 0.0082) * sin(pi * t) ** 0.73

        def white(u, v):
            x, y = eye(u)
            return front(d * x, y + (2 * v - 1.0) * lid(u), 0.0027), 0xFFF2DE, "Head"

        p.grid(11, 2, white)
        x, y = eye(0.461)
        radius = 0.011 if gentle else 0.0085
        p.bead(
            front(d * x, y, 0.003),
            (radius, radius * 1.07, 0.0067),
            colors(deep, 0x102441, 0.4),
            "Head",
            10,
            6,
        )
        p.bead(
            front(d * x, y - 0.002, 0.0082),
            (radius * 0.64, radius * 0.7, 0.0031),
            colors(jade, BLACK, 0.413),
            "Head",
            8,
            4,
        )
        bead(p, front(d * x - 0.002, y + 0.003, 0.0117), 0.00273, MOON, "Head")
        for lo in [True, False]:
            edge = []
            for j in range(11):
                t = j / 10
                x, y = eye(t)
                edge.append(
                    (
                        *front(d * x, y + lid(t) * (-1 if lo else 1), 0.0053),
                        0.00097 if lo else 0.0027 + 0.001 * sin(t * pi),
                    )
                )
            if not lo:
                edge.append((*front(d * 0.097, y + 0.006, 0.005), 0.00018))
            p.strand(edge, 0x723734 if lo else BLACK, "Head", 4, 1)
        thickness = 0.0041 if gentle else 0.0054
        p.strand(
            [
                (*front(d * x, 2.09 + off, 0.004), w)
                for x, off, w in [
                    (0.021, 0.0, 0.001),
                    (0.033, 0.0008, thickness),
                    (0.067, 0.009 if not age else 0.013, thickness * 0.813),
                    (0.096, 0.008, 0.00018),
                ]
            ],
            colors(hair, BLACK, 0.589),
            "Head",
            5,
            2,
        )
        if gentle:
            p.line(
                [(d * 0.119, 2.018, 0.01), (d * 0.115, 1.968, 0.015)], 0.0026, HONEY, "Pendant" + k, 5
            )
            p.bead((d * 0.115, 1.958, 0.015), (0.009, 0.024, 0.009), jade, "Pendant" + k, 7, 4)
    p.bead(front(0.0, 2.037, 0.003), (0.0083, 0.022, 0.011), skin, "Head", 8, 5)
    lip = 0xBD524D if gentle else 0x8F4946
    p.strand(
        [
            (*front(x * 0.028, 1.994 + 0.004 * x * x, 0.0031), w)
            for x, w in [(-1, 0.0001), (-0.38, 0.0033), (0, 0.0026), (0.38, 0.0034), (1, 0.0001)]
        ],
        lip,
        "Head",
        4,
        2,
    )
    if i == 2:
        for j in range(-2, 3):
            p.strand(
                [
                    (0.017 * j, 1.966, 0.061, 0.021),
                    (0.014 * j, 1.929, 0.097, 0.026),
                    (0.024 * j, 1.872, 0.126, 0.014),
                    (0.008 * j, 1.816 + 0.026 * abs(j), 0.157, 0.0008),
                ],
                shade(hair, 0.87 + 0.047 * j),
                "Head",
                6,
                2,
            )
        for d, k in SIDES:
            p.strand(
                [
                    (0.0, 2.009, 0.112, 0.008),
                    (d * 0.036, 2.003, 0.099, 0.015),
                    (d * 0.061, 1.967, 0.083, 0.002),
                ],
                hair,
                "Head",
                6,
                2,
            )
    if i == 4:
        p.line(
            [front(-0.092, 2.046, 0.003), front(-0.058, 2.023, 0.004), front(-0.05, 2.011, 0.004)],
            0.0021,
            0x96504A,
            "Head",
            4,
        )


def locks(p, i):
    deep, coat, sash, jade, hair, skin = PAINT[i]
    pale = colors(hair, 0xDBD9F8, 0.267)

    def scalp(u, t):
        a = u * tau
        arch = max(0.0, cos(a))
        h = 1.993 + 0.148 * arch**0.34
        angle = t * 1.52
        w = (0.132 if i in WOMEN else 0.144) * (0.67 + 0.38 * sin(0.91 + angle)) * cos(angle)
        x = sin(a) * w
        y = mix(h, 2.296, sin(angle))
        z = 0.145 * cos(a) * cos(angle) - 0.017
        c = colors(hair, pale, 0.214 + 0.193 * sin(a * 16 + 4 * t) + 0.28 * sin(t * 11 + cos(a) * 3))
        return (x, y, z), c, "Head"

    p.grid(32, 15, scalp, True)
    # Locks swept from a low temple to the crown keep the hairline soft.
    for d, k in SIDES:
        for j in range(5):
            arch = (j / 4) ** 1.4
            path = [
                (0.007 * d, 2.127 + 0.039 * arch, 0.127, 0.0024),
                (
                    d * (0.041 + 0.021 * arch),
                    2.145 + 0.051 * arch,
                    0.126 - 0.036 * arch,
                    0.014 - 0.004 * arch,
                ),
                (d * (0.081 + 0.019 * arch), 2.191 + 0.046 * arch, 0.105 - 0.061 * arch, 0.021),
                (d * (0.104 - 0.031 * arch), 2.239 + 0.018 * arch, 0.019, 0.023),
                (d * 0.049, 2.26, -0.084, 0.008),
            ]
            p.strand(
                path,
                lambda u, v: colors(hair, pale, 0.115 + 0.626 * sin(v * 4.7 + 0.5 * u + j * 0.145) ** 4),
                "Head",
                6,
                3,
                0.64,
            )
    if i in [3, 4, 6, 1]:
        # Split bangs with different lengths.
        for j in range(4):
            x = (j - 1.31) * 0.023
            y = 2.102 + (0.023 if i == 4 else 0.0) + 0.029 * sin(0.61 * j + 0.71 * i) ** 2
            sway = [0.0, -0.054, 0.0, 0.014, 0.049, 0.0, -0.071, 0.0][i]
            p.strand(
                [
                    (x - 0.016, 2.223, 0.076, 0.007),
                    (x - 0.013, 2.176, 0.123, 0.022),
                    (x + 0.57 * sway, 2.135, 0.134, 0.014),
                    (x + sway, y, 0.124, 0.00013),
                ],
                colors(hair, pale, 0.13 + 0.25 * (j % 2)),
                "Head",
                7,
                3,
                0.59,
            )

    for d, k in SIDES:
        for j in range(4):
            s = j / 3
            path = [
                (0.004 * d, 2.244, -0.05, 0.018),
                (d * (0.031 + 0.032 * s), 2.219 - 0.04 * s, 0.084, 0.032),
                (d * (0.092 + 0.019 * s), 2.171 - 0.04 * s, 0.089 - 0.027 * s, 0.026),
                (d * (0.105 + 0.031 * s), 2.119 - 0.042 * s, 0.041 - 0.022 * s, 0.022),
                (d * (0.12 + 0.018 * s), 2.022, 0.047 - 0.091 * s, 0.025),
                (d * (0.129 + 0.036 * s), 1.956, 0.054 - 0.13 * s, 0.016),
                (d * (0.139 + 0.067 * s), 1.816 + 0.037 * j, 0.124 - 0.27 * s, 0.0004),
            ]
            p.strand(
                path,
                lambda u, v: colors(hair, pale, 0.31 + 0.287 * sin(5.0 * u + 11 * v) + 0.038 * j),
                "Head",
                6,
                2,
                0.78,
            )
        if i in WOMEN or i in [0, 2]:
            p.strand(
                [
                    (d * 0.121, 2.11, 0.069, 0.008),
                    (d * 0.132, 1.947, 0.11, 0.009),
                    (d * 0.158, 1.819, 0.119, 0.014),
                    (d * 0.156, 1.669 + 0.061 * (i % 3), 0.163, 0.00021),
                ],
                hair,
                lambda t: chain(t, (0.191, "Head"), (0.71, "Tress" + k)),
                6,
                4,
            )
    if i in [0, 1, 5, 7]:
        for j in range(-2, 3):
            w = 0.026 * j
            start = 0.083 if i == 1 else 0.0
            path = [
                (w, 2.309 if start else 2.232, -0.087, 0.031),
                (w + start, 2.052, -0.207, 0.052),
                (w * 0.91 + start, 1.791, -0.268, 0.049),
                (w * 1.74 + 0.079 + start, 1.377, -0.347, 0.041),
                (w - 0.078 + start, 1.139, -0.463, 0.028),
                (0.016 + w * 1.57 + start, 0.914 + 0.066 * abs(j), -0.56, 0.0005),
            ]
            p.strand(
                path,
                colors(hair, pale, 0.47 if j % 2 else 0.117),
                lambda t: chain(
                    t,
                    (0.0, "Head"),
                    (0.11, "Ponytail1"),
                    (0.31, "Ponytail2"),
                    (0.51, "Ponytail3"),
                    (0.762, "Ponytail4"),
                    (0.96, "Ponytail5"),
                ),
                7,
                3,
                0.85,
            )
    if i != 0:
        for d in ([-1, 1] if i == 3 else [0]):
            at = (d * 0.124, 2.264 if d else 2.306, -0.062)
            p.bead(at, (0.081, 0.071 + 0.024 * (i == 2), 0.091), hair, "Head", 14, 8)
            circ(p, (at[0], at[1] + 0.021, at[2]), 0.082, GOLD, "Head", 0.009)
            stone(p, (at[0], at[1] + 0.009, 0.031), 0.55, jade, "Head")
        p.line([(-0.17, 2.264, -0.017), (0.171, 2.314, -0.023)], 0.0062, HONEY, "Head", 5)
        bead(p, (0.171, 2.314, -0.023), 0.018, jade, "Head")


def costume(p, i):
    base, coat, sash, jade, hair, skin = PAINT[i]
    lit = colors(coat, IVORY, 0.61)
    woman = i in WOMEN
    bulky = i == 4
    size = (0.91 if woman else 1.04) + (0.13 if bulky else 0.0)

    def body(v):
        return chain(v, (0.291, "Hips"), (0.434, "Spine"), (0.761, "Chest"))

    band(
        p,
        (0, 0, 0),
        [(1.76, 0.092, 0.082, 0.0), (1.854, 0.06, 0.071, 0.0), (1.975, 0.068, 0.069, 0.01)],
        skin,
        lambda v: weight("Chest", "Neck", clamp(v * 1.61)),
    )
    outline = [
        (1.111, 0.126, 0.087, 0.0),
        (1.24, 0.154, 0.101, 0.0),
        (1.406, 0.153 if woman else 0.169, 0.128, 0.0),
        (1.532, 0.185, 0.131, 0.011),
        (1.691, 0.224, 0.149, 0.012),
        (1.779, 0.231, 0.124, -0.01),
        (1.84, 0.123, 0.088, -0.009),
        (1.866, 0.078, 0.069, 0.0),
    ]

    def robe(u, t):
        a = u * tau
        y, w, r, z = curve(outline, t)
        x = w * size * sin(a)
        folds = 0.93 + 0.058 * cos(42 * a + 0.649 * t)
        tone = colors(base, coat, 0.261 + 0.43 * t + 0.154 * cos(2 * a))
        if i in (2, 5, 7):
            tone = colors(lit, coat, 0.184 + 0.276 * abs(cos(7 * a)))
        elif i in (0, 3, 6):
            tone = colors(tone, IVORY if i == 3 else base, 0.167 + 0.238 * abs(sin(5 * a)))
        if cos(a) > 0.921 and y > 1.756:
            tone = colors(sash, IVORY, 0.68) if i != 3 else skin
        return (x, y, z + cos(a) * r * size), shade(tone, folds), body(t)

    p.grid(30, 21, robe, True)

    # Exclude both the robe and the pleat roots from the exposed waist band.
    def concealed(points):
        for vert, _, _ in points:
            x, y, z = vert
            if 1.31 < y < 1.412:
                radius = ((x / (0.193 * size)) ** 2 + (z / (0.146 * size)) ** 2) ** 0.5
                assert radius < 0.994, (i, "waist clipping", round(radius, 3))

    concealed(robe(j / 16, v / 72) for j in range(16) for v in range(73))
    belt = colors(base, BLACK, 0.38)
    band(
        p,
        (0, 0, 0),
        [
            (1.309, 0.193 * size, 0.146 * size, 0.0),
            (1.347, 0.194 * size, 0.148 * size, 0.0),
            (1.426, 0.188 * size, 0.147 * size, 0.0),
        ],
        belt,
        "Hips",
        24,
    )
    for j in [0, 1, 2]:
        circ(
            p,
            (0, 1.319 + j * 0.044, 0.0),
            0.199 * size,
            GOLD if j != 1 else sash,
            "Hips",
            0.005 if j != 1 else 0.011,
            24,
            0.773,
        )
    p.bead((0.0, 1.379, 0.152 * size), (0.059, 0.055, 0.027), HONEY, "Hips", 9, 5)
    stone(p, (0.0, 1.379, 0.17 * size), 0.861, jade, "Hips")
    for d, k in SIDES:
        # Raised, overlapping cross-collars. Offset the outside lapel.
        path = [
            (d * 0.083, 1.879, -0.046),
            (d * 0.081, 1.894, 0.06),
            (d * 0.092, 1.796, 0.132 * size),
            (d * 0.034, 1.697, 0.173 * size),
            (-d * 0.063, 1.582, 0.158 * size),
            (-d * 0.137 * size, 1.426, 0.102 * size),
        ]

        def edge(u, v):
            x, y, z = curve(path, v)
            tone = GOLD if u in [0.0, 1.0] else (IVORY if u < 0.25 else sash if d == 1 else coat)
            at = (x + d * (u - 0.5) * (0.064 if d == 1 else 0.048), y + (u - 0.5) * 0.033, z + 0.003 * d)
            return at, tone, chain(v, (0.54, "Chest"), (0.891, "Spine"))

        p.grid(7, 17, edge, False, d == 1)
        p.line([edge(0.21, s / 15)[0] for s in range(16)], 0.0034, lit, lambda t: edge(0.2, t)[2], 4)
        # Wide silk cuffs, or layered vambraces on the mountain guard.
        shoulder = (0.197 * d, 1.773, -0.012)
        r = [0.086, 0.076, 0.107, 0.084, 0.108, 0.078, 0.073, 0.085][i] * size
        arm = "Arm" + k
        fore = "Forearm" + k
        hand = "Hand" + k
        rows = [
            (*shoulder, r * 0.93),
            (0.244 * d, 1.664, -0.011, r * 1.21),
            (0.295 * d, 1.437, -0.015, r * 1.241),
            (0.321 * d, 1.314, 0.011, r * 1.194),
            (0.359 * d, 1.181, 0.047, r * [0.73, 0.806, 1.51, 1.16, 0.781, 1.691, 0.713, 1.621][i]),
            (0.375 * d, 1.114, 0.057, 0.051),
        ]
        p.strand(
            rows,
            lambda u, t: shade(
                colors(coat, base, 0.128 + 0.764 * t), 0.928 + 0.093 * sin(41 * u + 3 * t)
            ),
            lambda v: chain(v, (0.29, arm), (0.59, fore)),
            14,
            3,
            0.853,
        )
        for f in [0.611, 0.766, 0.844]:
            hoop = [
                (*curve(rows, t)[:3], curve(rows, t)[3] + 0.006)
                for t in [f, f + (0.052 if f == 0.766 else 0.017)]
            ]
            p.strand(hoop, lit if f != 0.766 else sash, fore, 14, 1, 0.883)
        p.bead((0.382 * d, 1.031, 0.077), (0.039, 0.086, 0.057), skin, hand, 9, 6)
        p.bead((0.357 * d, 1.041, 0.121), (0.019, 0.051, 0.024), skin, hand, 6, 4)
        for j in range(4):
            z = 0.042 + 0.024 * j
            p.strand(
                [
                    (0.383 * d, 1.014, z, 0.014),
                    (0.383 * d, 0.972, z, 0.015),
                    (0.373 * d, 0.946 + 0.012 * (j == 0), z, 0.009),
                ],
                skin,
                hand,
                5,
                1,
            )
        for j in range([0, 1, 2, 0, 4, 1, 0, 2][i]):
            s = j * 0.049
            feather(
                p,
                (d * 0.124, 1.854, -0.016),
                (d * (0.359 + s), 1.768 + 0.082 * sin(j * 1.2) + 0.138 * bulky, -0.211 - s),
                0.067,
                base,
                HONEY if j % 2 == 0 else sash,
                arm,
                d * 0.029,
                -0.056,
                False,
            )
        if i in [1, 4, 6]:
            stone(
                p,
                (d * 0.263, 1.754, 0.128 if i != 6 else 0.082),
                1.05 if bulky else 0.633,
                HONEY if i != 6 else jade,
                arm,
            )
        if i in [2, 5, 7]:
            # Long sleeves hang from the forearms. Shorter at the wrist.
            def drape(u, v):
                x = d * (0.321 + 0.047 * u + 0.027 * sin(v * 2.99) + 0.058 * v)
                h = 1.443 - 0.264 * u - v * (0.53 - 0.164 * u) - 0.097 * v * sin(pi * u)
                z = 0.03 - 0.421 * v - 0.066 * sin(u * 15.214 + v * 2.0) - 0.14 * (v**2)
                c = colors(coat, base, 0.17 + 0.38 * v + 0.101 * sin(u * 20.0 + v * 5.0))
                if min(u, v, 1 - u, 1 - v) < 0.011:
                    c = GOLD
                elif v > 0.79:
                    c = sash
                return (x, h, z), c, fore

            p.grid(13, 8, drape)
        elif i == 3:
            p.strand(
                [
                    (d * 0.189, 1.723, -0.146, 0.023),
                    (d * 0.187, 1.873, -0.013, 0.021),
                    (d * 0.171, 1.772, 0.124, 0.019),
                    (d * 0.181, 1.561, 0.101, 0.021),
                    (d * 0.226, 1.311, -0.156, 0.013),
                ],
                0x96552C,
                "Chest",
                6,
                3,
            )
        elif i == 6:
            for j in range(4):
                f = 0.651 + 0.046 * j
                p.strand(
                    [(*curve(rows, t)[:3], curve(rows, t)[3] + 0.01) for t in [f, f + 0.032]],
                    colors(base, coat, j / 4),
                    fore,
                    14,
                    1,
                    0.887,
                )
        # Fitted lower trousers, high boots and two-tone soles.
        thigh = "Thigh" + k
        calf = "Calf" + k
        foot = "Foot" + k
        p.strand(
            [
                (0.089 * d, 1.18, 0.0, 0.063),
                (0.109 * d, 0.928, 0.013, 0.081),
                (0.122 * d, 0.682, 0.026, 0.088),
                (0.136 * d, 0.511, 0.018, 0.06),
            ],
            belt,
            lambda t: chain(t, (0.0, "Hips"), (0.394, thigh), (0.547, thigh), (0.756, calf)),
            12,
            2,
            0.93,
        )
        p.strand(
            [
                (0.122 * d, 0.654, 0.032, 0.086),
                (0.129 * d, 0.535, 0.018, 0.099),
                (0.142 * d, 0.291, 0.0, 0.069),
                (0.149 * d, 0.112, -0.005, 0.056),
            ],
            colors(BLACK, base, 0.24),
            calf,
            12,
            2,
            0.983,
        )
        for y, rad in [(0.576, 0.102), (0.296, 0.075), (0.207, 0.07)]:
            circ(
                p, ((0.149 - y * 0.036) * d, y, 0.05 * y), rad, lit if y > 0.4 else GOLD, calf, 0.008, 12
            )
        band(
            p,
            (d * 0.149, 0.0, 0.0),
            [
                (0.008, 0.061, 0.15, 0.065),
                (0.028, 0.069, 0.154, 0.069),
                (0.077, 0.072, 0.156, 0.07),
                (0.138, 0.051, 0.059, 0.002),
            ],
            lambda u, v: GOLD if 0.221 < v < 0.482 else belt,
            foot,
            12,
        )

    length = [0.954, 0.781, 1.142, 1.054, 0.641, 1.153, 0.777, 1.226][i]
    for j in range(12):
        a = j * tau / 12.0
        d, k = SIDES[int(sin(a + 0.01) > 0)]

        def skirt(u, v):
            theta = a + (u - 0.5) * (0.653 + 0.056 * v) + 0.118 * sin(v * 2.7 - 0.61)
            folds = 1.0 + 0.051 * cos(2 * tau * u + v * 2.671)
            w = ((0.167 + 0.027 * clamp((v - 0.094) / 0.161)) * size + 0.132 * v + 0.16 * v * v) * folds
            z = ((0.121 + 0.012 * clamp((v - 0.094) / 0.16)) * size + 0.118 * v + 0.123 * v * v) * folds
            train = 1.0 - 0.193 * max(0.0, cos(theta)) if not woman else 0.932 + 0.051 * abs(sin(a))
            y = 1.386 - length * train * v + 0.083 * v**4 * abs(2 * u - 1.0) + 0.037 * v * sin(3.0 * a)
            if i in [1, 6]:
                y += v**3 * (0.203 * sin(a) - 0.061 * cos(a))
            if i == 4:
                y += 0.064 * (j % 2) * v
            if i == 5:
                y += v * v * (0.132 * cos(a) + 0.076 * sin(a * 4.0))
            x = w * sin(theta)
            # A rounded gusset over the bent knee, tapering back into
            # the train. The lower part is carried by the paired hem bones.
            gusset = 0.117 * clamp((v - 0.091) / 0.44) * (1.0 - 0.5 * v**4) * clamp(1.33 * cos(theta))
            point = (x, y, z * cos(theta) + gusset - 0.034 * v * v)
            color = colors(base, coat, 0.146 + 0.486 * v + 0.137 * (j % 2) + 0.097 * cos(u * tau))
            if i in [5, 7, 2]:
                color = colors(coat, lit, 0.57 - 0.57 * sin(v * 5.23) + 0.07 * j / 12)
            if i == 3:
                color = colors(coat, IVORY, 0.041 + 0.914 * max(0.0, cos(a)) ** 3)
            if v > 0.951:
                color = GOLD
            elif 0.833 < v < 0.911:
                color = sash if j % 2 else lit
            elif u == 0.0:
                color = colors(base, IVORY, 0.434)
            if abs(sin(a)) < 0.306:
                tag = ("Apron" if cos(a) > 0.0 else "Train") + "*"
            else:
                tag = "Hem*" + k
            return (
                point,
                color,
                chain(
                    v,
                    (0.174, "Hips"),
                    (0.34, tag.replace("*", "1")),
                    (0.667, tag.replace("*", "2")),
                    (1.0, tag.replace("*", "3")),
                ),
            )

        concealed(skirt(u / 6, v / 80) for u in range(7) for v in range(7))
        p.grid(6, 14, skirt)
        if j % 2 == 0:
            for m in [-1, 1]:

                def scroll(t):
                    return skirt(0.5 + 0.286 * m * sin(pi * t), 0.832 - 0.226 * t)

                p.line([scroll(n / 9.0)[0] for n in range(10)], 0.0039, HONEY, lambda t: scroll(t)[2], 4)
    for d, k in SIDES:
        if i in [4, 6]:
            continue

        def tie(u, t):
            w = (u - 0.5) * (0.112 + 0.066 * sin(pi * t)) * (1.0 - 0.946 * t**4)
            x = d * (0.121 + 0.337 * t + 0.071 * sin(6.1 * t + i) * t + w)
            z = -0.039 - 0.748 * t + 0.051 * sin(t * 9.41) + w
            h = 1.419 - (0.931 + 0.069 * (i % 3)) * t + 0.123 * t * sin(7.3 * t)
            return (x, h, z), GOLD if u in [0.0, 1.0] else colors(sash, coat, t), sashbind(k, t)

        p.grid(6, 17, tie)


def yoke(p, i):
    base, coat, sash, jade, hair, skin = PAINT[i]
    # Padded collars in four heights, a woven scarf, or a pleated cloud yoke.
    scarf = i in [0, 1, 4, 6]

    def collar(u, t):
        a = u * tau
        v = cos(a)
        height = 0.054 if scarf else 0.015
        radius = 0.087 + 0.032 * sin(pi * t) + t * (0.042 if scarf else 0.204)
        depth = 0.095 + 0.022 * sin(pi * t) + t * (0.043 if scarf else 0.08)
        h = 1.887 + height - 0.142 * t
        if not scarf:
            h -= 0.091 * t * v * v + 0.027 * cos(a * 6) * t
        else:
            h += 0.046 * sin(2 * a + t * 2.13) - 0.019 * v
        fill = (
            colors(base, coat, 0.49 + 0.287 * sin(t * 20.17 + v))
            if scarf
            else colors(coat, IVORY, 0.243 + 0.31 * abs(cos(a * 12)))
        )
        if i == 1 or i == 4:
            fill = colors(0x721028, 0xED533D, 0.541 + 0.24 * cos(t * 24.7 + sin(3 * a)))
        if t < 0.053 or t > 0.93:
            fill = GOLD if i != 0 else sash
        elif t > 0.78 and not scarf:
            fill = base
        return (radius * sin(a), h, depth * v), fill, "Chest"

    p.grid(44, 12, collar, True)
    for d, k in SIDES:
        if not scarf:
            for j in range(4):
                a = (j + 1) * 0.271
                x, y, z = collar(d * a / tau, 1.0)[0]
                feather(
                    p,
                    (x * 0.81, y + 0.041, z * 0.86),
                    (x * 1.09, y - 0.071, z * 1.114),
                    0.019,
                    base,
                    HONEY,
                    "Chest",
                    0.003 * d,
                    0.012,
                    False,
                )
        if i in (1, 3, 5, 7):
            p.line(
                [(d * 0.063, 1.739, 0.174), (d * 0.04, 1.681, 0.194), (0.0, 1.656, 0.201)],
                0.003,
                GOLD,
                "Chest",
                5,
            )
            for j in range(5):
                h = 0.0 if j == 0 else 0.027 * sin(j * pi / 2)
                bead(p, (d * 0.026 * cos(j * pi / 2), 1.302 + h, 0.189), 0.016, IVORY, "Hips")
        if i == 4:
            for j in range(4):
                h = 1.711 - j * 0.063
                feather(
                    p,
                    (0.0, h, 0.241),
                    (d * (0.232 - j * 0.018), h + 0.061, 0.072),
                    0.049,
                    BLACK,
                    GOLD,
                    "Chest" if j < 2 else "Spine",
                    d * 0.047,
                    0.026,
                )
        if i in (0, 1, 6):
            left = i == 1 or d < 0
            if left:

                def streamer(u, v):
                    x = d * (0.09 + 0.22 * v + 0.1 * sin(6 * v) + 0.119 * (u - 0.5) * (1.0 - v**6))
                    y = 1.867 - 0.698 * v + 0.134 * sin(6 * v + 0.3) + 0.061 * u - 0.06
                    z = -0.076 - 0.712 * v
                    ink = coat if i != 4 else sash
                    return (
                        (x, y, z),
                        GOLD if u == 0 or u == 1 else ink,
                        chain(
                            v,
                            (0.0, "Chest"),
                            (0.21, "Ribbon1" + k),
                            (0.661, "Ribbon2" + k),
                            (0.92, "Ribbon3" + k),
                        ),
                    )

                p.grid(6, 13, streamer)
        # Loose cords under the belt carry each figure's carved jade token.
        if d > 0:
            sx = 0.122 if i in WOMEN else 0.167
            at = (sx, 1.142, 0.184)
            p.line([(0.023, 1.341, 0.157), (0.099, 1.305, 0.177), at], 0.004, sash, "Hips", 4)
            circ(p, (sx, 1.15, 0.177), 0.036, GOLD, "Hips", 0.006, 12)
            stone(p, at, 0.961, jade, "Hips")
            for j in range(4):
                x = sx + (j - 1.5) * 0.011
                p.strand(
                    [(*at, 0.005), (x, 1.069, 0.211, 0.008), (x + 0.011, 0.963, 0.229, 0.00007)],
                    sash,
                    "Hips",
                    4,
                    2,
                )
    if not scarf:
        stone(p, (0, 1.659, 0.207), 0.71, jade, "Chest")


def regalia(p, i):
    base, coat, sash, jade, hair, skin = PAINT[i]
    if i == 0:  # Reed rain hat, stitched ribs and hanging silk

        def hat(u, v):
            a = u * tau
            radius = 0.036 + 0.384 * v
            y = 2.431 - v * 0.271 + 0.034 * v**3 + sin(a * 12) * 0.003
            c = colors(0x603B2B, 0xC4924E, 0.573 + 0.222 * cos(a * 33) + 0.144 * sin(v * 41))
            return (sin(a) * radius, y, cos(a) * radius - 0.022), c, "Head"

        p.grid(64, 13, hat, True)
        for j in range(16):
            p.line([hat(j / 16, n / 8)[0] for n in range(9)], 0.0053, 0x542D21, "Head", 4)
        circ(p, (0, 2.196, -0.022), 0.422, 0x4C2D22, "Head", 0.009, 48)
        circ(p, (0, 2.383, -0.022), 0.098, coat, "Head", 0.013, 24)
        bead(p, (0, 2.418, -0.022), 0.043, base, "Head")
        for d, k in SIDES:
            p.line(
                [
                    (d * 0.144, 2.33, -0.022),
                    (d * 0.163, 2.136, 0.06),
                    (d * 0.089, 1.98, 0.036),
                    (0.0, 1.898, 0.11),
                ],
                0.0035,
                0x5F3624,
                "Head",
                5,
                3,
            )
    elif i == 3:  # Plaited pannier full of gentians
        band(
            p,
            (0, 0, -0.231),
            [
                (1.169, 0.131, 0.092, 0.0),
                (1.216, 0.174, 0.118, 0.0),
                (1.644, 0.233, 0.178, -0.053),
                (1.69, 0.231, 0.18, -0.053),
            ],
            lambda u, t: colors(
                0x83592C, 0xE0A968, 0.516 + 0.249 * sin(92 * t) + 0.198 * cos(16 * u * tau)
            ),
            "Spine",
            32,
        )
        for j in range(6):
            circ(
                p,
                (0, 1.219 + j * 0.089, -0.231 - 0.011 * j),
                0.179 + 0.0113 * j,
                0x87552F,
                "Spine",
                0.009,
                24,
                0.763,
            )
        for j in range(12):
            a = j * 2.39996
            start = (0.047 * sin(a), 1.621, -0.289)
            tip = (0.222 * sin(a), 1.742 + 0.264 * abs(sin(6.11 * a)), -0.273 + 0.143 * cos(a))
            p.line([start, tip], 0.0076, 0x31604C, "Spine", 4)
            feather(p, start, tip, 0.061, 0x217050, 0x92C658, "Spine", 0.011, 0.025, False)
            if j % 3 == 0:
                for l in range(5):
                    bead(
                        p,
                        (tip[0] + 0.027 * cos(tau * l / 5), tip[1] + 0.029 * sin(tau * l / 5), tip[2]),
                        0.027,
                        0xED8A92,
                        "Spine",
                    )
                bead(p, tip, 0.021, HONEY, "Spine")
    elif i in [1, 4]:
        # Pleated battle mantle stitched to the spine and train chain.
        def cape(u, t):
            x = (u - 0.5) * (0.45 + 0.441 * t) + 0.062 * sin(t * 6 + i)
            z = -0.162 - 0.409 * t - 0.066 * cos(31 * u + t * 3.0)
            y = 1.781 - 1.11 * t + 0.173 * sin(5.94 * u) * t**3 + 0.041 * cos(29 * u) * t * t
            tone = colors(0x5B1627, 0xC53B2D, 0.54 + 0.239 * cos(31 * u) + 0.094 * sin(t * 21))
            if t > 0.917 or u in (0.0, 1.0):
                tone = GOLD
            return (
                (x, y, z),
                tone,
                chain(
                    t,
                    (0.067, "Chest"),
                    (0.327, "Spine"),
                    (0.556, "Train1"),
                    (0.812, "Train2"),
                    (0.96, "Train3"),
                ),
            )

        p.grid(32, 21, cape)
        for j in range(4 if i == 4 else 2):
            for d, k in SIDES:
                at = (d * 0.242, 1.841 - j * 0.061, -0.011)
                rr = 0.154 - j * 0.008
                band(
                    p,
                    at,
                    [
                        (-0.086, rr, rr, 0.0),
                        (-0.028, rr * 0.871, rr * 0.866, 0.0),
                        (0.016, rr * 0.41, rr * 0.43, 0.0),
                    ],
                    lambda u, t: (
                        HONEY if t == 0 else colors(base, coat, 0.266 + 0.411 * abs(sin(6 * tau * u)))
                    ),
                    "Arm" + k,
                    16,
                )
    elif i == 6:
        for j in [-1, 1]:
            start = (-0.312 + 0.069 * j, 1.207, -0.267 - 0.081 * j)
            tip = (0.295 + 0.071 * j, 1.947, -0.183 - 0.061 * j)
            p.strand([(*start, 0.068), (*tip, 0.068)], sash if j == 1 else 0x896334, "Spine", 12, 2)
            for f in [0.02, 0.18, 0.83, 0.941]:
                p.strand(
                    [(*curve([start, tip], t), 0.074) for t in (f, f + 0.026)], GOLD, "Spine", 12, 1
                )
    elif i in [5, 7]:
        for d, k in SIDES:
            for j in range(5):
                at = (d * 0.064, 2.239, -0.075)
                end = (d * (0.116 + 0.043 * j), 2.423 - 0.052 * j, -0.181)
                feather(
                    p,
                    at,
                    end,
                    0.027,
                    GOLD if i == 7 else base,
                    sash if i == 5 else IVORY,
                    "Head",
                    d * 0.027,
                    0.013,
                )
                if j == 4:
                    p.line([end, (end[0], 2.019, end[2])], 0.003, GOLD, "Head", 4)
                    stone(p, (end[0], 2.019, end[2]), 0.646, jade, "Head")
            for j in range(3):
                feather(
                    p,
                    (0.124 * d, 1.742, -0.168),
                    (d * (0.48 + 0.085 * j), 1.83 - 0.246 * j, -0.446),
                    0.07,
                    base,
                    IVORY if i == 7 else jade,
                    "Chest",
                    0.067 * d,
                    -0.129,
                )
        if i == 7:
            for r in [0.381, 0.411]:
                p.line(
                    [(r * sin(a * 0.116), 2.097 + r * cos(a * 0.116), -0.281) for a in range(-19, 20)],
                    0.0066,
                    HONEY,
                    "Chest",
                    5,
                )
    elif i == 2:
        # A crane's plume and two weighted chains.
        for d, k in SIDES:
            feather(
                p,
                (0.0, 2.287, -0.062),
                (d * 0.217, 2.474, -0.193),
                0.026,
                GOLD,
                IVORY,
                "Head",
                d * 0.009,
                -0.038,
            )
            for j in range(11):
                a = j * 0.153
                bead(
                    p,
                    (d * 0.177 * sin(a), 1.612 + 0.221 * a / 1.57, 0.182 * cos(a)),
                    0.014,
                    GOLD if j % 3 == 0 else 0xB8D9ED,
                    "Chest",
                )


def weapon(p, i):
    # The eight travelling swords are exported at their grip point. A broad
    # reverse taper for Tang, a lighter swept willow blade for Lu and Gu.
    deep, coat, sash, jade, _, _ = PAINT[i]
    length = [1.38, 1.31, 1.47, 1.17, 1.54, 1.29, 1.45, 1.51][i]
    wide = [0.051, 0.044, 0.049, 0.048, 0.086, 0.032, 0.052, 0.049][i]

    def bar(points, tint, n=6):
        p.strand(points, tint, "Blade", n, 1)

    bar([(0, 0, -0.26, 0.002), (0, 0, -0.19, 0.043), (0, 0, 0.184, 0.029)], deep, 8)
    for j in range(6):
        z = -0.18 + j * 0.056
        bar([(0, 0, z, 0.035), (0, 0, z + 0.011, 0.035)], GOLD if j % 2 else sash, 7)
    for d, k in SIDES:

        def steel(u, v):
            x = 2 * u - 1
            thickness = 1.0 - abs(x)
            sway = [0.0, 0.18, 0.0, 0.073, 0.08, -0.135, 0.0, 0.0][i] * v**2
            radius = wide * (1.0 + (0.62 if i == 4 else -0.39) * v) * min(1.0, (1.0 - v) * 6.0) + 0.0002
            light = colors(deep, IVORY, 0.3 + 0.5 * abs(x) + 0.2 * v)
            return (
                (x * radius + sway, d * 0.016 * thickness * (1 - v * 0.8), mix(0.139, length, v)),
                jade if x == 0 else IVORY if thickness < 0.011 else light,
                "Blade",
            )

        p.grid(8, 12, steel)
        bar(
            [
                (0, 0, 0.138, 0.051),
                (d * 0.098, 0, 0.168, 0.03),
                (d * (0.138 + wide * 0.7), 0, 0.127 if i % 2 else 0.216, 0.002),
            ],
            GOLD,
        )
        bead(p, (0, d * 0.038, 0.162), 0.034, jade, "Blade")
    bead(p, (0, 0, -0.228), 0.042, jade, "Blade")
    bar(
        [
            (0, 0, -0.253, 0.006),
            (0.064, -0.011, -0.301, 0.012),
            (0.231, -0.018, -0.263, 0.022),
            (0.326, 0.006, -0.191, 0.001),
        ],
        coat,
    )


def main():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    armature = skeleton()
    garments = Workshop()
    for i in range(8):
        p = garments["Guest" + str(i)]
        face(p, i)
        locks(p, i)
        costume(p, i)
        regalia(p, i)
        yoke(p, i)
        weapon(garments["Edge" + str(i)], i)
    for mesh in garments.values():
        print(mesh.name, len(mesh.coords))
        mesh.emit(armature)
    OUT.mkdir(parents=True, exist_ok=True)
    actions(armature)
    path = OUT / "Travellers.glb"
    bpy.ops.export_scene.gltf(
        filepath=str(path),
        export_format="GLB",
        export_yup=True,
        export_skins=True,
        export_vertex_color="MATERIAL",
        export_rest_position_armature=True,
        export_animations=True,
        export_animation_mode="ACTIONS",
        export_force_sampling=False,
        export_optimize_animation_size=True,
        export_anim_slide_to_zero=True,
        export_frame_range=False,
        export_cameras=False,
        export_lights=False,
    )
    pack(path)
    bpy.context.preferences.filepaths.save_version = 0
    for obj in bpy.data.objects:
        if obj.type == "MESH" and obj.name != "Guest0":
            obj.hide_set(True)
            obj.hide_render = True
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT / "Travellers.blend"), compress=True)
    print("Exported travellers", path.stat().st_size)


if __name__ == "__main__":
    main()
